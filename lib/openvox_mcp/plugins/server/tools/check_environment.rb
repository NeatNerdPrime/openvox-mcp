# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Server
      module Tools
        # Checks Puppet environment structure and configuration
        module CheckEnvironment
          REQUIRED_FILES = %w[
            environment.conf
            hiera.yaml
            Puppetfile
          ].freeze

          REQUIRED_DIRS = %w[
            manifests
            data
          ].freeze

          OPTIONAL_DIRS = %w[
            modules
            site-modules
            site
            scripts
            files
            templates
          ].freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'server/check_environment',
                description: 'Check Puppet environment structure and configuration',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the environment directory'
                    },
                    strict: {
                      type: 'boolean',
                      description: 'Fail on warnings',
                      default: false
                    }
                  },
                  required: ['path']
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              path = args['path']
              strict = args['strict'] || false

              return error_response("Not a directory: #{path}") unless File.directory?(path)

              check_environment(path, strict)
            end

            private

            def check_environment(path, strict)
              issues = []
              warnings = []
              structure = {
                files: {},
                directories: {}
              }

              # Check required files
              REQUIRED_FILES.each do |file|
                file_path = File.join(path, file)
                if File.exist?(file_path)
                  structure[:files][file] = { present: true, size: File.size(file_path) }
                else
                  issues << { type: 'missing_file', file: file, message: "Required file missing: #{file}" }
                  structure[:files][file] = { present: false }
                end
              end

              # Check required directories
              REQUIRED_DIRS.each do |dir|
                dir_path = File.join(path, dir)
                if File.directory?(dir_path)
                  structure[:directories][dir] = { present: true, file_count: Dir.glob(File.join(dir_path, '*')).count }
                else
                  issues << { type: 'missing_dir', dir: dir, message: "Required directory missing: #{dir}" }
                  structure[:directories][dir] = { present: false }
                end
              end

              # Check optional directories
              OPTIONAL_DIRS.each do |dir|
                dir_path = File.join(path, dir)
                structure[:directories][dir] = {
                  present: File.directory?(dir_path),
                  optional: true
                }
              end

              # Validate environment.conf if present
              env_conf = File.join(path, 'environment.conf')
              validate_environment_conf(env_conf, issues, warnings) if File.exist?(env_conf)

              # Validate hiera.yaml if present
              hiera_yaml = File.join(path, 'hiera.yaml')
              validate_hiera_yaml(hiera_yaml, issues, warnings) if File.exist?(hiera_yaml)

              valid = issues.empty? && (!strict || warnings.empty?)

              success_response({
                                 valid: valid,
                                 path: path,
                                 environment_name: File.basename(path),
                                 structure: structure,
                                 issues: issues,
                                 warnings: warnings
                               })
            end

            def validate_environment_conf(path, issues, warnings)
              content = File.read(path)

              # Check for modulepath
              unless content.include?('modulepath')
                warnings << {
                  file: 'environment.conf',
                  message: 'No modulepath defined. Using defaults.'
                }
              end

              # Check for manifest
              unless content.include?('manifest')
                warnings << {
                  file: 'environment.conf',
                  message: 'No manifest defined. Using default site.pp.'
                }
              end
            rescue StandardError => e
              issues << {
                file: 'environment.conf',
                message: "Could not read file: #{e.message}"
              }
            end

            def validate_hiera_yaml(path, issues, warnings)
              require 'yaml'
              config = YAML.safe_load(File.read(path))

              # Check version
              unless config['version'] == 5
                warnings << {
                  file: 'hiera.yaml',
                  message: 'Using old Hiera format. Consider upgrading to version 5.'
                }
              end

              # Check hierarchy exists
              unless config['hierarchy']
                issues << {
                  file: 'hiera.yaml',
                  message: 'No hierarchy defined in hiera.yaml'
                }
              end
            rescue Psych::SyntaxError => e
              issues << {
                file: 'hiera.yaml',
                message: "YAML syntax error: #{e.message}"
              }
            rescue StandardError => e
              issues << {
                file: 'hiera.yaml',
                message: "Could not read file: #{e.message}"
              }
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
