# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Middleware
    # Rack middleware that validates the Origin header against an allowlist.
    # CLI clients that omit Origin are allowed by default (unless strict_mode).
    class OriginValidation
      def initialize(app, config:)
        @app = app
        @config = config
        @warned = false
      end

      def call(env)
        origin = env['HTTP_ORIGIN']
        warn_default_origins unless @warned

        return handle_absent_origin(env) unless origin

        return @app.call(env) if origin_allowed?(origin)

        reject_origin(env, origin)
      end

      private

      def handle_absent_origin(env)
        return reject_missing_origin(env) if @config.strict_mode

        @app.call(env)
      end

      def origin_allowed?(origin)
        @config.allowed_origins.any? { |pattern| match_origin?(pattern, origin) }
      end

      def match_origin?(pattern, origin)
        regex = Regexp.new("\\A#{Regexp.escape(pattern).gsub('\\*', '.*')}\\z")
        regex.match?(origin)
      end

      def warn_default_origins
        @warned = true
        return unless @config.default_origins?
        return if @config.suppress_default_warning

        warn '[openvox-mcp] Using default Origin allowlist (localhost only). ' \
             'Configure http.origin.allowed_origins for production.'
      end

      def reject_origin(env, origin)
        SecurityLogger.origin_rejected(ip: env['REMOTE_ADDR'] || 'unknown', origin: origin)
        body = JSON.generate(
          jsonrpc: '2.0',
          error: { code: -32_600, message: 'Origin not allowed' },
          id: nil
        )
        [403, { 'content-type' => 'application/json' }, [body]]
      end

      def reject_missing_origin(env)
        SecurityLogger.origin_rejected(ip: env['REMOTE_ADDR'] || 'unknown', origin: 'absent')
        body = JSON.generate(
          jsonrpc: '2.0',
          error: { code: -32_600, message: 'Origin header required (strict mode)' },
          id: nil
        )
        [403, { 'content-type' => 'application/json' }, [body]]
      end
    end
  end
end
