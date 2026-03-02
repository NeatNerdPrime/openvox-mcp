# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # Protected files list (E1).
  # AI tools can read but not modify these governance-critical files.
  module ProtectedFiles
    # Core governance files (always protected)
    GOVERNANCE_FILES = %w[
      LICENSE
      LICENSE.md
      LICENSE.txt
      CODEOWNERS
      OWNERS
      GOVERNANCE.md
      AI_POLICY.md
      DCO
      SECURITY.md
    ].freeze

    # AI-specific files — append-only via MCP tools
    APPEND_ONLY_FILES = %w[
      .ai-provenance.yml
    ].freeze

    # AI-specific files — fully protected from AI modification
    AI_FILES = %w[
      .ai-waiver.yml
      .ai-policy-override.yml
    ].freeze

    # Lock files and dependency manifests
    LOCK_FILES = %w[
      Gemfile.lock
      package-lock.json
      yarn.lock
      Pipfile.lock
      poetry.lock
      Cargo.lock
      go.sum
    ].freeze

    # License directory
    LICENSE_PATTERNS = %w[
      LICENSES/**
    ].freeze

    # MCP configuration
    CONFIG_FILES = %w[
      .openvox-mcp.yml
    ].freeze

    # All protected files (exact matches)
    PROTECTED_EXACT = (
      GOVERNANCE_FILES +
      APPEND_ONLY_FILES +
      AI_FILES +
      LOCK_FILES +
      CONFIG_FILES
    ).freeze

    # All protected patterns (glob-style)
    PROTECTED_PATTERNS = LICENSE_PATTERNS.freeze

    class << self
      # Check if a file is protected (read-only for AI)
      def protected?(path)
        return false unless path

        filename = File.basename(path)
        relative_path = relative_to_repo(path)

        # Check exact filename match
        return true if PROTECTED_EXACT.include?(filename)

        # Check pattern match
        return true if PROTECTED_PATTERNS.any? { |pat| matches_pattern?(relative_path, pat) }

        # Check custom protected files from policy override
        return true if custom_protected?(relative_path)

        false
      end

      # Check if a file is append-only (writable only via specific MCP tools)
      def append_only?(path)
        return false unless path

        filename = File.basename(path)
        APPEND_ONLY_FILES.include?(filename)
      end

      # Get the protection reason for a file
      def protection_reason(path)
        return nil unless protected?(path)

        filename = File.basename(path)
        relative_path = relative_to_repo(path)

        return 'Governance-critical file' if GOVERNANCE_FILES.include?(filename)
        return 'AI provenance file — append-only via record_provenance tool' if APPEND_ONLY_FILES.include?(filename)
        return 'AI provenance/policy file' if AI_FILES.include?(filename)
        return 'Dependency lock file' if LOCK_FILES.include?(filename)
        return 'License directory' if LICENSE_PATTERNS.any? { |pat| matches_pattern?(relative_path, pat) }
        return 'MCP configuration' if CONFIG_FILES.include?(filename)
        return 'Custom protected file' if custom_protected?(relative_path)

        'Protected file'
      end

      # Filter a list of paths, returning protected ones
      def filter_protected(paths)
        paths.select { |path| protected?(path) }
      end

      # Validate that a modification is allowed
      def modification_allowed?(path)
        !protected?(path) && !DenyList.denied?(path)
      end

      # Get all protected files in a directory
      def list_protected(directory)
        protected = []

        # Check for exact match files
        PROTECTED_EXACT.each do |filename|
          full_path = File.join(directory, filename)
          protected << full_path if File.exist?(full_path)
        end

        # Check for pattern matches (LICENSES directory)
        PROTECTED_PATTERNS.each do |pattern|
          Dir.glob(File.join(directory, pattern)).each do |path|
            protected << path if File.exist?(path)
          end
        end

        protected.uniq
      end

      private

      def relative_to_repo(path)
        # Try to make path relative to repo root
        # This is a simplified version - in practice would detect repo root
        path.sub(%r{^.*/}, '')
      end

      def matches_pattern?(path, pattern)
        regex_str = pattern
                    .gsub('.', '\\.')
                    .gsub('**', '.*')
                    .gsub('*', '[^/]*')

        path.match?(Regexp.new("^#{regex_str}$"))
      end

      def custom_protected?(_path)
        # Hook for custom protected files from .ai-policy-override.yml
        # This would be loaded from configuration in practice
        false
      end
    end
  end
end
