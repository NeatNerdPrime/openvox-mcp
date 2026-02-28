# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet do
  describe 'PLUGIN_VERSION' do
    it 'is 0.2.0' do
      expect(described_class::PLUGIN_VERSION).to eq('0.2.0')
    end
  end

  describe 'TOOL_COUNT' do
    it 'is 15' do
      expect(described_class::TOOL_COUNT).to eq(15)
    end
  end

  describe 'RESOURCE_COUNT' do
    it 'is 6' do
      expect(described_class::RESOURCE_COUNT).to eq(6)
    end
  end

  describe '.register' do
    let(:server) { double('MCP::Server') }

    before do
      allow(server).to receive(:register_tool)
      allow(server).to receive(:register_resource)
    end

    it 'registers 15 tools' do
      expect(server).to receive(:register_tool).exactly(15).times
      described_class.register(server)
    end

    it 'registers 6 resources' do
      expect(server).to receive(:register_resource).exactly(6).times
      described_class.register(server)
    end

    it 'registers all expected tool names' do
      tool_names = []
      allow(server).to receive(:register_tool) do |**kwargs, &_block|
        tool_names << kwargs[:name]
      end

      described_class.register(server)

      expected_tools = %w[
        puppet/check_syntax
        puppet/check_lint
        puppet/check_style
        puppet/check_catalog
        puppet/check_unit
        puppet/check_acceptance
        puppet/check_mutation
        puppet/check
        puppet/check_dependencies
        puppet/check_hiera_syntax
        puppet/check_hiera_structure
        puppet/check_hiera_data
        puppet/check_hiera_lookup
        puppet/scaffold
        puppet/migrate
      ]

      expected_tools.each do |name|
        expect(tool_names).to include(name), "Expected tool '#{name}' to be registered"
      end
    end

    it 'registers all expected resource URIs' do
      resource_uris = []
      allow(server).to receive(:register_resource) do |**kwargs, &_block|
        resource_uris << kwargs[:uri]
      end

      described_class.register(server)

      expected_uris = %w[
        openvox://puppet/resource-types
        openvox://puppet/functions
        openvox://puppet/data-types
        openvox://puppet/facts
        openvox://puppet/metaparameters
        openvox://puppet/style-guide
      ]

      expected_uris.each do |uri|
        expect(resource_uris).to include(uri), "Expected resource '#{uri}' to be registered"
      end
    end
  end

  describe '.configuration' do
    it 'returns a Configuration instance' do
      expect(described_class.configuration).to be_a(
        OpenvoxMCP::Plugins::Puppet::Configuration
      )
    end

    it 'returns the same instance on multiple calls' do
      config1 = described_class.configuration
      config2 = described_class.configuration
      expect(config1).to equal(config2)
    end
  end

  describe '.reset_configuration!' do
    it 'creates a new configuration instance' do
      old = described_class.configuration
      described_class.reset_configuration!
      new = described_class.configuration
      expect(new).not_to equal(old)
    end
  end

  describe '.available?' do
    it 'returns a boolean' do
      expect(described_class.available?).to be(true).or be(false)
    end
  end
end
