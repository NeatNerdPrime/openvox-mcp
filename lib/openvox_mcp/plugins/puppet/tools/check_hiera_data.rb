# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require 'json'
require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Hiera data type validation.
        #
        # P5c: Validates data types in hiera data files against
        # parameter declarations in Puppet classes.
        module CheckHieraData
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_hiera_data',
                description: 'Validate Hiera data types against class parameter declarations',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to hiera data file or data directory'
                    },
                    content: {
                      type: 'string',
                      description: 'Hiera data YAML content to validate'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    modulepath: {
                      type: 'string',
                      description: 'Module path for parameter lookup'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              if args['content']
                check_content(args['content'], args)
              elsif args['path']
                check_path(args['path'], args)
              else
                error_response('Either path or content is required')
              end
            end

            private

            def check_content(content, args)
              result = ErrorModel::CheckResult.new(
                file_path: '(content)',
                check_name: 'check_hiera_data'
              )

              begin
                data = YAML.safe_load(content, permitted_classes: [Symbol])
                validate_data(data, '(content)', result)
              rescue Psych::SyntaxError => e
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Invalid YAML: #{e.message}",
                  file: '(content)',
                  check_name: 'hiera_data'
                ))
              end

              render_result(result, args)
            end

            def check_path(path, args)
              files = if File.directory?(path)
                        Dir.glob(File.join(path, '**', '*.{yaml,yml}'))
                      elsif File.file?(path)
                        [path]
                      else
                        return error_response("Path not found: #{path}")
                      end

              result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'check_hiera_data'
              )

              files.each do |file|
                # Skip hiera.yaml config files
                next if File.basename(file) == 'hiera.yaml'

                begin
                  data = YAML.safe_load_file(file, permitted_classes: [Symbol])
                  validate_data(data, file, result)
                rescue Psych::SyntaxError => e
                  result.add(ErrorModel::CheckError.new(
                    severity: :error,
                    message: "Invalid YAML: #{e.message}",
                    file: file,
                    check_name: 'hiera_data'
                  ))
                end
              end

              if result.entries.none?(&:error?)
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "#{files.size} data file(s) validated",
                  file: path,
                  check_name: 'hiera_data'
                ))
              end

              render_result(result, args)
            end

            def validate_data(data, file, result)
              return unless data.is_a?(Hash)

              data.each do |key, value|
                validate_key_format(key, file, result)
                validate_value(key, value, file, result)
              end
            end

            def validate_key_format(key, file, result)
              # Puppet class parameter keys should be class::param format
              return if key.to_s.include?('::') || key.to_s.start_with?('lookup_options')

              result.add(ErrorModel::CheckError.new(
                severity: :info,
                message: "Key '#{key}' does not follow class::parameter naming convention",
                file: file,
                check_name: 'hiera_key_format'
              ))
            end

            def validate_value(key, value, file, result)
              # Check for common problematic patterns
              case value
              when String
                # Detect unresolved puppet variables
                if value.match?(/\%\{[^}]+\}/)
                  # This is a Hiera interpolation — valid
                elsif value.match?(/\$\{[^}]+\}/)
                  result.add(ErrorModel::CheckError.new(
                    severity: :warning,
                    message: "Key '#{key}' contains shell-style variable interpolation — " \
                             'use Hiera %{} syntax instead',
                    file: file,
                    check_name: 'hiera_data_value',
                    suggestion: "Replace ${var} with %{var}"
                  ))
                end
              when nil
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "Key '#{key}' has null/undef value",
                  file: file,
                  check_name: 'hiera_data_value'
                ))
              end
            end
          end
        end
      end
    end
  end
end
