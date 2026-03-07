# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Generate a properly formatted AI disclosure trailer.
    module FormatTrailer
      class << self
        def call(type:, tool:, provider:, email: nil)
          return invalid_type_error(type) unless Trailers::AI_TRAILERS.key?(type)

          tool_name, version = extract_tool_and_version(tool)
          trailer = generate(type, tool_name, version, provider, email)

          build_success_response(trailer, type, tool_name, version, provider)
        end

        private

        def invalid_type_error(type)
          ResponseHelper.finding(
            'Invalid trailer type',
            { provided: type, valid_types: Trailers::AI_TRAILERS.keys }
          )
        end

        def extract_tool_and_version(tool)
          tool_parts = tool.strip.split(/\s+/)
          if tool_parts.size >= 2 && tool_parts.last.match?(/\d/)
            version = tool_parts.pop
            [tool_parts.join(' '), version]
          else
            [tool, 'unknown']
          end
        end

        def generate(type, tool_name, version, provider, email)
          Trailers.generate_trailer(
            type, tool: tool_name, version: version,
                  provider: provider, email: email
          )
        end

        def build_success_response(trailer, type, tool_name, version, provider)
          ResponseHelper.success(
            'Trailer formatted successfully',
            {
              trailer: trailer, type: type,
              description: Trailers::AI_TRAILERS[type],
              components: {
                tool: tool_name, version: version, provider: provider,
                email: Trailers.send(:default_email_for_provider, provider)
              },
              usage: 'Add this line to your commit message trailers section'
            }
          )
        end
      end
    end
  end
end
