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
              structure = { files: {}, directories: {} }

              check_env_required_files(path, structure, issues)
              check_env_required_dirs(path, structure, issues)
              check_env_optional_dirs(path, structure)
              validate_config_files(path, issues, warnings)

              success_response(
                valid: issues.empty? && (!strict || warnings.empty?),
                path: path, environment_name: File.basename(path),
                structure: structure, issues: issues, warnings: warnings
              )
            end

            def check_env_required_files(path, structure, issues)
              REQUIRED_FILES.each do |file|
                file_path = File.join(path, file)
                if File.exist?(file_path)
                  structure[:files][file] = { present: true, size: File.size(file_path) }
                else
                  issues << { type: 'missing_file', file: file, message: "Required file missing: #{file}" }
                  structure[:files][file] = { present: false }
                end
              end
            end

            def check_env_required_dirs(path, structure, issues)
              REQUIRED_DIRS.each do |dir|
                dir_path = File.join(path, dir)
                if File.directory?(dir_path)
                  structure[:directories][dir] = { present: true, file_count: Dir.glob(File.join(dir_path, '*')).count }
                else
                  issues << { type: 'missing_dir', dir: dir, message: "Required directory missing: #{dir}" }
                  structure[:directories][dir] = { present: false }
                end
              end
            end

            def check_env_optional_dirs(path, structure)
              OPTIONAL_DIRS.each do |dir|
                structure[:directories][dir] = { present: File.directory?(File.join(path, dir)), optional: true }
              end
            end

            def validate_config_files(path, issues, warnings)
              env_conf = File.join(path, 'environment.conf')
              validate_environment_conf(env_conf, issues, warnings) if File.exist?(env_conf)

              hiera_yaml = File.join(path, 'hiera.yaml')
              validate_hiera_yaml(hiera_yaml, issues, warnings) if File.exist?(hiera_yaml)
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
