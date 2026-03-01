# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Configuration do
  subject(:config) { described_class.new(working_directory: working_dir) }

  let(:working_dir) { Dir.mktmpdir }

  after { FileUtils.rm_rf(working_dir) }

  describe '#initialize' do
    context 'with no config file' do
      it 'uses defaults' do
        expect(config.strictness).to eq('warning')
        expect(config.suggestion_mode).to eq('deterministic')
        expect(config.reference_mode).to eq('resource_uri')
        expect(config.waiver_mode).to eq('advisory')
        expect(config.renderer).to eq('annotated_text')
      end

      it 'reports source as defaults or auto_detect' do
        expect(%i[defaults auto_detect]).to include(config.source)
      end
    end

    context 'with .openvox-mcp.yml' do
      before do
        File.write(File.join(working_dir, '.openvox-mcp.yml'), <<~YAML)
          plugins:
            puppet:
              target_version: "8"
              strictness: error
              renderer: json
        YAML
      end

      it 'loads puppet config from file' do
        expect(config.target_version).to eq('8')
        expect(config.strictness).to eq('error')
        expect(config.renderer).to eq('json')
      end

      it 'reports source as config_file' do
        expect(config.source).to eq(:config_file)
      end

      it 'marks as configured' do
        expect(config).to be_configured
      end
    end

    context 'with metadata.json auto-detection' do
      before do
        File.write(File.join(working_dir, 'metadata.json'), JSON.generate({
          'name' => 'test-module',
          'requirements' => [
            { 'name' => 'puppet', 'version_requirement' => '>= 7.0.0 < 9.0.0' }
          ]
        }))
      end

      it 'detects version from metadata' do
        expect(config.target_version).to eq('9')
      end

      it 'marks as auto-detected' do
        expect(config).to be_auto_detected
      end
    end
  end

  describe '#to_h' do
    it 'returns a hash of all settings' do
      hash = config.to_h
      expect(hash).to include(:target_version, :strictness, :renderer, :source)
    end
  end
end
