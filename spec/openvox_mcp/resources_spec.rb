# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'json'

RSpec.describe OpenvoxMCP::Resources do
  # Reset the memoized handler map before each test to avoid cross-test caching.
  before do
    described_class.instance_variable_set(:@resource_handlers, nil)
  end

  # ── RESOURCE_DEFINITIONS ────────────────────────────────────────────────────

  describe 'RESOURCE_DEFINITIONS' do
    it 'contains exactly 8 resource definitions' do
      expect(described_class::RESOURCE_DEFINITIONS.size).to eq(8)
    end

    it 'every definition has the required keys: uri, name, title, description, mime_type' do
      required_keys = %i[uri name title description mime_type]
      described_class::RESOURCE_DEFINITIONS.each do |defn|
        required_keys.each do |key|
          expect(defn).to have_key(key), "definition #{defn[:uri].inspect} is missing key :#{key}"
        end
      end
    end

    it 'all URIs are unique' do
      uris = described_class::RESOURCE_DEFINITIONS.map { |d| d[:uri] }
      expect(uris.uniq).to eq(uris)
    end

    it 'all names are unique' do
      names = described_class::RESOURCE_DEFINITIONS.map { |d| d[:name] }
      expect(names.uniq).to eq(names)
    end
  end

  # ── read_resource: unknown URI ──────────────────────────────────────────────

  describe '.read_resource' do
    context 'unknown URI' do
      it 'returns an empty array' do
        result = described_class.read_resource('openvox://policy/nonexistent')
        expect(result).to eq([])
      end
    end

    # ── openvox://policy/summary ──────────────────────────────────────────────

    context 'openvox://policy/summary' do
      subject(:result) { described_class.read_resource('openvox://policy/summary') }

      it 'returns a single-element array' do
        expect(result.size).to eq(1)
      end

      it 'has mimeType text/plain' do
        expect(result.first[:mimeType]).to eq('text/plain')
      end

      it 'has non-empty text content' do
        expect(result.first[:text]).to be_a(String)
        expect(result.first[:text]).not_to be_empty
      end

      it 'echoes the URI back' do
        expect(result.first[:uri]).to eq('openvox://policy/summary')
      end
    end

    # ── openvox://policy/full ─────────────────────────────────────────────────

    context 'openvox://policy/full' do
      subject(:result) { described_class.read_resource('openvox://policy/full') }

      it 'has mimeType application/json' do
        expect(result.first[:mimeType]).to eq('application/json')
      end

      it 'returns parseable JSON' do
        expect { JSON.parse(result.first[:text]) }.not_to raise_error
      end

      it 'has a version key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('version')
      end

      it 'has a principles key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('principles')
      end

      it 'has an areas key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('areas')
      end
    end

    # ── openvox://policy/licenses ─────────────────────────────────────────────

    context 'openvox://policy/licenses' do
      subject(:result) { described_class.read_resource('openvox://policy/licenses') }

      it 'has mimeType application/json' do
        expect(result.first[:mimeType]).to eq('application/json')
      end

      it 'returns parseable JSON' do
        expect { JSON.parse(result.first[:text]) }.not_to raise_error
      end

      it 'has a preferred key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('preferred')
      end

      it 'has an accepted key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('accepted')
      end

      it 'has a rejected key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('rejected')
      end
    end

    # ── openvox://policy/dco ──────────────────────────────────────────────────

    context 'openvox://policy/dco' do
      subject(:result) { described_class.read_resource('openvox://policy/dco') }

      it 'has mimeType text/plain' do
        expect(result.first[:mimeType]).to eq('text/plain')
      end

      it 'contains "Developer Certificate of Origin"' do
        expect(result.first[:text]).to include('Developer Certificate of Origin')
      end

      it 'is non-empty' do
        expect(result.first[:text]).not_to be_empty
      end
    end

    # ── openvox://policy/provenance-format ────────────────────────────────────

    context 'openvox://policy/provenance-format' do
      subject(:result) { described_class.read_resource('openvox://policy/provenance-format') }

      it 'has mimeType application/json' do
        expect(result.first[:mimeType]).to eq('application/json')
      end

      it 'returns parseable JSON' do
        expect { JSON.parse(result.first[:text]) }.not_to raise_error
      end

      it 'has a version key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('version')
      end

      it 'has a file_name key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('file_name')
      end

      it 'has a source_types key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('source_types')
      end

      it 'has a schema key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('schema')
      end
    end

    # ── openvox://policy/trailers ─────────────────────────────────────────────

    context 'openvox://policy/trailers' do
      subject(:result) { described_class.read_resource('openvox://policy/trailers') }

      it 'has mimeType application/json' do
        expect(result.first[:mimeType]).to eq('application/json')
      end

      it 'returns parseable JSON' do
        expect { JSON.parse(result.first[:text]) }.not_to raise_error
      end

      it 'has an ai_trailers key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('ai_trailers')
      end

      it 'has a format key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('format')
      end

      it 'has an examples key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('examples')
      end
    end

    # ── openvox://policy/deny-list ────────────────────────────────────────────

    context 'openvox://policy/deny-list' do
      subject(:result) { described_class.read_resource('openvox://policy/deny-list') }

      it 'has mimeType application/json' do
        expect(result.first[:mimeType]).to eq('application/json')
      end

      it 'returns parseable JSON' do
        expect { JSON.parse(result.first[:text]) }.not_to raise_error
      end

      it 'returns a non-empty hash' do
        data = JSON.parse(result.first[:text])
        expect(data).to be_a(Hash)
        expect(data).not_to be_empty
      end
    end

    # ── openvox://policy/protected-files ─────────────────────────────────────

    context 'openvox://policy/protected-files' do
      subject(:result) { described_class.read_resource('openvox://policy/protected-files') }

      it 'has mimeType application/json' do
        expect(result.first[:mimeType]).to eq('application/json')
      end

      it 'returns parseable JSON' do
        expect { JSON.parse(result.first[:text]) }.not_to raise_error
      end

      it 'has a governance_files key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('governance_files')
      end

      it 'has an ai_files key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('ai_files')
      end

      it 'has a lock_files key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('lock_files')
      end

      it 'has a config_files key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('config_files')
      end

      it 'has a license_patterns key' do
        data = JSON.parse(result.first[:text])
        expect(data).to have_key('license_patterns')
      end
    end
  end

  # ── register_governance_resources ───────────────────────────────────────────

  describe '.register_governance_resources' do
    # Minimal server double: collects resources and captures the read handler block.
    let(:server) do
      Struct.new(:resources, :read_handler) do
        def resources_read_handler(&block)
          self.read_handler = block
        end
      end.new([], nil)
    end

    before do
      described_class.register_governance_resources(server)
    end

    it 'registers exactly 8 resources on the server' do
      expect(server.resources.size).to eq(8)
    end

    it 'registers MCP::Resource objects' do
      server.resources.each do |resource|
        expect(resource).to be_a(MCP::Resource)
      end
    end

    it 'each registered resource has the correct URI' do
      expected_uris = described_class::RESOURCE_DEFINITIONS.map { |d| d[:uri] }
      actual_uris = server.resources.map { |r| r.uri }
      expect(actual_uris).to match_array(expected_uris)
    end

    it 'installs a resources_read_handler on the server' do
      expect(server.read_handler).to be_a(Proc)
    end

    it 'the read handler delegates to read_resource with the URI from params' do
      result = server.read_handler.call({ uri: 'openvox://policy/dco' })
      expect(result).not_to be_empty
      expect(result.first[:mimeType]).to eq('text/plain')
    end

    it 'the read handler returns [] for an unknown URI' do
      result = server.read_handler.call({ uri: 'openvox://policy/unknown' })
      expect(result).to eq([])
    end
  end
end
