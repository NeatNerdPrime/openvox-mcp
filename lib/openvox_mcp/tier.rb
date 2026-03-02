# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # Tier classification for projects.
  # Tier 1: OpenVox core - mandatory enforcement
  # Tier 2: Voxpupuli - mandatory enforcement (peer recommendation)
  # Tier 3: Self-hosted/third-party - advisory only
  module Tier
    TIER_1 = :core      # OpenVox core projects
    TIER_2 = :community # Voxpupuli community modules
    TIER_3 = :external  # Self-hosted, personal forks, third-party

    # Organizations that map to Tier 1
    TIER_1_ORGS = %w[
      OpenVoxProject
      openvoxproject
    ].freeze

    # Organizations that map to Tier 2
    TIER_2_ORGS = %w[
      voxpupuli
      Voxpupuli
    ].freeze

    # Protected organizations - AI cannot create repos here (E3)
    PROTECTED_ORGS = (TIER_1_ORGS + TIER_2_ORGS).freeze

    class << self
      # Determine the tier for a given repository path or remote URL
      def classify(repo_path_or_url)
        return TIER_3 unless repo_path_or_url

        org = extract_org(repo_path_or_url)
        return TIER_3 unless org

        if TIER_1_ORGS.include?(org)
          TIER_1
        elsif TIER_2_ORGS.include?(org)
          TIER_2
        else
          TIER_3
        end
      end

      # Check if enforcement is mandatory for this tier
      def mandatory?(tier)
        [TIER_1, TIER_2].include?(tier)
      end

      # Check if organization is protected (no AI repo creation)
      def protected_org?(org_name)
        PROTECTED_ORGS.any? { |org| org.casecmp?(org_name) }
      end

      # Human-readable tier name
      def name(tier)
        case tier
        when TIER_1 then 'Tier 1 (OpenVox Core)'
        when TIER_2 then 'Tier 2 (Voxpupuli Community)'
        when TIER_3 then 'Tier 3 (External/Self-hosted)'
        else 'Unknown'
        end
      end

      private

      def extract_org(input)
        # Try to extract org from GitHub/GitLab URL
        if input.include?('github.com') || input.include?('gitlab.com')
          # https://github.com/org/repo or git@github.com:org/repo
          match = input.match(%r{[:/]([^/]+)/[^/]+(?:\.git)?$})
          return match[1] if match
        end

        # Try to extract from local path structure
        # e.g., ~/git/Community/OpenVoxProject/repo
        parts = input.split('/')
        openvox_idx = parts.index { |part| TIER_1_ORGS.include?(part) }
        return parts[openvox_idx] if openvox_idx

        voxpupuli_idx = parts.index { |part| TIER_2_ORGS.include?(part) }
        return parts[voxpupuli_idx] if voxpupuli_idx

        nil
      end
    end
  end
end
