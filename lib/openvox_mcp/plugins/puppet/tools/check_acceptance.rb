# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Level 6: Acceptance test execution.
        #
        # Runs Beaker (primary) or Litmus (supported, detected).
        # Community consensus: Beaker preferred.
        module CheckAcceptance
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_acceptance',
                description: 'Run acceptance tests (Level 6: Beaker or Litmus)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the module directory'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    framework: {
                      type: 'string',
                      enum: %w[beaker litmus auto],
                      description: 'Testing framework to use (default: auto-detect)',
                      default: 'auto'
                    },
                    nodeset: {
                      type: 'string',
                      description: 'Beaker nodeset to use (e.g., default, centos-9)'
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

              framework = detect_framework(module_dir, args['framework'] || 'auto')
              unless framework
                return error_response('No acceptance test framework detected. ' \
                                      'Install beaker-rspec or litmus.')
              end

              check(module_dir, framework, args)
            end

            private

            def detect_framework(module_dir, preference)
              case preference
              when 'beaker'
                :beaker if beaker_present?(module_dir)
              when 'litmus'
                :litmus if litmus_present?(module_dir)
              else
                if beaker_present?(module_dir)
                  :beaker
                elsif litmus_present?(module_dir)
                  :litmus
                end
              end
            end

            def beaker_present?(module_dir)
              File.exist?(File.join(module_dir, 'spec', 'acceptance')) ||
                gemfile_includes?(module_dir, 'beaker')
            end

            def litmus_present?(module_dir)
              gemfile_includes?(module_dir, 'puppet_litmus')
            end

            def gemfile_includes?(module_dir, gem_name)
              gemfile = File.join(module_dir, 'Gemfile')
              return false unless File.exist?(gemfile)

              File.read(gemfile).include?(gem_name)
            end

            def check(module_dir, framework, args)
              cmd = build_command(module_dir, framework, args)
              output, exit_code = run_command(cmd)

              result = ErrorModel::CheckResult.new(
                file_path: module_dir,
                check_name: "check_acceptance (#{framework})"
              )

              if exit_code.zero?
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "Acceptance tests passed (#{framework})",
                  file: module_dir,
                  check_name: framework.to_s
                ))
              else
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Acceptance tests failed (#{framework}): #{summarize_output(output)}",
                  file: module_dir,
                  check_name: framework.to_s
                ))
              end

              render_result(result, args)
            end

            def build_command(module_dir, framework, args)
              case framework
              when :beaker
                cmd = ['cd', Shellwords.escape(module_dir), '&&',
                       'bundle', 'exec', 'rake', 'beaker']
                if args['nodeset']
                  cmd[-1] = "beaker:#{Shellwords.escape(args['nodeset'])}"
                end
                cmd.join(' ')
              when :litmus
                "cd #{Shellwords.escape(module_dir)} && bundle exec rake litmus:acceptance:localhost"
              end
            end

            def summarize_output(output)
              lines = output.lines
              # Return last meaningful lines
              relevant = lines.last(10).map(&:strip).reject(&:empty?)
              relevant.last(3).join('; ')
            end
          end
        end
      end
    end
  end
end
