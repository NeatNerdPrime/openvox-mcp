# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Server do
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

  describe 'Tools::ValidatePuppetfile' do
    describe '.call' do
      it 'validates valid Puppetfile content' do
        content = <<~PUPPETFILE
          forge 'https://forge.puppet.com'

          mod 'puppetlabs-stdlib', '9.0.0'
          mod 'puppetlabs-apt', '9.4.0'
        PUPPETFILE

        result = OpenvoxMCP::Plugins::Server::Tools::ValidatePuppetfile.call({ 'content' => content })
        data = JSON.parse(result[:content].first[:text])

        expect(data['valid']).to be true
        expect(data['module_count']).to eq(2)
      end

      it 'warns about unpinned versions' do
        content = <<~PUPPETFILE
          forge 'https://forge.puppet.com'

          mod 'puppetlabs-stdlib', :latest
        PUPPETFILE

        result = OpenvoxMCP::Plugins::Server::Tools::ValidatePuppetfile.call({ 'content' => content })
        data = JSON.parse(result[:content].first[:text])

        expect(data['warnings']).not_to be_empty
      end

      it 'detects duplicate modules' do
        content = <<~PUPPETFILE
          mod 'puppetlabs-stdlib', '9.0.0'
          mod 'puppetlabs-stdlib', '8.0.0'
        PUPPETFILE

        result = OpenvoxMCP::Plugins::Server::Tools::ValidatePuppetfile.call({ 'content' => content })
        data = JSON.parse(result[:content].first[:text])

        expect(data['issues']).to include(hash_including('message' => match(/Duplicate/)))
      end
    end
  end

  describe 'Tools::ValidateHiera' do
    describe '.call' do
      it 'validates valid hiera.yaml content' do
        require 'tempfile'

        config = {
          'version' => 5,
          'defaults' => { 'datadir' => 'data' },
          'hierarchy' => [
            { 'name' => 'Common', 'path' => 'common.yaml' }
          ]
        }

        Tempfile.create(['hiera', '.yaml']) do |f|
          f.write(config.to_yaml)
          f.flush

          result = OpenvoxMCP::Plugins::Server::Tools::ValidateHiera.call({ 'config_path' => f.path })
          data = JSON.parse(result[:content].first[:text])

          expect(data['valid']).to be true
          expect(data['version']).to eq(5)
        end
      end

      it 'warns about old Hiera versions' do
        require 'tempfile'

        config = { 'version' => 4, 'hierarchy' => [] }

        Tempfile.create(['hiera', '.yaml']) do |f|
          f.write(config.to_yaml)
          f.flush

          result = OpenvoxMCP::Plugins::Server::Tools::ValidateHiera.call({ 'config_path' => f.path })
          data = JSON.parse(result[:content].first[:text])

          expect(data['warnings']).to include(hash_including('message' => match(/version/)))
        end
      end
    end
  end
end
