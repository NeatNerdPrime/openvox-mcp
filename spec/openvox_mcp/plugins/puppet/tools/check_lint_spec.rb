# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Tools::CheckLint do
  describe '.call' do
    context 'with no input' do
      it 'returns valid result for empty run' do
        result = described_class.call({})
        content = JSON.parse(result[:content].first[:text])
        # With no path or content, should still return a result
        expect(content).to include('valid')
      end
    end
  end

  describe '.register' do
    let(:server) { double('MCP::Server') }

    it 'registers with correct name' do
      expect(server).to receive(:register_tool).with(
        hash_including(name: 'puppet/check_lint')
      )
      described_class.register(server)
    end
  end
end
