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
          # Validate trailer type
          unless Trailers::AI_TRAILERS.key?(type)
            return ResponseHelper.error(
              'Invalid trailer type',
              {
                provided: type,
                valid_types: Trailers::AI_TRAILERS.keys
              }
            )
          end

          # Extract version from tool if combined (e.g., "Claude Opus 4.6")
          tool_parts = tool.strip.split(/\s+/)
          if tool_parts.size >= 2 && tool_parts.last.match?(/\d/)
            version = tool_parts.pop
            tool_name = tool_parts.join(' ')
          else
            tool_name = tool
            version = 'unknown'
          end

          trailer = Trailers.generate_trailer(
            type,
            tool: tool_name,
            version: version,
            provider: provider,
            email: email
          )

          ResponseHelper.success(
            'Trailer formatted successfully',
            {
              trailer: trailer,
              type: type,
              description: Trailers::AI_TRAILERS[type],
              components: {
                tool: tool_name,
                version: version,
                provider: provider,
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
