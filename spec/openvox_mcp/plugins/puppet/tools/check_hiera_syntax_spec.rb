# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Tools::CheckHieraSyntax do
  describe '.call' do
    context 'with valid YAML content' do
      it 'returns valid result' do
        result = described_class.call({ 'content' => "myclass::param: value\n" })
        content = JSON.parse(result[:content].first[:text])
        expect(content['valid']).to be true
      end
    end

    context 'with invalid YAML content' do
      it 'returns errors' do
        result = described_class.call({ 'content' => "key: [invalid\n" })
        content = JSON.parse(result[:content].first[:text])
        expect(content['valid']).to be false
      end
    end

    context 'with no input' do
      it 'returns error' do
        result = described_class.call({})
        expect(result[:isError]).to be true
      end
    end
  end

  describe '.register' do
    let(:server) { double('MCP::Server') }

    it 'registers with correct name' do
      expect(server).to receive(:register_tool).with(
        hash_including(name: 'puppet/check_hiera_syntax')
      )
      described_class.register(server)
    end
  end
end
