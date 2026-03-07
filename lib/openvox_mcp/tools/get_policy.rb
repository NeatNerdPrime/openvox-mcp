# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Get AI policy information.
    module GetPolicy
      class << self
        def call(area: 'all')
          area = area.to_s.upcase

          return full_policy_response if area == 'ALL'

          specific_area_response(area)
        end

        private

        def full_policy_response
          ResponseHelper.success(
            'Full AI policy retrieved',
            {
              version: Policy::VERSION,
              principles: Policy::PRINCIPLES,
              areas: Policy.areas,
              license_info: {
                preferred: Policy::PREFERRED_LICENSE,
                accepted: Policy::ACCEPTED_LICENSES,
                rejected: Policy::REJECTED_LICENSES
              }
            }
          )
        end

        def specific_area_response(area)
          policy_area = Policy.area(area)
          return found_area_response(area, policy_area) if policy_area

          ResponseHelper.finding(
            "Unknown policy area: #{area}",
            { valid_areas: Policy.areas.keys, hint: "Use 'all' for full policy or A-I for specific areas" }
          )
        end

        def found_area_response(area, policy_area)
          ResponseHelper.success(
            "Policy area #{area} retrieved",
            { version: Policy::VERSION, area_code: area, area: policy_area }
          )
        end
      end
    end
  end
end
