# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Check AI disclosure trailers in a commit message.
    module CheckDisclosure
      class << self
        def call(message:)
          trailers = Trailers.extract_trailers(message)
          ai_trailers = Trailers.get_ai_trailers(trailers)

          disclosures = []
          format_issues = []

          ai_trailers.each do |type, values|
            values.each do |value|
              parsed = Trailers.parse_ai_trailer(value)
              if parsed
                disclosures << {
                  type: type,
                  description: Trailers::AI_TRAILERS[type],
                  tool: parsed[:tool],
                  version: parsed[:version],
                  provider: parsed[:provider],
                  email: parsed[:email],
                  raw: value,
                  valid: true
                }
              else
                format_issues << {
                  type: type,
                  value: value,
                  expected_format: 'Tool Name Version (Provider) <email>'
                }
                disclosures << {
                  type: type,
                  raw: value,
                  valid: false
                }
              end
            end
          end

          has_disclosure = !disclosures.empty?
          all_valid = format_issues.empty?

          response_data = {
            has_disclosure: has_disclosure,
            disclosure_count: disclosures.size,
            all_formats_valid: all_valid,
            disclosures: disclosures
          }

          response_data[:format_issues] = format_issues unless format_issues.empty?

          if has_disclosure && all_valid
            ResponseHelper.success('AI disclosure found and valid', response_data)
          elsif has_disclosure && !all_valid
            ResponseHelper.error('AI disclosure found but format issues detected', response_data)
          else
            ResponseHelper.success('No AI disclosure trailers found', response_data)
          end
        end
      end
    end
  end
end
