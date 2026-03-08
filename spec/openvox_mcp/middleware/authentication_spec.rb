# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack/test'
require 'tempfile'
require 'fileutils'

RSpec.describe OpenvoxMCP::Middleware::Authentication do
  include Rack::Test::Methods

  let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }
  let(:config) { OpenvoxMCP::AuthConfig.new }
  let(:app) { described_class.new(inner_app, config: config) }

  before do
    allow(OpenvoxMCP::SecurityLogger).to receive(:auth_failure)
    allow(OpenvoxMCP::SecurityLogger).to receive(:auth_success)
  end

  describe 'api_key mode (env)' do
    before do
      config.key_source = 'env'
      stub_const('ENV', ENV.to_h.merge('OPENVOX_MCP_API_KEY' => 'test_key_123'))
    end

    it 'allows valid Bearer token' do
      header 'Authorization', 'Bearer test_key_123'
      get '/'
      expect(last_response.status).to eq(200)
    end

    it 'rejects missing token' do
      get '/'
      expect(last_response.status).to eq(401)
    end

    it 'rejects invalid token' do
      header 'Authorization', 'Bearer wrong_key'
      get '/'
      expect(last_response.status).to eq(401)
    end

    it 'includes WWW-Authenticate header on failure' do
      get '/'
      expect(last_response.headers['www-authenticate']).to eq('Bearer')
    end

    it 'logs auth failures' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:auth_failure)
      get '/'
    end

    it 'logs auth successes' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:auth_success)
      header 'Authorization', 'Bearer test_key_123'
      get '/'
    end

    it 'sets openvox.authenticated env var on success' do
      inner = lambda do |env|
        expect(env['openvox.authenticated']).to be(true)
        [200, {}, ['ok']]
      end
      test_app = described_class.new(inner, config: config)
      env = Rack::MockRequest.env_for('/', 'HTTP_AUTHORIZATION' => 'Bearer test_key_123')
      test_app.call(env)
    end

    it 'sets client_id to api_key in env mode' do
      inner = lambda do |env|
        expect(env['openvox.client_id']).to eq('api_key')
        [200, {}, ['ok']]
      end
      test_app = described_class.new(inner, config: config)
      env = Rack::MockRequest.env_for('/', 'HTTP_AUTHORIZATION' => 'Bearer test_key_123')
      test_app.call(env)
    end
  end

  describe 'api_key mode (keyfile)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:tmpdir) { Dir.mktmpdir }
    let(:keyfile_path) { File.join(tmpdir, 'test-keys.yml') }
    let(:test_key) { 'ovmcp_keyfile_test_key' }
    let(:key_hash) { OpenvoxMCP::KeyHasher.hash_key(test_key) }
    let(:app) { described_class.new(inner_app, config: config) }

    before do
      data = {
        'version' => '1.0',
        'keys' => [
          {
            'name' => 'claude-code',
            'algo' => 'sha256_salt',
            'key_hash' => key_hash,
            'created_at' => '2026-03-07',
            'enabled' => true
          }
        ]
      }
      File.write(keyfile_path, YAML.dump(data))
      File.chmod(0o400, keyfile_path)

      config.key_source = 'keyfile'
      config.keyfile_path = keyfile_path

      # Prevent SIGHUP handler installation in tests
      allow(Signal).to receive(:trap)
    end

    after { FileUtils.rm_rf(tmpdir) }

    it 'authenticates with a valid keyfile key' do
      header 'Authorization', "Bearer #{test_key}"
      get '/'
      expect(last_response.status).to eq(200)
    end

    it 'rejects an invalid keyfile key' do
      header 'Authorization', 'Bearer wrong_key'
      get '/'
      expect(last_response.status).to eq(401)
    end

    it 'sets client_id to the key name from keyfile' do
      inner = lambda do |env|
        expect(env['openvox.client_id']).to eq('claude-code')
        [200, {}, ['ok']]
      end
      test_app = described_class.new(inner, config: config)
      env = Rack::MockRequest.env_for('/', 'HTTP_AUTHORIZATION' => "Bearer #{test_key}")
      test_app.call(env)
    end

    it 'logs auth success with client name' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:auth_success).with(
        ip: anything,
        client: 'claude-code'
      )
      header 'Authorization', "Bearer #{test_key}"
      get '/'
    end

    it 'rejects missing token with clear reason' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:auth_failure).with(
        ip: anything,
        reason: 'missing API key'
      )
      get '/'
    end

    it 'installs SIGHUP handler' do
      expect(Signal).to receive(:trap).with('HUP')
      described_class.new(inner_app, config: config)
    end
  end

  describe 'none mode' do
    before { config.type = 'none' }

    it 'allows all requests without credentials' do
      get '/'
      expect(last_response.status).to eq(200)
    end

    it 'sets openvox.authenticated to false' do
      inner = lambda do |env|
        expect(env['openvox.authenticated']).to be(false)
        [200, {}, ['ok']]
      end
      test_app = described_class.new(inner, config: config)
      env = Rack::MockRequest.env_for('/')
      test_app.call(env)
    end
  end

  describe 'oauth2 mode' do
    it 'raises ConfigurationError at startup' do
      config.type = 'oauth2'
      expect { described_class.new(inner_app, config: config) }
        .to raise_error(OpenvoxMCP::ConfigurationError, /OAuth 2.1/)
    end
  end

  describe 'mtls mode' do
    before { config.type = 'mtls' }

    it 'allows verified client certificate' do
      header 'SSL_CLIENT_VERIFY', 'SUCCESS'
      env = Rack::MockRequest.env_for('/', 'SSL_CLIENT_VERIFY' => 'SUCCESS')
      status, = app.call(env)
      expect(status).to eq(200)
    end

    it 'rejects unverified client certificate' do
      env = Rack::MockRequest.env_for('/', 'SSL_CLIENT_VERIFY' => 'NONE')
      status, = app.call(env)
      expect(status).to eq(401)
    end
  end

  describe 'custom api_key_env' do
    before do
      config.key_source = 'env'
      config.api_key_env = 'MY_CUSTOM_KEY'
      stub_const('ENV', ENV.to_h.merge('MY_CUSTOM_KEY' => 'custom123'))
    end

    it 'reads from the custom environment variable' do
      header 'Authorization', 'Bearer custom123'
      get '/'
      expect(last_response.status).to eq(200)
    end
  end

  describe 'auto key_source detection' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:tmpdir) { Dir.mktmpdir }
    let(:keyfile_path) { File.join(tmpdir, 'auto-keys.yml') }
    let(:test_key) { 'ovmcp_auto_detect_key' }
    let(:key_hash) { OpenvoxMCP::KeyHasher.hash_key(test_key) }

    before do
      allow(Signal).to receive(:trap)
      allow(OpenvoxMCP::SecurityLogger).to receive(:auth_failure)
      allow(OpenvoxMCP::SecurityLogger).to receive(:auth_success)
    end

    after { FileUtils.rm_rf(tmpdir) }

    it 'resolves to keyfile when keyfile exists' do
      write_keyfile(keyfile_path, key_hash)
      config.key_source = 'auto'
      config.keyfile_path = keyfile_path
      test_app = described_class.new(inner_app, config: config)

      env = Rack::MockRequest.env_for('/', 'HTTP_AUTHORIZATION' => "Bearer #{test_key}")
      status, = test_app.call(env)
      expect(status).to eq(200)
    end

    it 'resolves to env when keyfile does not exist' do
      config.key_source = 'auto'
      config.keyfile_path = File.join(tmpdir, 'nonexistent.yml')
      stub_const('ENV', ENV.to_h.merge('OPENVOX_MCP_API_KEY' => 'env_key'))
      test_app = described_class.new(inner_app, config: config)

      env = Rack::MockRequest.env_for('/', 'HTTP_AUTHORIZATION' => 'Bearer env_key')
      status, = test_app.call(env)
      expect(status).to eq(200)
    end

    it 'sets client_id from keyfile key name in auto mode' do
      write_keyfile(keyfile_path, key_hash, name: 'auto-client')
      config.key_source = 'auto'
      config.keyfile_path = keyfile_path

      inner = lambda do |env|
        expect(env['openvox.client_id']).to eq('auto-client')
        [200, {}, ['ok']]
      end
      test_app = described_class.new(inner, config: config)
      env = Rack::MockRequest.env_for('/', 'HTTP_AUTHORIZATION' => "Bearer #{test_key}")
      test_app.call(env)
    end
  end

  # Helper to write a test keyfile
  def write_keyfile(path, key_hash, name: 'claude-code')
    data = {
      'version' => '1.0',
      'keys' => [
        {
          'name' => name,
          'algo' => 'sha256_salt',
          'key_hash' => key_hash,
          'created_at' => '2026-03-07',
          'enabled' => true
        }
      ]
    }
    File.write(path, YAML.dump(data))
    File.chmod(0o400, path)
  end
end
