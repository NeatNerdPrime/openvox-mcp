# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Retrieves information about Puppet resource types
        module GetResourceTypes
          CORE_TYPES = {
            'file' => {
              description: 'Manages files, including content, ownership, and permissions',
              parameters: %w[ensure path content source owner group mode],
              providers: %w[posix windows]
            },
            'package' => {
              description: 'Manages software packages',
              parameters: %w[ensure name provider source],
              providers: %w[apt yum dnf gem pip npm]
            },
            'service' => {
              description: 'Manages system services',
              parameters: %w[ensure enable name provider],
              providers: %w[systemd init upstart launchd]
            },
            'user' => {
              description: 'Manages user accounts',
              parameters: %w[ensure name uid gid home shell groups],
              providers: %w[useradd pw directoryservice]
            },
            'group' => {
              description: 'Manages groups',
              parameters: %w[ensure name gid members],
              providers: %w[groupadd pw directoryservice]
            },
            'exec' => {
              description: 'Executes external commands',
              parameters: %w[command path creates onlyif unless refreshonly],
              providers: %w[posix shell windows]
            },
            'cron' => {
              description: 'Manages cron jobs',
              parameters: %w[ensure command user minute hour weekday monthday month],
              providers: %w[crontab]
            },
            'mount' => {
              description: 'Manages mounted filesystems',
              parameters: %w[ensure name device fstype options],
              providers: %w[mount]
            },
            'notify' => {
              description: 'Sends messages to the agent log',
              parameters: %w[message name withpath],
              providers: []
            },
            'augeas' => {
              description: 'Manages configuration files using Augeas',
              parameters: %w[context changes lens incl],
              providers: %w[augeas]
            }
          }.freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/get_resource_types',
                description: 'Get information about Puppet resource types',
                input_schema: {
                  type: 'object',
                  properties: {
                    type: {
                      type: 'string',
                      description: 'Specific resource type to get info for (optional)'
                    },
                    include_custom: {
                      type: 'boolean',
                      description: 'Include custom/defined types from modules',
                      default: false
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              type_name = args['type']

              if type_name
                get_single_type(type_name)
              else
                get_all_types
              end
            end

            private

            def get_single_type(type_name)
              type_info = CORE_TYPES[type_name.downcase]

              if type_info
                success_response({
                  type: type_name,
                  **type_info,
                  documentation: "https://puppet.com/docs/puppet/latest/types/#{type_name}.html"
                })
              else
                success_response({
                  type: type_name,
                  found: false,
                  message: "Unknown core type '#{type_name}'. It may be a custom type from a module.",
                  suggestion: 'Use include_custom: true to search module types'
                })
              end
            end

            def get_all_types
              types = CORE_TYPES.map do |name, info|
                {
                  name: name,
                  description: info[:description],
                  parameter_count: info[:parameters].size
                }
              end

              success_response({
                types: types,
                count: types.size,
                note: 'Core types only. Use include_custom: true for module types.'
              })
            end

            def success_response(data)
              {
                content: [{
                  type: 'text',
                  text: JSON.pretty_generate(data)
                }]
              }
            end
          end
        end
      end
    end
  end
end
