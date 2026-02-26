# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'mcp'

module OpenvoxMCP
  # Server builder and wrapper for the MCP server.
  # Ensures governance is always loaded.
  module Server
    class << self
      # Build a configured MCP server with governance always loaded
      def build(config_path: nil, plugins: [])
        config = OpenvoxMCP.configuration
        config.load_from_file(config_path) if config_path

        # Create the MCP server with governance instructions
        server = MCP::Server.new(
          name: config.server_name,
          version: config.server_version,
          instructions: Policy.instructions_summary,
          tools: [],
          prompts: [],
          resources: []
        )

        # Always register governance (the core promise)
        Governance.register(server)

        # Load enabled plugins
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

        # Return a Rack app
        lambda { |env|
          request = Rack::Request.new(env)
          transport.handle_request(request)
        }
      end

      # Create and run HTTP server with Puma
      def run_http(config_path: nil, plugins: [], stateless: false)
        require 'rackup'

        config = OpenvoxMCP.configuration
        config.load_from_file(config_path) if config_path

        app = http_app(config_path: config_path, plugins: plugins, stateless: stateless)

        rack_app = Rack::Builder.new do
          use Rack::CommonLogger, $stderr
          run app
        end

        puts <<~BANNER
          ╔═══════════════════════════════════════════════════════════════╗
          ║           OpenVox MCP Server v#{OpenvoxMCP::VERSION.ljust(26)}║
          ╠═══════════════════════════════════════════════════════════════╣
          ║  Transport: HTTP (Streamable)                                 ║
          ║  Address:   http://#{config.http_host}:#{config.http_port.to_s.ljust(29)}║
          ║  Mode:      #{stateless ? 'Stateless'.ljust(40) : 'Stateful (sessions enabled)'.ljust(40)}║
          ╠═══════════════════════════════════════════════════════════════╣
          ║  Governance: LOADED (always)                                  ║
          ║  Policy:     v#{Policy::VERSION.ljust(38)}║
          ╚═══════════════════════════════════════════════════════════════╝

          Endpoints:
            POST /  - JSON-RPC requests
            GET  /  - SSE stream (requires session)
            DELETE / - End session

          Press Ctrl+C to stop the server
        BANNER

        Rackup::Handler.get('puma').run(
          rack_app,
          Port: config.http_port,
          Host: config.http_host,
          Silent: true
        )
      end
    end
  end
end
