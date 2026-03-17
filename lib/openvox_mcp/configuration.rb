# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'

module OpenvoxMCP
  # Configuration management for the OpenVox MCP server.
  # Loads from .openvox-mcp.yml and environment variables.
  class Configuration
    CONFIG_FILE = '.openvox-mcp.yml'
    SYSTEM_CONFIG_PATH = '/etc/openvox-mcp/openvox-mcp.yml'
    POLICY_OVERRIDE_FILE = '.ai-policy-override.yml'

    # Server settings
    attr_accessor :server_name, :server_version, :http_port, :http_host

    # Logging settings (F2: three levels A/B/C)
    attr_accessor :log_level, :log_format, :log_destination

    # Data retention (G4)
    attr_accessor :log_retention_days, :log_access

    # Rate limiting (I2)
    attr_accessor :ai_pr_threshold_default

    # Network allowlist (D2)
    attr_accessor :network_allowlist

    # Plugin loading
    attr_accessor :plugins_enabled, :plugin_paths

    # Working directory context
    attr_accessor :working_directory

    # HTTP security (v0.3.0)
    attr_accessor :http_security

    def initialize
      @server_name = 'openvox-mcp'
      @server_version = OpenvoxMCP::VERSION
      @http_port = ENV.fetch('OPENVOX_MCP_PORT', 9393).to_i
      @http_host = ENV.fetch('OPENVOX_MCP_HOST', 'localhost')

      # F2: Default to Level A (minimal logging)
      @log_level = :minimal # :minimal, :standard, :comprehensive
      @log_format = :json
      @log_destination = $stderr

      # G4: Default 30-day retention, operator-only access
      @log_retention_days = 30
      @log_access = :operator_only

      # I2: Default 5 AI PRs per week
      @ai_pr_threshold_default = 5

      # D2: Default network allowlist
      @network_allowlist = default_network_allowlist

      # Plugin loading
      @plugins_enabled = true
      @plugin_paths = []

      @working_directory = Dir.pwd

      @http_security = HttpSecurityConfig.new
    end

    def load_from_file(path = nil)
      config_path = path || find_config_file
      return self unless config_path && File.exist?(config_path)

      config = YAML.safe_load_file(config_path, permitted_classes: [Symbol])
      apply_config(config) if config
      self
    end

    def load_policy_override(repo_path = nil)
      override_path = File.join(repo_path || @working_directory, POLICY_OVERRIDE_FILE)
      return {} unless File.exist?(override_path)

      YAML.safe_load_file(override_path, permitted_classes: [Symbol]) || {}
    end

    def to_h
      {
        server_name: @server_name,
        server_version: @server_version,
        http_port: @http_port,
        http_host: @http_host,
        log_level: @log_level,
        log_retention_days: @log_retention_days,
        ai_pr_threshold_default: @ai_pr_threshold_default,
        plugins_enabled: @plugins_enabled
      }
    end

    private

    def find_config_file
      # Priority: env var > local config (search upward) > system config
      env_path = ENV.fetch('OPENVOX_MCP_CONFIG', nil)
      return env_path if env_path && File.exist?(env_path)

      # Search up from working directory for project-local config
      dir = @working_directory
      while dir != '/'
        config_path = File.join(dir, CONFIG_FILE)
        return config_path if File.exist?(config_path)

        dir = File.dirname(dir)
      end

      # Fall back to system config (package install)
      return SYSTEM_CONFIG_PATH if File.exist?(SYSTEM_CONFIG_PATH)

      nil
    end

    def apply_config(config)
      apply_server_config(config)
      apply_logging_config(config['logging'])
      apply_rate_limiting_config(config['rate_limiting'])
      apply_network_config(config['network'])
      apply_plugins_config(config['plugins'])
      @http_security.apply(config['http']) if config['http']
    end

    def apply_server_config(config)
      @server_name = config['server_name'] if config['server_name']
      @http_port = config['http_port'].to_i if config['http_port']
      @http_host = config['http_host'] if config['http_host']
    end

    def apply_logging_config(logging)
      return unless logging

      @log_level = logging['level']&.to_sym || @log_level
      @log_retention_days = logging['retention_days'] || @log_retention_days
    end

    def apply_rate_limiting_config(rate_limiting)
      return unless rate_limiting

      @ai_pr_threshold_default = rate_limiting['threshold'] || @ai_pr_threshold_default
    end

    def apply_network_config(network)
      return unless network

      custom_allowlist = network['allowlist'] || []
      @network_allowlist = default_network_allowlist + custom_allowlist
    end

    def apply_plugins_config(plugins)
      return unless plugins

      @plugins_enabled = plugins['enabled'] != false
      @plugin_paths = plugins['paths'] || []
    end

    def default_network_allowlist
      [
        # Puppet Forge
        'https://forgeapi.puppet.com',
        'https://forge.puppet.com',
        # GitHub API (read-only)
        'https://api.github.com',
        'https://raw.githubusercontent.com',
        # RubyGems
        'https://rubygems.org',
        # Package repositories
        'https://packagecloud.io'
      ]
    end
  end
end
