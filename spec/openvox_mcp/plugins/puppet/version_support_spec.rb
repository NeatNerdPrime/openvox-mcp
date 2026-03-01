# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::VersionSupport do
  describe '.supported?' do
    it 'returns true for Puppet 8' do
      expect(described_class.supported?('8')).to be true
    end

    it 'returns true for Puppet 7' do
      expect(described_class.supported?('7')).to be true
    end

    it 'returns true for Puppet 6 (limited)' do
      expect(described_class.supported?('6')).to be true
    end

    it 'returns true for Puppet 9 (upcoming)' do
      expect(described_class.supported?('9')).to be true
    end

    it 'returns false for unsupported versions' do
      expect(described_class.supported?('5')).to be false
    end

    it 'handles full version strings' do
      expect(described_class.supported?('8.5.0')).to be true
    end
  end

  describe '.support_level' do
    it 'returns :full for Puppet 8' do
      expect(described_class.support_level('8')).to eq(:full)
    end

    it 'returns :limited for Puppet 6' do
      expect(described_class.support_level('6')).to eq(:limited)
    end

    it 'returns :upcoming for Puppet 9' do
      expect(described_class.support_level('9')).to eq(:upcoming)
    end

    it 'returns :unsupported for unknown versions' do
      expect(described_class.support_level('3')).to eq(:unsupported)
    end
  end

  describe '.features_for' do
    it 'returns full feature set for Puppet 8' do
      features = described_class.features_for('8')
      expect(features).to include(:syntax, :lint, :style, :catalog, :unit)
    end

    it 'returns limited features for Puppet 6' do
      features = described_class.features_for('6')
      expect(features).to eq([:syntax])
    end

    it 'returns empty for unsupported versions' do
      expect(described_class.features_for('3')).to be_empty
    end
  end

  describe '.feature_available?' do
    it 'returns true for supported features' do
      expect(described_class.feature_available?('8', :syntax)).to be true
    end

    it 'returns false for unsupported features' do
      expect(described_class.feature_available?('6', :lint)).to be false
    end
  end

  describe '.validate_backward' do
    it 'returns deprecation information for a version' do
      result = described_class.validate_backward('7')
      expect(result).to include(:version, :direction, :deprecations)
      expect(result[:direction]).to eq(:backward)
    end
  end

  describe '.validate_forward' do
    it 'returns forward validation with polarity flip' do
      result = described_class.validate_forward('7')
      expect(result).to include(:version, :target_version, :direction, :errors, :warnings)
      expect(result[:direction]).to eq(:forward)
      expect(result[:target_version]).to eq('8')
    end
  end

  describe '.matrix' do
    it 'returns the full version matrix' do
      matrix = described_class.matrix
      expect(matrix).to be_an(Array)
      expect(matrix.size).to eq(4)
      expect(matrix.first).to include(:version, :level, :label)
    end
  end
end
