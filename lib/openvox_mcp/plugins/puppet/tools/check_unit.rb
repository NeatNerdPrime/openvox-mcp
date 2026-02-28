# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Level 5: Unit test execution.
        #
        # Runs `bundle exec rspec spec/` and parses RSpec JSON output.
        module CheckUnit
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_unit',
                description: 'Run unit tests (Level 5: rspec-puppet)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the module directory or specific spec file'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    pattern: {
                      type: 'string',
                      description: 'File pattern to run (e.g., spec/classes/**/*_spec.rb)'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              path = args['path'] || Dir.pwd
              module_dir = File.directory?(path) ? path : File.dirname(path)

              unless File.exist?(File.join(module_dir, 'spec'))
                return error_response("No spec directory found in #{module_dir}")
              end

              check(module_dir, args)
            end

            private

            def check(module_dir, args)
              cmd = build_command(module_dir, args)
              output, exit_code = run_command(cmd)

              result = ErrorModel::CheckResult.new(
                file_path: module_dir,
                check_name: 'check_unit'
              )

              if exit_code.zero?
                stats = parse_rspec_output(output)
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "All #{stats[:example_count]} examples passed",
                  file: module_dir,
                  check_name: 'rspec-puppet'
                ))
              else
                parse_rspec_failures(output, module_dir).each { |e| result.add(e) }
              end

              render_result(result, args)
            end

            def build_command(module_dir, args)
              cmd = ['cd', Shellwords.escape(module_dir), '&&',
                     'bundle', 'exec', 'rspec', '--format', 'json']

              if args['pattern']
                cmd << Shellwords.escape(args['pattern'])
              else
                cmd << 'spec/'
              end

              cmd.join(' ')
            end

            def parse_rspec_output(output)
              data = extract_json(output)
              return { example_count: 0 } unless data

              {
                example_count: data.dig('summary', 'example_count') || 0,
                failure_count: data.dig('summary', 'failure_count') || 0,
                pending_count: data.dig('summary', 'pending_count') || 0
              }
            end

            def parse_rspec_failures(output, module_dir)
              entries = []
              data = extract_json(output)

              if data
                data.fetch('examples', []).each do |example|
                  next unless example['status'] == 'failed'

                  exception = example['exception'] || {}
                  entries << ErrorModel::CheckError.new(
                    severity: :error,
                    message: "#{example['full_description']}: #{exception['message']}",
                    file: example.dig('file_path') || module_dir,
                    line: example.dig('line_number'),
                    check_name: 'rspec-puppet'
                  )
                end
              else
                # Fallback: parse text output
                output.each_line do |line|
                  if line =~ /Failure\/Error|rspec.*failed/i
                    entries << ErrorModel::CheckError.new(
                      severity: :error,
                      message: line.strip,
                      file: module_dir,
                      check_name: 'rspec-puppet'
                    )
                  end
                end
              end

              if entries.empty?
                entries << ErrorModel::CheckError.new(
                  severity: :error,
                  message: 'Unit tests failed (could not parse detailed output)',
                  file: module_dir,
                  check_name: 'rspec-puppet'
                )
              end

              entries
            end

            def extract_json(output)
              # RSpec JSON output may be preceded by other output
              json_start = output.index('{')
              return nil unless json_start

              JSON.parse(output[json_start..])
            rescue JSON::ParserError
              nil
            end
          end
        end
      end
    end
  end
end
