# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Hiera configuration structure validation.
        #
        # P5c: Validates hiera.yaml schema compliance (version 5 format).
        module CheckHieraStructure
          extend BaseCheck

          VALID_HIERA_VERSIONS = [5].freeze
          VALID_BACKENDS = %w[yaml json hocon].freeze
          REQUIRED_KEYS = %w[version hierarchy].freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_hiera_structure',
                description: 'Validate hiera.yaml configuration structure (version 5)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to hiera.yaml file or directory containing it'
                    },
                    content: {
                      type: 'string',
                      description: 'hiera.yaml content to validate'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format]
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              if args['content']
                validate_content(args['content'], args)
              elsif args['path']
                validate_path(args['path'], args)
              else
                error_response('Either path or content is required')
              end
            end

            private

            def validate_content(content, args)
              result = ErrorModel::CheckResult.new(
                file_path: '(content)',
                check_name: 'check_hiera_structure'
              )

              begin
                config = YAML.safe_load(content, permitted_classes: [Symbol])
                validate_structure(config, '(content)', result)
              rescue Psych::SyntaxError => e
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Invalid YAML: #{e.message}",
                  file: '(content)',
                  check_name: 'hiera_structure'
                ))
              end

              render_result(result, args)
            end

            def validate_path(path, args)
              hiera_path = if File.file?(path) && File.basename(path) == 'hiera.yaml'
                             path
                           elsif File.directory?(path)
                             File.join(path, 'hiera.yaml')
                           else
                             path
                           end

              unless File.exist?(hiera_path)
                return error_response("hiera.yaml not found at #{hiera_path}")
              end

              result = ErrorModel::CheckResult.new(
                file_path: hiera_path,
                check_name: 'check_hiera_structure'
              )

              begin
                config = YAML.safe_load_file(hiera_path, permitted_classes: [Symbol])
                validate_structure(config, hiera_path, result)
              rescue Psych::SyntaxError => e
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Invalid YAML: #{e.message}",
                  file: hiera_path,
                  check_name: 'hiera_structure'
                ))
              end

              render_result(result, args)
            end

            def validate_structure(config, file, result)
              unless config.is_a?(Hash)
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: 'hiera.yaml must be a YAML mapping (hash)',
                  file: file,
                  check_name: 'hiera_structure'
                ))
                return
              end

              validate_version(config, file, result)
              validate_defaults(config, file, result)
              validate_hierarchy(config, file, result)

              if result.valid?
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: 'hiera.yaml structure is valid',
                  file: file,
                  check_name: 'hiera_structure'
                ))
              end
            end

            def validate_version(config, file, result)
              version = config['version']

              unless version
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Missing required key 'version'",
                  file: file,
                  check_name: 'hiera_version',
                  suggestion: 'Add version: 5 to hiera.yaml',
                  reference_uri: 'https://www.puppet.com/docs/puppet/latest/hiera_config_yaml_5.html'
                ))
                return
              end

              return if VALID_HIERA_VERSIONS.include?(version)

              result.add(ErrorModel::CheckError.new(
                severity: :error,
                message: "Unsupported hiera version: #{version} (expected: #{VALID_HIERA_VERSIONS.join(', ')})",
                file: file,
                check_name: 'hiera_version',
                suggestion: 'Migrate to hiera.yaml version 5 format'
              ))
            end

            def validate_defaults(config, file, result)
              defaults = config['defaults']
              return unless defaults

              return if defaults.is_a?(Hash)

              result.add(ErrorModel::CheckError.new(
                severity: :error,
                message: "'defaults' must be a mapping",
                file: file,
                check_name: 'hiera_defaults'
              ))
            end

            def validate_hierarchy(config, file, result)
              hierarchy = config['hierarchy']

              unless hierarchy
                result.add(ErrorModel::CheckError.new(
                  severity: :warning,
                  message: "Missing 'hierarchy' key — no data layers defined",
                  file: file,
                  check_name: 'hiera_hierarchy'
                ))
                return
              end

              unless hierarchy.is_a?(Array)
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "'hierarchy' must be an array of layers",
                  file: file,
                  check_name: 'hiera_hierarchy'
                ))
                return
              end

              hierarchy.each_with_index do |layer, idx|
                validate_layer(layer, idx, file, result)
              end
            end

            def validate_layer(layer, index, file, result)
              unless layer.is_a?(Hash)
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Hierarchy layer #{index} must be a mapping",
                  file: file,
                  check_name: 'hiera_layer'
                ))
                return
              end

              unless layer['name']
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Hierarchy layer #{index} is missing required 'name' key",
                  file: file,
                  check_name: 'hiera_layer'
                ))
              end

              return if layer['path'] || layer['paths'] || layer['glob'] || layer['globs'] ||
                        layer['mapped_paths'] || layer['uri'] || layer['uris']

              result.add(ErrorModel::CheckError.new(
                severity: :warning,
                message: "Hierarchy layer '#{layer['name'] || index}' has no data source " \
                         '(path, paths, glob, globs, or mapped_paths)',
                file: file,
                check_name: 'hiera_layer'
              ))
            end
          end
        end
      end
    end
  end
end
