# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Modules do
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
      expect(server).to receive(:register_resource).at_least(3).times
      described_class.register(server)
    end
  end

  describe '.available?' do
    it 'returns true (always available)' do
      expect(described_class.available?).to be true
    end
  end

  describe 'Tools::ValidateMetadata' do
    describe '.call' do
      it 'validates valid metadata' do
        metadata = {
          'name' => 'puppetlabs-stdlib',
          'version' => '9.0.0',
          'author' => 'puppetlabs',
          'license' => 'Apache-2.0',
          'summary' => 'Standard library of resources',
          'source' => 'https://github.com/puppetlabs/puppetlabs-stdlib'
        }

        result = OpenvoxMCP::Plugins::Modules::Tools::ValidateMetadata.call({
                                                                              'content' => JSON.generate(metadata)
                                                                            })
        data = JSON.parse(result[:content].first[:text])

        expect(data['valid']).to be true
        expect(data['module_name']).to eq('puppetlabs-stdlib')
      end

      it 'detects missing required fields' do
        metadata = {
          'name' => 'test-module',
          'version' => '1.0.0'
        }

        result = OpenvoxMCP::Plugins::Modules::Tools::ValidateMetadata.call({
                                                                              'content' => JSON.generate(metadata)
                                                                            })
        data = JSON.parse(result[:content].first[:text])

        expect(data['valid']).to be false
        expect(data['issues'].map { |i| i['field'] }).to include('author', 'license', 'summary', 'source')
      end

      it 'validates module name format' do
        metadata = {
          'name' => 'InvalidName',
          'version' => '1.0.0',
          'author' => 'test',
          'license' => 'MIT',
          'summary' => 'Test',
          'source' => 'https://example.com'
        }

        result = OpenvoxMCP::Plugins::Modules::Tools::ValidateMetadata.call({
                                                                              'content' => JSON.generate(metadata)
                                                                            })
        data = JSON.parse(result[:content].first[:text])

        expect(data['valid']).to be false
        expect(data['issues']).to include(hash_including('field' => 'name'))
      end
    end
  end

  describe 'Tools::MigrationGuide' do
    describe '.call' do
      it 'requires a valid directory' do
        result = OpenvoxMCP::Plugins::Modules::Tools::MigrationGuide.call({
                                                                            'path' => '/nonexistent/path'
                                                                          })

        expect(result[:isError]).to be true
      end
    end
  end
end
