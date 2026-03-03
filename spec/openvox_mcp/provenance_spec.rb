# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'yaml'

RSpec.describe OpenvoxMCP::Provenance do
  let(:tmp_dir) { Dir.mktmpdir }
  let(:provenance_path) { File.join(tmp_dir, '.ai-provenance.yml') }
  let(:base_entry_hash) do
    { 'commit' => 'abc123', 'contributor' => 'Test', 'ai_tool' => 'Claude', 'ai_role' => 'AI-Co-Author' }
  end

  after { FileUtils.remove_entry(tmp_dir) }

  def make_entry(commit: 'abc123', contributor: 'Test <t@example.com>', role: 'AI-Co-Author')
    OpenvoxMCP::Provenance::Entry.new(
      commit: commit, contributor: contributor, ai_tool: 'Claude', ai_role: role, files: []
    )
  end

  describe '.format_yaml' do
    it 'produces YAML with indented sequences' do
      data = {
        'version' => '1.0',
        'entries' => [{ 'commit' => 'abc123',
                        'files' => [{ 'path' => 'lib/foo.rb',
                                      'sources' => [{ 'type' => 'pattern', 'reference' => 'test' }] }] }]
      }
      yaml = described_class.format_yaml(data)

      expect(yaml.lines.find { |l| l.strip == 'entries:' }).not_to be_nil

      parsed = YAML.safe_load(yaml)
      expect(parsed['version']).to eq('1.0')
      expect(parsed['entries'].length).to eq(1)
      expect(parsed['entries'][0]['commit']).to eq('abc123')
    end

    it 'quotes strings with special YAML characters' do
      data = {
        'version' => '1.0',
        'entries' => [base_entry_hash.merge(
          'contributor' => 'Test User <test@example.com>',
          'ai_tool' => 'Claude Opus 4.6 (Anthropic)',
          'files' => []
        )]
      }
      yaml = described_class.format_yaml(data)

      expect(yaml).to include("'Test User <test@example.com>'")
      expect(YAML.safe_load(yaml)['entries'][0]['contributor']).to eq('Test User <test@example.com>')
    end

    it 'handles values containing single quotes by double-quoting' do
      data = {
        'version' => '1.0',
        'entries' => [base_entry_hash.merge('contributor' => "O'Brien <o@example.com>", 'files' => [])]
      }
      yaml = described_class.format_yaml(data)

      expect(YAML.safe_load(yaml)['entries'][0]['contributor']).to eq("O'Brien <o@example.com>")
    end
  end

  describe '.save and .load round-trip' do
    let(:full_entry) do
      base_entry_hash.merge(
        'date' => '2026-03-02', 'contributor' => 'Test User <test@example.com>',
        'ai_tool' => 'Claude Opus 4.6 (Anthropic)',
        'files' => [{ 'path' => 'lib/foo.rb',
                      'sources' => [{ 'type' => 'pattern', 'reference' => 'Factory method' }] }]
      )
    end

    it 'saves and loads data correctly' do
      data = { 'version' => '1.0', 'entries' => [full_entry] }
      described_class.save(tmp_dir, data)
      loaded = described_class.load(tmp_dir)

      expect(loaded['version']).to eq('1.0')
      expect(loaded['entries'].length).to eq(1)
      expect(loaded['entries'][0]['commit']).to eq('abc123')
      expect(loaded['entries'][0]['files'][0]['path']).to eq('lib/foo.rb')
    end

    it 'produces YAML without document end marker issues' do
      described_class.save(tmp_dir, { 'version' => '1.0', 'entries' => [] })
      expect(File.read(provenance_path)).to start_with('---')
    end
  end

  describe '.validate_entry' do
    def entry_with_source(source_hash)
      base_entry_hash.merge('files' => [{ 'path' => 'lib/foo.rb', 'sources' => [source_hash] }])
    end

    it 'rejects vague external_source URLs' do
      entry = entry_with_source('type' => 'external_source', 'reference' => 'Packager.io',
                                'url' => 'https://dl.packager.io')
      expect(described_class.validate_entry(entry)).to include(match(/too vague/))
    end

    it 'accepts specific external_source URLs' do
      entry = entry_with_source(
        'type' => 'external_source', 'reference' => 'Packager.io install guide',
        'url' => 'https://dl.packager.io/srv/opf/openproject/stable/14/installer/debian-12.sh'
      )
      expect(described_class.validate_entry(entry)).not_to include(match(/too vague/))
    end

    it 'requires url for external_source type' do
      entry = entry_with_source('type' => 'external_source', 'reference' => 'Some source')
      expect(described_class.validate_entry(entry)).to include(match(/external_source requires 'url'/))
    end

    it 'does not require url for non-external_source types' do
      entry = entry_with_source('type' => 'pattern', 'reference' => 'Factory method')
      expect(described_class.validate_entry(entry)).to be_empty
    end
  end

  describe OpenvoxMCP::Provenance::Source do
    it 'serializes author field when present' do
      source = described_class.new(
        type: 'external_source', reference: 'Blog post',
        url: 'https://example.com/blog/puppet-modules', author: 'Jane Doe'
      )
      expect(source.to_h['author']).to eq('Jane Doe')
    end

    it 'omits author field when nil' do
      source = described_class.new(type: 'pattern', reference: 'Factory method')
      expect(source.to_h).not_to have_key('author')
    end
  end

  describe '.add_entry integrity' do
    it 'preserves version and increments entry count by 1' do
      described_class.init(tmp_dir)
      before = described_class.load(tmp_dir)
      expect(before['entries'].length).to eq(0)

      described_class.add_entry(tmp_dir, make_entry)

      after = described_class.load(tmp_dir)
      expect(after['version']).to eq(before['version'])
      expect(after['entries'].length).to eq(1)
    end

    it 'appends entries without modifying existing ones' do
      described_class.init(tmp_dir)
      described_class.add_entry(tmp_dir, make_entry(commit: 'abc123'))
      described_class.add_entry(tmp_dir, make_entry(commit: 'def456', role: 'AI-Assisted-By'))

      data = described_class.load(tmp_dir)
      expect(data['entries'].length).to eq(2)
      expect(data['entries'][0]['commit']).to eq('abc123')
      expect(data['entries'][1]['commit']).to eq('def456')
    end
  end
end
