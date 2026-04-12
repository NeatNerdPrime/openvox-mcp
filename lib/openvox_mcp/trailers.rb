# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # Git commit trailer handling for AI disclosure (Area A).
  module Trailers
    # Valid AI role trailers — Style 1: dedicated (A2)
    AI_TRAILERS = {
      'AI-Generated-By' => 'AI generated the code with human oversight',
      'AI-Co-Author' => 'AI and human wrote code together',
      'AI-Assisted-By' => 'AI provided suggestions, completions, or guidance',
      'AI-Reviewed-By' => 'AI reviewed human-written code'
    }.freeze

    # GitHub-native trailers accepted as AI disclosure (A2, Style 2).
    # Co-authored-by is recognised when the value identifies an AI tool
    # rather than a human co-author. See design/community-decisions-2026-04-02.md
    # Decision 2 for rationale and copyright note.
    GITHUB_NATIVE_AI_TRAILERS = %w[
      Co-authored-by
    ].freeze

    # Patterns that indicate a Co-authored-by trailer refers to an AI tool
    # rather than a human co-author.
    AI_TOOL_PATTERNS = [
      /\bclaude\b/i, /\bgpt\b/i, /\bgemini\b/i, /\bcopilot\b/i,
      /\bmistral\b/i, /\bllama\b/i, /\bollama\b/i, /\bcodewhisperer\b/i,
      /\banthrop/i, /\bopenai\b/i, /\bnoreply@anthropic/i,
      /\bnoreply@openai/i, /\bnoreply@google/i, /\bnoreply@localhost\b/i,
      /\bAI\b/, /\bself-hosted\b/i
    ].freeze

    # Other required trailers
    DCO_TRAILER = 'Signed-off-by'
    HUMAN_REVIEW_TRAILER = 'Human-Reviewed-By'
    DEPENDENCY_APPROVAL_TRAILER = 'Dependency-Approved-By'
    DATA_POLICY_TRAILER = 'AI-Data-Policy-Acknowledged'

    # Format: Tool Name Version (Provider) <email>
    AI_TRAILER_PATTERN = /\A(?<tool>.+?)\s+(?<version>\S+)\s+\((?<provider>[^)]+)\)\s+<(?<email>[^>]+)>\z/

    class << self
      # Parse an AI trailer value into components
      def parse_ai_trailer(value)
        match = AI_TRAILER_PATTERN.match(value.strip)
        return nil unless match

        {
          tool: match[:tool],
          version: match[:version],
          provider: match[:provider],
          email: match[:email]
        }
      end

      # Format an AI trailer value
      def format_ai_trailer(tool:, version:, provider:, email:)
        "#{tool} #{version} (#{provider}) <#{email}>"
      end

      # Extract all trailers from a commit message
      def extract_trailers(commit_message)
        trailers = {}
        return trailers unless commit_message

        # Trailers are at the end of the commit message, after a blank line
        lines = commit_message.split("\n")
        in_trailer_block = false
        blank_seen = false

        lines.each do |line|
          if line.strip.empty?
            blank_seen = true
            next
          end

          # Trailers start after a blank line and match "Key: Value" format
          in_trailer_block = true if blank_seen && line.match?(/\A[A-Za-z][A-Za-z0-9-]*:\s/)

          next unless in_trailer_block

          match = line.match(/\A([A-Za-z][A-Za-z0-9-]*):\s*(.+)\z/)
          next unless match

          key = match[1]
          value = match[2].strip
          trailers[key] ||= []
          trailers[key] << value
        end

        trailers
      end

      # Check if commit has any AI disclosure trailer (Style 1 or Style 2)
      def has_ai_disclosure?(trailers)
        return true if AI_TRAILERS.keys.any? { |key| trailers.key?(key) }

        github_native_ai_trailer?(trailers)
      end

      # Check if any GitHub-native trailer identifies an AI tool
      def github_native_ai_trailer?(trailers)
        GITHUB_NATIVE_AI_TRAILERS.any? do |key|
          next false unless trailers.key?(key)

          trailers[key].any? { |value| ai_tool_value?(value) }
        end
      end

      # Determine if a trailer value refers to an AI tool rather than a human
      def ai_tool_value?(value)
        AI_TOOL_PATTERNS.any? { |pattern| value.match?(pattern) }
      end

      # Check if commit has DCO sign-off
      def has_dco_signoff?(trailers)
        trailers.key?(DCO_TRAILER)
      end

      # Check if commit has human review (from different person)
      def has_human_review?(trailers, author_email: nil)
        return false unless trailers.key?(HUMAN_REVIEW_TRAILER)
        return true unless author_email

        # Reviewer must be different from author
        trailers[HUMAN_REVIEW_TRAILER].any? do |value|
          !value.downcase.include?(author_email.downcase)
        end
      end

      # Get all AI trailers from a commit (Style 1 and Style 2)
      def get_ai_trailers(trailers)
        result = {}
        AI_TRAILERS.each_key do |key|
          result[key] = trailers[key] if trailers.key?(key)
        end

        # Include GitHub-native trailers that identify AI tools
        GITHUB_NATIVE_AI_TRAILERS.each do |key|
          next unless trailers.key?(key)

          ai_values = trailers[key].select { |v| ai_tool_value?(v) }
          result[key] = ai_values unless ai_values.empty?
        end

        result
      end

      # Validate AI trailer format
      def valid_ai_trailer?(value)
        !parse_ai_trailer(value).nil?
      end

      # Generate a properly formatted AI trailer
      def generate_trailer(type, tool:, version:, provider:, email: nil)
        email ||= default_email_for_provider(provider)
        "#{type}: #{format_ai_trailer(tool: tool, version: version, provider: provider, email: email)}"
      end

      private

      def default_email_for_provider(provider)
        case provider.downcase
        when 'anthropic' then 'noreply@anthropic.com'
        when 'openai' then 'noreply@openai.com'
        when 'google' then 'noreply@google.com'
        when 'mistral' then 'noreply@mistral.ai'
        when 'self-hosted' then 'noreply@localhost'
        else "noreply@#{provider.downcase.gsub(/\s+/, '')}.com"
        end
      end
    end
  end
end
