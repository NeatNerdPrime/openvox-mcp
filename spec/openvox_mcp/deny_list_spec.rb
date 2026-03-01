# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::DenyList do
  describe '.denied?' do
    it 'denies SSH private keys' do
      expect(described_class.denied?('/home/user/.ssh/id_rsa')).to be true
      expect(described_class.denied?('/home/user/.ssh/id_ed25519')).to be true
    end

    it 'denies environment files' do
      expect(described_class.denied?('/project/.env')).to be true
      expect(described_class.denied?('/project/.env.local')).to be true
    end

    it 'denies credential files' do
      expect(described_class.denied?('/path/to/credentials.json')).to be true
      expect(described_class.denied?('/path/server.key')).to be true
      expect(described_class.denied?('/path/cert.pem')).to be true
    end

    it 'denies GPG/PGP files' do
      expect(described_class.denied?('/home/user/.gnupg/private-keys-v1.d/key.key')).to be true
      expect(described_class.denied?('/path/secret.gpg')).to be true
    end

    it 'denies Puppet SSL files' do
      expect(described_class.denied?('/etc/puppet/ssl/private_keys/host.pem')).to be true
    end

    it 'denies cloud credentials' do
      expect(described_class.denied?('/home/user/.aws/credentials')).to be true
      expect(described_class.denied?('/path/service-account.json')).to be true
    end

    it 'allows normal files' do
      expect(described_class.denied?('/project/lib/foo.rb')).to be false
      expect(described_class.denied?('/project/README.md')).to be false
      expect(described_class.denied?('/project/manifests/init.pp')).to be false
    end
  end

  describe '.denial_category' do
    it 'returns the correct category' do
      expect(described_class.denial_category('/home/user/.ssh/id_rsa')).to eq(:ssh)
      expect(described_class.denial_category('/project/.env')).to eq(:environment)
      expect(described_class.denial_category('/path/cert.pem')).to eq(:crypto)
    end

    it 'returns nil for non-denied files' do
      expect(described_class.denial_category('/project/lib/foo.rb')).to be_nil
    end
  end

  describe '.patterns_by_category' do
    it 'returns patterns organized by category' do
      categories = described_class.patterns_by_category

      expect(categories).to have_key('SSH Keys')
      expect(categories).to have_key('Cryptographic Keys')
      expect(categories).to have_key('Environment Files')
    end
  end
end
