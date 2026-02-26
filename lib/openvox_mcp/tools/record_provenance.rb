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
          # Validate inputs
          unless File.directory?(repo_path)
            return ResponseHelper.error(
              'Repository path does not exist',
              { repo_path: repo_path }
            )
          end

          unless Trailers::AI_TRAILERS.key?(ai_role)
            return ResponseHelper.error(
              'Invalid AI role',
              {
                provided: ai_role,
                valid_roles: Trailers::AI_TRAILERS.keys
              }
            )
          end

          # Build file sources
          file_sources = files.map do |file|
            sources = (file['sources'] || file[:sources] || []).map do |source|
              Provenance::Source.new(
                type: source['type'] || source[:type],
                reference: source['reference'] || source[:reference],
                url: source['url'] || source[:url]
              )
            end

            Provenance::FileSource.new(
              path: file['path'] || file[:path],
              sources: sources
            )
          end

          # Create the entry
          entry = Provenance::Entry.new(
            commit: commit,
            contributor: contributor,
            ai_tool: ai_tool,
            ai_role: ai_role,
            files: file_sources
          )

          # Validate entry
          validation_errors = Provenance.validate_entry(entry.to_h)
          unless validation_errors.empty?
            return ResponseHelper.error(
              'Invalid provenance entry',
              { validation_errors: validation_errors }
            )
          end

          # Save to file
          begin
            Provenance.add_entry(repo_path, entry)
          rescue StandardError => e
            return ResponseHelper.error(
              'Failed to save provenance entry',
              { error: e.message }
            )
          end

          ResponseHelper.success(
            'Provenance entry recorded',
            {
              provenance_file: File.join(repo_path, Provenance::PROVENANCE_FILE),
              entry: entry.to_h
            }
          )
        end
      end
    end
  end
end
