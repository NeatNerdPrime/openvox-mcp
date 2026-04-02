# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Validate a commit message for AI policy compliance.
    module ValidateCommit
      REMEDIATIONS = {
        'Missing DCO sign-off' => "Add 'Signed-off-by: Name <email>' trailer, or use 'git commit -s'",
        'no AI disclosure trailer' => 'Add an AI disclosure trailer (AI-Co-Author, AI-Assisted-By, etc.)',
        'Human review required' => "Request review and add 'Human-Reviewed-By: Reviewer <email>' trailer",
        'Invalid' => "Use format: 'Tool Version (Provider) <email>'"
      }.freeze

      class << self
        def call(message:, author_email: nil, tier: 'external', stage: 'merge')
          tier_sym = tier.to_sym
          trailers = Trailers.extract_trailers(message)

          issues = collect_issues(message, trailers, tier_sym, author_email, stage)
          warnings = collect_warnings(trailers, tier_sym)
          remediations = build_remediations(issues)

          valid = issues.empty?
          response_data = build_response_data(valid, tier_sym, trailers, author_email)
          response_data[:issues] = issues unless issues.empty?
          response_data[:remediations] = remediations unless remediations.empty?
          response_data[:warnings] = warnings unless warnings.empty?

          return ResponseHelper.success('Commit message is compliant', response_data) if valid

          ResponseHelper.finding('Commit message has compliance issues', response_data)
        end

        private

        def collect_issues(message, trailers, tier_sym, author_email, stage)
          issues = []
          # DCO is mandatory at Tier 1, advisory at Tier 2 and 3
          if Tier.mandatory?(tier_sym) && !Trailers.has_dco_signoff?(trailers)
            issues << 'Missing DCO sign-off (Signed-off-by trailer required)'
          end
          validate_ai_disclosure(issues, message, trailers)
          validate_ai_trailer_formats(issues, trailers)
          validate_human_review(issues, trailers, tier_sym, author_email) if stage == 'merge'
          issues
        end

        def validate_ai_disclosure(issues, message, trailers)
          return unless contains_ai_patterns?(message) && !Trailers.has_ai_disclosure?(trailers)

          issues << 'AI involvement indicated but no AI disclosure trailer found'
        end

        def validate_ai_trailer_formats(issues, trailers)
          Trailers.get_ai_trailers(trailers).each do |type, values|
            # Style 2 (GitHub-native) trailers have no mandated format —
            # they are accepted as-is when they identify an AI tool.
            next if Trailers::GITHUB_NATIVE_AI_TRAILERS.include?(type)

            values.each do |value|
              issues << "Invalid #{type} trailer format: #{value}" unless Trailers.valid_ai_trailer?(value)
            end
          end
        end

        def validate_human_review(issues, trailers, tier_sym, author_email)
          return unless Tier.mandatory?(tier_sym) && Trailers.has_ai_disclosure?(trailers)
          return if Trailers.has_human_review?(trailers, author_email: author_email)

          issues << human_review_message(author_email)
        end

        def human_review_message(author_email)
          if author_email
            'Human review required from a different person (Human-Reviewed-By trailer)'
          else
            'Human review required (Human-Reviewed-By trailer)'
          end
        end

        def collect_warnings(trailers, tier_sym)
          warnings = []
          unless Tier.mandatory?(tier_sym)
            if Trailers.has_ai_disclosure?(trailers) && !Trailers.has_human_review?(trailers)
              warnings << 'Human review recommended for AI-assisted contributions'
            end
            unless Trailers.has_dco_signoff?(trailers)
              warnings << 'DCO sign-off recommended (not yet required by Voxpupuli policy)'
            end
          end
          warnings
        end

        def build_response_data(valid, tier_sym, trailers, author_email)
          {
            valid: valid,
            tier: Tier.name(tier_sym),
            mandatory_enforcement: Tier.mandatory?(tier_sym),
            trailers_found: trailers.keys,
            ai_disclosure_present: Trailers.has_ai_disclosure?(trailers),
            dco_present: Trailers.has_dco_signoff?(trailers),
            human_review_present: Trailers.has_human_review?(trailers, author_email: author_email)
          }
        end

        def build_remediations(issues)
          issues.filter_map { |issue| remediation_for(issue) }
        end

        def remediation_for(issue)
          key = REMEDIATIONS.keys.find { |k| issue.include?(k) }
          return unless key

          { issue: issue, remediation: REMEDIATIONS[key] }
        end

        def contains_ai_patterns?(message)
          ai_patterns = [
            /\bAI\b/i, /\bClaude\b/i, /\bGPT\b/i, /\bGemini\b/i,
            /\bCopilot\b/i, /\bLLM\b/i, /generated/i, /assisted/i
          ]
          ai_patterns.any? { |pattern| message.match?(pattern) }
        end
      end
    end
  end
end
