# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Server
      module Tools
        # Retrieves Puppet Server configuration information
        module GetServerConfig
          CONFIG_PATHS = {
            puppetserver: '/etc/puppetlabs/puppetserver/conf.d',
            puppet: '/etc/puppetlabs/puppet',
            code: '/etc/puppetlabs/code'
          }.freeze

          # Safe configuration keys to expose (no secrets)
          SAFE_KEYS = %w[
            server
            environment
            environmentpath
            basemodulepath
            hiera_config
            ca_server
            certname
            dns_alt_names
            codedir
            confdir
            vardir
            ssldir
          ].freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'server/get_config',
                description: 'Get Puppet Server configuration (safe keys only)',
                input_schema: {
                  type: 'object',
                  properties: {
                    section: {
                      type: 'string',
                      enum: %w[main server agent master],
                      description: 'Configuration section to retrieve'
                    },
                    key: {
                      type: 'string',
                      description: 'Specific configuration key to retrieve'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              section = args['section'] || 'main'
              key = args['key']

              if key
                get_single_key(section, key)
              else
                get_section(section)
              end
            end

            private

            def get_single_key(section, key)
              return error_response("Key '#{key}' is not in the safe key list") unless SAFE_KEYS.include?(key)

              value = query_puppet_config(section, key)

              success_response({
                                 section: section,
                                 key: key,
                                 value: value,
                                 source: 'puppet config print'
                               })
            end

            def get_section(section)
              config = {}

              SAFE_KEYS.each do |key|
                value = query_puppet_config(section, key)
                config[key] = value if value && !value.empty?
              end

              success_response({
                                 section: section,
                                 config: config,
                                 available_sections: %w[main server agent master],
                                 note: 'Only safe (non-secret) configuration keys are exposed'
                               })
            end

            def query_puppet_config(section, key)
              # Try to get config from puppet command
              output = `puppet config print #{key} --section #{section} 2>/dev/null`.strip
              return output unless output.empty?

              # Fallback to known defaults
              defaults = {
                'confdir' => '/etc/puppetlabs/puppet',
                'codedir' => '/etc/puppetlabs/code',
                'vardir' => '/opt/puppetlabs/puppet/cache',
                'ssldir' => '/etc/puppetlabs/puppet/ssl',
                'environmentpath' => '/etc/puppetlabs/code/environments',
                'hiera_config' => '/etc/puppetlabs/puppet/hiera.yaml'
              }
              defaults[key]
            end

            def success_response(data)
              {
                content: [{
                  type: 'text',
                  text: JSON.pretty_generate(data)
                }]
              }
            end

            def error_response(message)
              {
                content: [{
                  type: 'text',
                  text: JSON.pretty_generate({ error: message })
                }],
                isError: true
              }
            end
          end
        end
      end
    end
  end
end
