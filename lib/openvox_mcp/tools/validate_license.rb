# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Validate a license SPDX identifier.
    module ValidateLicense
      class << self
        def call(spdx_id:)
          normalized = spdx_id.strip

          return rejected_response(normalized) if Policy.license_rejected?(normalized)
          return allowed_response(normalized) if Policy.license_allowed?(normalized)

          unknown_response(normalized)
        end

        private

        def rejected_response(normalized)
          ResponseHelper.finding(
            'License is explicitly rejected',
            {
              spdx_id: normalized, allowed: false, status: 'rejected',
              reason: rejection_reason(normalized),
              accepted_licenses: Policy::ACCEPTED_LICENSES,
              remediation: 'Choose a GPL-3.0-compatible license from the allowlist'
            }
          )
        end

        def allowed_response(normalized)
          preferred = normalized == Policy::PREFERRED_LICENSE
          ResponseHelper.success(
            preferred ? 'License is the preferred license' : 'License is accepted',
            {
              spdx_id: normalized, allowed: true,
              status: preferred ? 'preferred' : 'accepted',
              preferred_license: Policy::PREFERRED_LICENSE
            }
          )
        end

        def unknown_response(normalized)
          ResponseHelper.finding(
            'License is not on the allowlist',
            {
              spdx_id: normalized, allowed: false, status: 'unknown',
              note: 'This license may still be compatible — consult maintainers',
              accepted_licenses: Policy::ACCEPTED_LICENSES,
              rejected_licenses: Policy::REJECTED_LICENSES,
              remediation: "Consult maintainers or choose from: #{Policy::ACCEPTED_LICENSES.join(', ')}"
            }
          )
        end

        def rejection_reason(spdx_id)
          case spdx_id
          when 'BSL-1.1'
            'Business Source License is not compatible with open-source principles'
          when 'SSPL-1.0'
            'Server Side Public License has controversial terms'
          when 'GPL-2.0-only'
            'GPL-2.0-only is incompatible with GPL-3.0-only (project license)'
          else
            'License is on the explicit rejection list'
          end
        end
      end
    end
  end
end
