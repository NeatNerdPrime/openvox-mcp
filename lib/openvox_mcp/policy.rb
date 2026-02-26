# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # AI Policy definitions and access (Areas A-I).
  # This module provides structured access to the governance policy.
  module Policy
    VERSION = '1.0.0-draft'

    # License allowlist (B1)
    PREFERRED_LICENSE = 'GPL-3.0-only'

    ACCEPTED_LICENSES = %w[
      GPL-3.0-only
      GPL-3.0-or-later
      MIT
      Apache-2.0
      BSD-2-Clause
      BSD-3-Clause
      ISC
      CC0-1.0
      MPL-2.0
      LGPL-3.0-only
    ].freeze

    REJECTED_LICENSES = %w[
      BSL-1.1
      SSPL-1.0
      GPL-2.0-only
    ].freeze

    # Policy principles
    PRINCIPLES = [
      'If you contribute, contribute value',
      'No exceptions — when a rule exists, it applies universally',
      'Configurable with sensible defaults',
      'Tiered enforcement — mandatory for core, advisory for self-hosted',
      'The community decides — major decisions go to community vote',
      'Privacy by design — minimize data collection, strip PII by default',
      "Transparency over enforcement — you can't force AI compliance, but you can make everything visible",
      'The hammer principle — the human who uses the tool bears responsibility for the result'
    ].freeze

    class << self
      # Get full policy summary for MCP instructions field
      def instructions_summary
        <<~POLICY
          OpenVox MCP Server — AI Governance Policy v#{VERSION}

          You are interacting with the OpenVox Puppet ecosystem. This server enforces
          AI governance policies. Key requirements:

          ATTRIBUTION (Area A):
          - All AI involvement must be disclosed via commit trailers
          - Valid trailers: AI-Generated-By, AI-Co-Author, AI-Assisted-By, AI-Reviewed-By
          - Format: "Trailer: Tool Version (Provider) <email>"
          - Human review required at Tier 1 and Tier 2

          LICENSE (Area B):
          - DCO sign-off required (Signed-off-by trailer)
          - SPDX headers required on all source files
          - Preferred license: GPL-3.0-only
          - Only GPL-3.0-compatible licenses accepted

          SECURITY (Area D):
          - Never access files matching deny-list patterns (keys, credentials, secrets)
          - Network access limited to allowlisted read-only endpoints
          - Production data is advisory — do not include in outputs

          SCOPE (Area E):
          - Protected files are read-only (LICENSE, GOVERNANCE.md, etc.)
          - Creating repos on OpenVoxProject/Voxpupuli orgs is FORBIDDEN
          - All deletions will be flagged for review

          ACCOUNTABILITY (Area F):
          - The human using the AI tool bears primary responsibility
          - "My AI generated it" is never a valid defense
          - Reviewers bear duty of reasonable diligence

          Use the available tools to validate compliance before submitting contributions.
        POLICY
      end

      # Get policy for a specific area
      def area(code)
        areas[code.to_s.upcase]
      end

      # Get all policy areas
      def areas
        @areas ||= {
          'A' => area_a_attribution,
          'B' => area_b_license,
          'C' => area_c_coding,
          'D' => area_d_security,
          'E' => area_e_scope,
          'F' => area_f_accountability,
          'G' => area_g_data,
          'H' => area_h_consent,
          'I' => area_i_quality
        }
      end

      # Check if a license is allowed
      def license_allowed?(spdx_id)
        ACCEPTED_LICENSES.include?(spdx_id)
      end

      # Check if a license is explicitly rejected
      def license_rejected?(spdx_id)
        REJECTED_LICENSES.include?(spdx_id)
      end

      private

      def area_a_attribution
        {
          name: 'Attribution & Disclosure',
          rules: {
            'A1' => 'Mandatory disclosure, no exceptions. Any AI involvement requires disclosure.',
            'A2' => 'Standardized AI role trailers on every commit.',
            'A3' => 'Mandatory human review at Tier 1 and 2 from a different person.',
            'A4' => 'No threshold — any AI involvement, however trivial, requires disclosure.'
          }
        }
      end

      def area_b_license
        {
          name: 'License Compliance',
          rules: {
            'B1' => 'DCO v1.1 + SPDX headers + license allowlist required.',
            'B2' => 'Four-layer enforcement: instructions, validation tool, human review, CI gate.',
            'B3' => 'AI provenance bibliography in .ai-provenance.yml.',
            'B4' => 'Policies delivered via all three MCP channels.'
          }
        }
      end

      def area_c_coding
        {
          name: 'Coding Standards',
          rules: {
            'C1' => 'voxbox container recommended but not mandated.',
            'C2' => 'Hard gate for new dependencies at Tier 1 and 2.',
            'C3' => 'Level 3 testing — coverage must not decrease.',
            'C4' => 'All standard linters available as validation tools.'
          }
        }
      end

      def area_d_security
        {
          name: 'Security Boundaries',
          rules: {
            'D1' => 'Comprehensive deny-list for sensitive files — AI access blocked.',
            'D2' => 'Read-only allowlisted network endpoints only.',
            'D3' => 'CI/CD modification allowed with mandatory flagging.',
            'D4' => 'Production data read-only advisory with waiver option.'
          }
        }
      end

      def area_e_scope
        {
          name: 'Scope Limitations',
          rules: {
            'E1' => 'Everything modifiable except protected files list.',
            'E2' => 'No additional protected files beyond governance-critical.',
            'E3' => 'Creating repos on protected orgs is FORBIDDEN for AI.',
            'E4' => 'All deletions allowed with flagging.'
          }
        }
      end

      def area_f_accountability
        {
          name: 'Accountability',
          rules: {
            'F1' => 'Asymmetric shared responsibility — submitter bears primary responsibility.',
            'F2' => 'Configurable logging with three levels (A/B/C).',
            'F3' => 'Enhanced incident response process with AI-specific steps.',
            'F4' => "No delegation — 'my AI generated it' is never a defense."
          }
        }
      end

      def area_g_data
        {
          name: 'Data Handling & Privacy',
          rules: {
            'G1' => 'Project-maintained vetted AI provider list.',
            'G2' => 'Unvetted providers allowed with self-assessment.',
            'G3' => 'Privacy by design — PII stripped from logs.',
            'G4' => '30-day retention, operator-only access by default.'
          }
        }
      end

      def area_h_consent
        {
          name: 'Community Consent & Opt-out',
          rules: {
            'H1' => 'Repos can tighten policy or opt out, never weaken.',
            'H2' => 'Both inline and config opt-out markers supported.',
            'H3' => 'Tiered amendment process — minor vs substantive changes.',
            'H4' => 'Standard MR/PR process for disputes, no automatic revert.'
          }
        }
      end

      def area_i_quality
        {
          name: 'Contribution Quality & Anti-Spam',
          rules: {
            'I1' => 'AI contributions must meet at least the same bar as human contributions.',
            'I2' => 'Rate limiting — default 5 AI PRs per week per contributor per repo.',
            'I3' => 'Fully autonomous contributions not accepted at Tier 1 and 2.',
            'I4' => 'Five-point meaningful review definition.'
          }
        }
      end
    end
  end
end
