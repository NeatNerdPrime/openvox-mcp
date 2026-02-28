# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'
require_relative 'base'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Renderers
        # Structured JSON output renderer.
        class JsonRenderer < Base
          def render(check_result)
            JSON.pretty_generate(check_result.to_h)
          end

          def render_pipeline(pipeline_result)
            JSON.pretty_generate(pipeline_result.to_h)
          end
        end
      end
    end
  end
end
