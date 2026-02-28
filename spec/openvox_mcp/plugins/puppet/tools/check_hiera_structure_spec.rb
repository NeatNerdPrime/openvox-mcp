# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Tools::CheckHieraStructure do
  describe '.call' do
    context 'with valid hiera.yaml content' do
      let(:valid_hiera) do
        <<~YAML
          version: 5
          defaults:
            datadir: data
          hierarchy:
            - name: "Per-node data"
              path: "nodes/%{trusted.certname}.yaml"
            - name: "Common data"
              path: "common.yaml"
        YAML
      end

      it 'returns valid result' do
        result = described_class.call({ 'content' => valid_hiera })
        content = JSON.parse(result[:content].first[:text])
        expect(content['valid']).to be true
      end
    end

    context 'with missing version' do
      it 'returns error about missing version' do
        result = described_class.call({ 'content' => "hierarchy:\n  - name: test\n" })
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
        hash_including(name: 'puppet/check_hiera_structure')
      )
      described_class.register(server)
    end
  end
end
