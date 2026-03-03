# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'

module OpenvoxMCP
  module Plugins
    module Server
      module Tools
        # Validates Hiera configuration and data files
        module ValidateHiera
          class << self
            def register(server)
              server.register_tool(
                name: 'server/validate_hiera',
                description: 'Validate Hiera configuration and data files',
                input_schema: {
                  type: 'object',
                  properties: {
                    config_path: {
                      type: 'string',
                      description: 'Path to hiera.yaml configuration file'
                    },
                    data_path: {
                      type: 'string',
                      description: 'Path to a Hiera data file (YAML) to validate'
                    },
                    check_hierarchy: {
                      type: 'boolean',
                      description: 'Verify all hierarchy paths exist',
                      default: false
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              config_path = args['config_path']
              data_path = args['data_path']
              check_hierarchy = args['check_hierarchy'] || false

              if config_path
                validate_config(config_path, check_hierarchy)
              elsif data_path
                validate_data_file(data_path)
              else
                error_response('Either config_path or data_path is required')
              end
            end

            private

            def validate_config(path, check_hierarchy)
              return error_response("File not found: #{path}") unless File.exist?(path)

              issues = []
              warnings = []

              begin
                config = YAML.safe_load(File.read(path), permitted_classes: [Symbol])

                # Check version
                validate_version(config, issues, warnings)

                # Check defaults
                validate_defaults(config, warnings)

                # Check hierarchy
                hierarchy_info = validate_hierarchy(config, path, check_hierarchy, issues, warnings)

                success_response({
                                   valid: issues.empty?,
                                   path: path,
                                   version: config['version'],
                                   hierarchy_levels: hierarchy_info[:count],
                                   hierarchy: hierarchy_info[:levels],
                                   issues: issues,
                                   warnings: warnings
                                 })
              rescue Psych::SyntaxError => e
                error_response("YAML syntax error: #{e.message}")
              end
            end

            def validate_version(config, issues, warnings)
              version = config['version']
              if version.nil?
                issues << { message: 'No version specified. Add version: 5' }
              elsif version != 5
                warnings << { message: "Using Hiera version #{version}. Version 5 is recommended." }
              end
            end

            def validate_defaults(config, warnings)
              defaults = config['defaults'] || {}

              unless defaults['datadir']
                warnings << { message: 'No default datadir. Each hierarchy level must specify its own.' }
              end

              return if defaults['data_hash']

              warnings << { message: 'No default data_hash. Assuming yaml_data.' }
            end

            def validate_hierarchy(config, config_path, check_paths, issues, warnings)
              hierarchy = config['hierarchy'] || []

              if hierarchy.empty?
                issues << { message: 'No hierarchy defined' }
                return { count: 0, levels: [] }
              end

              levels = hierarchy.each_with_index.map do |level, index|
                build_hierarchy_level(level, index, config_path, check_paths, warnings)
              end

              { count: levels.size, levels: levels }
            end

            def build_hierarchy_level(level, index, config_path, check_paths, warnings)
              level_info = {
                name: level['name'] || "Level #{index + 1}",
                paths: level['path'] ? [level['path']] : (level['paths'] || [])
              }

              warnings << { message: "Hierarchy level #{index + 1} has no name" } unless level['name']
              if level_info[:paths].empty? && !level['mapped_paths']
                warnings << { message: "Hierarchy level '#{level_info[:name]}' has no paths" }
              end

              check_hierarchy_paths(config_path, level, level_info, warnings) if check_paths
              level_info
            end

            def check_hierarchy_paths(config_path, level, level_info, warnings)
              datadir = level['datadir'] || 'data'
              base_path = File.dirname(config_path)

              level_info[:paths].each do |path|
                # Only check static paths (no interpolation)
                next if path.include?('%{')

                full_path = File.join(base_path, datadir, path)
                next if File.exist?(full_path)

                warnings << {
                  message: "Hierarchy path does not exist: #{path}",
                  level: level_info[:name]
                }
              end
            end

            def validate_data_file(path)
              return error_response("File not found: #{path}") unless File.exist?(path)

              issues = []
              warnings = []

              begin
                data = YAML.safe_load(File.read(path), permitted_classes: [Symbol])

                # Check for common issues
                check_data_structure(data, issues, warnings)

                success_response({
                                   valid: issues.empty?,
                                   path: path,
                                   key_count: data&.keys&.size || 0,
                                   keys: data&.keys || [],
                                   issues: issues,
                                   warnings: warnings
                                 })
              rescue Psych::SyntaxError => e
                error_response("YAML syntax error: #{e.message}")
              end
            end

            def check_data_structure(data, issues, warnings)
              unless data.is_a?(Hash)
                issues << { message: 'Hiera data file must be a YAML hash' }
                return
              end

              data.each do |key, value|
                # Check for Puppet-style namespaced keys
                unless key.include?('::')
                  warnings << { message: "Key '#{key}' is not namespaced. Consider using 'class::parameter' format." }
                end

                # Check for nil values
                if value.nil?
                  warnings << { message: "Key '#{key}' has nil value. Use explicit empty value if intended." }
                end
              end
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
