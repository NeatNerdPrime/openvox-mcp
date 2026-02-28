# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Hiera YAML syntax validation.
        #
        # P5c: Part of the puppet plugin hiera split (dev-time checks).
        # Validates YAML syntax of hiera data files.
        module CheckHieraSyntax
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_hiera_syntax',
                description: 'Validate Hiera data file YAML syntax',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to YAML file or data directory'
                    },
                    content: {
                      type: 'string',
                      description: 'YAML content to validate'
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
                check_name: 'check_hiera_syntax'
              )

              validate_yaml(content, '(content)', result)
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
                check_name: 'check_hiera_syntax'
              )

              files.each do |file|
                content = File.read(file)
                validate_yaml(content, file, result)
              end

              if result.entries.none?(&:error?)
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "#{files.size} file(s) validated successfully",
                  file: path,
                  check_name: 'hiera_yaml_syntax'
                ))
              end

              render_result(result, args)
            end

            def validate_yaml(content, file, result)
              YAML.safe_load(content, permitted_classes: [Symbol])

              # Check for common issues even in valid YAML
              check_common_issues(content, file, result)
            rescue Psych::SyntaxError => e
              result.add(ErrorModel::CheckError.new(
                severity: :error,
                message: e.message,
                file: file,
                line: e.line,
                column: e.column,
                check_name: 'hiera_yaml_syntax',
                suggestion: 'Fix YAML syntax — check for incorrect indentation, missing colons, or unquoted special characters'
              ))
            end

            def check_common_issues(content, file, result)
              content.each_line.with_index(1) do |line, lineno|
                # Tab characters
                if line.include?("\t")
                  result.add(ErrorModel::CheckError.new(
                    severity: :warning,
                    message: 'Tab character found — use spaces for indentation in YAML',
                    file: file,
                    line: lineno,
                    check_name: 'hiera_yaml_style'
                  ))
                end

                # Trailing whitespace
                if line =~ /\S\s+$/
                  result.add(ErrorModel::CheckError.new(
                    severity: :info,
                    message: 'Trailing whitespace',
                    file: file,
                    line: lineno,
                    check_name: 'hiera_yaml_style'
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
