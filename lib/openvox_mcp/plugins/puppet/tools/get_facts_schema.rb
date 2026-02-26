# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Provides information about Puppet/Facter facts
        module GetFactsSchema
          CORE_FACTS = {
            'os' => {
              type: 'hash',
              description: 'Operating system information',
              subkeys: {
                'name' => 'OS name (e.g., Ubuntu, CentOS)',
                'family' => 'OS family (e.g., Debian, RedHat)',
                'release' => 'Release information hash',
                'architecture' => 'System architecture'
              }
            },
            'networking' => {
              type: 'hash',
              description: 'Network configuration',
              subkeys: {
                'hostname' => 'System hostname',
                'domain' => 'DNS domain',
                'fqdn' => 'Fully qualified domain name',
                'ip' => 'Primary IP address',
                'interfaces' => 'Hash of network interfaces'
              }
            },
            'kernel' => {
              type: 'string',
              description: 'Kernel name (e.g., Linux, Darwin, windows)'
            },
            'kernelversion' => {
              type: 'string',
              description: 'Kernel version string'
            },
            'processors' => {
              type: 'hash',
              description: 'CPU information',
              subkeys: {
                'count' => 'Number of processors',
                'models' => 'Array of processor model names',
                'physicalcount' => 'Number of physical CPUs'
              }
            },
            'memory' => {
              type: 'hash',
              description: 'Memory information',
              subkeys: {
                'system' => 'System memory details',
                'swap' => 'Swap memory details'
              }
            },
            'ruby' => {
              type: 'hash',
              description: 'Ruby interpreter information',
              subkeys: {
                'platform' => 'Ruby platform',
                'version' => 'Ruby version'
              }
            },
            'puppet_agent_pid' => {
              type: 'integer',
              description: 'PID of the Puppet agent process'
            },
            'virtual' => {
              type: 'string',
              description: 'Virtualization platform (physical, vmware, kvm, etc.)'
            },
            'is_virtual' => {
              type: 'boolean',
              description: 'Whether the system is virtualized'
            }
          }.freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/get_facts_schema',
                description: 'Get schema information for Puppet/Facter facts',
                input_schema: {
                  type: 'object',
                  properties: {
                    fact: {
                      type: 'string',
                      description: 'Specific fact to get schema for (optional)'
                    },
                    category: {
                      type: 'string',
                      enum: %w[system networking hardware puppet],
                      description: 'Category of facts to list'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              fact_name = args['fact']
              category = args['category']

              if fact_name
                get_fact_schema(fact_name)
              elsif category
                get_facts_by_category(category)
              else
                get_all_facts
              end
            end

            private

            def get_fact_schema(fact_name)
              fact_info = CORE_FACTS[fact_name]

              if fact_info
                success_response({
                  fact: fact_name,
                  **fact_info,
                  documentation: 'https://puppet.com/docs/puppet/latest/core_facts.html'
                })
              else
                success_response({
                  fact: fact_name,
                  found: false,
                  message: "Unknown core fact '#{fact_name}'. It may be a custom fact.",
                  available_facts: CORE_FACTS.keys
                })
              end
            end

            def get_facts_by_category(category)
              categorized = {
                'system' => %w[os kernel kernelversion virtual is_virtual],
                'networking' => %w[networking],
                'hardware' => %w[processors memory],
                'puppet' => %w[puppet_agent_pid ruby]
              }

              facts = categorized[category]&.map do |name|
                { name: name, **CORE_FACTS[name] }
              end

              if facts
                success_response({
                  category: category,
                  facts: facts,
                  count: facts.size
                })
              else
                success_response({
                  error: "Unknown category '#{category}'",
                  available_categories: categorized.keys
                })
              end
            end

            def get_all_facts
              facts = CORE_FACTS.map do |name, info|
                {
                  name: name,
                  type: info[:type],
                  description: info[:description]
                }
              end

              success_response({
                facts: facts,
                count: facts.size,
                note: 'Core facts only. Custom facts from modules are not listed.'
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
