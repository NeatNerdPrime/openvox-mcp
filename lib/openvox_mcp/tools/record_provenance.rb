# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Record AI provenance information.
    module RecordProvenance
      class << self
        def call(repo_path:, commit:, contributor:, ai_tool:, ai_role:, files: [])
          error = validate_inputs(repo_path, ai_role)
          return error if error

          file_sources = build_file_sources(files)
          entry = build_entry(commit, contributor, ai_tool, ai_role, file_sources)

          error = validate_entry(entry)
          return error if error

          save_entry(repo_path, entry)
        end

        private

        def validate_inputs(repo_path, ai_role)
          unless File.directory?(repo_path)
            return ResponseHelper.error(
              'Repository path does not exist',
              { repo_path: repo_path }
            )
          end

          return if Trailers::AI_TRAILERS.key?(ai_role)

          ResponseHelper.finding(
            'Invalid AI role',
            { provided: ai_role, valid_roles: Trailers::AI_TRAILERS.keys }
          )
        end

        def build_file_sources(files)
          files.map do |file|
            sources = build_sources(file)
            Provenance::FileSource.new(
              path: file['path'] || file[:path],
              sources: sources
            )
          end
        end

        def build_sources(file)
          (file['sources'] || file[:sources] || []).map do |source|
            Provenance::Source.new(
              type: source['type'] || source[:type],
              reference: source['reference'] || source[:reference],
              url: source['url'] || source[:url],
              author: source['author'] || source[:author]
            )
          end
        end

        def build_entry(commit, contributor, ai_tool, ai_role, file_sources)
          Provenance::Entry.new(
            commit: commit,
            contributor: contributor,
            ai_tool: ai_tool,
            ai_role: ai_role,
            files: file_sources
          )
        end

        def validate_entry(entry)
          validation_errors = Provenance.validate_entry(entry.to_h)
          return if validation_errors.empty?

          ResponseHelper.finding(
            'Invalid provenance entry',
            { validation_errors: validation_errors }
          )
        end

        def save_entry(repo_path, entry)
          before = Provenance.load(repo_path)
          before_count = (before['entries'] || []).length
          before_version = before['version']

          Provenance.add_entry(repo_path, entry)

          after = Provenance.load(repo_path)
          verify_integrity(before_version, before_count, after)

          ResponseHelper.success(
            'Provenance entry recorded',
            {
              provenance_file: File.join(repo_path, Provenance::PROVENANCE_FILE),
              entry: entry.to_h
            }
          )
        rescue StandardError => e
          ResponseHelper.error(
            'Failed to save provenance entry',
            { error: e.message }
          )
        end

        def verify_integrity(expected_version, expected_count, after_data)
          actual_version = after_data['version']
          actual_count = (after_data['entries'] || []).length

          if actual_version != expected_version
            raise "Integrity violation: version changed from '#{expected_version}' to '#{actual_version}'"
          end
          return if actual_count == expected_count + 1

          raise "Integrity violation: expected #{expected_count + 1} entries, got #{actual_count}"
        end
      end
    end
  end
end
