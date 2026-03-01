# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Level 2: Puppet lint validation.
        #
        # Combines puppet-lint + metadata-json-lint (Issue #8: sub-tools
        # combined with --only flag).
        module CheckLint
          extend BaseCheck

          LINT_TOOLS = %w[puppet-lint metadata-json-lint].freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_lint',
                description: 'Check Puppet lint rules (Level 2: puppet-lint + metadata-json-lint)',
                input_schema: {
                  type: 'object',
                  properties: {
                    **BaseCheck::COMMON_PROPERTIES,
                    only: {
                      type: 'string',
                      enum: LINT_TOOLS,
                      description: 'Run only a specific lint tool (default: all)'
                    },
                    fix: {
                      type: 'boolean',
                      description: 'Automatically fix issues where possible',
                      default: false
                    },
                    checks: {
                      type: 'array',
                      items: { type: 'string' },
                      description: 'Specific checks to run (puppet-lint check names)'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              only = args['only']

              results = []
              results.concat(run_puppet_lint(args)) unless only == 'metadata-json-lint'
              results.concat(run_metadata_lint(args)) unless only == 'puppet-lint'

              path = args['path'] || '(content)'
              check_result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'check_lint'
              )
              results.each { |e| check_result.add(e) }

              render_result(check_result, args)
            end

            private

            def run_puppet_lint(args)
              path = args['path']
              content = args['content']

              return [] unless path || content

              if content
                Tempfile.create(['lint', '.pp']) do |f|
                  f.write(content)
                  f.flush
                  run_puppet_lint_on_file(f.path, args)
                end
              else
                return [] unless File.exist?(path)

                run_puppet_lint_on_file(path, args)
              end
            rescue StandardError
              []
            end

            def run_puppet_lint_on_file(path, args)
              cmd = build_puppet_lint_command(path, args)
              output, _exit_code = run_command(cmd)
              parse_puppet_lint_output(output, path)
            end

            def run_metadata_lint(args)
              path = args['path']
              return [] unless path

              metadata_path = if path.end_with?('metadata.json')
                                path
                              else
                                dir = File.directory?(path) ? path : File.dirname(path)
                                File.join(dir, 'metadata.json')
                              end

              return [] unless File.exist?(metadata_path)

              output, _exit_code = run_command("metadata-json-lint #{Shellwords.escape(metadata_path)} 2>&1")
              parse_metadata_lint_output(output, metadata_path)
            rescue StandardError
              []
            end

            def build_puppet_lint_command(path, args)
              cmd = ['puppet-lint', '--json']
              cmd << '--fix' if args['fix']

              if args['checks']
                args['checks'].each { |c| cmd << "--only-checks=#{c}" }
              end

              cmd << Shellwords.escape(path)
              cmd.join(' ')
            end

            def parse_puppet_lint_output(output, path)
              entries = []
              results = JSON.parse(output)
              results.each do |issue|
                severity = issue['kind'] == 'error' ? :error : :warning
                entries << ErrorModel::CheckError.new(
                  severity: severity,
                  message: issue['message'],
                  file: path,
                  line: issue['line'],
                  column: issue['column'],
                  check_name: issue['check'] || 'puppet-lint',
                  reference_uri: 'https://puppet-lint.com/checks/'
                )
              end
              entries
            rescue JSON::ParserError
              parse_puppet_lint_text(output, path)
            end

            def parse_puppet_lint_text(output, path)
              entries = []
              output.each_line do |line|
                next if line.strip.empty?

                severity = line.include?('ERROR') ? :error : :warning
                entries << ErrorModel::CheckError.new(
                  severity: severity,
                  message: line.strip,
                  file: path,
                  check_name: 'puppet-lint'
                )
              end
              entries
            end

            def parse_metadata_lint_output(output, path)
              entries = []
              output.each_line do |line|
                next if line.strip.empty?

                severity = line.include?('Error') ? :error : :warning
                entries << ErrorModel::CheckError.new(
                  severity: severity,
                  message: line.strip,
                  file: path,
                  check_name: 'metadata-json-lint'
                )
              end
              entries
            end
          end
        end
      end
    end
  end
end
