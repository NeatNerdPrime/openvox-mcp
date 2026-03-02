# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

# Built-in plugins (puppet is now in the openvox-mcp-puppet gem)
require_relative 'plugins/server'
require_relative 'plugins/modules'

module OpenvoxMCP
  # Plugin loading and registration system.
  # Depth plugins register additional tools on the shared MCP server.
  # Governance is always loaded first — you cannot bypass it.
  module Plugins
    # Plugin registry
    @registry = {}

    class << self
      attr_reader :registry

      # Register a plugin class
      def register(name, plugin_class)
        @registry[name.to_sym] = plugin_class
      end

      # Check if a plugin is available
      def available?(name)
        @registry.key?(name.to_sym) || gem_available?(name)
      end

      # Load all specified plugins onto the server
      def load_all(server, plugin_names = [])
        # Auto-discover installed plugin gems
        discovered = discover_plugin_gems

        # Combine explicit and discovered plugins
        all_plugins = (plugin_names.map(&:to_sym) + discovered).uniq

        all_plugins.each do |name|
          load_plugin(server, name)
        end
      end

      # Load a specific plugin
      def load_plugin(server, name)
        debug = ENV.fetch('DEBUG', nil)
        name_sym = name.to_sym

        # Check registry first
        if @registry.key?(name_sym)
          plugin = @registry[name_sym]
          plugin.register(server)
          warn "Plugin loaded: #{name}" if debug
          return true
        end

        # Try to require the gem
        gem_name = "openvox-mcp-#{name}"
        begin
          require gem_name.tr('-', '_')

          # Convention: gem defines OpenvoxMCP::Plugins::PluginName
          plugin_class_name = name.to_s.split(/[-_]/).map(&:capitalize).join
          plugin_module = OpenvoxMCP::Plugins.const_get(plugin_class_name)
          plugin_module.register(server)
          warn "Plugin loaded from gem: #{gem_name}" if debug
          true
        rescue LoadError => e
          warn "Plugin not found: #{name} (#{e.message})" if debug
          false
        rescue NameError => e
          warn "Plugin load error: #{name} (#{e.message})" if debug
          false
        end
      end

      # Discover installed plugin gems
      def discover_plugin_gems
        discovered = []

        # Look for gems matching openvox-mcp-*
        Gem::Specification.each do |spec|
          if spec.name.start_with?('openvox-mcp-') && spec.name != 'openvox-mcp'
            plugin_name = spec.name.sub('openvox-mcp-', '')
            discovered << plugin_name.to_sym
          end
        end

        discovered
      rescue StandardError => e
        warn "Plugin discovery failed: #{e.message}" if ENV['DEBUG']
        []
      end

      private

      def gem_available?(name)
        gem_name = "openvox-mcp-#{name}"
        Gem::Specification.find_by_name(gem_name)
        true
      rescue Gem::MissingSpecError
        false
      end
    end

    # Base class for plugins to inherit from
    class Base
      class << self
        # Override in subclass to register tools, prompts, resources
        def register(server)
          raise NotImplementedError, 'Plugins must implement .register(server)'
        end

        # Plugin metadata
        def plugin_name
          name.split('::').last.gsub(/([A-Z])/, '_\1').sub(/^_/, '').downcase
        end

        def version
          '0.1.0'
        end

        def description
          'An OpenVox MCP plugin'
        end
      end
    end

    # Register built-in plugins (puppet is now loaded via gem discovery)
    register(:server, Plugins::Server)
    register(:modules, Plugins::Modules)
  end
end
