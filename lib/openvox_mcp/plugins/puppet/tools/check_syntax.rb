# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Checks Puppet manifest syntax without full linting
        module CheckSyntax
          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_syntax',
                description: 'Check Puppet manifest syntax (parser validation only)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the manifest file'
                    },
                    content: {
                      type: 'string',
                      description: 'Manifest content to check (alternative to path)'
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

              if path
                check_file(path)
              elsif content
                check_content(content)
              else
                error_response('Either path or content is required')
              end
            end

            private

            def check_file(path)
              unless File.exist?(path)
                return error_response("File not found: #{path}")
              end

              # Check file access
              access_check = OpenvoxMCP::ProtectedFiles.modification_allowed?(path, :read)
              unless access_check[:allowed]
                return error_response("Access denied: #{access_check[:reason]}")
              end

              output = `puppet parser validate #{path} 2>&1`
              exit_code = $CHILD_STATUS.exitstatus

              parse_result(output, exit_code, path)
            end

            def check_content(content)
              require 'tempfile'

              Tempfile.create(['manifest', '.pp']) do |f|
                f.write(content)
                f.flush
                check_file(f.path)
              end
            end

            def parse_result(output, exit_code, path)
              if exit_code.zero?
                success_response({
                  valid: true,
                  path: path,
                  message: 'Syntax is valid'
                })
              else
                errors = parse_errors(output)
                error_response_with_details({
                  valid: false,
                  path: path,
                  errors: errors
                })
              end
            end

            def parse_errors(output)
              errors = []
              output.each_line do |line|
                next if line.strip.empty?

                # Parse error format: Error: ... at /path/file.pp:line:column
                if line =~ /Error:\s*(.+?)\s+at\s+.+:(\d+):?(\d+)?/
                  errors << {
                    message: ::Regexp.last_match(1).strip,
                    line: ::Regexp.last_match(2).to_i,
                    column: ::Regexp.last_match(3)&.to_i
                  }
                elsif line =~ /Error:\s*(.+)/
                  errors << { message: ::Regexp.last_match(1).strip }
                end
              end
              errors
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
                  text: JSON.pretty_generate({
                    valid: false,
                    error: message
                  })
                }],
                isError: true
              }
            end

            def error_response_with_details(data)
              {
                content: [{
                  type: 'text',
                  text: JSON.pretty_generate(data)
                }]
              }
            end
          end
        end
      end
    end
  end
end
