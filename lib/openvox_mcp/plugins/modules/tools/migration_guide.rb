# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Modules
      module Tools
        # Provides migration guidance for Puppet modules
        module MigrationGuide
          class << self
            def register(server)
              server.register_tool(
                name: 'modules/migration_guide',
                description: 'Get migration guidance for Puppet modules (to Voxpupuli or OpenVox)',
                input_schema: migration_guide_schema
              ) do |args|
                call(args)
              end
            end

            def migration_guide_schema
              {
                type: 'object',
                properties: {
                  path: { type: 'string', description: 'Path to the module to analyze' },
                  target: {
                    type: 'string', enum: %w[voxpupuli openvox],
                    description: 'Migration target organization', default: 'voxpupuli'
                  },
                  check_license: {
                    type: 'boolean', description: 'Check license compatibility', default: true
                  }
                },
                required: ['path']
              }
            end

            def call(args)
              path = args['path']
              target = args['target'] || 'voxpupuli'
              check_license = args['check_license'] != false

              return error_response("Not a directory: #{path}") unless File.directory?(path)

              analyze_migration(path, target, check_license)
            end

            private

            def analyze_migration(path, target, check_license)
              issues = []
              warnings = []
              recommendations = []

              metadata = read_metadata(path)
              unless metadata
                issues << { category: 'metadata', message: 'No valid metadata.json found' }
                return migration_result(path, target, issues, warnings, recommendations, nil)
              end

              # Check license compatibility
              check_license_compatibility(metadata, target, issues, warnings) if check_license

              # Check metadata fields
              check_metadata_requirements(metadata, target, issues, warnings, recommendations)

              # Check dependencies
              check_dependencies(metadata, target, issues, warnings)

              # Check file structure
              check_file_structure(path, target, warnings, recommendations)

              # Generate specific recommendations
              generate_recommendations(path, metadata, target, recommendations)

              migration_result(path, target, issues, warnings, recommendations, metadata)
            end

            def read_metadata(path)
              metadata_path = File.join(path, 'metadata.json')
              return nil unless File.exist?(metadata_path)

              JSON.parse(File.read(metadata_path))
            rescue JSON::ParserError
              nil
            end

            def check_license_compatibility(metadata, target, issues, warnings)
              license = metadata['license']
              return unless license

              case target
              when 'voxpupuli'
                check_voxpupuli_license(license, issues, warnings)
              when 'openvox'
                check_openvox_license(license, issues)
              end
            end

            def check_voxpupuli_license(license, issues, warnings)
              return if %w[Apache-2.0 MIT BSD-2-Clause BSD-3-Clause].include?(license)

              if license == 'GPL-3.0-only'
                warnings << {
                  category: 'license',
                  message: 'GPL-3.0-only is compatible but Voxpupuli prefers Apache-2.0'
                }
              else
                issues << {
                  category: 'license',
                  message: "License '#{license}' may not be compatible with Voxpupuli standards"
                }
              end
            end

            def check_openvox_license(license, issues)
              return if %w[GPL-3.0-only MIT Apache-2.0 BSD-2-Clause BSD-3-Clause ISC].include?(license)

              issues << {
                category: 'license',
                message: "License '#{license}' is not compatible with OpenVox (GPL-3.0-only)"
              }
            end

            def check_metadata_requirements(metadata, target, _issues, warnings, recommendations)
              check_module_namespace(metadata, target, recommendations)
              check_source_url(metadata, target, recommendations)
              check_recommended_metadata_fields(metadata, warnings)
            end

            def check_module_namespace(metadata, target, recommendations)
              name = metadata['name']
              return unless name

              target_author = target == 'voxpupuli' ? 'puppet' : 'openvox'
              author = name.split('-', 2).first
              return if author == target_author

              recommendations << {
                category: 'metadata', action: 'rename', field: 'name',
                current: name, suggested: name.sub(/^[^-]+-/, "#{target_author}-"),
                message: "Update module name to use #{target_author} namespace"
              }
            end

            def check_source_url(metadata, target, recommendations)
              source = metadata['source']
              return unless source

              target_org = target == 'voxpupuli' ? 'voxpupuli' : 'OpenVoxProject'
              return if source.include?(target_org)

              recommendations << {
                category: 'metadata', action: 'update', field: 'source',
                current: source, message: "Update source URL to #{target_org} repository"
              }
            end

            def check_recommended_metadata_fields(metadata, warnings)
              %w[project_page issues_url].each do |field|
                next if metadata[field]

                warnings << { category: 'metadata', message: "Missing recommended field: #{field}" }
              end
            end

            def check_dependencies(metadata, _target, _issues, warnings)
              deps = metadata['dependencies'] || []

              deps.each do |dep|
                dep_name = dep['name']

                # Check for deprecated dependencies
                if dep_name&.start_with?('puppetlabs-')
                  # Some puppetlabs modules have community alternatives
                  alternatives = {
                    'puppetlabs-concat' => 'Still maintained, acceptable',
                    'puppetlabs-stdlib' => 'Still maintained, acceptable'
                  }

                  unless alternatives[dep_name]
                    warnings << {
                      category: 'dependencies',
                      message: "Dependency #{dep_name} - verify it's still maintained"
                    }
                  end
                end

                # Check for version constraints
                next if dep['version_requirement']

                warnings << {
                  category: 'dependencies',
                  message: "Dependency #{dep_name} has no version constraint"
                }
              end
            end

            def check_file_structure(path, _target, warnings, recommendations)
              check_standard_files(path, recommendations)
              check_ci_configuration(path, recommendations)
              check_test_coverage(path, warnings)
            end

            def check_standard_files(path, recommendations)
              { 'CONTRIBUTING.md' => 'contribution guidelines',
                'CHANGELOG.md' => 'version history' }.each do |file, purpose|
                next if File.exist?(File.join(path, file))

                recommendations << {
                  category: 'files', action: 'add', file: file,
                  message: "Add #{file} with #{purpose}"
                }
              end
            end

            def check_ci_configuration(path, recommendations)
              return if File.directory?(File.join(path, '.github', 'workflows'))

              recommendations << { category: 'ci', action: 'add', message: 'Add GitHub Actions workflows for CI' }
            end

            def check_test_coverage(path, warnings)
              spec_dir = File.join(path, 'spec')
              unless File.directory?(spec_dir)
                warnings << { category: 'testing', message: 'No spec directory found. Tests are required.' }
                return
              end

              spec_count = Dir.glob(File.join(spec_dir, '**', '*_spec.rb')).count
              return unless spec_count < 5

              warnings << {
                category: 'testing',
                message: "Low test coverage (#{spec_count} spec files). Consider adding more tests."
              }
            end

            def generate_recommendations(_path, _metadata, target, recommendations)
              add_ai_policy_recommendations(recommendations)
              add_process_recommendation(target, recommendations)
            end

            def add_ai_policy_recommendations(recommendations)
              recommendations << {
                category: 'ai_policy', action: 'add',
                message: 'Ensure all AI-assisted changes have proper disclosure trailers'
              }
              recommendations << {
                category: 'ai_policy', action: 'review',
                message: 'Human review required for all migration PRs'
              }
            end

            def add_process_recommendation(target, recommendations)
              recommendations << process_contact_info(target)
            end

            def process_contact_info(target)
              if target == 'voxpupuli'
                { category: 'process', action: 'contact',
                  message: 'Contact Voxpupuli PMC to request module adoption',
                  link: 'https://voxpupuli.org/docs/migrate_module/' }
              else
                { category: 'process', action: 'contact',
                  message: 'Open issue in OpenVoxProject to discuss migration',
                  link: 'https://github.com/OpenVoxProject' }
              end
            end

            def migration_result(path, target, issues, warnings, recommendations, metadata)
              can_migrate = issues.empty?

              success_response({
                                 can_migrate: can_migrate,
                                 path: path,
                                 target: target,
                                 module_name: metadata&.dig('name'),
                                 current_version: metadata&.dig('version'),
                                 issues: issues,
                                 warnings: warnings,
                                 recommendations: recommendations,
                                 next_steps: can_migrate ? generate_next_steps(target) : ['Resolve issues first']
                               })
            end

            def generate_next_steps(target)
              case target
              when 'voxpupuli'
                [
                  '1. Contact Voxpupuli PMC via IRC/Slack/GitHub',
                  '2. Fork repository to voxpupuli organization',
                  '3. Update metadata.json with new namespace',
                  '4. Add Voxpupuli standard CI workflows',
                  '5. Submit PR with changes for review',
                  '6. Transfer Forge ownership after merge'
                ]
              when 'openvox'
                [
                  '1. Open discussion issue in OpenVoxProject',
                  '2. Ensure GPL-3.0 license compatibility',
                  '3. Fork/transfer repository',
                  '4. Update metadata and documentation',
                  '5. Add OpenVox CI configuration',
                  '6. Submit for community review'
                ]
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
