# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Validates Puppet manifest syntax and style
        module ValidateManifest
          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/validate_manifest',
                description: 'Validate Puppet manifest syntax and style using puppet-lint',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the manifest file or directory'
                    },
                    content: {
                      type: 'string',
                      description: 'Manifest content to validate (alternative to path)'
                    },
                    fix: {
                      type: 'boolean',
                      description: 'Automatically fix issues where possible',
                      default: false
                    },
                    checks: {
                      type: 'array',
                      items: { type: 'string' },
                      description: 'Specific checks to run (default: all)'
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
              fix = args['fix'] || false

              if path
                validate_file(path, fix)
              elsif content
                validate_content(content)
              else
                error_response('Either path or content is required')
              end
            end

            private

            def validate_file(path, fix)
              unless File.exist?(path)
                return error_response("File not found: #{path}")
              end

              # Check file access
              access_check = OpenvoxMCP::ProtectedFiles.modification_allowed?(path, :read)
              unless access_check[:allowed]
                return error_response("Access denied: #{access_check[:reason]}")
              end

              cmd = build_command(path, fix)
              output = `#{cmd} 2>&1`
              exit_code = $CHILD_STATUS.exitstatus

              parse_lint_output(output, exit_code, path)
            end

            def validate_content(content)
              require 'tempfile'

              Tempfile.create(['manifest', '.pp']) do |f|
                f.write(content)
                f.flush
                validate_file(f.path, false)
              end
            end

            def build_command(path, fix)
              cmd = ['puppet-lint']
              cmd << '--fix' if fix
              cmd << '--json'
              cmd << path.to_s
              cmd.join(' ')
            end

            def parse_lint_output(output, exit_code, path)
              issues = []
              warnings = []

              begin
                results = JSON.parse(output)
                results.each do |issue|
                  entry = {
                    line: issue['line'],
                    column: issue['column'],
                    check: issue['check'],
                    message: issue['message']
                  }

                  if issue['kind'] == 'error'
                    issues << entry
                  else
                    warnings << entry
                  end
                end
              rescue JSON::ParserError
                # Fallback for non-JSON output
                output.each_line do |line|
                  if line.include?('ERROR')
                    issues << { message: line.strip }
                  elsif line.include?('WARNING')
                    warnings << { message: line.strip }
                  end
                end
              end

              {
                content: [{
                  type: 'text',
                  text: JSON.pretty_generate({
                    valid: issues.empty?,
                    path: path,
                    issues: issues,
                    warnings: warnings,
                    issue_count: issues.size,
                    warning_count: warnings.size
                  })
                }]
              }
            end

            def error_response(message)
              {
                content: [{
                  type: 'text',
                  text: JSON.pretty_generate({
                    valid: false,
                    error: message
                  })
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
