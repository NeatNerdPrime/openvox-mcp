# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # HTTP security configuration for the MCP server transport layer.
  # Holds typed sub-configs for authentication, TLS, origin validation,
  # rate limiting, CORS, request size, content-type, and security logging.
  class HttpSecurityConfig
    attr_accessor :authentication, :tls, :origin, :rate_limiting,
                  :max_request_size, :content_type_enforcement,
                  :cors, :security_logging

    def initialize
      @authentication = AuthConfig.new
      @tls = TlsConfig.new
      @origin = OriginConfig.new
      @rate_limiting = RateLimitConfig.new
      @max_request_size = 1_048_576
      @content_type_enforcement = true
      @cors = CorsConfig.new
      @security_logging = SecurityLoggingConfig.new
    end

    def apply(hash)
      return unless hash.is_a?(Hash)

      @authentication.apply(hash['authentication']) if hash['authentication']
      @tls.apply(hash['tls']) if hash['tls']
      @origin.apply(hash['origin']) if hash['origin']
      @rate_limiting.apply(hash['rate_limiting']) if hash['rate_limiting']
      @max_request_size = hash['max_request_size'] if hash['max_request_size']
      @content_type_enforcement = hash['content_type_enforcement'] if hash.key?('content_type_enforcement')
      @cors.apply(hash['cors']) if hash['cors']
      @security_logging.apply(hash['security_logging']) if hash['security_logging']
    end
  end

  # Authentication sub-config: api_key (default), mtls, oauth2, none.
  # key_source 'auto' (default) detects keyfile → uses it; otherwise env var.
  class AuthConfig
    PACKAGE_KEYFILE_PATH = '/opt/openvox-mcp/var/keys/openvox-mcp-keys.yml'
    DEFAULT_KEYFILE_NAME = 'openvox-mcp-keys.yml'

    attr_accessor :type, :api_key_env, :per_client, :mtls_ca_cert,
                  :key_source, :keyfile_path

    def initialize
      @type = 'api_key'
      @api_key_env = 'OPENVOX_MCP_API_KEY'
      @per_client = false
      @mtls_ca_cert = nil
      @key_source = 'auto'
      @keyfile_path = default_keyfile_path
    end

    def default_keyfile_path
      return PACKAGE_KEYFILE_PATH if File.directory?(File.dirname(PACKAGE_KEYFILE_PATH))

      DEFAULT_KEYFILE_NAME
    end

    # Resolve 'auto' key_source: prefer keyfile if it exists, else env.
    def resolved_key_source
      return @key_source unless @key_source == 'auto'

      File.exist?(File.expand_path(@keyfile_path)) ? 'keyfile' : 'env'
    end

    def apply(hash)
      return unless hash.is_a?(Hash)

      @type = hash['type'] if hash['type']
      @api_key_env = hash['api_key_env'] if hash['api_key_env']
      @per_client = hash['per_client'] == true
      @mtls_ca_cert = hash['mtls_ca_cert'] if hash['mtls_ca_cert']
      @key_source = hash['key_source'] if hash['key_source']
      @keyfile_path = hash['keyfile_path'] if hash['keyfile_path']
    end
  end

  # TLS sub-config for built-in Puma TLS.
  class TlsConfig
    attr_accessor :enabled, :cert_path, :key_path

    def initialize
      @enabled = false
      @cert_path = nil
      @key_path = nil
    end

    def apply(hash)
      return unless hash.is_a?(Hash)

      @enabled = hash['enabled'] == true
      @cert_path = hash['cert_path'] if hash['cert_path']
      @key_path = hash['key_path'] if hash['key_path']
    end
  end

  # Origin validation sub-config.
  class OriginConfig
    attr_accessor :allowed_origins, :strict_mode, :suppress_default_warning

    DEFAULT_ORIGINS = ['http://localhost:*', 'http://127.0.0.1:*'].freeze

    def initialize
      @allowed_origins = DEFAULT_ORIGINS.dup
      @strict_mode = false
      @suppress_default_warning = false
    end

    def default_origins?
      @allowed_origins == DEFAULT_ORIGINS
    end

    def apply(hash)
      return unless hash.is_a?(Hash)

      @allowed_origins = hash['allowed_origins'] if hash['allowed_origins']
      @strict_mode = hash['strict_mode'] == true
      @suppress_default_warning = hash['suppress_default_warning'] == true
    end
  end

  # Rate limiting sub-config.
  class RateLimitConfig
    attr_accessor :enabled, :implementation, :unauthenticated_rpm,
                  :authenticated_rpm, :cleanup_interval

    def initialize
      @enabled = true
      @implementation = 'builtin'
      @unauthenticated_rpm = 60
      @authenticated_rpm = 300
      @cleanup_interval = 100
    end

    def apply(hash)
      return unless hash.is_a?(Hash)

      @enabled = hash['enabled'] != false
      @implementation = hash['implementation'] if hash['implementation']
      @unauthenticated_rpm = hash['unauthenticated_rpm'] if hash['unauthenticated_rpm']
      @authenticated_rpm = hash['authenticated_rpm'] if hash['authenticated_rpm']
      @cleanup_interval = hash['cleanup_interval'] if hash['cleanup_interval']
    end
  end

  # CORS sub-config (disabled by default).
  class CorsConfig
    attr_accessor :enabled, :origins, :methods, :headers, :max_age

    def initialize
      @enabled = false
      @origins = []
      @methods = %w[POST GET DELETE].freeze
      @headers = %w[Content-Type Authorization Accept Mcp-Session-Id].freeze
      @max_age = 86_400
    end

    def apply(hash)
      return unless hash.is_a?(Hash)

      @enabled = hash['enabled'] == true
      @origins = hash['origins'] if hash['origins']
      @methods = hash['methods'] if hash['methods']
      @headers = hash['headers'] if hash['headers']
      @max_age = hash['max_age'] if hash['max_age']
    end
  end

  # Security logging sub-config.
  class SecurityLoggingConfig
    attr_accessor :output, :level, :syslog_enabled

    def initialize
      @output = 'color'
      @level = 'failures'
      @syslog_enabled = false
    end

    def apply(hash)
      return unless hash.is_a?(Hash)

      @output = hash['output'] if hash['output']
      @level = hash['level'] if hash['level']
      @syslog_enabled = hash.dig('syslog', 'enabled') == true
    end
  end
end
