# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Modules
      module Tools
        # Checks Puppet module directory structure
        module CheckModuleStructure
          REQUIRED_FILES = %w[
            metadata.json
            README.md
          ].freeze

          RECOMMENDED_FILES = %w[
            CHANGELOG.md
            LICENSE
            CONTRIBUTING.md
            Gemfile
            Rakefile
            .rubocop.yml
          ].freeze

          STANDARD_DIRS = %w[
            manifests
            spec
          ].freeze

          OPTIONAL_DIRS = %w[
            files
            templates
            lib
            types
            data
            examples
            tasks
            plans
          ].freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'modules/check_structure',
                description: 'Check Puppet module directory structure against Voxpupuli standards',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the module directory'
                    },
                    standard: {
                      type: 'string',
                      enum: %w[minimal voxpupuli strict],
                      description: 'Standard to check against',
                      default: 'voxpupuli'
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
              standard = args['standard'] || 'voxpupuli'

              return error_response("Not a directory: #{path}") unless File.directory?(path)

              check_structure(path, standard)
            end

            private

            def check_structure(path, standard)
              issues = []
              warnings = []
              structure = {
                files: {},
                directories: {}
              }

              # Check required files
              REQUIRED_FILES.each do |file|
                file_path = File.join(path, file)
                present = File.exist?(file_path)
                structure[:files][file] = { present: present, required: true }

                issues << { type: 'missing_file', file: file, message: "Required file missing: #{file}" } unless present
              end

              # Check recommended files based on standard
              if %w[voxpupuli strict].include?(standard)
                RECOMMENDED_FILES.each do |file|
                  file_path = File.join(path, file)
                  present = File.exist?(file_path)
                  structure[:files][file] = { present: present, required: false }

                  unless present
                    if standard == 'strict'
                      issues << { type: 'missing_file', file: file, message: "Recommended file missing: #{file}" }
                    else
                      warnings << { type: 'missing_file', file: file, message: "Recommended file missing: #{file}" }
                    end
                  end
                end
              end

              # Check standard directories
              STANDARD_DIRS.each do |dir|
                dir_path = File.join(path, dir)
                present = File.directory?(dir_path)
                structure[:directories][dir] = {
                  present: present,
                  required: true,
                  file_count: present ? count_files(dir_path) : 0
                }

                unless present
                  issues << { type: 'missing_dir', dir: dir, message: "Required directory missing: #{dir}" }
                end
              end

              # Check optional directories
              OPTIONAL_DIRS.each do |dir|
                dir_path = File.join(path, dir)
                present = File.directory?(dir_path)
                structure[:directories][dir] = {
                  present: present,
                  required: false,
                  file_count: present ? count_files(dir_path) : 0
                }
              end

              # Additional checks for strict standard
              if standard == 'strict'
                check_spec_structure(path, issues, warnings)
                check_ci_config(path, warnings)
              end

              module_name = extract_module_name(path)

              success_response({
                                 valid: issues.empty?,
                                 path: path,
                                 module_name: module_name,
                                 standard: standard,
                                 structure: structure,
                                 issues: issues,
                                 warnings: warnings
                               })
            end

            def count_files(dir)
              Dir.glob(File.join(dir, '**', '*')).count { |f| File.file?(f) }
            end

            def extract_module_name(path)
              metadata_path = File.join(path, 'metadata.json')
              return File.basename(path) unless File.exist?(metadata_path)

              metadata = JSON.parse(File.read(metadata_path))
              metadata['name'] || File.basename(path)
            rescue StandardError
              File.basename(path)
            end

            def check_spec_structure(path, issues, warnings)
              spec_dir = File.join(path, 'spec')
              return unless File.directory?(spec_dir)

              spec_helper = File.join(spec_dir, 'spec_helper.rb')
              unless File.exist?(spec_helper)
                issues << { type: 'missing_file', file: 'spec/spec_helper.rb', message: 'spec_helper.rb is required' }
              end

              classes_dir = File.join(spec_dir, 'classes')
              return if File.directory?(classes_dir)

              warnings << { type: 'missing_dir', dir: 'spec/classes', message: 'No class tests found' }
            end

            def check_ci_config(path, warnings)
              github_workflows = File.join(path, '.github', 'workflows')
              return if File.directory?(github_workflows) && Dir.glob(File.join(github_workflows, '*.yml')).any?

              gitlab_ci = File.join(path, '.gitlab-ci.yml')
              travis = File.join(path, '.travis.yml')

              return if File.exist?(gitlab_ci) || File.exist?(travis)

              warnings << { type: 'missing_ci',
                            message: 'No CI configuration found (GitHub Actions, GitLab CI, or Travis)' }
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
