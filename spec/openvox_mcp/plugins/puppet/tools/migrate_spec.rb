# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Tools::Migrate do
  describe '.call' do
    context 'with version migration' do
      it 'returns migration guidance' do
        result = described_class.call({
          'from_version' => '6',
          'to_version' => '8'
        })
        content = JSON.parse(result[:content].first[:text])
        expect(content).to include('valid')
        expect(content['check_name']).to eq('migrate')
      end
    end

    context 'with PDK migration' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.rm_rf(tmpdir) }

      it 'returns PDK migration guidance' do
        result = described_class.call({
          'path' => tmpdir,
          'from_pdk' => true
        })
        content = JSON.parse(result[:content].first[:text])
        expect(content['check_name']).to eq('migrate_from_pdk')
      end
    end

    context 'with no parameters' do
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
        hash_including(name: 'puppet/migrate')
      )
      described_class.register(server)
    end
  end
end
