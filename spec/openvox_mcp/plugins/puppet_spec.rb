# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet do
  describe '.register' do
    let(:server) { double('MCP::Server') }

    before do
      allow(server).to receive(:register_tool)
      allow(server).to receive(:register_resource)
    end

    it 'registers tools' do
      expect(server).to receive(:register_tool).at_least(4).times
      described_class.register(server)
    end

    it 'registers resources' do
      expect(server).to receive(:register_resource).at_least(2).times
      described_class.register(server)
    end
  end

  describe 'Tools::GetResourceTypes' do
    describe '.call' do
      it 'returns all resource types when no type specified' do
        result = OpenvoxMCP::Plugins::Puppet::Tools::GetResourceTypes.call({})
        content = JSON.parse(result[:content].first[:text])

        expect(content['types']).to be_an(Array)
        expect(content['count']).to be > 0
      end

      it 'returns specific type info' do
        result = OpenvoxMCP::Plugins::Puppet::Tools::GetResourceTypes.call({ 'type' => 'file' })
        content = JSON.parse(result[:content].first[:text])

        expect(content['type']).to eq('file')
        expect(content['description']).to include('files')
        expect(content['parameters']).to include('ensure')
      end

      it 'handles unknown types' do
        result = OpenvoxMCP::Plugins::Puppet::Tools::GetResourceTypes.call({ 'type' => 'unknown' })
        content = JSON.parse(result[:content].first[:text])

        expect(content['found']).to be false
      end
    end
  end

  describe 'Tools::GetFactsSchema' do
    describe '.call' do
      it 'returns all facts when no fact specified' do
        result = OpenvoxMCP::Plugins::Puppet::Tools::GetFactsSchema.call({})
        content = JSON.parse(result[:content].first[:text])

        expect(content['facts']).to be_an(Array)
        expect(content['count']).to be > 0
      end

      it 'returns specific fact schema' do
        result = OpenvoxMCP::Plugins::Puppet::Tools::GetFactsSchema.call({ 'fact' => 'os' })
        content = JSON.parse(result[:content].first[:text])

        expect(content['fact']).to eq('os')
        expect(content['type']).to eq('hash')
      end

      it 'returns facts by category' do
        result = OpenvoxMCP::Plugins::Puppet::Tools::GetFactsSchema.call({ 'category' => 'system' })
        content = JSON.parse(result[:content].first[:text])

        expect(content['category']).to eq('system')
        expect(content['facts']).to be_an(Array)
      end
    end
  end
end
