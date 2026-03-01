# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # P4c, P5a: Migration tool.
        #
        # --version: Version migration guidance (deprecation DB lookup).
        # --from-pdk: PDK migration away (P5a: PDK not supported, migration only).
        module Migrate
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/migrate',
                description: 'Migration guidance for Puppet version upgrades and PDK departure',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to module directory'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    from_version: {
                      type: 'string',
                      description: 'Source Puppet version (e.g., 6, 7)'
                    },
                    to_version: {
                      type: 'string',
                      description: 'Target Puppet version (e.g., 8)'
                    },
                    from_pdk: {
                      type: 'boolean',
                      description: 'Generate PDK migration guidance (P5a)',
                      default: false
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              path = args['path'] || Dir.pwd

              if args['from_pdk']
                migrate_from_pdk(path, args)
              elsif args['from_version'] && args['to_version']
                migrate_version(path, args)
              else
                error_response('Specify either --from-pdk or both --from-version and --to-version')
              end
            end

            private

            def migrate_version(path, args)
              from = args['from_version']
              to = args['to_version']

              result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'migrate'
              )

              # Get deprecations affecting this version range
              deprecations = DeprecationDb.affecting_range(from, to)
              removed = DeprecationDb.removed_in(to)

              if removed.any?
                removed.each do |entry|
                  result.add(ErrorModel::CheckError.new(
                    severity: :error,
                    message: "REMOVED in Puppet #{to}: #{entry[:feature]}",
                    file: path,
                    check_name: 'version_migration',
                    suggestion: entry[:migration],
                    reference_uri: entry[:reference]
                  ))
                end
              end

              deprecations.each do |entry|
                next if removed.include?(entry)

                result.add(ErrorModel::CheckError.new(
                  severity: :warning,
                  message: "Deprecated since Puppet #{entry[:since_version]}: #{entry[:feature]}",
                  file: path,
                  check_name: 'version_migration',
                  suggestion: entry[:migration],
                  reference_uri: entry[:reference]
                ))
              end

              if result.entries.none?(&:error?) && result.entries.none?(&:warning?)
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "No known migration issues from Puppet #{from} to #{to}",
                  file: path,
                  check_name: 'version_migration'
                ))
              end

              # Add version support info
              from_support = VersionSupport.support_label(from)
              to_support = VersionSupport.support_label(to)
              result.add(ErrorModel::CheckError.new(
                severity: :info,
                message: "Version support: #{from} (#{from_support}) → #{to} (#{to_support})",
                file: path,
                check_name: 'version_support'
              ))

              render_result(result, args)
            end

            def migrate_from_pdk(path, args)
              result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'migrate_from_pdk'
              )

              # Check for PDK artifacts
              pdk_artifacts = detect_pdk_artifacts(path)

              if pdk_artifacts.empty?
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: 'No PDK artifacts detected — module may already be PDK-free',
                  file: path,
                  check_name: 'pdk_migration'
                ))
              else
                pdk_artifacts.each do |artifact|
                  result.add(ErrorModel::CheckError.new(
                    severity: :warning,
                    message: "PDK artifact found: #{artifact[:file]}",
                    file: File.join(path, artifact[:file]),
                    check_name: 'pdk_migration',
                    suggestion: artifact[:action]
                  ))
                end
              end

              # General PDK migration steps
              add_pdk_migration_steps(result, path)

              render_result(result, args)
            end

            def detect_pdk_artifacts(path)
              artifacts = []

              # .sync.yml — PDK template sync config
              if File.exist?(File.join(path, '.sync.yml'))
                artifacts << {
                  file: '.sync.yml',
                  action: 'Remove .sync.yml — PDK template sync is no longer needed'
                }
              end

              # .pdkignore
              if File.exist?(File.join(path, '.pdkignore'))
                artifacts << {
                  file: '.pdkignore',
                  action: 'Remove .pdkignore — use .gitignore instead'
                }
              end

              # Check metadata.json for pdk-version
              metadata_path = File.join(path, 'metadata.json')
              if File.exist?(metadata_path)
                metadata = JSON.parse(File.read(metadata_path))
                if metadata['pdk-version']
                  artifacts << {
                    file: 'metadata.json',
                    action: "Remove 'pdk-version' key from metadata.json"
                  }
                end
                if metadata['template-url']
                  artifacts << {
                    file: 'metadata.json',
                    action: "Remove 'template-url' key from metadata.json"
                  }
                end
                if metadata['template-ref']
                  artifacts << {
                    file: 'metadata.json',
                    action: "Remove 'template-ref' key from metadata.json"
                  }
                end
              end

              # .puppet-lint.rc (sometimes PDK-generated)
              pdk_generated_files = %w[
                appveyor.yml
                .project
                .devcontainer
              ]

              pdk_generated_files.each do |file|
                if File.exist?(File.join(path, file))
                  artifacts << {
                    file: file,
                    action: "Review #{file} — may be PDK-generated, remove if unused"
                  }
                end
              end

              artifacts
            rescue StandardError
              []
            end

            def add_pdk_migration_steps(result, path)
              steps = [
                'Replace PDK validate with openvox-mcp puppet/check',
                'Replace PDK test unit with openvox-mcp puppet/check_unit',
                'Replace PDK new class with openvox-mcp puppet/scaffold',
                'Update CI/CD to use openvox-mcp instead of pdk commands',
                'Remove pdk gem from Gemfile if present'
              ]

              steps.each do |step|
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "Migration step: #{step}",
                  file: path,
                  check_name: 'pdk_migration',
                  reference_uri: 'https://github.com/OpenVoxProject/openvox-mcp'
                ))
              end
            end
          end
        end
      end
    end
  end
end
