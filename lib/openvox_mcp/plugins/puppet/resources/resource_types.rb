# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Resources
        # P8c: Runtime-generated resource type reference via `puppet describe`.
        #
        # Always matches the installed Puppet version since it queries
        # the puppet binary directly rather than using static data.
        module ResourceTypes
          class << self
            def register(server)
              server.register_resource(
                uri: 'openvox://puppet/resource-types',
                name: 'Puppet Resource Types',
                description: 'Resource type reference (runtime-generated via puppet describe)',
                mime_type: 'application/json'
              ) do
                { contents: generate }
              end
            end

            def generate
              if PuppetPresence.binary_available?
                runtime_types
              else
                static_types
              end
            end

            private

            def runtime_types
              output, exit_code = PuppetPresence.execute('describe', '--list')

              if exit_code&.zero? && output
                types = parse_describe_list(output)
                JSON.pretty_generate({
                  source: 'runtime',
                  puppet_command: PuppetPresence.puppet_command,
                  types: types,
                  count: types.size
                })
              else
                static_types
              end
            rescue StandardError
              static_types
            end

            def parse_describe_list(output)
              types = []
              output.each_line do |line|
                next if line.strip.empty?

                # Format: "typename - description"
                if line =~ /\A(\w+)\s+-\s+(.+)/
                  types << {
                    name: ::Regexp.last_match(1),
                    description: ::Regexp.last_match(2).strip
                  }
                end
              end
              types
            end

            def static_types
              JSON.pretty_generate({
                source: 'static',
                note: 'Puppet binary not available — showing static core types',
                types: CORE_TYPES.map { |name, info| { name: name, **info } },
                count: CORE_TYPES.size
              })
            end

            # Fallback static data (same as previous get_resource_types.rb)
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
          end
        end
      end
    end
  end
end
