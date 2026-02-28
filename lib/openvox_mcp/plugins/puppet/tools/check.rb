# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Meta-tool: Orchestrates multi-level checks.
        #
        # --quick: levels 1-2 (syntax + lint)
        # --full: levels 1-7 (all)
        # --no-mutant: skip level 7
        # --changed-only --since=REF: only changed files
        module Check
          extend BaseCheck

          LEVEL_TOOLS = {
            1 => CheckSyntax,
            2 => CheckLint,
            3 => CheckStyle,
            4 => CheckCatalog,
            5 => CheckUnit,
            6 => CheckAcceptance,
            7 => CheckMutation
          }.freeze

          PRESETS = {
            'quick' => [1, 2],
            'full' => [1, 2, 3, 4, 5, 6, 7]
          }.freeze

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check',
                description: 'Run multi-level validation pipeline (meta-tool)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the file or module directory'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    preset: {
                      type: 'string',
                      enum: %w[quick full],
                      description: 'Preset level selection (default: quick)',
                      default: 'quick'
                    },
                    levels: {
                      type: 'array',
                      items: { type: 'integer', minimum: 1, maximum: 7 },
                      description: 'Specific levels to run (overrides preset)'
                    },
                    no_mutant: {
                      type: 'boolean',
                      description: 'Skip mutation testing (level 7)',
                      default: false
                    },
                    changed_only: {
                      type: 'boolean',
                      description: 'Only check changed files',
                      default: false
                    },
                    since: {
                      type: 'string',
                      description: 'Git ref for --changed-only (default: HEAD~1)',
                      default: 'HEAD~1'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              levels = determine_levels(args)
              pipeline = ErrorModel::PipelineResult.new

              levels.each do |level|
                tool = LEVEL_TOOLS[level]
                next unless tool

                # Run each level, passing through args
                level_args = args.dup
                level_args['changed_only'] = args['changed_only'] if args['changed_only']
                level_args['since'] = args['since'] if args['since']

                begin
                  raw_result = tool.call(level_args)
                  check_result = extract_check_result(raw_result, level)
                  pipeline.add_result(level, check_result)

                  # Stop on first failure for quick feedback
                  break unless check_result.valid?
                rescue StandardError => e
                  error_result = ErrorModel::CheckResult.new(
                    file_path: args['path'] || Dir.pwd,
                    check_name: "level_#{level}"
                  )
                  error_result.add(ErrorModel::CheckError.new(
                    severity: :error,
                    message: "Level #{level} failed: #{e.message}",
                    check_name: "level_#{level}"
                  ))
                  pipeline.add_result(level, error_result)
                  break
                end
              end

              render_pipeline_result(pipeline, args)
            end

            private

            def determine_levels(args)
              levels = if args['levels']
                         args['levels'].sort
                       else
                         preset = args['preset'] || 'quick'
                         PRESETS[preset] || PRESETS['quick']
                       end

              levels -= [7] if args['no_mutant']
              levels
            end

            def extract_check_result(raw_result, level)
              # Raw result is the MCP response hash; extract the check data
              text = raw_result.dig(:content, 0, :text)
              data = JSON.parse(text) if text

              result = ErrorModel::CheckResult.new(
                file_path: data&.fetch('file_path', nil) || '(unknown)',
                check_name: data&.fetch('check_name', nil) || "level_#{level}"
              )

              # Reconstruct errors from serialized data
              (data&.fetch('errors', []) || []).each do |err|
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: err['message'],
                  file: err['file'],
                  line: err['line'],
                  column: err['column'],
                  check_name: err['check_name']
                ))
              end

              (data&.fetch('warnings', []) || []).each do |warn|
                result.add(ErrorModel::CheckError.new(
                  severity: :warning,
                  message: warn['message'],
                  file: warn['file'],
                  line: warn['line'],
                  check_name: warn['check_name']
                ))
              end

              result
            rescue StandardError
              fallback = ErrorModel::CheckResult.new(
                file_path: '(unknown)',
                check_name: "level_#{level}"
              )
              fallback.add(ErrorModel::CheckError.new(
                severity: :info,
                message: 'Level completed (result parsing unavailable)',
                check_name: "level_#{level}"
              ))
              fallback
            end
          end
        end
      end
    end
  end
end
