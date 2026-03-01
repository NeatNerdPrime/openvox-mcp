# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Tools::CheckDependencies do
  describe '.call' do
    context 'with no Puppetfile' do
      it 'returns error' do
        result = described_class.call({ 'path' => '/nonexistent/path' })
        expect(result[:isError]).to be true
      end
    end

    context 'with a valid Puppetfile' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'Puppetfile'), <<~RUBY)
          forge 'https://forge.puppet.com'
          mod 'puppetlabs-stdlib', '9.0.0'
          mod 'puppetlabs-apt', '9.1.0'
        RUBY
      end

      after { FileUtils.rm_rf(tmpdir) }

      it 'validates the Puppetfile' do
        result = described_class.call({ 'path' => tmpdir })
        content = JSON.parse(result[:content].first[:text])
        expect(content['valid']).to be true
      end
    end
  end

  describe '.register' do
    let(:server) { double('MCP::Server') }

    it 'registers with correct name' do
      expect(server).to receive(:register_tool).with(
        hash_including(name: 'puppet/check_dependencies')
      )
      described_class.register(server)
    end
  end
end
