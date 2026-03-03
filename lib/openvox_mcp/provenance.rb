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

    # Characters that require quoting in YAML scalar values
    YAML_SPECIAL_CHARS = Regexp.new('[:#\{\}\[\],&*?|>!%@`\'"\\\\]')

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
      attr_accessor :type, :reference, :url, :lines, :author

      def initialize(attrs = {})
        @type = attrs[:type]
        @reference = attrs[:reference]
        @url = attrs[:url]
        @lines = attrs[:lines] # Optional: specific line numbers
        @author = attrs[:author] # Optional: author for blog posts, forum answers
      end

      def to_h
        result = {
          'type' => @type,
          'reference' => @reference
        }
        result['url'] = @url if @url
        result['lines'] = @lines if @lines
        result['author'] = @author if @author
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

      # Save provenance data to file (yamllint-compliant output)
      def save(repo_path, data)
        provenance_path = File.join(repo_path, PROVENANCE_FILE)
        yaml = format_yaml(data)
        File.write(provenance_path, yaml)
      end

      # Format data as yamllint-compliant YAML
      # Uses a manual emitter for full control over indentation and quoting
      def format_yaml(data)
        lines = ['---']
        emit_mapping(lines, data, 0)
        "#{lines.join("\n")}\n"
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

        validate_external_source(source, file_idx, source_idx, errors) if source['type'] == 'external_source'
      end

      def validate_external_source(source, file_idx, source_idx, errors)
        url = source['url']
        prefix = "File #{file_idx}, source #{source_idx}"

        unless url
          errors << "#{prefix}: external_source requires 'url'"
          return
        end

        return unless url.match?(%r{^https?://[^/]+/?$})

        errors << "#{prefix}: URL '#{url}' is too vague — should reference a specific page, not just a domain"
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

      private

      # Emit a YAML mapping (hash) at the given indentation level
      def emit_mapping(lines, hash, indent)
        prefix = ' ' * indent
        hash.each do |key, value|
          case value
          when Hash
            lines << "#{prefix}#{key}:"
            emit_mapping(lines, value, indent + 2)
          when Array
            if value.empty?
              lines << "#{prefix}#{key}: []"
            else
              lines << "#{prefix}#{key}:"
              emit_sequence(lines, value, indent + 2)
            end
          else
            lines << "#{prefix}#{key}: #{format_scalar(value)}"
          end
        end
      end

      # Emit a YAML sequence (array) at the given indentation level
      def emit_sequence(lines, array, indent)
        prefix = ' ' * indent
        array.each do |item|
          case item
          when Hash
            emit_sequence_mapping(lines, item, prefix, indent)
          else
            lines << "#{prefix}- #{format_scalar(item)}"
          end
        end
      end

      # Emit a mapping that is an item in a sequence (first key shares line with -)
      def emit_sequence_mapping(lines, hash, prefix, indent)
        first_key = true
        hash.each do |key, value|
          if first_key
            emit_sequence_first_key(lines, key, value, prefix, indent)
            first_key = false
          else
            emit_sequence_rest_key(lines, key, value, indent)
          end
        end
      end

      # Emit the first key of a hash inside a sequence (on same line as -)
      def emit_sequence_first_key(lines, key, value, prefix, indent)
        case value
        when Hash
          lines << "#{prefix}- #{key}:"
          emit_mapping(lines, value, indent + 4)
        when Array
          if value.empty?
            lines << "#{prefix}- #{key}: []"
          else
            lines << "#{prefix}- #{key}:"
            emit_sequence(lines, value, indent + 4)
          end
        else
          lines << "#{prefix}- #{key}: #{format_scalar(value)}"
        end
      end

      # Emit subsequent keys of a hash inside a sequence
      def emit_sequence_rest_key(lines, key, value, indent)
        inner_prefix = ' ' * (indent + 2)
        case value
        when Hash
          lines << "#{inner_prefix}#{key}:"
          emit_mapping(lines, value, indent + 4)
        when Array
          if value.empty?
            lines << "#{inner_prefix}#{key}: []"
          else
            lines << "#{inner_prefix}#{key}:"
            emit_sequence(lines, value, indent + 4)
          end
        else
          lines << "#{inner_prefix}#{key}: #{format_scalar(value)}"
        end
      end

      # Format a scalar value with proper YAML quoting
      def format_scalar(value)
        case value
        when nil then "''"
        when String then quote_string(value)
        else value.to_s
        end
      end

      # Quote a string value if it contains special YAML characters
      def quote_string(str)
        return "''" if str.empty?
        return str if plain_scalar?(str)

        if str.include?("'")
          "\"#{str.gsub('\\', '\\\\\\\\').gsub('"', '\\"')}\""
        else
          "'#{str}'"
        end
      end

      # Check if a string can be represented as a plain (unquoted) YAML scalar
      def plain_scalar?(str)
        # Must not look like a boolean, null, or number
        return false if %w[true false null yes no on off].include?(str.downcase)
        return false if str.match?(/\A-?\d+(\.\d+)?\z/)

        # Must not contain special YAML characters that require quoting
        return false if str.match?(YAML_SPECIAL_CHARS)
        # Must not start with special indicators
        return false if str.match?(/\A[-?:>|@`]/)

        true
      end
    end
  end
end
