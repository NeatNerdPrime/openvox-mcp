# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Validate a commit message for AI policy compliance.
    module ValidateCommit
      class << self
        def call(message:, author_email: nil, tier: 'external')
          tier_sym = tier.to_sym
          trailers = Trailers.extract_trailers(message)

          issues = []
          warnings = []

          # Check DCO sign-off (always required)
          issues << 'Missing DCO sign-off (Signed-off-by trailer required)' unless Trailers.has_dco_signoff?(trailers)

          # Check AI disclosure if AI-related content detected
          if contains_ai_patterns?(message) && !Trailers.has_ai_disclosure?(trailers)
            issues << 'AI involvement indicated but no AI disclosure trailer found'
          end

          # Validate AI trailer format if present
          ai_trailers = Trailers.get_ai_trailers(trailers)
          ai_trailers.each do |type, values|
            values.each do |value|
              issues << "Invalid #{type} trailer format: #{value}" unless Trailers.valid_ai_trailer?(value)
            end
          end

          # Check human review for Tier 1 and 2
          if Tier.mandatory?(tier_sym) && Trailers.has_ai_disclosure?(trailers) && !Trailers.has_human_review?(
            trailers, author_email: author_email
          )
            issues << if author_email
                        'Human review required from a different person (Human-Reviewed-By trailer)'
                      else
                        'Human review required (Human-Reviewed-By trailer)'
                      end
          end

          # Advisory warnings for Tier 3
          if !Tier.mandatory?(tier_sym) && Trailers.has_ai_disclosure?(trailers) && !Trailers.has_human_review?(trailers)
            warnings << 'Human review recommended for AI-assisted contributions'
          end

          valid = issues.empty?
          response_data = {
            valid: valid,
            tier: Tier.name(tier_sym),
            mandatory_enforcement: Tier.mandatory?(tier_sym),
            trailers_found: trailers.keys,
            ai_disclosure_present: Trailers.has_ai_disclosure?(trailers),
            dco_present: Trailers.has_dco_signoff?(trailers),
            human_review_present: Trailers.has_human_review?(trailers, author_email: author_email)
          }

          response_data[:issues] = issues unless issues.empty?
          response_data[:warnings] = warnings unless warnings.empty?

          if valid
            ResponseHelper.success('Commit message is compliant', response_data)
          else
            ResponseHelper.error('Commit message has compliance issues', response_data)
          end
        end

        private

        def contains_ai_patterns?(message)
          # Check for common AI-related indicators
          ai_patterns = [
            /\bAI\b/i,
            /\bClaude\b/i,
            /\bGPT\b/i,
            /\bGemini\b/i,
            /\bCopilot\b/i,
            /\bLLM\b/i,
            /generated/i,
            /assisted/i
          ]

          ai_patterns.any? { |pattern| message.match?(pattern) }
        end
      end
    end
  end
end
