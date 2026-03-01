# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Policy do
  describe 'VERSION' do
    it 'has a version' do
      expect(described_class::VERSION).to match(/\d+\.\d+\.\d+/)
    end
  end

  describe '.license_allowed?' do
    it 'allows GPL-3.0-only' do
      expect(described_class.license_allowed?('GPL-3.0-only')).to be true
    end

    it 'allows MIT' do
      expect(described_class.license_allowed?('MIT')).to be true
    end

    it 'allows Apache-2.0' do
      expect(described_class.license_allowed?('Apache-2.0')).to be true
    end

    it 'rejects unknown licenses' do
      expect(described_class.license_allowed?('UNKNOWN-LICENSE')).to be false
    end
  end

  describe '.license_rejected?' do
    it 'rejects BSL-1.1' do
      expect(described_class.license_rejected?('BSL-1.1')).to be true
    end

    it 'rejects SSPL-1.0' do
      expect(described_class.license_rejected?('SSPL-1.0')).to be true
    end

    it 'rejects GPL-2.0-only' do
      expect(described_class.license_rejected?('GPL-2.0-only')).to be true
    end

    it 'does not reject allowed licenses' do
      expect(described_class.license_rejected?('MIT')).to be false
    end
  end

  describe '.areas' do
    it 'has all 9 policy areas' do
      areas = described_class.areas
      expect(areas.keys).to contain_exactly('A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I')
    end

    it 'each area has a name and rules' do
      described_class.areas.each_value do |area|
        expect(area).to have_key(:name)
        expect(area).to have_key(:rules)
        expect(area[:rules]).not_to be_empty
      end
    end
  end

  describe '.area' do
    it 'returns a specific area' do
      area_a = described_class.area('A')
      expect(area_a[:name]).to eq('Attribution & Disclosure')
    end

    it 'returns nil for unknown areas' do
      expect(described_class.area('Z')).to be_nil
    end
  end

  describe '.instructions_summary' do
    it 'returns policy instructions' do
      summary = described_class.instructions_summary
      expect(summary).to include('OpenVox MCP Server')
      expect(summary).to include('ATTRIBUTION')
      expect(summary).to include('LICENSE')
      expect(summary).to include('SECURITY')
    end
  end
end
