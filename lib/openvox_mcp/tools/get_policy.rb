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

          if area == 'ALL'
            return ResponseHelper.success(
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

          policy_area = Policy.area(area)
          if policy_area
            ResponseHelper.success(
              "Policy area #{area} retrieved",
              {
                version: Policy::VERSION,
                area_code: area,
                area: policy_area
              }
            )
          else
            ResponseHelper.error(
              "Unknown policy area: #{area}",
              {
                valid_areas: Policy.areas.keys,
                hint: "Use 'all' for full policy or A-I for specific areas"
              }
            )
          end
        end
      end
    end
  end
end
