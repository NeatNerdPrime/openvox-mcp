# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      module Renderers
        # Abstract base for all renderers.
        #
        # Renderers convert CheckResult and PipelineResult objects into
        # formatted output strings (P6: swappable renderers).
        class Base
          # Render a single CheckResult
          # @param check_result [ErrorModel::CheckResult]
          # @return [String]
          def render(check_result)
            raise NotImplementedError, "#{self.class}#render must be implemented"
          end

          # Render a PipelineResult (multi-level check)
          # @param pipeline_result [ErrorModel::PipelineResult]
          # @return [String]
          def render_pipeline(pipeline_result)
            raise NotImplementedError, "#{self.class}#render_pipeline must be implemented"
          end

          # Renderer name identifier
          def name
            self.class.name.split('::').last.gsub(/Renderer$/, '').downcase
          end

          private

          # Common severity indicator
          def severity_indicator(severity)
            case severity
            when :error   then 'ERROR'
            when :warning then 'WARNING'
            when :info    then 'INFO'
            else severity.to_s.upcase
            end
          end
        end
      end
    end
  end
end
