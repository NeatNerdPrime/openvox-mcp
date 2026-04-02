# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Tier do
  describe '.classify' do
    it 'classifies OpenVoxProject repos as Tier 1' do
      expect(described_class.classify('https://github.com/OpenVoxProject/openvox-mcp')).to eq(:core)
      expect(described_class.classify('/home/user/git/OpenVoxProject/repo')).to eq(:core)
    end

    it 'classifies Voxpupuli repos as Tier 2' do
      expect(described_class.classify('https://github.com/voxpupuli/puppet-nginx')).to eq(:community)
      expect(described_class.classify('/home/user/git/Voxpupuli/puppet-nginx')).to eq(:community)
    end

    it 'classifies other repos as Tier 3' do
      expect(described_class.classify('https://github.com/someuser/somerepo')).to eq(:external)
      expect(described_class.classify('/home/user/my-project')).to eq(:external)
    end

    it 'returns Tier 3 for nil input' do
      expect(described_class.classify(nil)).to eq(:external)
    end
  end

  describe '.mandatory?' do
    it 'returns true for Tier 1' do
      expect(described_class.mandatory?(:core)).to be true
    end

    it 'returns false for Tier 2 (advisory pending formal adoption)' do
      expect(described_class.mandatory?(:community)).to be false
    end

    it 'returns false for Tier 3' do
      expect(described_class.mandatory?(:external)).to be false
    end
  end

  describe '.protected_org?' do
    it 'protects OpenVoxProject' do
      expect(described_class.protected_org?('OpenVoxProject')).to be true
      expect(described_class.protected_org?('openvoxproject')).to be true
    end

    it 'protects Voxpupuli' do
      expect(described_class.protected_org?('voxpupuli')).to be true
      expect(described_class.protected_org?('Voxpupuli')).to be true
    end

    it 'does not protect random orgs' do
      expect(described_class.protected_org?('someorg')).to be false
    end
  end

  describe '.name' do
    it 'returns human-readable tier names' do
      expect(described_class.name(:core)).to eq('Tier 1 (OpenVox Core)')
      expect(described_class.name(:community)).to eq('Tier 2 (Voxpupuli Community)')
      expect(described_class.name(:external)).to eq('Tier 3 (External/Self-hosted)')
    end
  end
end
