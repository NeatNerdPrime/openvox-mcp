# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Determine the tier classification for a repository.
    module GetTier
      class << self
        def call(repo_path:)
          tier = Tier.classify(repo_path)
          mandatory = Tier.mandatory?(tier)

          response_data = {
            repo_path: repo_path,
            tier: tier.to_s,
            tier_name: Tier.name(tier),
            mandatory_enforcement: mandatory,
            description: tier_description(tier)
          }

          # Check if this would be a protected org
          org = extract_org_name(repo_path)
          if org && Tier.protected_org?(org)
            response_data[:protected_org] = true
            response_data[:org_name] = org
            response_data[:ai_repo_creation_allowed] = false
          end

          ResponseHelper.success('Tier classification determined', response_data)
        end

        private

        def tier_description(tier)
          case tier
          when Tier::TIER_1
            'OpenVox core project — full policy enforcement, mandatory signing and review'
          when Tier::TIER_2
            'Voxpupuli community module — full policy enforcement as peer recommendation'
          when Tier::TIER_3
            'External/self-hosted project — advisory policy, documentation provided'
          else
            'Unknown tier'
          end
        end

        def extract_org_name(repo_path)
          # Try GitHub/GitLab URL
          if repo_path.include?('github.com') || repo_path.include?('gitlab.com')
            match = repo_path.match(%r{[:/]([^/]+)/[^/]+(?:\.git)?$})
            return match[1] if match
          end

          # Try local path
          Tier::TIER_1_ORGS.each do |org|
            return org if repo_path.include?("/#{org}/")
          end
          Tier::TIER_2_ORGS.each do |org|
            return org if repo_path.include?("/#{org}/")
          end

          nil
        end
      end
    end
  end
end
