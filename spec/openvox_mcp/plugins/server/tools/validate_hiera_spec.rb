# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'json'

RSpec.describe OpenvoxMCP::Plugins::Server::Tools::ValidateHiera do
  describe '.call' do
    context 'when no args are provided' do
      it 'returns an error when neither config_path nor data_path is given' do
        result = described_class.call({})
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Either config_path or data_path is required/)
      end
    end

    # ── config_path branch ────────────────────────────────────────────────────

    context 'when config_path: non-existent file' do
      it 'returns an error response' do
        result = described_class.call({ 'config_path' => '/nonexistent/hiera.yaml' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/File not found/)
      end
    end

    context 'when config_path: valid v5 config with hierarchy and defaults' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns valid: true with no issues' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
        expect(data['issues']).to be_empty
      end

      it 'returns the path in the response' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['path']).to eq(config_path)
      end

      it 'returns version 5' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['version']).to eq(5)
      end

      it 'returns the correct hierarchy_levels count' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['hierarchy_levels']).to eq(1)
      end

      it 'does not set isError' do
        result = described_class.call({ 'config_path' => config_path })
        expect(result[:isError]).to be_falsey
      end
    end

    context 'when config_path: config without version' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          defaults:
            datadir: data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'adds an issue about missing version' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        issue_messages = data['issues'].map { |i| i['message'] }
        expect(issue_messages).to include(match(/No version specified/))
      end

      it 'marks valid: false' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end
    end

    context 'when config_path: config with version != 5' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 4
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'adds a warning about non-v5 version' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/Version 5 is recommended/))
      end

      it 'does not add the version to issues' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        issue_messages = data['issues'].map { |i| i['message'] }
        expect(issue_messages).not_to include(match(/version/i))
      end
    end

    context 'when config_path: config without defaults.datadir' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            data_hash: yaml_data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about missing default datadir' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/No default datadir/))
      end
    end

    context 'when config_path: config without defaults.data_hash' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about missing default data_hash' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/No default data_hash/))
      end
    end

    context 'when config_path: config with empty hierarchy' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy: []
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'adds an issue about no hierarchy defined' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        issue_messages = data['issues'].map { |i| i['message'] }
        expect(issue_messages).to include(match(/No hierarchy defined/))
      end

      it 'returns hierarchy_levels: 0' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['hierarchy_levels']).to eq(0)
      end
    end

    context 'when config_path: hierarchy level with name' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: "Named Level"
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'uses the name in hierarchy output' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['hierarchy'].first['name']).to eq('Named Level')
      end

      it 'does not warn about missing name' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).not_to include(match(/has no name/))
      end
    end

    context 'when config_path: hierarchy level without name' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about the missing name' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/has no name/))
      end

      it 'uses a fallback name like "Level 1"' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['hierarchy'].first['name']).to match(/Level 1/)
      end
    end

    context 'when config_path: hierarchy level with single path' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'puts the single path in the paths array' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['hierarchy'].first['paths']).to eq(['common.yaml'])
      end
    end

    context 'when config_path: hierarchy level with paths array' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Multi
              paths:
                - nodes/%{trusted.certname}.yaml
                - common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns all paths in the paths array' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['hierarchy'].first['paths']).to eq(['nodes/%{trusted.certname}.yaml', 'common.yaml'])
      end
    end

    context 'when config_path: hierarchy level without paths' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: No Paths
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about missing paths' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/has no paths/))
      end
    end

    context 'when config_path: hierarchy level with mapped_paths' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Mapped
              mapped_paths:
                - facts.roles
                - role
                - "roles/%{role}.yaml" # rubocop:disable Style/FormatStringToken
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'does not warn about missing paths when mapped_paths is set' do
        result = described_class.call({ 'config_path' => config_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).not_to include(match(/has no paths/))
      end
    end

    context 'when check_hierarchy=true: static path that does not exist' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
        # data/ dir does not exist, so data/common.yaml won't exist
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about the missing static path' do
        result = described_class.call({ 'config_path' => config_path, 'check_hierarchy' => true })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/Hierarchy path does not exist/))
      end
    end

    context 'when check_hierarchy=true: path with %{ interpolation' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Per Node
              path: "nodes/%{trusted.certname}.yaml"
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'skips interpolated paths and does not warn about them' do
        result = described_class.call({ 'config_path' => config_path, 'check_hierarchy' => true })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).not_to include(match(/Hierarchy path does not exist/))
      end
    end

    context 'when check_hierarchy=true: static path that exists' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
        File.write(File.join(tmpdir, 'data', 'common.yaml'), "---\n")
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'does not warn about an existing static path' do
        result = described_class.call({ 'config_path' => config_path, 'check_hierarchy' => true })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).not_to include(match(/Hierarchy path does not exist/))
      end
    end

    context 'when config_path: YAML syntax error' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        File.write(config_path, "---\nversion: 5\nhierarchy: [\n  bad yaml\n")
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns an error response' do
        result = described_class.call({ 'config_path' => config_path })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/YAML syntax error/)
      end
    end

    # ── data_path branch ──────────────────────────────────────────────────────

    context 'when data_path: non-existent file' do
      it 'returns an error response' do
        result = described_class.call({ 'data_path' => '/nonexistent/data.yaml' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/File not found/)
      end
    end

    context 'when data_path: valid data file with namespaced keys' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:data_path) { File.join(tmpdir, 'common.yaml') }

      before do
        File.write(data_path, <<~YAML)
          ---
          ntp::servers:
            - 0.pool.ntp.org
          ssh::permit_root_login: false
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns valid: true with no issues' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
        expect(data['issues']).to be_empty
      end

      it 'returns the correct key_count' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['key_count']).to eq(2)
      end

      it 'returns the path in the response' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['path']).to eq(data_path)
      end

      it 'does not set isError' do
        result = described_class.call({ 'data_path' => data_path })
        expect(result[:isError]).to be_falsey
      end
    end

    context 'when data_path: data file that is not a Hash (null YAML document)' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:data_path) { File.join(tmpdir, 'null.yaml') }

      before do
        # A null YAML document loads as nil, which is not a Hash and correctly
        # triggers the non-Hash branch without hitting the Array#keys bug.
        File.write(data_path, "---\n~\n")
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'adds an issue about the invalid structure' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        issue_messages = data['issues'].map { |i| i['message'] }
        expect(issue_messages).to include(match(/must be a YAML hash/))
      end

      it 'marks valid: false' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end
    end

    context 'when data_path: data with non-namespaced keys' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:data_path) { File.join(tmpdir, 'common.yaml') }

      before do
        File.write(data_path, <<~YAML)
          ---
          server: myserver.example.com
          ntp::servers:
            - 0.pool.ntp.org
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about the non-namespaced key' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/is not namespaced/))
      end

      it 'does not warn about the namespaced key' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        # Only 'server' should be flagged, not 'ntp::servers'
        expect(warning_messages.count { |m| m.match?(/is not namespaced/) }).to eq(1)
      end
    end

    context 'when data_path: data with nil values' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:data_path) { File.join(tmpdir, 'common.yaml') }

      before do
        File.write(data_path, <<~YAML)
          ---
          ntp::servers:
          ssh::permit_root_login: false
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about nil values' do
        result = described_class.call({ 'data_path' => data_path })
        data = JSON.parse(result[:content].first[:text])
        warning_messages = data['warnings'].map { |w| w['message'] }
        expect(warning_messages).to include(match(/has nil value/))
      end
    end

    context 'when data_path: YAML syntax error' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:data_path) { File.join(tmpdir, 'bad.yaml') }

      before do
        File.write(data_path, "---\nkey: [\n  bad yaml\n")
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns an error response' do
        result = described_class.call({ 'data_path' => data_path })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/YAML syntax error/)
      end
    end

    # ── response format ───────────────────────────────────────────────────────

    context 'when response format' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:config_path) { File.join(tmpdir, 'hiera.yaml') }

      before do
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
        File.write(config_path, <<~YAML)
          ---
          version: 5
          defaults:
            datadir: data
            data_hash: yaml_data
          hierarchy:
            - name: Common
              path: common.yaml
        YAML
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a hash with a :content key' do
        result = described_class.call({ 'config_path' => config_path })
        expect(result).to have_key(:content)
      end

      it 'content is an array with a text entry of type text' do
        result = described_class.call({ 'config_path' => config_path })
        expect(result[:content]).to be_an(Array)
        expect(result[:content].first[:type]).to eq('text')
        expect(result[:content].first[:text]).to be_a(String)
      end

      it 'text is valid JSON' do
        result = described_class.call({ 'config_path' => config_path })
        expect { JSON.parse(result[:content].first[:text]) }.not_to raise_error
      end
    end
  end
end
