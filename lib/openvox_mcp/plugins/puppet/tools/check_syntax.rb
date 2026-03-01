# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Level 1: Puppet parser syntax validation.
        #
        # Uses `puppet parser validate` with optional --strict flag (Issue #4).
        # Checks PuppetPresence before running.
        module CheckSyntax
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_syntax',
                description: 'Check Puppet manifest syntax (Level 1: parser validation with optional strict mode)',
                input_schema: {
                  type: 'object',
                  properties: {
                    **BaseCheck::COMMON_PROPERTIES,
                    strict: {
                      type: 'string',
                      enum: %w[off warning error],
                      description: 'Strict mode level (Issue #4: merged into check_syntax)',
                      default: 'off'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              ensure_puppet!

              with_file_or_content(args, extension: '.pp') do |path|
                check(path, args)
              end
            rescue PuppetPresence::PuppetNotFoundError => e
              error_response(e.message)
            end

            private

            def check(path, args)
              strict = args['strict'] || 'off'
              cmd = build_command(path, strict)
              output, exit_code = run_command(cmd)

              result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'check_syntax'
              )

              if exit_code.zero?
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: 'Syntax is valid',
                  file: path,
                  check_name: 'puppet_parser'
                ))
              else
                parse_errors(output, path).each { |e| result.add(e) }
              end

              render_result(result, args)
            end

            def build_command(path, strict)
              cmd = [PuppetPresence.puppet_command, 'parser', 'validate']
              cmd << "--strict=#{strict}" unless strict == 'off'
              cmd << Shellwords.escape(path)
              cmd.join(' ')
            end

            def parse_errors(output, path)
              errors = []
              output.each_line do |line|
                next if line.strip.empty?

                if line =~ /Error:\s*(.+?)\s+at\s+.+:(\d+):?(\d+)?/
                  errors << ErrorModel::CheckError.new(
                    severity: :error,
                    message: ::Regexp.last_match(1).strip,
                    file: path,
                    line: ::Regexp.last_match(2).to_i,
                    column: ::Regexp.last_match(3)&.to_i,
                    check_name: 'puppet_parser',
                    reference_uri: 'https://www.puppet.com/docs/puppet/latest/lang_summary.html'
                  )
                elsif line =~ /Error:\s*(.+)/
                  errors << ErrorModel::CheckError.new(
                    severity: :error,
                    message: ::Regexp.last_match(1).strip,
                    file: path,
                    check_name: 'puppet_parser'
                  )
                elsif line =~ /Warning:\s*(.+)/
                  errors << ErrorModel::CheckError.new(
                    severity: :warning,
                    message: ::Regexp.last_match(1).strip,
                    file: path,
                    check_name: 'puppet_parser'
                  )
                end
              end
              errors
            end
          end
        end
      end
    end
  end
end
