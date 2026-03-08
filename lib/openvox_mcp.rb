# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'openvox_mcp/version'
require_relative 'openvox_mcp/http_security_config'
require_relative 'openvox_mcp/configuration'
require_relative 'openvox_mcp/key_hasher'
require_relative 'openvox_mcp/keyfile'
require_relative 'openvox_mcp/policy'
require_relative 'openvox_mcp/deny_list'
require_relative 'openvox_mcp/protected_files'
require_relative 'openvox_mcp/provenance'
require_relative 'openvox_mcp/tier'
require_relative 'openvox_mcp/trailers'
require_relative 'openvox_mcp/security_logger'
require_relative 'openvox_mcp/schemas'
require_relative 'openvox_mcp/governance'
require_relative 'openvox_mcp/tools'
require_relative 'openvox_mcp/resources'
require_relative 'openvox_mcp/prompts'
require_relative 'openvox_mcp/middleware/request_size'
require_relative 'openvox_mcp/middleware/content_type'
require_relative 'openvox_mcp/middleware/origin_validation'
require_relative 'openvox_mcp/middleware/cors'
require_relative 'openvox_mcp/middleware/authentication'
require_relative 'openvox_mcp/middleware/rate_limit'
require_relative 'openvox_mcp/server'
require_relative 'openvox_mcp/plugins'

# OpenVox MCP Server — AI governance and plugin architecture for the Puppet ecosystem.
module OpenvoxMCP
  class Error < StandardError; end
  class ConfigurationError < Error; end
  class PolicyViolation < Error; end
  class DenyListViolation < PolicyViolation; end
  class ProtectedFileViolation < PolicyViolation; end

  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration) if block_given?
      configuration
    end

    def reset_configuration!
      @configuration = Configuration.new
    end

    # Create and return a configured MCP server instance
    def server(config_path: nil, plugins: [])
      Server.build(config_path: config_path, plugins: plugins)
    end
  end
end
