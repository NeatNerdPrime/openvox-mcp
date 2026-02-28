# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Renderers
        # Mermaid renderer for GitHub/GitLab embeddable graphs.
        class MermaidRenderer < Base
          def render(check_result)
            lines = []
            lines << '```mermaid'
            lines << 'flowchart TD'

            # File node
            file_id = sanitize_id(check_result.file_path)
            lines << "  #{file_id}[\"#{escape(check_result.file_path)}\"]"

            check_result.entries.each_with_index do |entry, idx|
              node_id = "E#{idx}"
              label = "#{severity_indicator(entry.severity)}: #{escape(entry.message)}"
              lines << "  #{node_id}[\"#{label}\"]"
              lines << "  #{file_id} --> #{node_id}"

              style = severity_style(entry.severity)
              lines << "  style #{node_id} #{style}"

              next unless entry.respond_to?(:multi_file?) && entry.multi_file?

              entry.secondary_locations.each_with_index do |loc, sidx|
                sec_id = "S#{idx}_#{sidx}"
                sec_label = "#{escape(loc.file)}:#{loc.line}"
                lines << "  #{sec_id}[\"#{sec_label}\"]"
                lines << "  #{node_id} -.-> #{sec_id}"
                lines << "  style #{sec_id} fill:#ffffcc"
              end
            end

            lines << '```'
            lines.join("\n")
          end

          def render_pipeline(pipeline_result)
            lines = []
            lines << '```mermaid'
            lines << 'flowchart LR'

            pipeline_result.results_by_level.each do |level, result|
              node_id = "L#{level}"
              status = result.valid? ? 'PASS' : 'FAIL'
              label = "Level #{level}: #{result.check_name} [#{status}]"
              style = result.valid? ? 'fill:#ccffcc' : 'fill:#ffcccc'
              lines << "  #{node_id}[\"#{label}\"]"
              lines << "  style #{node_id} #{style}"
            end

            levels = pipeline_result.results_by_level.keys.sort
            levels.each_cons(2) do |a, b|
              lines << "  L#{a} --> L#{b}"
            end

            lines << '```'
            lines.join("\n")
          end

          private

          def severity_style(severity)
            case severity
            when :error   then 'fill:#ffcccc'
            when :warning then 'fill:#ffffcc'
            when :info    then 'fill:#ccccff'
            else 'fill:#e8e8e8'
            end
          end

          def sanitize_id(str)
            str.gsub(/[^a-zA-Z0-9_]/, '_')
          end

          def escape(str)
            str.to_s.gsub('"', '#quot;').gsub("\n", ' ')
          end
        end
      end
    end
  end
end
