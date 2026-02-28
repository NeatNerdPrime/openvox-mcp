# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Tools::CheckSyntax do
  before do
    allow(OpenvoxMCP::Plugins::Puppet::PuppetPresence).to receive(:ensure!).and_return(true)
    allow(OpenvoxMCP::Plugins::Puppet::PuppetPresence).to receive(:puppet_command).and_return('puppet')
  end

  describe '.call' do
    context 'with no input' do
      it 'returns error' do
        result = described_class.call({})
        expect(result[:isError]).to be true
        content = JSON.parse(result[:content].first[:text])
        expect(content['error']).to include('Either path or content')
      end
    end

    context 'when puppet is not available' do
      before do
        allow(OpenvoxMCP::Plugins::Puppet::PuppetPresence).to receive(:ensure!)
          .and_raise(OpenvoxMCP::Plugins::Puppet::PuppetPresence::PuppetNotFoundError.new)
      end

      it 'returns puppet not found error' do
        result = described_class.call({ 'content' => 'class test {}' })
        expect(result[:isError]).to be true
      end
    end

    context 'with file that does not exist' do
      it 'returns file not found error' do
        result = described_class.call({ 'path' => '/nonexistent/file.pp' })
        expect(result[:isError]).to be true
        content = JSON.parse(result[:content].first[:text])
        expect(content['error']).to include('File not found')
      end
    end
  end

  describe '.register' do
    let(:server) { double('MCP::Server') }

    it 'registers with correct name' do
      expect(server).to receive(:register_tool).with(
        hash_including(name: 'puppet/check_syntax')
      )
      described_class.register(server)
    end

    it 'includes strict parameter in schema' do
      schema = nil
      allow(server).to receive(:register_tool) do |**kwargs, &_block|
        schema = kwargs[:input_schema]
      end
      described_class.register(server)
      expect(schema[:properties]).to have_key(:strict)
    end
  end
end
