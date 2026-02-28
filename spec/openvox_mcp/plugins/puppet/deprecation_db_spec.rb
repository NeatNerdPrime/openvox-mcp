# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::DeprecationDb do
  describe '.all' do
    it 'returns all deprecation entries' do
      entries = described_class.all
      expect(entries).to be_an(Array)
      expect(entries).not_to be_empty
    end

    it 'has required keys in each entry' do
      described_class.all.each do |entry|
        expect(entry).to include(:feature, :since_version, :migration)
      end
    end
  end

  describe '.for_version' do
    it 'returns deprecations for a specific version' do
      result = described_class.for_version('5')
      expect(result).to be_an(Array)
      result.each do |entry|
        expect(entry[:since_version]).to eq('5')
      end
    end

    it 'returns empty array for unknown version' do
      expect(described_class.for_version('99')).to be_empty
    end
  end

  describe '.removed_in' do
    it 'returns features removed in a version' do
      result = described_class.removed_in('6')
      expect(result).to be_an(Array)
      result.each do |entry|
        expect(entry[:removed_in]).to eq('6')
      end
    end
  end

  describe '.active_deprecations' do
    it 'returns deprecations without removal version' do
      result = described_class.active_deprecations
      result.each do |entry|
        expect(entry[:removed_in]).to be_nil
      end
    end
  end

  describe '.migration_for' do
    it 'finds migration guidance for a known feature' do
      entry = described_class.migration_for('node inheritance')
      expect(entry).not_to be_nil
      expect(entry[:migration]).to include('role/profile')
    end

    it 'returns nil for unknown features' do
      expect(described_class.migration_for('nonexistent')).to be_nil
    end
  end

  describe '.affecting_range' do
    it 'returns entries affecting a version range' do
      entries = described_class.affecting_range('6', '8')
      expect(entries).to be_an(Array)
      expect(entries).not_to be_empty
    end
  end

  describe '.count' do
    it 'returns the entry count' do
      expect(described_class.count).to be > 0
    end
  end
end
