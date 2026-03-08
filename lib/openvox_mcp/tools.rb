# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'tools/validate_commit'
require_relative 'tools/check_disclosure'
require_relative 'tools/check_file_access'
require_relative 'tools/get_policy'
require_relative 'tools/get_tier'
require_relative 'tools/format_trailer'
require_relative 'tools/validate_license'
require_relative 'tools/record_provenance'
require_relative 'tools/generate_api_key'

module OpenvoxMCP
  # Tool implementations for the governance layer.
  module Tools
    # Common response helper
    module ResponseHelper
      def self.success(message, data = {})
        MCP::Tool::Response.new([{
                                  type: 'text',
                                  text: format_response(true, message, data)
                                }])
      end

      def self.finding(message, data = {})
        MCP::Tool::Response.new([{
                                  type: 'text',
                                  text: format_response(false, message, data)
                                }])
      end

      def self.error(message, data = {})
        MCP::Tool::Response.new([{
                                  type: 'text',
                                  text: format_response(false, message, data)
                                }], error: true)
      end

      def self.format_response(success, message, data)
        result = { success: success, message: message }
        result.merge!(data) unless data.empty?
        JSON.generate(result)
      end
    end
  end
end
