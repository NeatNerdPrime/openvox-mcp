# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack'
require 'fileutils'
require 'tmpdir'

RSpec.describe OpenvoxMCP::Server do
  # ---------------------------------------------------------------------------
  # Helpers — build real config objects (avoids fragile OpenStruct doubles)
  # ---------------------------------------------------------------------------

  def fresh_config
    OpenvoxMCP.reset_configuration!
    OpenvoxMCP.configuration
  end

  # Build a security config with the auth type set so we can inspect status helpers.
  def security_config( # rubocop:disable Metrics/ParameterLists
    auth_type: 'api_key',
    tls_enabled: false,
    tls_cert: nil,
    strict_origin: false,
    default_origin: true, # rubocop:disable Lint/UnusedMethodArgument
    custom_origins: nil,
    rate_enabled: true,
    unauth_rpm: 60,
    auth_rpm: 300
  )
    sec = OpenvoxMCP::HttpSecurityConfig.new
    sec.authentication.type = auth_type
    sec.tls.enabled = tls_enabled
    sec.tls.cert_path = tls_cert if tls_cert
    sec.origin.strict_mode = strict_origin
    sec.origin.allowed_origins = custom_origins if custom_origins
    sec.origin.suppress_default_warning = true
    sec.rate_limiting.enabled = rate_enabled
    sec.rate_limiting.unauthenticated_rpm = unauth_rpm
    sec.rate_limiting.authenticated_rpm = auth_rpm
    sec
  end

  # ---------------------------------------------------------------------------
  # Constants
  # ---------------------------------------------------------------------------

  describe 'LOCALHOST_ADDRESSES' do
    it 'includes 127.0.0.1' do
      expect(described_class::LOCALHOST_ADDRESSES).to include('127.0.0.1')
    end

    it 'includes ::1' do
      expect(described_class::LOCALHOST_ADDRESSES).to include('::1')
    end

    it 'includes localhost' do
      expect(described_class::LOCALHOST_ADDRESSES).to include('localhost')
    end

    it 'is frozen' do
      expect(described_class::LOCALHOST_ADDRESSES).to be_frozen
    end
  end

  # ---------------------------------------------------------------------------
  # localhost? (private)
  # ---------------------------------------------------------------------------

  describe '#localhost?' do
    it 'returns true for 127.0.0.1' do
      expect(described_class.send(:localhost?, '127.0.0.1')).to be(true)
    end

    it 'returns true for ::1' do
      expect(described_class.send(:localhost?, '::1')).to be(true)
    end

    it 'returns true for localhost' do
      expect(described_class.send(:localhost?, 'localhost')).to be(true)
    end

    it 'returns false for 0.0.0.0' do
      expect(described_class.send(:localhost?, '0.0.0.0')).to be(false)
    end

    it 'returns false for an arbitrary IP' do
      expect(described_class.send(:localhost?, '192.168.1.100')).to be(false)
    end

    it 'returns false for a hostname that is not localhost' do
      expect(described_class.send(:localhost?, 'example.com')).to be(false)
    end
  end

  # ---------------------------------------------------------------------------
  # validate_host_binding (private)
  # ---------------------------------------------------------------------------

  describe '#validate_host_binding' do
    let(:config) { fresh_config }

    context 'when host is localhost' do
      it 'does not abort' do
        config.http_host = 'localhost'
        expect { described_class.send(:validate_host_binding, config, false) }.not_to raise_error
      end
    end

    context 'when host is 127.0.0.1' do
      it 'does not abort' do
        config.http_host = '127.0.0.1'
        expect { described_class.send(:validate_host_binding, config, false) }.not_to raise_error
      end
    end

    context 'when host is ::1' do
      it 'does not abort' do
        config.http_host = '::1'
        expect { described_class.send(:validate_host_binding, config, false) }.not_to raise_error
      end
    end

    context 'when host is non-localhost and allow_remote is false' do
      it 'calls abort' do
        config.http_host = '0.0.0.0'
        expect { described_class.send(:validate_host_binding, config, false) }
          .to raise_error(SystemExit)
      end
    end

    context 'when host is non-localhost and allow_remote is true' do
      it 'does not abort' do
        config.http_host = '0.0.0.0'
        expect { described_class.send(:validate_host_binding, config, true) }.not_to raise_error
      end
    end
  end

  # ---------------------------------------------------------------------------
  # setup_security_logger (private)
  # ---------------------------------------------------------------------------

  describe '#setup_security_logger' do
    it 'delegates to SecurityLogger.setup with the security_logging sub-config' do
      config  = fresh_config
      logging = config.http_security.security_logging

      expect(OpenvoxMCP::SecurityLogger).to receive(:setup).with(logging)

      described_class.send(:setup_security_logger, config)
    end
  end

  # ---------------------------------------------------------------------------
  # build_rack_app (private)
  # ---------------------------------------------------------------------------

  describe '#build_rack_app' do
    let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }

    it 'returns an object that responds to #call' do
      sec = security_config(auth_type: 'none')
      rack_app = described_class.send(:build_rack_app, inner_app, sec)
      expect(rack_app).to respond_to(:call)
    end

    it 'wraps the inner app in a Rack::Builder' do
      sec = security_config(auth_type: 'none')
      rack_app = described_class.send(:build_rack_app, inner_app, sec)
      expect(rack_app).to be_a(Rack::Builder)
    end

    it 'includes RequestSize middleware' do
      sec = security_config(auth_type: 'none')
      rack_app = described_class.send(:build_rack_app, inner_app, sec)
      # Smoke-test: calling the app does not raise
      env = Rack::MockRequest.env_for('/', method: 'POST', input: '{}',
                                           'CONTENT_TYPE' => 'application/json')
      expect { rack_app.call(env) }.not_to raise_error
    end
  end

  # ---------------------------------------------------------------------------
  # auth_status (private)
  # ---------------------------------------------------------------------------

  describe '#auth_status' do
    it 'returns "type (source)" for api_key auth' do
      auth = OpenvoxMCP::AuthConfig.new
      auth.type = 'api_key'
      # Force resolved_key_source to return a predictable value
      allow(auth).to receive(:resolved_key_source).and_return('env')

      result = described_class.send(:auth_status, auth)
      expect(result).to eq('api_key (env)')
    end

    it 'returns just the type for non-api_key auth' do
      auth = OpenvoxMCP::AuthConfig.new
      auth.type = 'none'

      result = described_class.send(:auth_status, auth)
      expect(result).to eq('none')
    end

    it 'returns just the type for mtls auth' do
      auth = OpenvoxMCP::AuthConfig.new
      auth.type = 'mtls'

      result = described_class.send(:auth_status, auth)
      expect(result).to eq('mtls')
    end

    it 'includes "keyfile" source when keyfile is the resolved source' do
      auth = OpenvoxMCP::AuthConfig.new
      auth.type = 'api_key'
      allow(auth).to receive(:resolved_key_source).and_return('keyfile')

      result = described_class.send(:auth_status, auth)
      expect(result).to eq('api_key (keyfile)')
    end
  end

  # ---------------------------------------------------------------------------
  # tls_status (private)
  # ---------------------------------------------------------------------------

  describe '#tls_status' do
    it 'returns "disabled" when TLS is off' do
      tls = OpenvoxMCP::TlsConfig.new
      expect(described_class.send(:tls_status, tls)).to eq('disabled')
    end

    it 'returns "enabled (cert_path)" when TLS is on' do
      tls = OpenvoxMCP::TlsConfig.new
      tls.enabled   = true
      tls.cert_path = '/etc/ssl/server.crt'

      expect(described_class.send(:tls_status, tls)).to eq('enabled (/etc/ssl/server.crt)')
    end
  end

  # ---------------------------------------------------------------------------
  # origin_status (private)
  # ---------------------------------------------------------------------------

  describe '#origin_status' do
    it 'returns "strict" when strict_mode is true' do
      origin = OpenvoxMCP::OriginConfig.new
      origin.strict_mode = true

      expect(described_class.send(:origin_status, origin)).to eq('strict')
    end

    it 'returns "localhost only (default)" when origins are default' do
      origin = OpenvoxMCP::OriginConfig.new
      # OriginConfig starts with default origins
      expect(described_class.send(:origin_status, origin)).to eq('localhost only (default)')
    end

    it 'returns "N origins" for custom origins' do
      origin = OpenvoxMCP::OriginConfig.new
      origin.allowed_origins = ['https://app.example.com', 'https://api.example.com']

      expect(described_class.send(:origin_status, origin)).to eq('2 origins')
    end
  end

  # ---------------------------------------------------------------------------
  # rate_limit_status (private)
  # ---------------------------------------------------------------------------

  describe '#rate_limit_status' do
    it 'returns "disabled" when rate limiting is off' do
      rl = OpenvoxMCP::RateLimitConfig.new
      rl.enabled = false

      expect(described_class.send(:rate_limit_status, rl)).to eq('disabled')
    end

    it 'returns "unauth/auth rpm" string when enabled' do
      rl = OpenvoxMCP::RateLimitConfig.new
      rl.enabled             = true
      rl.unauthenticated_rpm = 60
      rl.authenticated_rpm   = 300

      expect(described_class.send(:rate_limit_status, rl)).to eq('60/300 rpm (unauth/auth)')
    end

    it 'uses the configured rpm values in the output' do
      rl = OpenvoxMCP::RateLimitConfig.new
      rl.enabled             = true
      rl.unauthenticated_rpm = 10
      rl.authenticated_rpm   = 100

      expect(described_class.send(:rate_limit_status, rl)).to eq('10/100 rpm (unauth/auth)')
    end
  end

  # ---------------------------------------------------------------------------
  # print_http_banner (private)
  # ---------------------------------------------------------------------------

  describe '#print_http_banner' do
    let(:config) { fresh_config }

    before do
      config.http_security.authentication.type = 'none'
      config.http_security.origin.suppress_default_warning = true
    end

    it 'prints "Stateless" when stateless is true' do
      expect { described_class.send(:print_http_banner, config, true) }
        .to output(/Stateless/).to_stdout
    end

    it 'prints "Stateful" when stateless is false' do
      expect { described_class.send(:print_http_banner, config, false) }
        .to output(/Stateful/).to_stdout
    end

    it 'prints the http:// protocol when TLS is disabled' do
      expect { described_class.send(:print_http_banner, config, false) }
        .to output(%r{http://}).to_stdout
    end

    it 'prints the https:// protocol when TLS is enabled' do
      config.http_security.tls.enabled = true
      config.http_security.tls.cert_path = '/etc/ssl/cert.pem'
      expect { described_class.send(:print_http_banner, config, false) }
        .to output(%r{https://}).to_stdout
    end

    it 'includes the host and port in the output' do
      config.http_host = 'localhost'
      config.http_port = 9393
      expect { described_class.send(:print_http_banner, config, false) }
        .to output(/localhost:9393/).to_stdout
    end

    it 'includes the server version' do
      expect { described_class.send(:print_http_banner, config, false) }
        .to output(/OpenVox MCP Server v#{OpenvoxMCP::VERSION}/).to_stdout
    end
  end

  # ---------------------------------------------------------------------------
  # write_pid_file (private)
  # ---------------------------------------------------------------------------

  describe '#write_pid_file' do
    it 'creates a PID file containing the current process PID' do
      Dir.mktmpdir do |tmpdir|
        pid_path = File.join(tmpdir, 'test.pid')
        allow(described_class).to receive(:pid_file_path).and_return(pid_path)

        described_class.send(:write_pid_file)

        expect(File.exist?(pid_path)).to be(true)
        expect(File.read(pid_path).strip.to_i).to eq(Process.pid)
      end
    end

    it 'creates parent directories that do not yet exist' do
      Dir.mktmpdir do |tmpdir|
        pid_path = File.join(tmpdir, 'nested', 'dir', 'test.pid')
        allow(described_class).to receive(:pid_file_path).and_return(pid_path)

        expect { described_class.send(:write_pid_file) }.not_to raise_error
        expect(File.exist?(pid_path)).to be(true)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # cleanup_stale_pid (private)
  # ---------------------------------------------------------------------------

  describe '#cleanup_stale_pid' do
    it 'removes the PID file if it exists' do
      Dir.mktmpdir do |tmpdir|
        pid_path = File.join(tmpdir, 'test.pid')
        File.write(pid_path, Process.pid.to_s)
        allow(described_class).to receive(:pid_file_path).and_return(pid_path)

        described_class.send(:cleanup_stale_pid)

        expect(File.exist?(pid_path)).to be(false)
      end
    end

    it 'does not raise when the PID file does not exist' do
      allow(described_class).to receive(:pid_file_path).and_return('/nonexistent/path/to.pid')
      expect { described_class.send(:cleanup_stale_pid) }.not_to raise_error
    end
  end

  # ---------------------------------------------------------------------------
  # install_cleanup_handler (private)
  # ---------------------------------------------------------------------------

  describe '#install_cleanup_handler' do
    it 'registers an at_exit handler (does not raise)' do
      # We can only verify the method completes without error; we cannot
      # easily un-register at_exit blocks in Ruby without monkey-patching.
      expect { described_class.send(:install_cleanup_handler) }.not_to raise_error
    end
  end

  # ---------------------------------------------------------------------------
  # apply_tls_overrides (private)
  # ---------------------------------------------------------------------------

  describe '#apply_tls_overrides' do
    let(:config) { fresh_config }

    context 'when both cert and key are provided' do
      it 'enables TLS on the config' do
        described_class.send(:apply_tls_overrides, config, '/etc/ssl/cert.pem', '/etc/ssl/key.pem')
        expect(config.http_security.tls.enabled).to be(true)
      end

      it 'sets cert_path on the TLS config' do
        described_class.send(:apply_tls_overrides, config, '/etc/ssl/cert.pem', '/etc/ssl/key.pem')
        expect(config.http_security.tls.cert_path).to eq('/etc/ssl/cert.pem')
      end

      it 'sets key_path on the TLS config' do
        described_class.send(:apply_tls_overrides, config, '/etc/ssl/cert.pem', '/etc/ssl/key.pem')
        expect(config.http_security.tls.key_path).to eq('/etc/ssl/key.pem')
      end
    end

    context 'when cert is nil' do
      it 'does not modify the TLS config' do
        original_enabled = config.http_security.tls.enabled
        described_class.send(:apply_tls_overrides, config, nil, '/etc/ssl/key.pem')
        expect(config.http_security.tls.enabled).to eq(original_enabled)
      end

      it 'returns nil' do
        result = described_class.send(:apply_tls_overrides, config, nil, '/etc/ssl/key.pem')
        expect(result).to be_nil
      end
    end

    context 'when key is nil' do
      it 'does not modify the TLS config' do
        original_enabled = config.http_security.tls.enabled
        described_class.send(:apply_tls_overrides, config, '/etc/ssl/cert.pem', nil)
        expect(config.http_security.tls.enabled).to eq(original_enabled)
      end

      it 'returns nil' do
        result = described_class.send(:apply_tls_overrides, config, '/etc/ssl/cert.pem', nil)
        expect(result).to be_nil
      end
    end

    context 'when both cert and key are nil' do
      it 'returns nil and leaves TLS disabled' do
        result = described_class.send(:apply_tls_overrides, config, nil, nil)
        expect(result).to be_nil
        expect(config.http_security.tls.enabled).to be(false)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # start_puma (private) — verifies routing to plain vs TLS
  # ---------------------------------------------------------------------------

  describe '#start_puma' do
    let(:rack_app) { ->(_env) { [200, {}, ['ok']] } }
    let(:config)   { fresh_config }

    it 'calls start_puma_plain when TLS is disabled' do
      config.http_security.tls.enabled = false
      expect(described_class).to receive(:start_puma_plain).with(rack_app, config)
      expect(described_class).not_to receive(:start_puma_with_tls)
      described_class.send(:start_puma, rack_app, config)
    end

    it 'calls start_puma_with_tls when TLS is enabled' do
      config.http_security.tls.enabled   = true
      config.http_security.tls.cert_path = '/etc/ssl/cert.pem'
      config.http_security.tls.key_path  = '/etc/ssl/key.pem'
      expect(described_class).to receive(:start_puma_with_tls).with(rack_app, config)
      expect(described_class).not_to receive(:start_puma_plain)
      described_class.send(:start_puma, rack_app, config)
    end
  end

  # ---------------------------------------------------------------------------
  # signal_reload — additional edge cases not in existing spec
  # ---------------------------------------------------------------------------

  describe '.signal_reload' do
    context 'when the process no longer exists (ESRCH)' do
      it 'cleans up the stale PID file and returns false' do
        pid_path = '/tmp/openvox-mcp-test-stale.pid'
        File.write(pid_path, '99999999')
        allow(described_class).to receive(:pid_file_path).and_return(pid_path)
        allow(Process).to receive(:kill).and_raise(Errno::ESRCH)

        result = described_class.signal_reload
        expect(result).to be(false)
        expect(File.exist?(pid_path)).to be(false)
      end
    end

    context 'when we lack permission to signal the process (EPERM)' do
      it 'returns false without removing the PID file' do
        pid_path = '/tmp/openvox-mcp-test-eperm.pid'
        File.write(pid_path, Process.pid.to_s)
        allow(described_class).to receive(:pid_file_path).and_return(pid_path)
        allow(Process).to receive(:kill).and_raise(Errno::EPERM)

        result = described_class.signal_reload
        expect(result).to be(false)
      ensure
        FileUtils.rm_f(pid_path)
      end
    end

    context 'when the PID file exists and the process is running' do
      it 'sends SIGHUP and returns true' do
        pid_path = '/tmp/openvox-mcp-test-running.pid'
        File.write(pid_path, Process.pid.to_s)
        allow(described_class).to receive(:pid_file_path).and_return(pid_path)
        allow(Process).to receive(:kill).with('HUP', Process.pid).and_return(1)

        result = described_class.signal_reload
        expect(result).to be(true)
      ensure
        FileUtils.rm_f(pid_path)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # read_pid — edge cases
  # ---------------------------------------------------------------------------

  describe '.read_pid' do
    it 'returns nil when the PID file contains zero' do
      pid_path = '/tmp/openvox-mcp-test-zero.pid'
      File.write(pid_path, '0')
      allow(described_class).to receive(:pid_file_path).and_return(pid_path)

      expect(described_class.read_pid).to be_nil
    ensure
      FileUtils.rm_f(pid_path)
    end

    it 'returns nil when the PID file contains a negative number' do
      pid_path = '/tmp/openvox-mcp-test-neg.pid'
      File.write(pid_path, '-1')
      allow(described_class).to receive(:pid_file_path).and_return(pid_path)

      expect(described_class.read_pid).to be_nil
    ensure
      FileUtils.rm_f(pid_path)
    end

    it 'returns the PID as an integer for a valid entry' do
      pid_path = '/tmp/openvox-mcp-test-valid.pid'
      File.write(pid_path, '12345')
      allow(described_class).to receive(:pid_file_path).and_return(pid_path)

      expect(described_class.read_pid).to eq(12_345)
    ensure
      FileUtils.rm_f(pid_path)
    end

    it 'strips whitespace from the PID file content' do
      pid_path = '/tmp/openvox-mcp-test-ws.pid'
      File.write(pid_path, "  42  \n")
      allow(described_class).to receive(:pid_file_path).and_return(pid_path)

      expect(described_class.read_pid).to eq(42)
    ensure
      FileUtils.rm_f(pid_path)
    end
  end
end
