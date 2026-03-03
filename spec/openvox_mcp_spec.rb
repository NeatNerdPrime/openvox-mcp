# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

RSpec.describe OpenvoxMCP do
  it 'has a version number' do
    expect(OpenvoxMCP::VERSION).not_to be_nil
    expect(OpenvoxMCP::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end

  describe '.configuration' do
    it 'returns a Configuration instance' do
      expect(described_class.configuration).to be_a(OpenvoxMCP::Configuration)
    end

    it 'returns the same instance on multiple calls' do
      config1 = described_class.configuration
      config2 = described_class.configuration
      expect(config1).to be(config2)
    end
  end

  describe '.configure' do
    it 'yields the configuration' do
      described_class.configure do |config|
        config.server_name = 'test-server'
      end

      expect(described_class.configuration.server_name).to eq('test-server')
    end
  end

  describe '.reset_configuration!' do
    it 'creates a new configuration instance' do
      original = described_class.configuration
      described_class.reset_configuration!
      expect(described_class.configuration).not_to be(original)
    end
  end
end
