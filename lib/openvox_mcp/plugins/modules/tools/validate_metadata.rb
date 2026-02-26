# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Modules
      module Tools
        # Validates module metadata.json
        module ValidateMetadata
          REQUIRED_FIELDS = %w[name version author license summary source].freeze
          RECOMMENDED_FIELDS = %w[project_page issues_url dependencies operatingsystem_support requirements].freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'modules/validate_metadata',
                description: 'Validate Puppet module metadata.json',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to metadata.json or module directory'
                    },
                    content: {
                      type: 'string',
                      description: 'metadata.json content (alternative to path)'
                    },
                    strict: {
                      type: 'boolean',
                      description: 'Check recommended fields as required',
                      default: false
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              path = args['path']
              content = args['content']
              strict = args['strict'] || false

              if path
                # If path is a directory, look for metadata.json
                metadata_path = File.directory?(path) ? File.join(path, 'metadata.json') : path

                unless File.exist?(metadata_path)
                  return error_response("File not found: #{metadata_path}")
                end

                content = File.read(metadata_path)
              end

              unless content
                return error_response('Either path or content is required')
              end

              validate_metadata(content, strict, path)
            end

            private

            def validate_metadata(content, strict, path)
              issues = []
              warnings = []

              begin
                metadata = JSON.parse(content)
              rescue JSON::ParserError => e
                return error_response("Invalid JSON: #{e.message}")
              end

              # Check required fields
              REQUIRED_FIELDS.each do |field|
                unless metadata[field]
                  issues << { field: field, message: "Required field '#{field}' is missing" }
                end
              end

              # Check recommended fields
              RECOMMENDED_FIELDS.each do |field|
                unless metadata[field]
                  if strict
                    issues << { field: field, message: "Recommended field '#{field}' is missing (strict mode)" }
                  else
                    warnings << { field: field, message: "Recommended field '#{field}' is missing" }
                  end
                end
              end

              # Validate specific fields
              validate_name(metadata['name'], issues)
              validate_version(metadata['version'], issues)
              validate_dependencies(metadata['dependencies'], issues, warnings)
              validate_os_support(metadata['operatingsystem_support'], warnings)

              success_response({
                valid: issues.empty?,
                path: path,
                module_name: metadata['name'],
                version: metadata['version'],
                issues: issues,
                warnings: warnings,
                field_count: metadata.keys.size
              })
            end

            def validate_name(name, issues)
              return unless name

              unless name.match?(/^[a-z][a-z0-9_]*-[a-z][a-z0-9_]*$/)
                issues << {
                  field: 'name',
                  message: "Invalid name format '#{name}'. Expected 'author-modulename' with lowercase letters, numbers, and underscores."
                }
              end
            end

            def validate_version(version, issues)
              return unless version

              unless version.match?(/^\d+\.\d+\.\d+(-[a-zA-Z0-9.]+)?$/)
                issues << {
                  field: 'version',
                  message: "Invalid version format '#{version}'. Expected semantic versioning (X.Y.Z)."
                }
              end
            end

            def validate_dependencies(deps, issues, warnings)
              return unless deps

              unless deps.is_a?(Array)
                issues << { field: 'dependencies', message: 'Dependencies must be an array' }
                return
              end

              deps.each_with_index do |dep, index|
                unless dep['name']
                  issues << {
                    field: "dependencies[#{index}]",
                    message: 'Dependency must have a name'
                  }
                end

                unless dep['version_requirement']
                  warnings << {
                    field: "dependencies[#{index}]",
                    message: "Dependency '#{dep['name']}' has no version constraint"
                  }
                end
              end
            end

            def validate_os_support(os_support, warnings)
              return unless os_support

              if os_support.empty?
                warnings << {
                  field: 'operatingsystem_support',
                  message: 'No operating systems listed. Consider adding supported platforms.'
                }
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
