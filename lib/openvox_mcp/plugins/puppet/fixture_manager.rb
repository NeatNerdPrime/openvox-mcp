# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      # P7c: Fixture manager — validates .fixtures.yml vs metadata.json,
      # generates fixtures from metadata (explicit action only).
      #
      # Merge-not-overwrite: hand-crafted entries are preserved.
      class FixtureManager
        attr_reader :module_path, :errors, :warnings

        def initialize(module_path)
          @module_path = module_path
          @errors = []
          @warnings = []
        end

        # Validate .fixtures.yml against metadata.json
        def validate
          @errors = []
          @warnings = []

          fixtures = load_fixtures
          metadata = load_metadata

          return validation_result unless fixtures && metadata

          check_metadata_deps_in_fixtures(metadata, fixtures)
          check_fixtures_exist(fixtures)

          validation_result
        end

        # Generate .fixtures.yml from metadata.json (merge, not overwrite)
        def generate
          metadata = load_metadata
          unless metadata
            return { success: false, error: 'metadata.json not found or invalid' }
          end

          existing = load_fixtures || { 'fixtures' => { 'forge_modules' => {} } }
          generated = generate_from_metadata(metadata)
          merged = merge_fixtures(existing, generated)

          {
            success: true,
            content: YAML.dump(merged),
            added_modules: count_new_modules(existing, merged),
            preserved_entries: count_preserved(existing, merged)
          }
        end

        private

        def fixtures_path
          File.join(@module_path, '.fixtures.yml')
        end

        def metadata_path
          File.join(@module_path, 'metadata.json')
        end

        def load_fixtures
          return nil unless File.exist?(fixtures_path)

          YAML.safe_load_file(fixtures_path, permitted_classes: [Symbol])
        rescue Psych::SyntaxError => e
          @errors << "Invalid .fixtures.yml YAML: #{e.message}"
          nil
        end

        def load_metadata
          return nil unless File.exist?(metadata_path)

          JSON.parse(File.read(metadata_path))
        rescue JSON::ParserError => e
          @errors << "Invalid metadata.json: #{e.message}"
          nil
        end

        def check_metadata_deps_in_fixtures(metadata, fixtures)
          deps = metadata.fetch('dependencies', [])
          forge_modules = fixtures.dig('fixtures', 'forge_modules') || {}
          repositories = fixtures.dig('fixtures', 'repositories') || {}

          all_fixture_names = forge_modules.keys + repositories.keys

          deps.each do |dep|
            dep_name = dep['name']
            # Module names may be 'owner/module' or 'owner-module'
            short_name = dep_name.split(%r{[-/]}).last

            unless all_fixture_names.any? { |f| f == short_name || f == dep_name }
              @warnings << "Dependency '#{dep_name}' from metadata.json is not in .fixtures.yml"
            end
          end
        end

        def check_fixtures_exist(fixtures)
          forge_modules = fixtures.dig('fixtures', 'forge_modules') || {}

          forge_modules.each do |name, config|
            next unless config.is_a?(Hash)

            # Check for version pins
            unless config['repo'] || config['ref']
              @warnings << "Fixture '#{name}' has no version pin"
            end
          end
        end

        def generate_from_metadata(metadata)
          deps = metadata.fetch('dependencies', [])
          forge_modules = {}

          deps.each do |dep|
            name = dep['name']
            short_name = name.split(%r{[-/]}).last
            version = dep['version_requirement']

            forge_modules[short_name] = if version
                                          { 'repo' => name, 'ref' => version }
                                        else
                                          { 'repo' => name }
                                        end
          end

          {
            'fixtures' => {
              'forge_modules' => forge_modules,
              'symlinks' => {
                metadata.fetch('name', '').split('-').last => '#{source_dir}'
              }
            }
          }
        end

        # Merge-not-overwrite: preserve hand-crafted entries
        def merge_fixtures(existing, generated)
          result = deep_dup(existing)

          generated_forge = generated.dig('fixtures', 'forge_modules') || {}
          existing_forge = result.dig('fixtures', 'forge_modules') || {}

          # Only add modules not already present
          generated_forge.each do |name, config|
            existing_forge[name] = config unless existing_forge.key?(name)
          end

          result['fixtures'] ||= {}
          result['fixtures']['forge_modules'] = existing_forge

          # Preserve symlinks from generated if not present
          generated_symlinks = generated.dig('fixtures', 'symlinks') || {}
          existing_symlinks = result.dig('fixtures', 'symlinks') || {}
          generated_symlinks.each do |name, target|
            existing_symlinks[name] = target unless existing_symlinks.key?(name)
          end
          result['fixtures']['symlinks'] = existing_symlinks unless existing_symlinks.empty?

          result
        end

        def deep_dup(obj)
          case obj
          when Hash then obj.transform_values { |v| deep_dup(v) }
          when Array then obj.map { |v| deep_dup(v) }
          else obj
          end
        end

        def count_new_modules(existing, merged)
          existing_names = (existing.dig('fixtures', 'forge_modules') || {}).keys
          merged_names = (merged.dig('fixtures', 'forge_modules') || {}).keys
          (merged_names - existing_names).size
        end

        def count_preserved(existing, merged)
          existing_names = (existing.dig('fixtures', 'forge_modules') || {}).keys
          merged_names = (merged.dig('fixtures', 'forge_modules') || {}).keys
          (existing_names & merged_names).size
        end

        def validation_result
          {
            valid: @errors.empty?,
            errors: @errors,
            warnings: @warnings,
            error_count: @errors.size,
            warning_count: @warnings.size
          }
        end
      end
    end
  end
end
