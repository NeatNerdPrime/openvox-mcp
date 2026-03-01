# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

# Foundation modules
require_relative 'puppet/configuration'
require_relative 'puppet/puppet_presence'
require_relative 'puppet/version_support'
require_relative 'puppet/deprecation_db'

# Error model + renderers
require_relative 'puppet/error_model'
require_relative 'puppet/renderers/base'
require_relative 'puppet/renderers/annotated_text'
require_relative 'puppet/renderers/json_renderer'
require_relative 'puppet/renderers/dot_renderer'
require_relative 'puppet/renderers/mermaid_renderer'

# Support modules
require_relative 'puppet/fixture_manager'
require_relative 'puppet/coverage_report'

# Tools (base + all check tools)
require_relative 'puppet/tools/base_check'
require_relative 'puppet/tools/check_syntax'
require_relative 'puppet/tools/check_lint'
require_relative 'puppet/tools/check_style'
require_relative 'puppet/tools/check_catalog'
require_relative 'puppet/tools/check_unit'
require_relative 'puppet/tools/check_acceptance'
require_relative 'puppet/tools/check_mutation'
require_relative 'puppet/tools/check'
require_relative 'puppet/tools/check_dependencies'
require_relative 'puppet/tools/check_hiera_syntax'
require_relative 'puppet/tools/check_hiera_structure'
require_relative 'puppet/tools/check_hiera_data'
require_relative 'puppet/tools/check_hiera_lookup'
require_relative 'puppet/tools/scaffold'
require_relative 'puppet/tools/migrate'

# Resources
require_relative 'puppet/resources/resource_types'
require_relative 'puppet/resources/functions'
require_relative 'puppet/resources/data_types'
require_relative 'puppet/resources/facts'
require_relative 'puppet/resources/metaparameters'
require_relative 'puppet/resources/style_guide'

module OpenvoxMCP
  module Plugins
    # Puppet language depth plugin.
    #
    # Provides 15 tools for comprehensive Puppet development workflow:
    # check levels 1-7, meta-tool, dependencies, 4 hiera tools,
    # scaffold, and migrate.
    #
    # Plus 6 resources: resource types, functions, data types,
    # facts, metaparameters, and style guide.
    #
    # Design: P1-P8 decisions, 26 decisions + 9 consistency review items.
    module Puppet
      PLUGIN_NAME = 'puppet'
      PLUGIN_VERSION = '0.2.0'

      TOOL_COUNT = 15
      RESOURCE_COUNT = 6

      class << self
        # Plugin configuration singleton
        def configuration
          @configuration ||= Configuration.new
        end

        def reset_configuration!
          @configuration = nil
          PuppetPresence.reset!
        end

        def register(server)
          @configuration = Configuration.new
          register_tools(server)
          register_resources(server)
        end

        def available?
          PuppetPresence.available?
        rescue StandardError
          false
        end

        private

        def register_tools(server)
          # Level 1-7: Individual check tools
          Tools::CheckSyntax.register(server)
          Tools::CheckLint.register(server)
          Tools::CheckStyle.register(server)
          Tools::CheckCatalog.register(server)
          Tools::CheckUnit.register(server)
          Tools::CheckAcceptance.register(server)
          Tools::CheckMutation.register(server)

          # Meta-tool: orchestrates levels
          Tools::Check.register(server)

          # Dependency validation
          Tools::CheckDependencies.register(server)

          # Hiera tools (P5c: puppet plugin dev-time checks)
          Tools::CheckHieraSyntax.register(server)
          Tools::CheckHieraStructure.register(server)
          Tools::CheckHieraData.register(server)
          Tools::CheckHieraLookup.register(server)

          # Scaffold + migrate
          Tools::Scaffold.register(server)
          Tools::Migrate.register(server)
        end

        def register_resources(server)
          Resources::ResourceTypes.register(server)
          Resources::Functions.register(server)
          Resources::DataTypes.register(server)
          Resources::Facts.register(server)
          Resources::Metaparameters.register(server)
          Resources::StyleGuide.register(server)
        end
      end
    end
  end
end
