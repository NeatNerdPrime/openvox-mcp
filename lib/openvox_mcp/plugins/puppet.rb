# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'puppet/tools/validate_manifest'
require_relative 'puppet/tools/get_resource_types'
require_relative 'puppet/tools/check_syntax'
require_relative 'puppet/tools/get_facts_schema'

module OpenvoxMCP
  module Plugins
    # Puppet language depth plugin
    #
    # Provides tools for working with Puppet manifests, resources, and syntax.
    # This plugin is loaded when the :puppet plugin is enabled in configuration.
    module Puppet
      PLUGIN_NAME = 'puppet'
      PLUGIN_VERSION = '0.1.0'

      class << self
        def register(server)
          register_tools(server)
          register_resources(server)
        end

        def available?
          # Check if puppet-lint and other Puppet tools are available
          system('which puppet-lint > /dev/null 2>&1') ||
            defined?(PuppetLint)
        end

        private

        def register_tools(server)
          Tools::ValidateManifest.register(server)
          Tools::GetResourceTypes.register(server)
          Tools::CheckSyntax.register(server)
          Tools::GetFactsSchema.register(server)
        end

        def register_resources(server)
          server.register_resource(
            uri: 'openvox://puppet/style-guide',
            name: 'Puppet Style Guide',
            description: 'Puppet coding style guidelines and best practices',
            mime_type: 'text/markdown'
          ) do
            { contents: style_guide_content }
          end

          server.register_resource(
            uri: 'openvox://puppet/resource-types',
            name: 'Puppet Resource Types',
            description: 'List of core Puppet resource types',
            mime_type: 'application/json'
          ) do
            { contents: JSON.pretty_generate(core_resource_types) }
          end
        end

        def style_guide_content
          <<~MARKDOWN
            # Puppet Style Guide

            ## File Structure

            - One class per file
            - File name matches class name (e.g., `init.pp` for main class)
            - Use `manifests/` for Puppet code, `files/` for static files

            ## Naming Conventions

            - Classes and defined types: lowercase with underscores (`my_module::my_class`)
            - Variables: lowercase with underscores (`$my_variable`)
            - Parameters: lowercase with underscores

            ## Resource Declarations

            ```puppet
            # Good: explicit parameters, one per line
            file { '/etc/myapp/config':
              ensure  => file,
              owner   => 'root',
              group   => 'root',
              mode    => '0644',
              content => template('myapp/config.erb'),
            }
            ```

            ## Class Parameters

            ```puppet
            # Good: typed parameters with defaults
            class myapp (
              String           $version   = '1.0.0',
              Boolean          $enabled   = true,
              Optional[String] $api_key   = undef,
            ) {
              # class body
            }
            ```

            ## Conditionals

            - Use `case` for multiple conditions
            - Use `if` for simple boolean checks
            - Avoid deeply nested conditionals

            ## Dependencies

            - Use `require` for ordering, not `before`/`after` unless necessary
            - Prefer `contain` over `include` in profiles
            - Document inter-class dependencies

            See: https://puppet.com/docs/puppet/latest/style_guide.html
          MARKDOWN
        end

        def core_resource_types
          {
            types: %w[
              file package service user group exec cron mount
              notify schedule tidy augeas host mailalias
              resources router selboolean selmodule ssh_authorized_key
              sshkey yumrepo zfs zone zpool
            ],
            metaparameters: %w[
              alias audit before loglevel noop notify
              require schedule stage subscribe tag
            ]
          }
        end
      end
    end
  end
end
