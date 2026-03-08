# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Middleware
    # Rack middleware implementing token bucket rate limiting.
    # Supports per-IP, per-key, and per-session dimensions.
    # Thread-safe with Mutex-guarded bucket store.
    class RateLimit
      def initialize(app, config:)
        @app = app
        @config = config
        @buckets = {}
        @mutex = Mutex.new
        @request_count = 0
        validate_implementation
      end

      def call(env)
        key = bucket_key(env)
        limit = rate_limit_for(env)

        if allowed?(key, limit)
          @app.call(env)
        else
          retry_after = 60
          SecurityLogger.rate_limited(ip: env['REMOTE_ADDR'] || 'unknown', key: key)
          too_many_requests(retry_after)
        end
      end

      private

      def validate_implementation
        case @config.implementation
        when 'rack_attack'
          raise OpenvoxMCP::ConfigurationError,
                'Rate limiting implementation "rack_attack" selected. ' \
                'Add the rack-attack gem to your Gemfile and configure via Rack::Attack initializer.'
        when 'proxy'
          # No-op: rate limiting deferred to reverse proxy
        end
      end

      def bucket_key(env)
        parts = [env['REMOTE_ADDR'] || 'unknown']
        parts << env['HTTP_AUTHORIZATION'] if env['HTTP_AUTHORIZATION']
        parts << env['HTTP_MCP_SESSION_ID'] if env['HTTP_MCP_SESSION_ID']
        parts.join(':')
      end

      def rate_limit_for(env)
        if env['openvox.authenticated']
          @config.authenticated_rpm
        else
          @config.unauthenticated_rpm
        end
      end

      def allowed?(key, limit)
        @mutex.synchronize do
          increment_and_cleanup
          bucket = fetch_bucket(key, limit)
          bucket[:tokens].positive? && (bucket[:tokens] -= 1) >= 0
        end
      end

      def fetch_bucket(key, limit)
        now = current_time

        if !@buckets.key?(key) || expired?(@buckets[key], now)
          @buckets[key] = { tokens: limit, reset_at: now + 60 }
        else
          @buckets[key]
        end
      end

      def expired?(bucket, now)
        now >= bucket[:reset_at]
      end

      def increment_and_cleanup
        @request_count += 1
        sweep_expired if (@request_count % @config.cleanup_interval).zero?
      end

      def sweep_expired
        now = current_time
        @buckets.delete_if { |_key, bucket| expired?(bucket, now) }
      end

      def current_time
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def too_many_requests(retry_after)
        body = JSON.generate(
          jsonrpc: '2.0',
          error: { code: -32_600, message: 'Too many requests' },
          id: nil
        )
        [429, { 'content-type' => 'application/json', 'retry-after' => retry_after.to_s }, [body]]
      end
    end
  end
end
