# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      # P4b: Curated deprecation database.
      #
      # Provides deterministic deprecation guidance for version migration.
      # Each entry tracks: feature name, deprecation version, removal version,
      # and migration instructions.
      module DeprecationDb
        # Curated deprecation entries
        # Structure: { feature:, since_version:, removed_in:, migration:, reference: }
        ENTRIES = [
          {
            feature: 'node inheritance',
            since_version: '4',
            removed_in: '5',
            migration: 'Use role/profile pattern instead of node inheritance.',
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_node_definitions.html'
          },
          {
            feature: 'import statement',
            since_version: '3',
            removed_in: '4',
            migration: 'Remove import statements. Puppet auto-loads classes based on module path.',
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_import.html'
          },
          {
            feature: 'hiera_hash function',
            since_version: '5',
            removed_in: '6',
            migration: 'Use lookup() with merge behavior: lookup("key", merge => "hash").',
            reference: 'https://www.puppet.com/docs/puppet/latest/hiera_automatic.html'
          },
          {
            feature: 'hiera_array function',
            since_version: '5',
            removed_in: '6',
            migration: 'Use lookup() with merge behavior: lookup("key", merge => "unique").',
            reference: 'https://www.puppet.com/docs/puppet/latest/hiera_automatic.html'
          },
          {
            feature: 'hiera_include function',
            since_version: '5',
            removed_in: '6',
            migration: 'Use lookup() combined with include: lookup("classes", merge => "unique").include.',
            reference: 'https://www.puppet.com/docs/puppet/latest/hiera_automatic.html'
          },
          {
            feature: 'hiera function (legacy)',
            since_version: '5',
            removed_in: '6',
            migration: 'Use lookup() function: lookup("key").',
            reference: 'https://www.puppet.com/docs/puppet/latest/hiera_automatic.html'
          },
          {
            feature: 'classic hiera.yaml format (version 3)',
            since_version: '5',
            removed_in: '6',
            migration: 'Migrate to hiera.yaml version 5 format.',
            reference: 'https://www.puppet.com/docs/puppet/latest/hiera_config_yaml_5.html'
          },
          {
            feature: 'puppet module generate (PDK replacement)',
            since_version: '6',
            removed_in: nil,
            migration: 'PDK is no longer maintained. Use openvox-mcp scaffold for module creation.',
            reference: 'https://github.com/OpenVoxProject/openvox-mcp'
          },
          {
            feature: 'Ruby DSL (.rb manifests)',
            since_version: '4',
            removed_in: '5',
            migration: 'Rewrite Ruby DSL manifests as standard Puppet language (.pp) files.',
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_summary.html'
          },
          {
            feature: 'dynamic variable scoping',
            since_version: '3',
            removed_in: '4',
            migration: 'Use explicit class parameters instead of dynamic variable lookup.',
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_scope.html'
          },
          {
            feature: 'allow_virtual parameter (package)',
            since_version: '7',
            removed_in: '8',
            migration: 'Remove allow_virtual parameter from package resources.',
            reference: 'https://www.puppet.com/docs/puppet/latest/types/package.html'
          },
          {
            feature: 'operatingsystem fact (legacy)',
            since_version: '5',
            removed_in: nil,
            migration: "Use structured facts: $facts['os']['name'] instead of $operatingsystem.",
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_facts_accessing.html'
          },
          {
            feature: 'osfamily fact (legacy)',
            since_version: '5',
            removed_in: nil,
            migration: "Use structured facts: $facts['os']['family'] instead of $osfamily.",
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_facts_accessing.html'
          },
          {
            feature: 'unquoted resource titles',
            since_version: '6',
            removed_in: '7',
            migration: 'Always quote resource titles as strings.',
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_resources.html'
          },
          {
            feature: 'settings:: namespace',
            since_version: '7',
            removed_in: '8',
            migration: 'Use $settings::varname via the settings module or Puppet.settings API.',
            reference: 'https://www.puppet.com/docs/puppet/latest/lang_facts_builtin_variables.html'
          }
        ].freeze

        class << self
          # Get all deprecations introduced in a specific major version
          def for_version(major_version)
            major = major_version.to_s
            ENTRIES.select { |e| e[:since_version] == major }
          end

          # Get all features removed in a specific major version
          def removed_in(major_version)
            major = major_version.to_s
            ENTRIES.select { |e| e[:removed_in] == major }
          end

          # Get all active deprecations (deprecated but not yet removed)
          def active_deprecations
            ENTRIES.select { |e| e[:removed_in].nil? }
          end

          # Get migration guidance for a specific feature
          def migration_for(feature_name)
            ENTRIES.find { |e| e[:feature] == feature_name }
          end

          # Get all entries affecting a version range
          def affecting_range(from_version, to_version)
            from = from_version.to_i
            to = to_version.to_i

            ENTRIES.select do |entry|
              since = entry[:since_version].to_i
              removed = entry[:removed_in]&.to_i

              # Deprecation was introduced in or before the range
              # and either not removed or removed within the range
              since <= to && (removed.nil? || removed > from)
            end
          end

          # Return all entries
          def all
            ENTRIES
          end

          # Entry count
          def count
            ENTRIES.size
          end
        end
      end
    end
  end
end
