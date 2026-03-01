# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require 'time'

module OpenvoxMCP
  # AI provenance tracking (B3).
  # Manages .ai-provenance.yml entries for AI source attribution.
  module Provenance
    PROVENANCE_FILE = '.ai-provenance.yml'
    PROVENANCE_VERSION = '1.0'

    # Valid source types for AI provenance
    SOURCE_TYPES = %w[
      library_api
      project_code
      documentation
      pattern
      external_source
    ].freeze

    # A single AI provenance entry linked to a commit.
    class Entry
      attr_accessor :commit, :date, :contributor, :ai_tool, :ai_role, :files

      def initialize(attrs = {})
        @commit = attrs[:commit]
        @date = attrs[:date] || Time.now.strftime('%Y-%m-%d')
        @contributor = attrs[:contributor]
        @ai_tool = attrs[:ai_tool]
        @ai_role = attrs[:ai_role]
        @files = attrs[:files] || []
      end

      def to_h
        {
          'commit' => @commit,
          'date' => @date,
          'contributor' => @contributor,
          'ai_tool' => @ai_tool,
          'ai_role' => @ai_role,
          'files' => @files.map(&:to_h)
        }
      end

      def valid?
        @commit && @contributor && @ai_tool && @ai_role
      end
    end

    # Maps a file to its AI-derived sources.
    class FileSource
      attr_accessor :path, :sources

      def initialize(attrs = {})
        @path = attrs[:path]
        @sources = attrs[:sources] || []
      end

      def to_h
        {
          'path' => @path,
          'sources' => @sources.map(&:to_h)
        }
      end
    end

    # An individual AI source reference (library, pattern, documentation, etc.).
    class Source
      attr_accessor :type, :reference, :url, :lines

      def initialize(attrs = {})
        @type = attrs[:type]
        @reference = attrs[:reference]
        @url = attrs[:url]
        @lines = attrs[:lines] # Optional: specific line numbers
      end

      def to_h
        result = {
          'type' => @type,
          'reference' => @reference
        }
        result['url'] = @url if @url
        result['lines'] = @lines if @lines
        result
      end

      def valid?
        SOURCE_TYPES.include?(@type) && @reference
      end
    end

    class << self
      # Load provenance file from a repository
      def load(repo_path)
        provenance_path = File.join(repo_path, PROVENANCE_FILE)
        return { 'version' => PROVENANCE_VERSION, 'entries' => [] } unless File.exist?(provenance_path)

        YAML.safe_load_file(provenance_path, permitted_classes: [Symbol, Time, Date]) || {
          'version' => PROVENANCE_VERSION,
          'entries' => []
        }
      end

      # Add a new provenance entry
      def add_entry(repo_path, entry)
        data = load(repo_path)
        data['entries'] ||= []
        data['entries'] << entry.to_h
        save(repo_path, data)
      end

      # Save provenance data to file
      def save(repo_path, data)
        provenance_path = File.join(repo_path, PROVENANCE_FILE)
        File.write(provenance_path, data.to_yaml)
      end

      # Find entries for a specific commit
      def find_by_commit(repo_path, commit_sha)
        data = load(repo_path)
        (data['entries'] || []).select { |e| e['commit']&.start_with?(commit_sha) }
      end

      # Find entries for a specific file
      def find_by_file(repo_path, file_path)
        data = load(repo_path)
        (data['entries'] || []).select do |entry|
          (entry['files'] || []).any? { |f| f['path'] == file_path }
        end
      end

      # Validate provenance entry format
      def validate_entry(entry_hash)
        errors = []
        validate_required_fields(entry_hash, errors)
        validate_file_sources(entry_hash['files'], errors)
        errors
      end

      def validate_required_fields(entry_hash, errors)
        %w[commit contributor ai_tool ai_role].each do |field|
          errors << "Missing #{field}" unless entry_hash[field]
        end
      end

      def validate_file_sources(files, errors)
        files&.each_with_index do |file, idx|
          errors << "File #{idx}: missing path" unless file['path']
          (file['sources'] || []).each_with_index do |source, sidx|
            validate_single_source(source, idx, sidx, errors)
          end
        end
      end

      def validate_single_source(source, file_idx, source_idx, errors)
        unless SOURCE_TYPES.include?(source['type'])
          errors << "File #{file_idx}, source #{source_idx}: invalid type '#{source['type']}'"
        end
        errors << "File #{file_idx}, source #{source_idx}: missing reference" unless source['reference']
      end

      # Generate a template provenance entry
      def template(commit:, contributor:, ai_tool:, ai_role:, files: [])
        Entry.new(
          commit: commit,
          contributor: contributor,
          ai_tool: ai_tool,
          ai_role: ai_role,
          files: files
        )
      end

      # Create an empty provenance file
      def init(repo_path)
        data = {
          'version' => PROVENANCE_VERSION,
          'entries' => []
        }
        save(repo_path, data)
      end
    end
  end
end
