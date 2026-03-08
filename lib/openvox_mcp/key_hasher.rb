# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'openssl'
require 'securerandom'
require 'rack/utils'

module OpenvoxMCP
  # Cryptographic key hashing for multi-key authentication.
  # Default algorithm: SHA-256 with per-key random salt.
  # Configurable via the algo: field in each key entry.
  module KeyHasher
    ALGORITHMS = %w[sha256_salt hmac_sha256 sha3_256].freeze
    DEFAULT_ALGORITHM = 'sha256_salt'
    SALT_BYTES = 16

    # Maps algorithm identifiers to their hash computation strategy.
    HASHERS = {
      'sha256_salt' => lambda { |salt, plaintext, _secret|
        OpenSSL::Digest::SHA256.hexdigest("#{salt}#{plaintext}")
      },
      'hmac_sha256' => lambda { |salt, plaintext, secret|
        OpenSSL::HMAC.hexdigest('SHA256', secret, "#{salt}#{plaintext}")
      },
      'sha3_256' => lambda { |salt, plaintext, _secret|
        OpenSSL::Digest.new('SHA3-256').hexdigest("#{salt}#{plaintext}")
      }
    }.freeze

    class << self
      def hash_key(plaintext, algo: DEFAULT_ALGORITHM, hmac_secret: nil)
        validate_algorithm(algo)
        validate_hmac_secret(algo, hmac_secret)
        salt = SecureRandom.hex(SALT_BYTES)
        digest = HASHERS[algo].call(salt, plaintext, hmac_secret)
        "#{salt}$#{digest}"
      end

      def verify_key(plaintext, stored_hash, algo: DEFAULT_ALGORITHM, hmac_secret: nil)
        validate_algorithm(algo)
        salt = extract_salt(stored_hash)
        digest = HASHERS[algo].call(salt, plaintext, hmac_secret)
        computed = "#{salt}$#{digest}"
        Rack::Utils.secure_compare(computed, stored_hash)
      end

      def valid_algorithm?(algo)
        ALGORITHMS.include?(algo)
      end

      private

      def validate_algorithm(algo)
        return if valid_algorithm?(algo)

        raise OpenvoxMCP::ConfigurationError,
              "Unknown key hashing algorithm: #{algo}. Valid: #{ALGORITHMS.join(', ')}"
      end

      def validate_hmac_secret(algo, hmac_secret)
        return unless algo == 'hmac_sha256' && !hmac_secret

        raise OpenvoxMCP::ConfigurationError, 'HMAC secret required for hmac_sha256 algorithm'
      end

      def extract_salt(stored_hash)
        parts = stored_hash.split('$', 2)
        raise OpenvoxMCP::ConfigurationError, "Malformed key hash: expected 'salt$digest' format" if parts.length != 2

        parts.first
      end
    end
  end
end
