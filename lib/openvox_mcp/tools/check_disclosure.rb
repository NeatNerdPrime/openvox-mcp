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

          disclosures, format_issues = parse_disclosures(ai_trailers)

          build_disclosure_response(disclosures, format_issues)
        end

        private

        def parse_disclosures(ai_trailers)
          disclosures = []
          format_issues = []

          ai_trailers.each do |type, values|
            values.each do |value|
              classify_trailer(type, value, disclosures, format_issues)
            end
          end

          [disclosures, format_issues]
        end

        def classify_trailer(type, value, disclosures, format_issues)
          parsed = Trailers.parse_ai_trailer(value)
          if parsed
            disclosures << build_valid_disclosure(type, parsed, value)
          else
            format_issues << { type: type, value: value, expected_format: 'Tool Name Version (Provider) <email>' }
            disclosures << { type: type, raw: value, valid: false }
          end
        end

        def build_valid_disclosure(type, parsed, value)
          {
            type: type, description: Trailers::AI_TRAILERS[type],
            tool: parsed[:tool], version: parsed[:version],
            provider: parsed[:provider], email: parsed[:email],
            raw: value, valid: true
          }
        end

        def build_disclosure_response(disclosures, format_issues)
          has_disclosure = !disclosures.empty?
          all_valid = format_issues.empty?

          response_data = {
            has_disclosure: has_disclosure,
            disclosure_count: disclosures.size,
            all_formats_valid: all_valid,
            disclosures: disclosures
          }
          response_data[:format_issues] = format_issues unless format_issues.empty?

          disclosure_response_message(has_disclosure, all_valid, response_data)
        end

        def disclosure_response_message(has_disclosure, all_valid, response_data)
          if has_disclosure && all_valid
            ResponseHelper.success('AI disclosure found and valid', response_data)
          elsif has_disclosure
            ResponseHelper.finding('AI disclosure found but format issues detected', response_data)
          else
            ResponseHelper.success('No AI disclosure trailers found', response_data)
          end
        end
      end
    end
  end
end
