# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'json'

RSpec.describe OpenvoxMCP::Plugins::Modules::Tools::GetModuleInfo do
  describe '.call' do
    context 'when neither path nor forge_name is provided' do
      it 'returns an error response' do
        result = described_class.call({})
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/path or forge_name/)
      end
    end

    context 'when forge_name is provided' do
      it 'returns forge info without making network requests' do
        result = described_class.call({ 'forge_name' => 'puppetlabs-stdlib' })
        expect(result[:isError]).to be_falsey
        data = JSON.parse(result[:content].first[:text])
        expect(data['name']).to eq('puppetlabs-stdlib')
        expect(data['source']).to eq('forge')
        expect(data['forge_url']).to include('puppetlabs')
        expect(data['forge_url']).to include('stdlib')
        expect(data['api_endpoint']).to include('forgeapi.puppet.com')
        expect(data['note']).to be_a(String)
      end

      it 'substitutes hyphen with slash in forge_url' do
        result = described_class.call({ 'forge_name' => 'author-modname' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['forge_url']).to include('author/modname')
      end
    end

    context 'when path points to a nonexistent directory' do
      it 'returns an error response' do
        result = described_class.call({ 'path' => '/nonexistent/path/that/does/not/exist' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Not a directory/)
      end
    end

    context 'when path is a valid directory without metadata.json' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns an error response' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/No metadata\.json/)
      end
    end

    context 'when metadata.json contains invalid JSON' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns an error response' do
        File.write(File.join(tmpdir, 'metadata.json'), '{ this is not valid json :::')
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Invalid metadata\.json/)
      end
    end

    context 'with a valid module directory' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:metadata) do
        {
          'name' => 'puppetlabs-ntp',
          'version' => '8.5.0',
          'author' => 'puppetlabs',
          'license' => 'Apache-2.0',
          'summary' => 'Installs and configures NTP',
          'source' => 'https://github.com/puppetlabs/puppetlabs-ntp',
          'dependencies' => [{ 'name' => 'puppetlabs-stdlib', 'version_requirement' => '>= 4.13.1' }],
          'operatingsystem_support' => [{ 'operatingsystem' => 'RedHat' }]
        }
      end

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate(metadata))

        # manifests
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        File.write(File.join(tmpdir, 'manifests', 'init.pp'), <<~PP)
          class ntp {
            include ntp::install
          }
        PP
        File.write(File.join(tmpdir, 'manifests', 'install.pp'), <<~PP)
          class ntp::install {
            package { 'ntp': ensure => installed }
          }
        PP

        # templates
        FileUtils.mkdir_p(File.join(tmpdir, 'templates'))
        File.write(File.join(tmpdir, 'templates', 'ntp.conf.epp'), '<%= $servers %>')

        # files
        FileUtils.mkdir_p(File.join(tmpdir, 'files'))
        File.write(File.join(tmpdir, 'files', 'ntp.conf'), 'server 0.pool.ntp.org')

        # spec
        FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        File.write(File.join(tmpdir, 'spec', 'classes', 'ntp_spec.rb'), <<~RUBY)
          require 'spec_helper'
          describe 'ntp' do
            it { is_expected.to compile }
          end
        RUBY

        # types
        FileUtils.mkdir_p(File.join(tmpdir, 'types'))
        File.write(File.join(tmpdir, 'types', 'ntp_server.pp'), 'type Ntp::Server = String')

        # lib/puppet/functions
        FileUtils.mkdir_p(File.join(tmpdir, 'lib', 'puppet', 'functions'))
        File.write(File.join(tmpdir, 'lib', 'puppet', 'functions', 'ntp_version.rb'), <<~RUBY)
          Puppet::Functions.create_function(:ntp_version) do
            def ntp_version; '4.2.8'; end
          end
        RUBY

        # tasks
        FileUtils.mkdir_p(File.join(tmpdir, 'tasks'))
        File.write(File.join(tmpdir, 'tasks', 'sync.sh'), '#!/bin/bash')
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns module info without error' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be_falsey
      end

      it 'returns core metadata fields' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        expect(data['name']).to eq('puppetlabs-ntp')
        expect(data['version']).to eq('8.5.0')
        expect(data['author']).to eq('puppetlabs')
        expect(data['license']).to eq('Apache-2.0')
        expect(data['summary']).to eq('Installs and configures NTP')
        expect(data['source']).to include('github.com')
        expect(data['local_path']).to eq(tmpdir)
      end

      it 'returns dependencies and OS support from metadata' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        expect(data['dependencies']).to be_an(Array)
        expect(data['dependencies'].first['name']).to eq('puppetlabs-stdlib')
        expect(data['operatingsystem_support']).to be_an(Array)
      end

      it 'collects file statistics' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        stats = data['statistics']

        expect(stats['manifests']).to eq(2)
        expect(stats['templates']).to eq(1)
        expect(stats['files']).to eq(1)
        expect(stats['specs']).to eq(1)
        expect(stats['types']).to eq(1)
        expect(stats['functions']).to eq(1)
        expect(stats['tasks']).to eq(1)
      end

      it 'counts non-empty, non-comment LOC for manifests' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        stats = data['statistics']

        # init.pp has 2 non-empty non-comment lines; install.pp has 2
        expect(stats['total_manifests_loc']).to be >= 2
      end

      it 'counts non-empty, non-comment LOC for spec files' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        stats = data['statistics']

        expect(stats['total_spec_loc']).to be >= 1
      end

      it 'does not include classes or defined_types by default' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        expect(data).not_to have_key('classes')
        expect(data).not_to have_key('defined_types')
      end

      context 'with include_classes: true' do
        it 'includes the classes list' do
          result = described_class.call({ 'path' => tmpdir, 'include_classes' => true })
          data = JSON.parse(result[:content].first[:text])

          expect(data['classes']).to be_an(Array)
          expect(data['classes']).to include('ntp', 'ntp::install')
        end

        it 'returns classes sorted alphabetically' do
          result = described_class.call({ 'path' => tmpdir, 'include_classes' => true })
          data = JSON.parse(result[:content].first[:text])

          expect(data['classes']).to eq(data['classes'].sort)
        end

        it 'includes the defined_types list' do
          result = described_class.call({ 'path' => tmpdir, 'include_classes' => true })
          data = JSON.parse(result[:content].first[:text])

          expect(data['defined_types']).to be_an(Array)
        end
      end
    end

    context 'with defined types in manifests' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                        'name' => 'author-mod',
                                                                        'version' => '1.0.0',
                                                                        'author' => 'author',
                                                                        'license' => 'MIT',
                                                                        'summary' => 'Test',
                                                                        'source' => 'https://example.com'
                                                                      }))
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        File.write(File.join(tmpdir, 'manifests', 'resource.pp'), <<~PP)
          define mod::resource (
            String $name,
          ) {
            file { $name: ensure => present }
          }
        PP
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'extracts defined types' do
        result = described_class.call({ 'path' => tmpdir, 'include_classes' => true })
        data = JSON.parse(result[:content].first[:text])

        expect(data['defined_types']).to include('mod::resource')
      end

      it 'returns defined_types sorted' do
        result = described_class.call({ 'path' => tmpdir, 'include_classes' => true })
        data = JSON.parse(result[:content].first[:text])

        expect(data['defined_types']).to eq(data['defined_types'].sort)
      end
    end

    context 'with empty module directories' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                        'name' => 'author-empty',
                                                                        'version' => '0.1.0',
                                                                        'author' => 'author',
                                                                        'license' => 'MIT',
                                                                        'summary' => 'Empty module',
                                                                        'source' => 'https://example.com'
                                                                      }))
        # No subdirectories at all
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns zero counts for all statistics' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        stats = data['statistics']

        expect(stats['manifests']).to eq(0)
        expect(stats['templates']).to eq(0)
        expect(stats['files']).to eq(0)
        expect(stats['specs']).to eq(0)
        expect(stats['types']).to eq(0)
        expect(stats['functions']).to eq(0)
        expect(stats['tasks']).to eq(0)
        expect(stats['total_manifests_loc']).to eq(0)
        expect(stats['total_spec_loc']).to eq(0)
      end

      it 'returns empty arrays for classes and defined_types' do
        result = described_class.call({ 'path' => tmpdir, 'include_classes' => true })
        data = JSON.parse(result[:content].first[:text])

        expect(data['classes']).to eq([])
        expect(data['defined_types']).to eq([])
      end
    end

    context 'with metadata missing optional fields' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                        'name' => 'author-sparse'
                                                                      }))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns nil for missing fields without raising' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be_falsey
        data = JSON.parse(result[:content].first[:text])

        expect(data['dependencies']).to eq([])
        expect(data['operatingsystem_support']).to eq([])
      end
    end

    context 'LOC counting ignores blank lines and comment lines' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                        'name' => 'author-loc',
                                                                        'version' => '1.0.0',
                                                                        'author' => 'author',
                                                                        'license' => 'MIT',
                                                                        'summary' => 'LOC test',
                                                                        'source' => 'https://example.com'
                                                                      }))
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        # 3 lines: 1 blank, 1 comment, 1 code
        File.write(File.join(tmpdir, 'manifests', 'init.pp'), <<~PP)

          # This is a comment
          class loc_test {
        PP
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'counts only non-blank, non-comment lines' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        # Only "class loc_test {" is counted (1 code line)
        expect(data['statistics']['total_manifests_loc']).to eq(1)
      end
    end

    context 'response format' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                        'name' => 'author-fmt',
                                                                        'version' => '1.0.0',
                                                                        'author' => 'author',
                                                                        'license' => 'MIT',
                                                                        'summary' => 'Format test',
                                                                        'source' => 'https://example.com'
                                                                      }))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a hash with content key' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result).to have_key(:content)
      end

      it 'content is an array with a text entry' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:content]).to be_an(Array)
        expect(result[:content].first[:type]).to eq('text')
        expect(result[:content].first[:text]).to be_a(String)
      end

      it 'text is valid JSON' do
        result = described_class.call({ 'path' => tmpdir })
        expect { JSON.parse(result[:content].first[:text]) }.not_to raise_error
      end
    end
  end
end
