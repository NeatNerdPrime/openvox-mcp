# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tempfile'
require 'fileutils'

RSpec.describe OpenvoxMCP::Configuration do
  let(:tmpdir) { Dir.mktmpdir }

  after { FileUtils.rm_rf(tmpdir) }

  describe '#load_from_file' do
    it 'loads config from explicit path' do
      config_path = File.join(tmpdir, 'test-config.yml')
      File.write(config_path, YAML.dump({ 'http_port' => 8080 }))

      config = described_class.new
      config.load_from_file(config_path)
      expect(config.http_port).to eq(8080)
    end

    it 'returns self when path is nil and no config found' do
      config = described_class.new
      config.working_directory = tmpdir
      result = config.load_from_file(nil)
      expect(result).to be(config)
    end

    it 'applies HTTP security settings from config file' do
      config_path = File.join(tmpdir, 'test-config.yml')
      File.write(config_path, YAML.dump({
                                          'http' => {
                                            'authentication' => {
                                              'keyfile_path' => '/custom/path/keys.yml'
                                            }
                                          }
                                        }))

      config = described_class.new
      config.load_from_file(config_path)
      expect(config.http_security.authentication.keyfile_path).to eq('/custom/path/keys.yml')
    end
  end

  describe '#find_config_file (private)' do
    it 'prefers OPENVOX_MCP_CONFIG env var over local config' do
      env_config = File.join(tmpdir, 'env-config.yml')
      File.write(env_config, YAML.dump({}))

      local_config = File.join(tmpdir, '.openvox-mcp.yml')
      File.write(local_config, YAML.dump({}))

      config = described_class.new
      config.working_directory = tmpdir

      allow(ENV).to receive(:fetch).and_call_original
      stub_const('ENV', ENV.to_h.merge('OPENVOX_MCP_CONFIG' => env_config))

      result = config.send(:find_config_file)
      expect(result).to eq(env_config)
    end

    it 'searches upward from working directory for .openvox-mcp.yml' do
      nested = File.join(tmpdir, 'a', 'b', 'c')
      FileUtils.mkdir_p(nested)

      local_config = File.join(tmpdir, '.openvox-mcp.yml')
      File.write(local_config, YAML.dump({}))

      config = described_class.new
      config.working_directory = nested

      stub_const('ENV', ENV.to_h.except('OPENVOX_MCP_CONFIG'))

      result = config.send(:find_config_file)
      expect(result).to eq(local_config)
    end

    it 'falls back to system config path when no local config found' do
      config = described_class.new
      config.working_directory = tmpdir

      stub_const('ENV', ENV.to_h.except('OPENVOX_MCP_CONFIG'))

      system_path = OpenvoxMCP::Configuration::SYSTEM_CONFIG_PATH
      allow(File).to receive(:exist?).and_call_original
      allow(File).to receive(:exist?).with(system_path).and_return(true)

      result = config.send(:find_config_file)
      expect(result).to eq(system_path)
    end

    it 'returns nil when no config file exists anywhere' do
      config = described_class.new
      config.working_directory = tmpdir

      stub_const('ENV', ENV.to_h.except('OPENVOX_MCP_CONFIG'))

      # System config may exist on the build host; stub it away
      system_path = OpenvoxMCP::Configuration::SYSTEM_CONFIG_PATH
      allow(File).to receive(:exist?).and_call_original
      allow(File).to receive(:exist?).with(system_path).and_return(false)

      result = config.send(:find_config_file)
      expect(result).to be_nil
    end
  end

  describe 'SYSTEM_CONFIG_PATH' do
    it 'points to /etc/openvox-mcp/openvox-mcp.yml' do
      expect(described_class::SYSTEM_CONFIG_PATH).to eq('/etc/openvox-mcp/openvox-mcp.yml')
    end
  end
end
