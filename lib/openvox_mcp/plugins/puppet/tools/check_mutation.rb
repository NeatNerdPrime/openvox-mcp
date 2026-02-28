# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Level 7: Mutation testing.
        #
        # Scope A: Runs `mutant --use rspec` on Ruby code
        # (types, providers, facts, functions).
        # Parses mutant output for survival rate.
        #
        # NOTE: Mutant uses a custom EULA — free for open-source,
        # commercial for closed-source. See memory/MEMORY.md.
        module CheckMutation
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_mutation',
                description: 'Run mutation testing (Level 7: mutant on Ruby code)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the module directory'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    subject: {
                      type: 'string',
                      description: 'Specific class/module to mutate (e.g., Puppet::Type::MyType)'
                    },
                    changed_only: {
                      type: 'boolean',
                      description: 'Only test changed files (git-based)',
                      default: false
                    },
                    since: {
                      type: 'string',
                      description: 'Git ref for --changed-only comparison (default: HEAD~1)',
                      default: 'HEAD~1'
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

              unless mutant_available?(module_dir)
                return error_response('Mutant gem not found. Add mutant-rspec to Gemfile.')
              end

              check(module_dir, args)
            end

            private

            def mutant_available?(module_dir)
              gemfile = File.join(module_dir, 'Gemfile')
              return false unless File.exist?(gemfile)

              content = File.read(gemfile)
              content.include?('mutant') || content.include?('mutant-rspec')
            end

            def check(module_dir, args)
              cmd = build_command(module_dir, args)
              output, exit_code = run_command(cmd)

              result = ErrorModel::CheckResult.new(
                file_path: module_dir,
                check_name: 'check_mutation'
              )

              stats = parse_mutant_output(output)

              if exit_code.zero?
                result.add(ErrorModel::CheckError.new(
                  severity: :info,
                  message: "Mutation score: #{stats[:score]}% " \
                           "(#{stats[:killed]}/#{stats[:total]} mutants killed)",
                  file: module_dir,
                  check_name: 'mutant'
                ))
              else
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Mutation testing failed: #{stats[:survived]} surviving mutants " \
                           "(score: #{stats[:score]}%)",
                  file: module_dir,
                  check_name: 'mutant',
                  suggestion: 'Add tests to kill surviving mutants. ' \
                              'Run with --subject to narrow scope.'
                ))
              end

              render_result(result, args)
            end

            def build_command(module_dir, args)
              cmd = ['cd', Shellwords.escape(module_dir), '&&',
                     'bundle', 'exec', 'mutant', 'run', '--use', 'rspec']

              if args['subject']
                cmd << "--match=#{Shellwords.escape(args['subject'])}"
              end

              if args['changed_only']
                since = args['since'] || 'HEAD~1'
                cmd << "--since=#{Shellwords.escape(since)}"
              end

              cmd.join(' ')
            end

            def parse_mutant_output(output)
              killed = output.scan(/Kills:\s*(\d+)/).flatten.first&.to_i || 0
              total = output.scan(/Subjects:\s*(\d+)/).flatten.first&.to_i || 0
              survived = output.scan(/Alive:\s*(\d+)/).flatten.first&.to_i || 0

              # Try alternative output format
              if total.zero?
                total = output.scan(/(\d+)\s+mutations?/i).flatten.first&.to_i || 0
                killed = output.scan(/(\d+)\s+killed/i).flatten.first&.to_i || 0
                survived = total - killed
              end

              score = total.positive? ? ((killed.to_f / total) * 100).round(1) : 0.0

              { killed: killed, survived: survived, total: total, score: score }
            end
          end
        end
      end
    end
  end
end
