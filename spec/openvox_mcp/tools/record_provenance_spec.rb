# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'json'
require 'yaml'

RSpec.describe OpenvoxMCP::Tools::RecordProvenance do
  let(:valid_commit) { 'abc123def456' }
  let(:valid_contributor) { 'Test Developer <dev@example.com>' }
  let(:valid_ai_tool) { 'Claude Opus 4.6 (Anthropic)' }
  let(:valid_ai_role) { 'AI-Co-Author' }

  describe '.call' do
    context 'with non-existent repo_path' do
      it 'returns an error response' do
        result = described_class.call(
          repo_path: '/nonexistent/path/that/does/not/exist',
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result.error?).to be true
      end

      it 'includes the repo_path in the error data' do
        result = described_class.call(
          repo_path: '/nonexistent/path',
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        data = JSON.parse(result.content.first[:text])
        expect(data['repo_path']).to eq('/nonexistent/path')
      end

      it 'has success: false in the response' do
        result = described_class.call(
          repo_path: '/nonexistent/path',
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        data = JSON.parse(result.content.first[:text])
        expect(data['success']).to be false
      end
    end

    context 'with invalid ai_role' do
      it 'returns a finding (not an error)' do
        Dir.mktmpdir do |dir|
          result = described_class.call(
            repo_path: dir,
            commit: valid_commit,
            contributor: valid_contributor,
            ai_tool: valid_ai_tool,
            ai_role: 'Invalid-Role'
          )
          expect(result.error?).to be false
        end
      end

      it 'has success: false in the response' do
        Dir.mktmpdir do |dir|
          result = described_class.call(
            repo_path: dir,
            commit: valid_commit,
            contributor: valid_contributor,
            ai_tool: valid_ai_tool,
            ai_role: 'Invalid-Role'
          )
          data = JSON.parse(result.content.first[:text])
          expect(data['success']).to be false
        end
      end

      it 'includes valid_roles in the finding data' do
        Dir.mktmpdir do |dir|
          result = described_class.call(
            repo_path: dir,
            commit: valid_commit,
            contributor: valid_contributor,
            ai_tool: valid_ai_tool,
            ai_role: 'Invalid-Role'
          )
          data = JSON.parse(result.content.first[:text])
          expect(data['valid_roles']).to be_an(Array)
          expect(data['valid_roles']).to include('AI-Co-Author', 'AI-Generated-By')
        end
      end

      it 'includes the provided invalid role in the finding data' do
        Dir.mktmpdir do |dir|
          result = described_class.call(
            repo_path: dir,
            commit: valid_commit,
            contributor: valid_contributor,
            ai_tool: valid_ai_tool,
            ai_role: 'Invalid-Role'
          )
          data = JSON.parse(result.content.first[:text])
          expect(data['provided']).to eq('Invalid-Role')
        end
      end
    end

    context 'with valid inputs and no files' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a success response' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result.error?).to be false
        data = JSON.parse(result.content.first[:text])
        expect(data['success']).to be true
      end

      it 'creates a .ai-provenance.yml file' do
        described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(File.exist?(File.join(tmpdir, OpenvoxMCP::Provenance::PROVENANCE_FILE))).to be true
      end

      it 'includes provenance_file path in the response' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        data = JSON.parse(result.content.first[:text])
        expected_path = File.join(tmpdir, OpenvoxMCP::Provenance::PROVENANCE_FILE)
        expect(data['provenance_file']).to eq(expected_path)
      end

      it 'includes entry in the response' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        data = JSON.parse(result.content.first[:text])
        expect(data['entry']).to be_a(Hash)
        expect(data['entry']['commit']).to eq(valid_commit)
        expect(data['entry']['contributor']).to eq(valid_contributor)
        expect(data['entry']['ai_tool']).to eq(valid_ai_tool)
        expect(data['entry']['ai_role']).to eq(valid_ai_role)
      end

      it 'appends a second entry to an existing provenance file' do
        described_class.call(
          repo_path: tmpdir,
          commit: 'first_commit',
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        described_class.call(
          repo_path: tmpdir,
          commit: 'second_commit',
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        provenance = OpenvoxMCP::Provenance.load(tmpdir)
        expect(provenance['entries'].length).to eq(2)
      end
    end

    context 'with files containing sources (string keys)' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      let(:files_with_string_keys) do
        [
          {
            'path' => 'lib/example.rb',
            'sources' => [
              {
                'type' => 'library_api',
                'reference' => 'SomeLibrary::Method',
                'url' => 'https://example.com/docs/method'
              }
            ]
          }
        ]
      end

      it 'records files with string-keyed source data' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role,
          files: files_with_string_keys
        )
        expect(result.error?).to be false
        data = JSON.parse(result.content.first[:text])
        expect(data['entry']['files']).not_to be_empty
        expect(data['entry']['files'].first['path']).to eq('lib/example.rb')
      end

      it 'includes the source in the recorded entry' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role,
          files: files_with_string_keys
        )
        data = JSON.parse(result.content.first[:text])
        file_entry = data['entry']['files'].first
        expect(file_entry['sources'].first['type']).to eq('library_api')
        expect(file_entry['sources'].first['reference']).to eq('SomeLibrary::Method')
      end
    end

    context 'with files containing sources (symbol keys)' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      let(:files_with_symbol_keys) do
        [
          {
            path: 'lib/example.rb',
            sources: [
              {
                type: 'documentation',
                reference: 'Some::Class',
                url: 'https://example.com/docs'
              }
            ]
          }
        ]
      end

      it 'records files with symbol-keyed source data' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role,
          files: files_with_symbol_keys
        )
        expect(result.error?).to be false
        data = JSON.parse(result.content.first[:text])
        expect(data['entry']['files'].first['path']).to eq('lib/example.rb')
      end

      it 'includes source type and reference from symbol keys' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role,
          files: files_with_symbol_keys
        )
        data = JSON.parse(result.content.first[:text])
        source = data['entry']['files'].first['sources'].first
        expect(source['type']).to eq('documentation')
        expect(source['reference']).to eq('Some::Class')
      end
    end

    context 'with sources containing author field' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'records the author field from string keys' do
        files = [
          {
            'path' => 'lib/example.rb',
            'sources' => [
              {
                'type' => 'external_source',
                'reference' => 'Blog post',
                'url' => 'https://example.com/specific/page',
                'author' => 'Jane Doe'
              }
            ]
          }
        ]
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role,
          files: files
        )
        data = JSON.parse(result.content.first[:text])
        source = data['entry']['files'].first['sources'].first
        expect(source['author']).to eq('Jane Doe')
      end
    end

    context 'when Provenance.validate_entry returns errors' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a finding (not an error) when validation fails' do
        # Provide a file with an invalid source type to trigger validation errors
        files = [
          {
            'path' => 'lib/example.rb',
            'sources' => [
              {
                'type' => 'invalid_source_type',
                'reference' => 'Something'
              }
            ]
          }
        ]
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role,
          files: files
        )
        expect(result.error?).to be false
        data = JSON.parse(result.content.first[:text])
        expect(data['success']).to be false
        expect(data['validation_errors']).to be_an(Array)
        expect(data['validation_errors']).not_to be_empty
      end
    end

    context 'when save raises a StandardError' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns an error response' do
        allow(OpenvoxMCP::Provenance).to receive(:add_entry).and_raise(StandardError, 'disk full')
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result.error?).to be true
      end

      it 'includes the error message in the response' do
        allow(OpenvoxMCP::Provenance).to receive(:add_entry).and_raise(StandardError, 'disk full')
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        data = JSON.parse(result.content.first[:text])
        expect(data['error']).to eq('disk full')
      end
    end

    context 'integrity verification' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'raises when version changes between load and save' do
        call_count = 0
        allow(OpenvoxMCP::Provenance).to receive(:load) do
          call_count += 1
          if call_count == 1
            { 'version' => '1.0', 'entries' => [] }
          else
            # After add_entry, return a different version
            { 'version' => '2.0', 'entries' => [{ 'commit' => valid_commit }] }
          end
        end
        allow(OpenvoxMCP::Provenance).to receive(:add_entry)

        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result.error?).to be true
        data = JSON.parse(result.content.first[:text])
        expect(data['error']).to match(/version changed/)
      end

      it 'raises when entry count is not incremented by exactly 1' do
        call_count = 0
        allow(OpenvoxMCP::Provenance).to receive(:load) do
          call_count += 1
          if call_count == 1
            { 'version' => '1.0', 'entries' => [] }
          else
            # After add_entry, return same count (not incremented)
            { 'version' => '1.0', 'entries' => [] }
          end
        end
        allow(OpenvoxMCP::Provenance).to receive(:add_entry)

        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result.error?).to be true
        data = JSON.parse(result.content.first[:text])
        expect(data['error']).to match(/expected.*entries/)
      end
    end

    context 'with existing provenance file' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        OpenvoxMCP::Provenance.init(tmpdir)
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'appends to the existing file' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result.error?).to be false
        provenance = OpenvoxMCP::Provenance.load(tmpdir)
        expect(provenance['entries'].length).to eq(1)
        expect(provenance['entries'].first['commit']).to eq(valid_commit)
      end
    end

    context 'response structure' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a ResponseHelper-compatible object' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result).to respond_to(:error?)
        expect(result).to respond_to(:content)
      end

      it 'content is an array with a text entry' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect(result.content).to be_an(Array)
        expect(result.content.first[:type]).to eq('text')
      end

      it 'text is valid JSON' do
        result = described_class.call(
          repo_path: tmpdir,
          commit: valid_commit,
          contributor: valid_contributor,
          ai_tool: valid_ai_tool,
          ai_role: valid_ai_role
        )
        expect { JSON.parse(result.content.first[:text]) }.not_to raise_error
      end
    end
  end
end
