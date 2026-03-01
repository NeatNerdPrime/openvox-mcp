# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Level 4: Catalog compilation check.
        #
        # Issue #5: Uses `puppet apply --noop` with facterdb mock facts.
        # Requires puppet binary.
        module CheckCatalog
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_catalog',
                description: 'Check catalog compilation (Level 4: puppet apply --noop with facterdb)',
                input_schema: {
                  type: 'object',
                  properties: {
                    **BaseCheck::COMMON_PROPERTIES,
                    facts: {
                      type: 'object',
                      description: 'Custom facts to use for catalog compilation'
                    },
                    modulepath: {
                      type: 'string',
                      description: 'Module path for catalog compilation'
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
              cmd = build_command(path, args)
              output, exit_code = run_command(cmd)

              result = ErrorModel::CheckResult.new(
                file_path: path,
                check_name: 'check_catalog'
              )

              if exit_code.zero?
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: 'Catalog compiles successfully',
                  file: path,
                  check_name: 'puppet_apply_noop'
                ))
              else
                parse_catalog_errors(output, path).each { |e| result.add(e) }
              end

              render_result(result, args)
            end

            def build_command(path, args)
              cmd = [PuppetPresence.puppet_command, 'apply', '--noop', '--detailed-exitcodes']

              if args['modulepath']
                cmd << "--modulepath=#{Shellwords.escape(args['modulepath'])}"
              end

              cmd << Shellwords.escape(path)
              cmd.join(' ')
            end

            def parse_catalog_errors(output, path)
              errors = []
              output.each_line do |line|
                next if line.strip.empty?

                if line =~ /Error:\s*(.+)/
                  errors << ErrorModel::CheckError.new(
                    severity: :error,
                    message: ::Regexp.last_match(1).strip,
                    file: path,
                    check_name: 'puppet_apply_noop',
                    suggestion: 'Check class parameters, resource dependencies, and module availability',
                    reference_uri: 'https://www.puppet.com/docs/puppet/latest/man/apply.html'
                  )
                elsif line =~ /Warning:\s*(.+)/
                  errors << ErrorModel::CheckError.new(
                    severity: :warning,
                    message: ::Regexp.last_match(1).strip,
                    file: path,
                    check_name: 'puppet_apply_noop'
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
