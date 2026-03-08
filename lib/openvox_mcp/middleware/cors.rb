# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Middleware
    # Rack middleware for CORS (Cross-Origin Resource Sharing) headers.
    # Disabled by default; when enabled, handles preflight OPTIONS and adds headers.
    class Cors
      def initialize(app, config:)
        @app = app
        @config = config
      end

      def call(env)
        return handle_preflight(env) if preflight?(env)

        status, headers, body = @app.call(env)
        add_cors_headers(headers, env)
        [status, headers, body]
      end

      private

      def preflight?(env)
        env['REQUEST_METHOD'] == 'OPTIONS' && env['HTTP_ORIGIN']
      end

      def handle_preflight(env)
        headers = cors_headers(env)
        headers['access-control-allow-methods'] = @config.methods.join(', ')
        headers['access-control-allow-headers'] = @config.headers.join(', ')
        headers['access-control-max-age'] = @config.max_age.to_s
        [204, headers, []]
      end

      def add_cors_headers(headers, env)
        return unless env['HTTP_ORIGIN']

        cors_headers(env).each { |key, value| headers[key] = value }
      end

      def cors_headers(env)
        origin = env['HTTP_ORIGIN']
        allowed = origin_allowed?(origin) ? origin : ''
        { 'access-control-allow-origin' => allowed }
      end

      def origin_allowed?(origin)
        @config.origins.include?(origin)
      end
    end
  end
end
