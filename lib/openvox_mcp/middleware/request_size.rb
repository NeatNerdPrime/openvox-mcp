# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Middleware
    # Rack middleware that enforces maximum request body size.
    # Returns 413 Payload Too Large when the limit is exceeded.
    class RequestSize
      DEFAULT_MAX_SIZE = 1_048_576 # 1 MB

      def initialize(app, max_size: DEFAULT_MAX_SIZE)
        @app = app
        @max_size = max_size
      end

      def call(env)
        content_length = env['CONTENT_LENGTH'].to_i
        return payload_too_large(content_length) if content_length > @max_size

        body = env['rack.input']
        return @app.call(env) unless body

        actual_size = check_body_size(body)
        return payload_too_large(actual_size) if actual_size > @max_size

        @app.call(env)
      end

      private

      def check_body_size(body)
        body.rewind
        content = body.read
        body.rewind
        content.bytesize
      end

      def payload_too_large(size)
        SecurityLogger.request_rejected(ip: 'unknown', reason: "payload too large: #{size} bytes")
        body = JSON.generate(
          jsonrpc: '2.0',
          error: { code: -32_600, message: "Payload too large (#{size} bytes, max #{@max_size})" },
          id: nil
        )
        [413, { 'content-type' => 'application/json' }, [body]]
      end
    end
  end
end
