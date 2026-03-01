# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::FixtureManager do
  let(:module_path) { Dir.mktmpdir }

  subject(:manager) { described_class.new(module_path) }

  after { FileUtils.rm_rf(module_path) }

  describe '#validate' do
    context 'with no fixtures or metadata' do
      it 'returns valid with no errors' do
        result = manager.validate
        expect(result[:valid]).to be true
      end
    end

    context 'with metadata.json but no .fixtures.yml' do
      before do
        File.write(File.join(module_path, 'metadata.json'), JSON.generate({
          'name' => 'test-mymodule',
          'dependencies' => [
            { 'name' => 'puppetlabs-stdlib', 'version_requirement' => '>= 6.0.0' }
          ]
        }))
      end

      it 'returns valid (no fixtures file is not an error)' do
        result = manager.validate
        expect(result[:valid]).to be true
      end
    end

    context 'with both files' do
      before do
        File.write(File.join(module_path, 'metadata.json'), JSON.generate({
          'name' => 'test-mymodule',
          'dependencies' => [
            { 'name' => 'puppetlabs-stdlib', 'version_requirement' => '>= 6.0.0' }
          ]
        }))
        File.write(File.join(module_path, '.fixtures.yml'), YAML.dump({
          'fixtures' => {
            'forge_modules' => {
              'stdlib' => { 'repo' => 'puppetlabs-stdlib' }
            }
          }
        }))
      end

      it 'validates successfully' do
        result = manager.validate
        expect(result[:valid]).to be true
      end
    end
  end

  describe '#generate' do
    context 'with metadata.json' do
      before do
        File.write(File.join(module_path, 'metadata.json'), JSON.generate({
          'name' => 'test-mymodule',
          'dependencies' => [
            { 'name' => 'puppetlabs-stdlib', 'version_requirement' => '>= 6.0.0' },
            { 'name' => 'puppetlabs-apt' }
          ]
        }))
      end

      it 'generates fixtures from metadata' do
        result = manager.generate
        expect(result[:success]).to be true
        expect(result[:content]).to include('forge_modules')
      end
    end

    context 'without metadata.json' do
      it 'returns failure' do
        result = manager.generate
        expect(result[:success]).to be false
      end
    end
  end
end
