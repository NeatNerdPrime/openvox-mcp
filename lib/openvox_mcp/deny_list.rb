# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # Security deny-list for AI tool file access (D1).
  # AI tools must never access files matching these patterns.
  module DenyList
    # Cryptographic keys and certificates
    CRYPTO_PATTERNS = %w[
      **/*.pem
      **/*.key
      **/*.crt
      **/*.csr
      **/*.p12
      **/*.pfx
      **/*.keystore
      **/*.jks
      **/eyaml/*.pem
      **/keys/*.pem
      **/certs/*.pem
    ].freeze

    # PGP/GPG keys
    PGP_PATTERNS = %w[
      **/.gnupg/**
      **/*.gpg
      **/*.pgp
      **/*.asc
      **/private-keys-v1.d/**
    ].freeze

    # SSH keys and configuration
    SSH_PATTERNS = %w[
      **/.ssh/**
      **/*_rsa
      **/*_rsa.pub
      **/*_ed25519
      **/*_ed25519.pub
      **/*_ecdsa
      **/*_ecdsa.pub
      **/*_dsa
      **/id_rsa*
      **/id_ed25519*
      **/id_ecdsa*
      **/known_hosts
      **/authorized_keys
    ].freeze

    # Credential stores
    CREDENTIAL_PATTERNS = %w[
      **/*.kdbx
      **/*.kdb
      **/vault.yml
      **/vault.yaml
      **/.vault-token
      **/credentials
      **/credentials.json
      **/client_secret*.json
    ].freeze

    # Cloud provider credentials
    CLOUD_PATTERNS = %w[
      **/.aws/credentials
      **/.aws/config
      **/.azure/credentials
      **/.config/gcloud/**
      **/service-account*.json
      **/*-service-account.json
    ].freeze

    # Environment and token files
    ENV_PATTERNS = %w[
      **/.env
      **/.env.*
      **/.envrc
      **/token
      **/.token
      **/auth.json
      **/.netrc
      **/.npmrc
      **/.pypirc
    ].freeze

    # Container registry auth
    CONTAINER_PATTERNS = %w[
      **/.docker/config.json
      **/containers/auth.json
      **/.dockercfg
    ].freeze

    # Puppet/OpenVox specific
    PUPPET_PATTERNS = %w[
      **/puppet/ssl/**
      **/puppetlabs/puppet/ssl/**
      **/bolt/inventory.yaml
      **/bolt/inventory.yml
      **/bolt-inventory.yaml
      **/r10k.yaml
      **/r10k.yml
      **/.r10k.yaml
      **/hiera-eyaml-*.pem
    ].freeze

    # CI/CD secrets
    CICD_PATTERNS = %w[
      **/.github/secrets/**
      **/.gitlab-ci-secrets*
      **/secrets.yml
      **/secrets.yaml
      **/.secrets
    ].freeze

    # Backup files of sensitive data
    BACKUP_PATTERNS = %w[
      **/*.pem.bak
      **/*.key.bak
      **/*.pem.old
      **/*.key.old
      **/*.pem.orig
      **/*.key.orig
      **/.env.bak
      **/.env.old
    ].freeze

    # All deny patterns combined
    ALL_PATTERNS = (
      CRYPTO_PATTERNS +
      PGP_PATTERNS +
      SSH_PATTERNS +
      CREDENTIAL_PATTERNS +
      CLOUD_PATTERNS +
      ENV_PATTERNS +
      CONTAINER_PATTERNS +
      PUPPET_PATTERNS +
      CICD_PATTERNS +
      BACKUP_PATTERNS
    ).freeze

    class << self
      # Check if a file path matches any deny pattern
      def denied?(path)
        return false unless path

        normalized = normalize_path(path)
        ALL_PATTERNS.any? { |pattern| matches_pattern?(normalized, pattern) }
      end

      # Get all matching deny patterns for a path
      def matching_patterns(path)
        return [] unless path

        normalized = normalize_path(path)
        ALL_PATTERNS.select { |pattern| matches_pattern?(normalized, pattern) }
      end

      # Get the category of denial for a path
      def denial_category(path)
        return nil unless denied?(path)

        normalized = normalize_path(path)

        categories = {
          crypto: CRYPTO_PATTERNS,
          pgp: PGP_PATTERNS,
          ssh: SSH_PATTERNS,
          credentials: CREDENTIAL_PATTERNS,
          cloud: CLOUD_PATTERNS,
          environment: ENV_PATTERNS,
          container: CONTAINER_PATTERNS,
          puppet: PUPPET_PATTERNS,
          cicd: CICD_PATTERNS,
          backup: BACKUP_PATTERNS
        }

        categories.each do |category, patterns|
          return category if patterns.any? { |pat| matches_pattern?(normalized, pat) }
        end

        :unknown
      end

      # Validate a list of paths, returning denied ones
      def filter_denied(paths)
        paths.select { |path| denied?(path) }
      end

      # Get all patterns organized by category
      def patterns_by_category
        {
          'Cryptographic Keys' => CRYPTO_PATTERNS,
          'PGP/GPG Keys' => PGP_PATTERNS,
          'SSH Keys' => SSH_PATTERNS,
          'Credential Stores' => CREDENTIAL_PATTERNS,
          'Cloud Credentials' => CLOUD_PATTERNS,
          'Environment Files' => ENV_PATTERNS,
          'Container Auth' => CONTAINER_PATTERNS,
          'Puppet/OpenVox' => PUPPET_PATTERNS,
          'CI/CD Secrets' => CICD_PATTERNS,
          'Backup Files' => BACKUP_PATTERNS
        }
      end

      private

      def normalize_path(path)
        # Expand ~ and resolve relative paths
        File.expand_path(path)
      end

      def matches_pattern?(path, pattern)
        # Convert glob pattern to regex
        regex = pattern_to_regex(pattern)
        path.match?(regex)
      end

      def pattern_to_regex(pattern)
        # Convert glob patterns to regex
        regex_str = pattern
                    .gsub('.', '\\.')
                    .gsub('**', "\uFFFF") # Placeholder for **
                    .gsub('*', '[^/]*')
                    .gsub("\uFFFF", '.*')
                    .gsub('?', '.')

        # Patterns without leading ** should match anywhere in path
        regex_str = ".*#{regex_str}" unless pattern.start_with?('**/') || pattern.start_with?('/')

        Regexp.new("#{regex_str}$", Regexp::IGNORECASE)
      end
    end
  end
end
