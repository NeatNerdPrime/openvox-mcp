# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Level 3: Style checking.
        #
        # Combines rubocop (for Ruby files: types, providers, facts, functions)
        # + yamllint (for YAML files: hiera data, fixtures).
        # Issue #8: sub-tools combined with --only flag.
        module CheckStyle
          extend BaseCheck

          STYLE_TOOLS = %w[rubocop yamllint].freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_style',
                description: 'Check code style (Level 3: rubocop for Ruby + yamllint for YAML)',
                input_schema: {
                  type: 'object',
                  properties: {
                    **BaseCheck::COMMON_PROPERTIES,
                    only: {
                      type: 'string',
                      enum: STYLE_TOOLS,
                      description: 'Run only a specific style tool (default: all)'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              only = args['only']
              path = args['path'] || '(content)'

              check_result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'check_style'
              )

              run_rubocop(args).each { |e| check_result.add(e) } unless only == 'yamllint'
              run_yamllint(args).each { |e| check_result.add(e) } unless only == 'rubocop'

              render_result(check_result, args)
            end

            private

            def run_rubocop(args)
              path = args['path']
              return [] unless path

              target = if File.directory?(path)
                         path
                       elsif path.end_with?('.rb')
                         path
                       else
                         return []
                       end

              cmd = "rubocop --format json #{Shellwords.escape(target)} 2>&1"
              output, _exit_code = run_command(cmd)
              parse_rubocop_output(output)
            rescue StandardError
              []
            end

            def run_yamllint(args)
              path = args['path']
              return [] unless path

              target = if File.directory?(path)
                         path
                       elsif path.end_with?('.yml', '.yaml')
                         path
                       else
                         return []
                       end

              cmd = "yamllint -f parsable #{Shellwords.escape(target)} 2>&1"
              output, _exit_code = run_command(cmd)
              parse_yamllint_output(output)
            rescue StandardError
              []
            end

            def parse_rubocop_output(output)
              entries = []
              data = JSON.parse(output)

              data.fetch('files', []).each do |file_data|
                file_data.fetch('offenses', []).each do |offense|
                  severity = offense['severity'] == 'error' ? :error : :warning
                  loc = offense['location'] || {}
                  entries << ErrorModel::CheckError.new(
                    severity: severity,
                    message: offense['message'],
                    file: file_data['path'],
                    line: loc['start_line'],
                    column: loc['start_column'],
                    check_name: offense['cop_name'] || 'rubocop',
                    suggestion: offense['correctable'] ? 'Auto-correctable with rubocop -A' : nil,
                    reference_uri: 'https://docs.rubocop.org/'
                  )
                end
              end

              entries
            rescue JSON::ParserError
              []
            end

            def parse_yamllint_output(output)
              entries = []
              output.each_line do |line|
                next if line.strip.empty?

                # parsable format: file:line:col: [level] message
                if line =~ /\A(.+?):(\d+):(\d+):\s+\[(\w+)\]\s+(.+)/
                  severity = ::Regexp.last_match(4) == 'error' ? :error : :warning
                  entries << ErrorModel::CheckError.new(
                    severity: severity,
                    message: ::Regexp.last_match(5).strip,
                    file: ::Regexp.last_match(1),
                    line: ::Regexp.last_match(2).to_i,
                    column: ::Regexp.last_match(3).to_i,
                    check_name: 'yamllint'
                  )
                end
              end
              entries
            end
          end
        end
      end
    end
  end
end
