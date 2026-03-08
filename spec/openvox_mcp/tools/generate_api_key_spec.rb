# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tempfile'
require 'fileutils'

RSpec.describe OpenvoxMCP::Tools::GenerateApiKey do
  describe '.call' do
    it 'returns a success response' do
      result = described_class.call
      text = JSON.parse(result.content.first[:text])
      expect(text['success']).to be(true)
    end

    it 'generates a key with ovmcp_ prefix' do
      result = described_class.call
      text = JSON.parse(result.content.first[:text])
      expect(text['key']).to start_with('ovmcp_')
    end

    it 'generates unique keys' do
      key1 = JSON.parse(described_class.call.content.first[:text])['key']
      key2 = JSON.parse(described_class.call.content.first[:text])['key']
      expect(key1).not_to eq(key2)
    end

    it 'includes instructions' do
      result = described_class.call
      text = JSON.parse(result.content.first[:text])
      expect(text['instructions']).to include('OPENVOX_MCP_API_KEY')
    end

    it 'uses custom key_name in message' do
      result = described_class.call(key_name: 'my-client')
      text = JSON.parse(result.content.first[:text])
      expect(text['message']).to include('my-client')
    end

    it 'clamps length to minimum 16' do
      result = described_class.call(length: 1)
      text = JSON.parse(result.content.first[:text])
      # urlsafe_base64(16) produces ~22 chars + prefix
      expect(text['key'].length).to be > 20
    end

    it 'clamps length to maximum 64' do
      result = described_class.call(length: 999)
      text = JSON.parse(result.content.first[:text])
      # urlsafe_base64(64) produces ~86 chars + prefix
      expect(text['key'].length).to be < 100
    end
  end

  describe '.call with keyfile_path' do
    let(:tmpdir) { Dir.mktmpdir }
    let(:keyfile_path) { File.join(tmpdir, 'test-keys.yml') }

    after { FileUtils.rm_rf(tmpdir) }

    it 'creates keyfile if missing and appends key hash' do
      result = described_class.call(key_name: 'test-client', keyfile_path: keyfile_path)
      text = JSON.parse(result.content.first[:text])
      expect(text['success']).to be(true)
      expect(File.exist?(keyfile_path)).to be(true)

      data = YAML.safe_load_file(keyfile_path)
      expect(data['keys'].length).to eq(1)
      expect(data['keys'].first['name']).to eq('test-client')
    end

    it 'includes keyfile-specific instructions' do
      result = described_class.call(key_name: 'test-client', keyfile_path: keyfile_path)
      text = JSON.parse(result.content.first[:text])
      expect(text['instructions']).to include('Hash appended')
    end

    it 'appends to existing keyfile' do
      described_class.call(key_name: 'first', keyfile_path: keyfile_path)
      described_class.call(key_name: 'second', keyfile_path: keyfile_path)

      data = YAML.safe_load_file(keyfile_path)
      expect(data['keys'].length).to eq(2)
      names = data['keys'].map { |k| k['name'] }
      expect(names).to contain_exactly('first', 'second')
    end
  end
end
