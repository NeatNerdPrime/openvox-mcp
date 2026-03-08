# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::KeyHasher do
  let(:plaintext) { 'ovmcp_test_key_abc123' }

  describe '.hash_key' do
    it 'produces a salt$digest format for sha256_salt' do
      result = described_class.hash_key(plaintext)
      expect(result).to match(/\A[0-9a-f]+\$[0-9a-f]+\z/)
    end

    it 'produces different hashes for the same key (random salt)' do
      hash1 = described_class.hash_key(plaintext)
      hash2 = described_class.hash_key(plaintext)
      expect(hash1).not_to eq(hash2)
    end

    it 'supports hmac_sha256 algorithm' do
      result = described_class.hash_key(plaintext, algo: 'hmac_sha256', hmac_secret: 'server_secret')
      expect(result).to match(/\A[0-9a-f]+\$[0-9a-f]+\z/)
    end

    it 'supports sha3_256 algorithm' do
      result = described_class.hash_key(plaintext, algo: 'sha3_256')
      expect(result).to match(/\A[0-9a-f]+\$[0-9a-f]+\z/)
    end

    it 'raises on unknown algorithm' do
      expect { described_class.hash_key(plaintext, algo: 'md5') }
        .to raise_error(OpenvoxMCP::ConfigurationError, /Unknown key hashing algorithm/)
    end

    it 'raises when hmac_sha256 is used without a secret' do
      expect { described_class.hash_key(plaintext, algo: 'hmac_sha256') }
        .to raise_error(OpenvoxMCP::ConfigurationError, /HMAC secret required/)
    end
  end

  describe '.verify_key' do
    it 'verifies a correct sha256_salt hash' do
      hashed = described_class.hash_key(plaintext)
      expect(described_class.verify_key(plaintext, hashed)).to be(true)
    end

    it 'rejects an incorrect key' do
      hashed = described_class.hash_key(plaintext)
      expect(described_class.verify_key('wrong_key', hashed)).to be(false)
    end

    it 'verifies a correct hmac_sha256 hash' do
      secret = 'server_secret'
      hashed = described_class.hash_key(plaintext, algo: 'hmac_sha256', hmac_secret: secret)
      expect(described_class.verify_key(plaintext, hashed, algo: 'hmac_sha256', hmac_secret: secret)).to be(true)
    end

    it 'rejects hmac_sha256 hash with wrong secret' do
      hashed = described_class.hash_key(plaintext, algo: 'hmac_sha256', hmac_secret: 'secret1')
      expect(described_class.verify_key(plaintext, hashed, algo: 'hmac_sha256', hmac_secret: 'secret2')).to be(false)
    end

    it 'verifies a correct sha3_256 hash' do
      hashed = described_class.hash_key(plaintext, algo: 'sha3_256')
      expect(described_class.verify_key(plaintext, hashed, algo: 'sha3_256')).to be(true)
    end

    it 'raises on malformed hash without separator' do
      expect { described_class.verify_key(plaintext, 'noseparator') }
        .to raise_error(OpenvoxMCP::ConfigurationError, /Malformed key hash/)
    end
  end

  describe '.valid_algorithm?' do
    it 'returns true for supported algorithms' do
      %w[sha256_salt hmac_sha256 sha3_256].each do |algo|
        expect(described_class.valid_algorithm?(algo)).to be(true)
      end
    end

    it 'returns false for unsupported algorithms' do
      expect(described_class.valid_algorithm?('md5')).to be(false)
    end
  end
end
