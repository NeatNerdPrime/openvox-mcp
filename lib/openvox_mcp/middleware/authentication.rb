# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'
require 'rack/utils'

module OpenvoxMCP
  module Middleware
    # Rack middleware for HTTP transport authentication.
    # Supports api_key (default), mtls, oauth2 (stub), and none modes.
    # When key_source is 'keyfile', supports multi-key per-client authentication.
    class Authentication
      BEARER_PREFIX = 'Bearer '

      def initialize(app, config:)
        @app = app
        @config = config
        @keyfile = nil
        validate_auth_type
        load_keyfile if keyfile_mode?
        emit_none_warning if @config.type == 'none'
        install_sighup_handler if keyfile_mode?
      end

      def call(env)
        return allow_unauthenticated(env) if @config.type == 'none'

        return authenticate_api_key(env) if @config.type == 'api_key'

        authenticate_mtls(env)
      end

      private

      def validate_auth_type
        return unless @config.type == 'oauth2'

        raise OpenvoxMCP::ConfigurationError,
              'OAuth 2.1 is planned for v1.0.0. Use api_key or mtls for authentication.'
      end

      def keyfile_mode?
        @config.type == 'api_key' && @config.resolved_key_source == 'keyfile'
      end

      def load_keyfile
        @keyfile = Keyfile.new(@config.keyfile_path)
        @keyfile.load!
      end

      def install_sighup_handler
        Signal.trap('HUP') { @keyfile&.reload! }
      end

      def emit_none_warning
        warn '[openvox-mcp] WARNING: Authentication disabled (type: none). ' \
             'All requests will be accepted without credentials.'
      end

      def allow_unauthenticated(env)
        env['openvox.authenticated'] = false
        @app.call(env)
      end

      def authenticate_api_key(env)
        token = extract_bearer_token(env)
        return auth_failure(env, 'missing API key') unless token

        return authenticate_via_keyfile(env, token) if keyfile_mode?

        authenticate_via_env(env, token)
      end

      def authenticate_via_env(env, token)
        expected = resolve_api_key
        return auth_failure(env, 'invalid API key') unless expected && Rack::Utils.secure_compare(token, expected)

        mark_authenticated(env, 'api_key')
      end

      def authenticate_via_keyfile(env, token)
        matched_key = @keyfile.find_key(token)
        return auth_failure(env, 'no matching key') unless matched_key

        mark_authenticated(env, matched_key[:name])
      end

      def mark_authenticated(env, client_id)
        env['openvox.authenticated'] = true
        env['openvox.client_id'] = client_id
        check_mtls(env) if @config.mtls_ca_cert
        SecurityLogger.auth_success(ip: env['REMOTE_ADDR'] || 'unknown', client: client_id)
        @app.call(env)
      end

      def authenticate_mtls(env)
        return auth_failure(env, 'mTLS client certificate not verified') unless mtls_verified?(env)

        mark_mtls_authenticated(env)
        @app.call(env)
      end

      def mark_mtls_authenticated(env)
        env['openvox.authenticated'] = true
        env['openvox.client_id'] = env['SSL_CLIENT_S_DN'] || 'mtls_client'
        SecurityLogger.auth_success(ip: env['REMOTE_ADDR'] || 'unknown', client: 'mtls')
      end

      def extract_bearer_token(env)
        auth = env['HTTP_AUTHORIZATION']
        return unless auth&.start_with?(BEARER_PREFIX)

        auth[BEARER_PREFIX.length..]
      end

      def resolve_api_key
        ENV.fetch(@config.api_key_env, nil)
      end

      def check_mtls(env)
        return if mtls_verified?(env)

        warn '[openvox-mcp] mTLS CA configured but client certificate not verified. ' \
             'Proceeding with API key authentication only.'
      end

      def mtls_verified?(env)
        env['SSL_CLIENT_VERIFY'] == 'SUCCESS'
      end

      def auth_failure(env, reason)
        SecurityLogger.auth_failure(ip: env['REMOTE_ADDR'] || 'unknown', reason: reason)
        body = JSON.generate(
          jsonrpc: '2.0',
          error: { code: -32_600, message: 'Unauthorized' },
          id: nil
        )
        [401, { 'content-type' => 'application/json', 'www-authenticate' => 'Bearer' }, [body]]
      end
    end
  end
end
