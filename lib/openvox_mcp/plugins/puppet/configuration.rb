# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      # P4a: Configuration-first, auto-detect fallback.
      #
      # Reads puppet plugin configuration from .openvox-mcp.yml puppet section.
      # Falls back to auto-detection from metadata.json and puppet binary only
      # when no explicit configuration is present.
      class Configuration
        METADATA_FILE = 'metadata.json'

        # Supported configuration keys under the `puppet` section
        VALID_KEYS = %w[
          target_version
          puppet_binary_path
          container_image
          container_mode
          strictness
          suggestion_mode
          reference_mode
          waiver_mode
          renderer
        ].freeze

        # Default values
        DEFAULTS = {
          'strictness' => 'warning',
          'suggestion_mode' => 'deterministic',
          'reference_mode' => 'resource_uri',
          'waiver_mode' => 'advisory',
          'renderer' => 'annotated_text',
          'container_mode' => false
        }.freeze

        attr_reader :target_version, :puppet_binary_path, :container_image,
                    :container_mode, :strictness, :suggestion_mode,
                    :reference_mode, :waiver_mode, :renderer,
                    :source

        def initialize(working_directory: nil)
          @working_directory = working_directory || Dir.pwd
          @source = :defaults
          apply_defaults
          load_configuration
        end

        # Whether configuration was loaded from file (vs auto-detected)
        def configured?
          @source == :config_file
        end

        # Whether auto-detection was used
        def auto_detected?
          @source == :auto_detect
        end

        def to_h
          {
            target_version: @target_version,
            puppet_binary_path: @puppet_binary_path,
            container_image: @container_image,
            container_mode: @container_mode,
            strictness: @strictness,
            suggestion_mode: @suggestion_mode,
            reference_mode: @reference_mode,
            waiver_mode: @waiver_mode,
            renderer: @renderer,
            source: @source
          }
        end

        private

        def apply_defaults
          DEFAULTS.each do |key, value|
            instance_variable_set(:"@#{key}", value)
          end
          @target_version = nil
          @puppet_binary_path = nil
          @container_image = nil
        end

        # P4a: Config first, auto-detect only when no config present
        def load_configuration
          if load_from_config_file
            @source = :config_file
          else
            auto_detect
            @source = @target_version ? :auto_detect : :defaults
          end
        end

        def load_from_config_file
          config_path = find_config_file
          return false unless config_path

          config = YAML.safe_load_file(config_path, permitted_classes: [Symbol])
          return false unless config.is_a?(Hash)

          puppet_config = config.dig('plugins', 'puppet') || config['puppet']
          return false unless puppet_config.is_a?(Hash)

          apply_config(puppet_config)
          true
        end

        def find_config_file
          dir = @working_directory
          while dir != '/'
            config_path = File.join(dir, '.openvox-mcp.yml')
            return config_path if File.exist?(config_path)

            dir = File.dirname(dir)
          end
          nil
        end

        def apply_config(config)
          config.each do |key, value|
            next unless VALID_KEYS.include?(key)

            instance_variable_set(:"@#{key}", value)
          end
        end

        # Auto-detect from metadata.json and puppet binary
        def auto_detect
          detect_from_metadata
          detect_puppet_binary unless @puppet_binary_path
        end

        def detect_from_metadata
          metadata_path = File.join(@working_directory, METADATA_FILE)
          return unless File.exist?(metadata_path)

          metadata = JSON.parse(File.read(metadata_path))

          # Extract puppet version requirement from dependencies
          puppet_dep = metadata.fetch('requirements', []).find do |req|
            req['name'] == 'puppet'
          end

          return unless puppet_dep

          @target_version = extract_version(puppet_dep['version_requirement'])
        rescue JSON::ParserError
          nil
        end

        def detect_puppet_binary
          puppet_path = find_executable('puppet')
          @puppet_binary_path = puppet_path if puppet_path
        end

        def find_executable(name)
          ENV['PATH']&.split(File::PATH_SEPARATOR)&.each do |dir|
            path = File.join(dir, name)
            return path if File.executable?(path) && !File.directory?(path)
          end
          nil
        end

        # Extract major version from version requirement string
        # e.g., ">= 7.0.0 < 9.0.0" -> "8" (most recent full-support)
        def extract_version(requirement)
          return nil unless requirement

          # Match major version numbers
          versions = requirement.scan(/(\d+)\.\d+\.\d+/).flatten.map(&:to_i)
          return nil if versions.empty?

          # Use the highest mentioned version as target
          versions.max.to_s
        end
      end
    end
  end
end
