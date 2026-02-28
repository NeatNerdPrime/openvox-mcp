# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Hiera lookup simulation with facterdb.
        #
        # P5c: facterdb-powered mocked lookup (no server needed).
        # Simulates hiera lookups using facterdb mock facts to verify
        # data resolution without requiring a running Puppet server.
        module CheckHieraLookup
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_hiera_lookup',
                description: 'Simulate Hiera lookups with facterdb mock facts',
                input_schema: {
                  type: 'object',
                  properties: {
                    key: {
                      type: 'string',
                      description: 'Hiera key to look up (e.g., mymodule::myclass::param)'
                    },
                    path: {
                      type: 'string',
                      description: 'Path to module or environment root'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    facts: {
                      type: 'object',
                      description: 'Custom facts for lookup simulation'
                    },
                    os: {
                      type: 'string',
                      description: 'OS filter for facterdb (e.g., Ubuntu-22.04, CentOS-9)',
                      default: 'Ubuntu-22.04'
                    },
                    merge_strategy: {
                      type: 'string',
                      enum: %w[first unique hash deep],
                      description: 'Hiera merge strategy (default: first)',
                      default: 'first'
                    }
                  },
                  required: ['key']
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              key = args['key']
              path = args['path'] || Dir.pwd

              result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'check_hiera_lookup'
              )

              lookup_result = simulate_lookup(key, path, args)
              report_lookup(lookup_result, key, result)

              render_result(result, args)
            end

            private

            def simulate_lookup(key, module_path, args)
              # Load hiera.yaml
              hiera_config = load_hiera_config(module_path)
              return { error: 'hiera.yaml not found' } unless hiera_config

              # Build fact set
              facts = build_facts(args)

              # Walk hierarchy and find matching data
              hierarchy = hiera_config['hierarchy'] || []
              matches = []

              hierarchy.each do |layer|
                paths = resolve_layer_paths(layer, facts, module_path)
                paths.each do |data_path|
                  next unless File.exist?(data_path)

                  data = YAML.safe_load_file(data_path, permitted_classes: [Symbol])
                  next unless data.is_a?(Hash) && data.key?(key)

                  matches << {
                    layer: layer['name'],
                    path: data_path,
                    value: data[key]
                  }
                end
              end

              {
                key: key,
                matches: matches,
                resolved_value: resolve_value(matches, args['merge_strategy'] || 'first'),
                facts_used: facts.slice('os', 'networking', 'kernel')
              }
            end

            def load_hiera_config(path)
              candidates = [
                File.join(path, 'hiera.yaml'),
                File.join(path, 'data', '..', 'hiera.yaml')
              ]

              candidates.each do |candidate|
                next unless File.exist?(candidate)

                return YAML.safe_load_file(candidate, permitted_classes: [Symbol])
              end

              nil
            end

            def build_facts(args)
              facts = default_facts(args['os'] || 'Ubuntu-22.04')
              facts.merge(args['facts'] || {})
            end

            def default_facts(os_filter)
              # Simplified facterdb-style fact set
              os_parts = os_filter.split('-')
              os_name = os_parts[0] || 'Ubuntu'
              os_release = os_parts[1] || '22.04'
              os_family = case os_name.downcase
                          when 'ubuntu', 'debian' then 'Debian'
                          when 'centos', 'redhat', 'rocky', 'alma' then 'RedHat'
                          when 'suse', 'sles' then 'Suse'
                          else 'Linux'
                          end

              {
                'os' => {
                  'name' => os_name,
                  'family' => os_family,
                  'release' => { 'major' => os_release.split('.').first, 'full' => os_release }
                },
                'networking' => {
                  'fqdn' => 'test.example.com',
                  'hostname' => 'test',
                  'domain' => 'example.com'
                },
                'kernel' => 'Linux',
                'virtual' => 'physical',
                'is_virtual' => false
              }
            end

            def resolve_layer_paths(layer, facts, base_path)
              paths = layer['path'] ? [layer['path']] : (layer['paths'] || [])
              datadir = layer['datadir'] || 'data'

              paths.filter_map do |path_template|
                resolved = interpolate_path(path_template, facts)
                full_path = File.join(base_path, datadir, resolved)

                # Try with extensions
                if File.exist?(full_path)
                  full_path
                elsif File.exist?("#{full_path}.yaml")
                  "#{full_path}.yaml"
                elsif File.exist?("#{full_path}.yml")
                  "#{full_path}.yml"
                end
              end
            end

            def interpolate_path(template, facts)
              template.gsub(/%\{([^}]+)\}/) do |_match|
                key_path = ::Regexp.last_match(1)
                resolve_fact_path(key_path, facts) || key_path
              end
            end

            def resolve_fact_path(key_path, facts)
              # Handle dotted paths like facts.os.family
              parts = key_path.gsub(/^facts\./, '').split('.')
              value = facts
              parts.each do |part|
                return nil unless value.is_a?(Hash)

                value = value[part]
              end
              value.to_s unless value.nil?
            end

            def resolve_value(matches, strategy)
              return nil if matches.empty?

              case strategy
              when 'first'
                matches.first[:value]
              when 'unique'
                matches.flat_map { |m| Array(m[:value]) }.uniq
              when 'hash'
                matches.reverse.each_with_object({}) do |m, merged|
                  merged.merge!(m[:value]) if m[:value].is_a?(Hash)
                end
              when 'deep'
                matches.reverse.each_with_object({}) do |m, merged|
                  deep_merge!(merged, m[:value]) if m[:value].is_a?(Hash)
                end
              end
            end

            def deep_merge!(target, source)
              source.each do |key, value|
                if target[key].is_a?(Hash) && value.is_a?(Hash)
                  deep_merge!(target[key], value)
                else
                  target[key] = value
                end
              end
              target
            end

            def report_lookup(lookup_result, key, result)
              if lookup_result[:error]
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: lookup_result[:error],
                  check_name: 'hiera_lookup'
                ))
                return
              end

              matches = lookup_result[:matches]
              if matches.empty?
                result.add(ErrorModel::CheckError.new(
                  severity: :warning,
                  message: "Key '#{key}' not found in any hierarchy layer",
                  check_name: 'hiera_lookup',
                  suggestion: 'Check hierarchy configuration and data file paths'
                ))
              else
                matches.each do |match|
                  result.add(ErrorModel::CheckError.new(
                    severity: :info,
                    message: "Found '#{key}' in layer '#{match[:layer]}' (#{match[:path]})",
                    file: match[:path],
                    check_name: 'hiera_lookup'
                  ))
                end
              end
            end
          end
        end
      end
    end
  end
end
