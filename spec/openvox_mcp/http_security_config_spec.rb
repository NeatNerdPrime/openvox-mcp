# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::HttpSecurityConfig do
  describe '#apply' do
    it 'applies authentication sub-config' do
      config = described_class.new
      config.apply({ 'authentication' => { 'type' => 'none' } })
      expect(config.authentication.type).to eq('none')
    end

    it 'applies TLS sub-config' do
      config = described_class.new
      config.apply({ 'tls' => { 'enabled' => true, 'cert_path' => '/c.pem', 'key_path' => '/k.pem' } })
      expect(config.tls.enabled).to be(true)
    end

    it 'applies origin sub-config' do
      config = described_class.new
      config.apply({ 'origin' => { 'strict_mode' => true } })
      expect(config.origin.strict_mode).to be(true)
    end

    it 'applies rate limiting sub-config' do
      config = described_class.new
      config.apply({ 'rate_limiting' => { 'enabled' => false } })
      expect(config.rate_limiting.enabled).to be(false)
    end

    it 'applies max_request_size and content_type_enforcement' do
      config = described_class.new
      config.apply({ 'max_request_size' => 2_097_152, 'content_type_enforcement' => false })
      expect(config.max_request_size).to eq(2_097_152)
      expect(config.content_type_enforcement).to be(false)
    end

    it 'applies CORS and security logging sub-configs' do
      config = described_class.new
      config.apply({ 'cors' => { 'enabled' => true }, 'security_logging' => { 'level' => 'all' } })
      expect(config.cors.enabled).to be(true)
      expect(config.security_logging.level).to eq('all')
    end

    it 'ignores non-hash input' do
      config = described_class.new
      config.apply(nil)
      expect(config.authentication.type).to eq('api_key')
    end
  end

  describe 'AuthConfig' do
    describe '#default_keyfile_path' do
      it 'returns package path when /opt/openvox-mcp/var/keys exists' do
        allow(File).to receive(:directory?).and_call_original
        allow(File).to receive(:directory?).with('/opt/openvox-mcp/var/keys').and_return(true)

        config = OpenvoxMCP::AuthConfig.new
        expect(config.keyfile_path).to eq('/opt/openvox-mcp/var/keys/openvox-mcp-keys.yml')
      end

      it 'returns relative filename when package directory does not exist' do
        allow(File).to receive(:directory?).and_call_original
        allow(File).to receive(:directory?).with('/opt/openvox-mcp/var/keys').and_return(false)

        config = OpenvoxMCP::AuthConfig.new
        expect(config.keyfile_path).to eq('openvox-mcp-keys.yml')
      end
    end

    describe '#resolved_key_source' do
      it 'returns the explicit key_source when not auto' do
        config = OpenvoxMCP::AuthConfig.new
        config.key_source = 'keyfile'
        expect(config.resolved_key_source).to eq('keyfile')
      end

      it 'returns keyfile when auto and keyfile exists' do
        config = OpenvoxMCP::AuthConfig.new
        config.key_source = 'auto'
        config.keyfile_path = '/tmp/test-keys.yml'

        allow(File).to receive(:exist?).and_call_original
        allow(File).to receive(:exist?).with('/tmp/test-keys.yml').and_return(true)

        expect(config.resolved_key_source).to eq('keyfile')
      end

      it 'returns env when auto and keyfile does not exist' do
        config = OpenvoxMCP::AuthConfig.new
        config.key_source = 'auto'
        config.keyfile_path = '/tmp/nonexistent-keys.yml'

        expect(config.resolved_key_source).to eq('env')
      end
    end

    describe '#apply' do
      it 'applies keyfile_path from config hash' do
        config = OpenvoxMCP::AuthConfig.new
        config.apply({ 'keyfile_path' => '/opt/openvox-mcp/var/keys/openvox-mcp-keys.yml' })
        expect(config.keyfile_path).to eq('/opt/openvox-mcp/var/keys/openvox-mcp-keys.yml')
      end

      it 'applies key_source from config hash' do
        config = OpenvoxMCP::AuthConfig.new
        config.apply({ 'key_source' => 'keyfile' })
        expect(config.key_source).to eq('keyfile')
      end

      it 'preserves defaults when hash is empty' do
        config = OpenvoxMCP::AuthConfig.new
        config.apply({})
        expect(config.type).to eq('api_key')
        expect(config.key_source).to eq('auto')
      end
    end

    describe 'PACKAGE_KEYFILE_PATH' do
      it 'points to /opt/openvox-mcp/var/keys/openvox-mcp-keys.yml' do
        expect(OpenvoxMCP::AuthConfig::PACKAGE_KEYFILE_PATH).to eq('/opt/openvox-mcp/var/keys/openvox-mcp-keys.yml')
      end
    end
  end

  describe 'TlsConfig' do
    it 'defaults to disabled' do
      config = OpenvoxMCP::TlsConfig.new
      expect(config.enabled).to be(false)
    end

    it 'applies from hash' do
      config = OpenvoxMCP::TlsConfig.new
      config.apply({ 'enabled' => true, 'cert_path' => '/cert.pem', 'key_path' => '/key.pem' })
      expect(config.enabled).to be(true)
    end
  end

  describe 'OriginConfig' do
    it 'defaults to localhost origins' do
      config = OpenvoxMCP::OriginConfig.new
      expect(config.allowed_origins).to eq(['http://localhost:*', 'http://127.0.0.1:*'])
    end

    it 'detects default origins' do
      config = OpenvoxMCP::OriginConfig.new
      expect(config.default_origins?).to be(true)
    end

    it 'detects custom origins' do
      config = OpenvoxMCP::OriginConfig.new
      config.apply({ 'allowed_origins' => ['https://example.com'] })
      expect(config.default_origins?).to be(false)
    end
  end

  describe 'RateLimitConfig' do
    it 'defaults to enabled with builtin implementation' do
      config = OpenvoxMCP::RateLimitConfig.new
      expect(config.enabled).to be(true)
      expect(config.implementation).to eq('builtin')
    end
  end

  describe 'CorsConfig' do
    it 'defaults to disabled' do
      config = OpenvoxMCP::CorsConfig.new
      expect(config.enabled).to be(false)
    end

    it 'includes Authorization in default headers' do
      config = OpenvoxMCP::CorsConfig.new
      expect(config.headers).to include('Authorization')
    end
  end

  describe 'SecurityLoggingConfig' do
    it 'defaults to color output with failures level' do
      config = OpenvoxMCP::SecurityLoggingConfig.new
      expect(config.output).to eq('color')
      expect(config.level).to eq('failures')
    end

    it 'applies syslog from nested hash' do
      config = OpenvoxMCP::SecurityLoggingConfig.new
      config.apply({ 'syslog' => { 'enabled' => true } })
      expect(config.syslog_enabled).to be(true)
    end
  end
end
