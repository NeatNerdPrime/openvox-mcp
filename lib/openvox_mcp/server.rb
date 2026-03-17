# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'fileutils'
require 'mcp'

module OpenvoxMCP
  # Server builder and wrapper for the MCP server.
  # Ensures governance is always loaded.
  module Server
    LOCALHOST_ADDRESSES = %w[127.0.0.1 ::1 localhost].freeze
    DEFAULT_PID_PATH = 'tmp/openvox-mcp.pid'
    PACKAGE_PID_PATH = '/opt/openvox-mcp/var/tmp/openvox-mcp.pid'

    class << self
      # Build a configured MCP server with governance always loaded
      def build(config_path: nil, plugins: [])
        config = OpenvoxMCP.configuration
        config.load_from_file(config_path) if config_path

        server = MCP::Server.new(
          name: config.server_name,
          version: config.server_version,
          instructions: Policy.instructions_summary,
          tools: [], prompts: [], resources: []
        )

        Governance.register(server)
        Plugins.load_all(server, plugins) if config.plugins_enabled

        server
      end

      # Create and run stdio transport
      def run_stdio(config_path: nil, plugins: [])
        server = build(config_path: config_path, plugins: plugins)
        transport = MCP::Server::Transports::StdioTransport.new(server)
        server.transport = transport

        warn "OpenVox MCP Server v#{OpenvoxMCP::VERSION} (stdio)"
        warn 'Governance layer: loaded'
        warn "Tools: #{server.tools.size}"
        warn "Resources: #{server.resources.size}"
        warn 'Ready for connections...'

        transport.open
      end

      # Create HTTP transport for Rack
      def http_app(config_path: nil, plugins: [], stateless: false)
        server = build(config_path: config_path, plugins: plugins)
        transport = MCP::Server::Transports::StreamableHTTPTransport.new(server, stateless: stateless)
        server.transport = transport

        lambda { |env|
          request = Rack::Request.new(env)
          transport.handle_request(request)
        }
      end

      # Create and run HTTP server with Puma
      def run_http(config_path: nil, plugins: [], stateless: false,
                   allow_remote: false, tls_cert: nil, tls_key: nil)
        require 'rackup'

        config = OpenvoxMCP.configuration
        config.load_from_file(config_path) if config_path
        apply_tls_overrides(config, tls_cert, tls_key)

        validate_host_binding(config, allow_remote)
        setup_security_logger(config)

        app = http_app(config_path: config_path, plugins: plugins, stateless: stateless)
        rack_app = build_rack_app(app, config.http_security)

        write_pid_file
        install_cleanup_handler

        print_http_banner(config, stateless)
        start_puma(rack_app, config)
      end

      # Send SIGHUP to running server if PID file exists.
      # Returns true if signal was delivered, false otherwise.
      def signal_reload
        pid = read_pid
        return false unless pid

        Process.kill('HUP', pid)
        true
      rescue Errno::ESRCH
        cleanup_stale_pid
        false
      rescue Errno::EPERM
        # Process exists but we lack permission to signal it
        false
      end

      # Read PID from PID file. Returns nil if not found.
      def read_pid
        path = pid_file_path
        return nil unless File.exist?(path)

        pid = File.read(path).strip.to_i
        pid.positive? ? pid : nil
      end

      # Path to PID file (env override > package path > development default)
      def pid_file_path
        return File.expand_path(ENV['OPENVOX_MCP_PID_FILE']) if ENV['OPENVOX_MCP_PID_FILE']
        return PACKAGE_PID_PATH if File.directory?(File.dirname(PACKAGE_PID_PATH))

        File.expand_path(DEFAULT_PID_PATH)
      end

      private

      def apply_tls_overrides(config, tls_cert, tls_key)
        return unless tls_cert && tls_key

        config.http_security.tls.enabled = true
        config.http_security.tls.cert_path = tls_cert
        config.http_security.tls.key_path = tls_key
      end

      def validate_host_binding(config, allow_remote)
        return if localhost?(config.http_host)
        return if allow_remote

        abort '[openvox-mcp] ABORT: Binding to non-localhost address ' \
              "#{config.http_host} requires --allow-remote flag."
      end

      def localhost?(host)
        LOCALHOST_ADDRESSES.include?(host)
      end

      def setup_security_logger(config)
        SecurityLogger.setup(config.http_security.security_logging)
      end

      def build_rack_app(app, security)
        Rack::Builder.new do
          use Middleware::RequestSize, max_size: security.max_request_size
          use Middleware::ContentType if security.content_type_enforcement
          use Middleware::OriginValidation, config: security.origin
          use Middleware::Cors, config: security.cors if security.cors.enabled
          use Middleware::Authentication, config: security.authentication
          use Middleware::RateLimit, config: security.rate_limiting if security.rate_limiting.enabled
          use Rack::CommonLogger, $stderr
          run app
        end
      end

      def print_http_banner(config, stateless)
        mode = stateless ? 'Stateless' : 'Stateful (sessions enabled)'
        security = config.http_security
        protocol = security.tls.enabled ? 'https' : 'http'
        puts <<~BANNER
          OpenVox MCP Server v#{OpenvoxMCP::VERSION}
          Transport: HTTP (Streamable)
          Address:   #{protocol}://#{config.http_host}:#{config.http_port}
          Mode:      #{mode}
          Governance: LOADED (always)
          Policy:     v#{Policy::VERSION}

          Security:
            TLS:        #{tls_status(security.tls)}
            Auth:       #{auth_status(security.authentication)}
            Origin:     #{origin_status(security.origin)}
            Rate limit: #{rate_limit_status(security.rate_limiting)}

          Endpoints:
            POST /  - JSON-RPC requests
            GET  /  - SSE stream (requires session)
            DELETE / - End session

          Press Ctrl+C to stop the server
        BANNER
      end

      def auth_status(auth)
        return auth.type unless auth.type == 'api_key'

        source = auth.resolved_key_source
        "#{auth.type} (#{source})"
      end

      def tls_status(tls)
        tls.enabled ? "enabled (#{tls.cert_path})" : 'disabled'
      end

      def origin_status(origin)
        if origin.strict_mode
          'strict'
        elsif origin.default_origins?
          'localhost only (default)'
        else
          "#{origin.allowed_origins.size} origins"
        end
      end

      def rate_limit_status(rate_limiting)
        return 'disabled' unless rate_limiting.enabled

        "#{rate_limiting.unauthenticated_rpm}/#{rate_limiting.authenticated_rpm} rpm (unauth/auth)"
      end

      def write_pid_file
        FileUtils.mkdir_p(File.dirname(pid_file_path))
        File.write(pid_file_path, Process.pid.to_s)
      end

      def install_cleanup_handler
        at_exit { cleanup_stale_pid }
      end

      def cleanup_stale_pid
        FileUtils.rm_f(pid_file_path)
      end

      def start_puma(rack_app, config)
        if config.http_security.tls.enabled
          start_puma_with_tls(rack_app, config)
        else
          start_puma_plain(rack_app, config)
        end
      end

      def start_puma_plain(rack_app, config)
        Rackup::Handler.get('puma').run(
          rack_app,
          Port: config.http_port,
          Host: config.http_host,
          Silent: true
        )
      end

      def start_puma_with_tls(rack_app, config)
        tls = config.http_security.tls
        puma_config = Puma::Configuration.new do |conf|
          conf.app rack_app
          conf.bind "ssl://#{config.http_host}:#{config.http_port}" \
                    "?cert=#{tls.cert_path}&key=#{tls.key_path}"
          conf.quiet
        end
        launcher = Puma::Launcher.new(puma_config)
        launcher.run
      end
    end
  end
end
