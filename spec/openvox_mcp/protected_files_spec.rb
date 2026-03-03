# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::ProtectedFiles do
  describe '.protected?' do
    it 'protects LICENSE files' do
      expect(described_class.protected?('/project/LICENSE')).to be true
      expect(described_class.protected?('/project/LICENSE.md')).to be true
    end

    it 'protects governance files' do
      expect(described_class.protected?('/project/GOVERNANCE.md')).to be true
      expect(described_class.protected?('/project/AI_POLICY.md')).to be true
      expect(described_class.protected?('/project/DCO')).to be true
      expect(described_class.protected?('/project/SECURITY.md')).to be true
    end

    it 'protects AI-specific files' do
      expect(described_class.protected?('/project/.ai-provenance.yml')).to be true
      expect(described_class.protected?('/project/.ai-policy-override.yml')).to be true
    end

    it 'protects lock files' do
      expect(described_class.protected?('/project/Gemfile.lock')).to be true
      expect(described_class.protected?('/project/package-lock.json')).to be true
    end

    it 'does not protect normal files' do
      expect(described_class.protected?('/project/lib/foo.rb')).to be false
      expect(described_class.protected?('/project/README.md')).to be false
    end
  end

  describe '.append_only?' do
    it 'returns true for .ai-provenance.yml' do
      expect(described_class.append_only?('/project/.ai-provenance.yml')).to be true
    end

    it 'returns false for .ai-waiver.yml' do
      expect(described_class.append_only?('/project/.ai-waiver.yml')).to be false
    end

    it 'returns false for normal files' do
      expect(described_class.append_only?('/project/lib/foo.rb')).to be false
    end

    it 'returns false for nil' do
      expect(described_class.append_only?(nil)).to be false
    end
  end

  describe '.protection_reason' do
    it 'returns the reason for governance files' do
      expect(described_class.protection_reason('/project/LICENSE')).to eq('Governance-critical file')
      expect(described_class.protection_reason('/project/Gemfile.lock')).to eq('Dependency lock file')
    end

    it 'returns append-only reason for .ai-provenance.yml' do
      expect(described_class.protection_reason('/project/.ai-provenance.yml'))
        .to eq('AI provenance file — append-only via record_provenance tool')
    end

    it 'returns policy file reason for .ai-waiver.yml' do
      expect(described_class.protection_reason('/project/.ai-waiver.yml')).to eq('AI provenance/policy file')
    end

    it 'returns nil for non-protected files' do
      expect(described_class.protection_reason('/project/lib/foo.rb')).to be_nil
    end
  end

  describe '.modification_allowed?' do
    it 'allows modification of normal files' do
      expect(described_class.modification_allowed?('/project/lib/foo.rb')).to be true
    end

    it 'denies modification of protected files' do
      expect(described_class.modification_allowed?('/project/LICENSE')).to be false
    end

    it 'denies modification of deny-listed files' do
      expect(described_class.modification_allowed?('/project/.env')).to be false
    end
  end
end
