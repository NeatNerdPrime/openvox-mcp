# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Middleware
    # Rack middleware that enforces application/json content type on POST requests.
    # Returns 415 Unsupported Media Type when a POST arrives without JSON content type.
    class ContentType
      REQUIRED_TYPE = 'application/json'

      def initialize(app)
        @app = app
      end

      def call(env)
        return @app.call(env) unless post_request?(env)
        return @app.call(env) if json_content_type?(env)

        unsupported_media_type(env)
      end

      private

      def post_request?(env)
        env['REQUEST_METHOD'] == 'POST'
      end

      def json_content_type?(env)
        content_type = env['CONTENT_TYPE']
        return false unless content_type

        content_type.start_with?(REQUIRED_TYPE)
      end

      def unsupported_media_type(env)
        actual = env['CONTENT_TYPE'] || 'none'
        SecurityLogger.request_rejected(ip: env['REMOTE_ADDR'] || 'unknown', reason: "invalid content type: #{actual}")
        body = JSON.generate(
          jsonrpc: '2.0',
          error: { code: -32_600, message: "Content-Type must be #{REQUIRED_TYPE}, got: #{actual}" },
          id: nil
        )
        [415, { 'content-type' => 'application/json' }, [body]]
      end
    end
  end
end
