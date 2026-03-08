# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tempfile'
require 'fileutils'

RSpec.describe OpenvoxMCP::Keyfile do
  let(:tmpdir) { Dir.mktmpdir }
  let(:keyfile_path) { File.join(tmpdir, 'openvox-mcp-keys.yml') }
  let(:test_key) { 'ovmcp_test_key_for_spec' }
  let(:key_hash) { OpenvoxMCP::KeyHasher.hash_key(test_key) }

  after { FileUtils.rm_rf(tmpdir) }

  def write_keyfile(data, permissions: 0o400)
    File.chmod(0o600, keyfile_path) if File.exist?(keyfile_path)
    File.write(keyfile_path, YAML.dump(data))
    File.chmod(permissions, keyfile_path)
  end

  def valid_keyfile_data(extra_keys: [])
    {
      'version' => '1.0',
      'keys' => [
        {
          'name' => 'test-client',
          'algo' => 'sha256_salt',
          'key_hash' => key_hash,
          'created_at' => '2026-03-07',
          'enabled' => true
        }
      ] + extra_keys
    }
  end

  describe '#load!' do
    it 'loads a valid keyfile' do
      write_keyfile(valid_keyfile_data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect(keyfile.keys.length).to eq(1)
      expect(keyfile.keys.first[:name]).to eq('test-client')
    end

    it 'raises when keyfile does not exist' do
      keyfile = described_class.new('/nonexistent/path.yml')
      expect { keyfile.load! }.to raise_error(OpenvoxMCP::ConfigurationError, /Keyfile not found/)
    end

    it 'raises when permissions are too open' do
      write_keyfile(valid_keyfile_data, permissions: 0o644)
      keyfile = described_class.new(keyfile_path)
      expect { keyfile.load! }.to raise_error(OpenvoxMCP::ConfigurationError, /permissions too open/)
    end

    it 'raises when keyfile has no version field' do
      write_keyfile({ 'keys' => [] })
      keyfile = described_class.new(keyfile_path)
      expect { keyfile.load! }.to raise_error(OpenvoxMCP::ConfigurationError, /missing 'version'/)
    end

    it 'raises when keyfile has no enabled keys' do
      data = valid_keyfile_data
      data['keys'].first['enabled'] = false
      write_keyfile(data)
      keyfile = described_class.new(keyfile_path)
      expect { keyfile.load! }.to raise_error(OpenvoxMCP::ConfigurationError, /No enabled keys/)
    end

    it 'warns when key count exceeds soft limit' do
      extra = (1..51).map do |n|
        { 'name' => "client-#{n}", 'key_hash' => key_hash, 'enabled' => true }
      end
      write_keyfile({ 'version' => '1.0', 'keys' => extra })
      keyfile = described_class.new(keyfile_path)
      expect { keyfile.load! }.to output(/consider OAuth 2.1/).to_stderr
    end

    it 'warns about keys expiring within 7 days' do
      expires_soon = (Time.now + (3 * 86_400)).strftime('%Y-%m-%d')
      data = valid_keyfile_data
      data['keys'].first['expires_at'] = expires_soon
      write_keyfile(data)
      keyfile = described_class.new(keyfile_path)
      expect { keyfile.load! }.to output(/expires in/).to_stderr
    end

    it 'defaults enabled to true when field is absent' do
      data = { 'version' => '1.0', 'keys' => [{ 'name' => 'x', 'key_hash' => key_hash }] }
      write_keyfile(data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect(keyfile.keys.first[:enabled]).to be(true)
    end
  end

  describe '#find_key' do
    it 'finds a matching key' do
      write_keyfile(valid_keyfile_data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      result = keyfile.find_key(test_key)
      expect(result[:name]).to eq('test-client')
    end

    it 'returns nil for non-matching key' do
      write_keyfile(valid_keyfile_data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect(keyfile.find_key('wrong_key')).to be_nil
    end

    it 'skips disabled keys' do
      data = valid_keyfile_data
      data['keys'].first['enabled'] = false
      # Add another enabled key so load! doesn't fail
      other_hash = OpenvoxMCP::KeyHasher.hash_key('other_key')
      data['keys'] << { 'name' => 'other', 'key_hash' => other_hash, 'enabled' => true }
      write_keyfile(data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect(keyfile.find_key(test_key)).to be_nil
    end

    it 'skips expired keys' do
      data = valid_keyfile_data
      data['keys'].first['expires_at'] = '2020-01-01'
      other_hash = OpenvoxMCP::KeyHasher.hash_key('other_key')
      data['keys'] << { 'name' => 'other', 'key_hash' => other_hash, 'enabled' => true }
      write_keyfile(data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect(keyfile.find_key(test_key)).to be_nil
    end
  end

  describe '#reload!' do
    it 'reloads the keyfile with new keys' do
      write_keyfile(valid_keyfile_data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect(keyfile.keys.length).to eq(1)

      new_hash = OpenvoxMCP::KeyHasher.hash_key('new_key')
      data = valid_keyfile_data(extra_keys: [{ 'name' => 'new-client', 'key_hash' => new_hash, 'enabled' => true }])
      write_keyfile(data)
      keyfile.reload!
      expect(keyfile.keys.length).to eq(2)
    end

    it 'keeps previous keys on reload failure' do
      write_keyfile(valid_keyfile_data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!

      File.chmod(0o600, keyfile_path)
      File.write(keyfile_path, 'invalid: yaml: [')
      File.chmod(0o400, keyfile_path)
      expect { keyfile.reload! }.to output(/reload failed/).to_stderr
      expect(keyfile.keys.length).to eq(1)
      expect(keyfile.keys.first[:name]).to eq('test-client')
    end
  end

  describe '#add_key' do
    it 'appends a key and persists to disk' do
      write_keyfile(valid_keyfile_data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!

      new_hash = OpenvoxMCP::KeyHasher.hash_key('new_key')
      keyfile.add_key(name: 'new-client', key_hash: new_hash)
      expect(keyfile.keys.length).to eq(2)

      reloaded = described_class.new(keyfile_path)
      reloaded.load!
      expect(reloaded.keys.length).to eq(2)
    end
  end

  describe '#revoke_key' do
    it 'sets enabled to false and persists' do
      write_keyfile(valid_keyfile_data)
      # Add a second enabled key so revocation doesn't leave 0 enabled
      new_hash = OpenvoxMCP::KeyHasher.hash_key('other')
      data = valid_keyfile_data(extra_keys: [{ 'name' => 'other', 'key_hash' => new_hash, 'enabled' => true }])
      write_keyfile(data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!

      keyfile.revoke_key('test-client')
      revoked = keyfile.keys.find { |k| k[:name] == 'test-client' }
      expect(revoked[:enabled]).to be(false)
    end

    it 'raises when key name is not found' do
      write_keyfile(valid_keyfile_data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect { keyfile.revoke_key('nonexistent') }.to raise_error(OpenvoxMCP::ConfigurationError, /Key not found/)
    end
  end

  describe '.create_if_missing' do
    it 'creates a new keyfile with correct permissions' do
      path = File.join(tmpdir, 'new-keys.yml')
      result = described_class.create_if_missing(path)
      expect(File.exist?(result)).to be(true)
      expect(File.stat(result).mode & 0o777).to eq(0o400)
    end

    it 'returns existing path if file exists' do
      write_keyfile(valid_keyfile_data)
      result = described_class.create_if_missing(keyfile_path)
      expect(result).to eq(keyfile_path)
    end
  end

  describe '#enabled_keys' do
    it 'returns only enabled keys' do
      new_hash = OpenvoxMCP::KeyHasher.hash_key('other')
      data = valid_keyfile_data(extra_keys: [
                                  { 'name' => 'disabled', 'key_hash' => new_hash, 'enabled' => false }
                                ])
      write_keyfile(data)
      keyfile = described_class.new(keyfile_path)
      keyfile.load!
      expect(keyfile.enabled_keys.length).to eq(1)
      expect(keyfile.enabled_keys.first[:name]).to eq('test-client')
    end
  end
end
