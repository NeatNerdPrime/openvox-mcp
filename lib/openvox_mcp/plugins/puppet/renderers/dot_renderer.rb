# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Renderers
        # Graphviz DOT renderer for error relationship and pipeline flow graphs.
        class DotRenderer < Base
          def render(check_result)
            lines = []
            lines << 'digraph check_result {'
            lines << '  rankdir=TB;'
            lines << '  node [shape=box, style=filled];'
            lines << ''

            # File node
            file_id = sanitize_id(check_result.file_path)
            lines << "  #{file_id} [label=\"#{escape(check_result.file_path)}\", fillcolor=\"#e8e8e8\"];"
            lines << ''

            check_result.entries.each_with_index do |entry, idx|
              node_id = "entry_#{idx}"
              color = severity_color(entry.severity)
              label = "#{severity_indicator(entry.severity)}\\n#{escape(entry.message)}"
              lines << "  #{node_id} [label=\"#{label}\", fillcolor=\"#{color}\"];"
              lines << "  #{file_id} -> #{node_id};"

              # Multi-file secondary locations
              next unless entry.respond_to?(:multi_file?) && entry.multi_file?

              entry.secondary_locations.each_with_index do |loc, sidx|
                sec_id = "sec_#{idx}_#{sidx}"
                sec_label = "#{escape(loc.file)}:#{loc.line}"
                lines << "  #{sec_id} [label=\"#{sec_label}\", fillcolor=\"#ffffcc\"];"
                lines << "  #{node_id} -> #{sec_id} [style=dashed];"
              end
            end

            lines << '}'
            lines.join("\n")
          end

          def render_pipeline(pipeline_result)
            lines = []
            lines << 'digraph pipeline {'
            lines << '  rankdir=LR;'
            lines << '  node [shape=box, style=filled];'
            lines << ''

            pipeline_result.results_by_level.each do |level, result|
              node_id = "level_#{level}"
              color = result.valid? ? '#ccffcc' : '#ffcccc'
              status = result.valid? ? 'PASS' : 'FAIL'
              label = "Level #{level}\\n#{result.check_name}\\n[#{status}]"
              lines << "  #{node_id} [label=\"#{label}\", fillcolor=\"#{color}\"];"
            end

            lines << ''
            levels = pipeline_result.results_by_level.keys.sort
            levels.each_cons(2) do |a, b|
              lines << "  level_#{a} -> level_#{b};"
            end

            lines << '}'
            lines.join("\n")
          end

          private

          def severity_color(severity)
            case severity
            when :error   then '#ffcccc'
            when :warning then '#ffffcc'
            when :info    then '#ccccff'
            else '#e8e8e8'
            end
          end

          def sanitize_id(str)
            str.gsub(/[^a-zA-Z0-9_]/, '_')
          end

          def escape(str)
            str.to_s.gsub('"', '\\"').gsub("\n", '\\n')
          end
        end
      end
    end
  end
end
