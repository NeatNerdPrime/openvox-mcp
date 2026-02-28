# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Renderers
        # P6: Default renderer — annotated text with line context,
        # suggestions, reference URIs, and waiver on multi-file errors.
        class AnnotatedText < Base
          def render(check_result)
            lines = []
            lines << header(check_result)
            lines << ''

            if check_result.valid?
              lines << "No issues found in #{check_result.file_path}"
            else
              check_result.entries.each do |entry|
                lines.concat(render_entry(entry))
                lines << ''
              end
            end

            lines << ''
            lines << summary(check_result)
            lines.join("\n")
          end

          def render_pipeline(pipeline_result)
            lines = []
            lines << '# Pipeline Results'
            lines << ''
            lines << "Status: #{pipeline_result.overall_status.upcase}"
            lines << "Duration: #{format('%.2f', pipeline_result.duration)}s"
            lines << ''

            pipeline_result.results_by_level.each do |level, result|
              status = result.valid? ? 'PASS' : 'FAIL'
              lines << "## Level #{level}: #{result.check_name} [#{status}]"
              lines << ''

              unless result.valid?
                result.errors.first(5).each do |entry|
                  lines.concat(render_entry(entry))
                  lines << ''
                end

                remaining = result.error_count - 5
                lines << "  ... and #{remaining} more errors" if remaining.positive?
              end
            end

            lines << ''
            lines << pipeline_summary(pipeline_result)

            # Embed mermaid pipeline flow graph
            lines << ''
            lines.concat(pipeline_mermaid(pipeline_result))

            lines.join("\n")
          end

          private

          def header(check_result)
            "# #{check_result.check_name} — #{check_result.file_path}"
          end

          def render_entry(entry)
            lines = []
            prefix = severity_indicator(entry.severity)
            location = entry.location.empty? ? '' : " (#{entry.location})"

            lines << "  [#{prefix}]#{location}: #{entry.message}"

            if entry.respond_to?(:check_name) && entry.check_name
              lines << "    Check: #{entry.check_name}"
            end

            if entry.suggestion
              lines << "    Suggestion: #{entry.suggestion}"
            end

            if entry.reference_uri
              lines << "    Reference: #{entry.reference_uri}"
            end

            # P6c: Multi-file waiver
            if entry.respond_to?(:multi_file?) && entry.multi_file?
              lines << ''
              lines << '    Secondary locations:'
              entry.secondary_locations.each do |loc|
                role = loc.role ? " (#{loc.role})" : ''
                lines << "      - #{loc.file}:#{loc.line}#{role}"
              end

              if entry.waiver_text
                lines << ''
                lines << "    Advisory: #{entry.waiver_text}"
              end
            end

            lines
          end

          def summary(check_result)
            parts = []
            parts << "#{check_result.error_count} error(s)" if check_result.error_count.positive?
            parts << "#{check_result.warning_count} warning(s)" if check_result.warning_count.positive?

            if parts.empty?
              'Result: PASS'
            else
              "Result: #{parts.join(', ')}"
            end
          end

          def pipeline_summary(pipeline_result)
            passed = pipeline_result.passed_levels.size
            failed = pipeline_result.failed_levels.size
            total = passed + failed
            "Summary: #{passed}/#{total} levels passed, " \
              "#{pipeline_result.total_errors} error(s), " \
              "#{pipeline_result.total_warnings} warning(s)"
          end

          def pipeline_mermaid(pipeline_result)
            lines = []
            lines << '```mermaid'
            lines << 'flowchart LR'

            pipeline_result.results_by_level.each do |level, result|
              status = result.valid? ? 'pass' : 'fail'
              style = result.valid? ? 'fill:#9f9' : 'fill:#f99'
              lines << "  L#{level}[\"Level #{level}: #{result.check_name}\"]"
              lines << "  style L#{level} #{style}"
            end

            levels = pipeline_result.results_by_level.keys.sort
            levels.each_cons(2) do |a, b|
              lines << "  L#{a} --> L#{b}"
            end

            lines << '```'
            lines
          end
        end
      end
    end
  end
end
