# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      # P4: Version matrix + bidirectional validation.
      #
      # Puppet 8/OpenVox = Full support
      # Puppet 7 = Full support
      # Puppet 6 = Limited (syntax only)
      # Puppet 9 = --upcoming flag (forward validation)
      module VersionSupport
        # Support levels for each major version
        SUPPORT_MATRIX = {
          '9' => { level: :upcoming, label: 'Upcoming (via --upcoming flag)', features: :full },
          '8' => { level: :full, label: 'Full support', features: :full },
          '7' => { level: :full, label: 'Full support', features: :full },
          '6' => { level: :limited, label: 'Limited (syntax validation only)', features: :syntax_only }
        }.freeze

        # Features available per support level
        FEATURES = {
          full: %i[
            syntax lint style catalog unit acceptance mutation
            hiera_syntax hiera_structure hiera_data hiera_lookup
            scaffold migrate dependencies
          ].freeze,
          syntax_only: %i[syntax].freeze
        }.freeze

        class << self
          # Check if a version is supported at all
          def supported?(version)
            major = extract_major(version)
            SUPPORT_MATRIX.key?(major)
          end

          # Get support level for a version
          def support_level(version)
            major = extract_major(version)
            entry = SUPPORT_MATRIX[major]
            return :unsupported unless entry

            entry[:level]
          end

          # Get human-readable label for version support
          def support_label(version)
            major = extract_major(version)
            entry = SUPPORT_MATRIX[major]
            return "Unsupported (Puppet #{major})" unless entry

            entry[:label]
          end

          # Get available features for a version
          def features_for(version)
            major = extract_major(version)
            entry = SUPPORT_MATRIX[major]
            return [] unless entry

            FEATURES[entry[:features]] || []
          end

          # Check if a specific feature is available for a version
          def feature_available?(version, feature)
            features_for(version).include?(feature.to_sym)
          end

          # P4: Bidirectional validation — backward (default)
          # Validates code against the target version, checking for deprecated features
          def validate_backward(version)
            major = extract_major(version)
            deprecations = DeprecationDb.for_version(major)

            {
              version: version,
              direction: :backward,
              deprecations: deprecations,
              deprecated_count: deprecations.size
            }
          end

          # P4: Bidirectional validation — forward (--upcoming)
          # Validates code against the next major version
          # Polarity flip: deprecations become errors, new features become warnings
          def validate_forward(version)
            major = extract_major(version)
            next_major = (major.to_i + 1).to_s

            # Deprecations in current version become errors in next
            current_deprecations = DeprecationDb.for_version(major)
            removed_in_next = DeprecationDb.removed_in(next_major)

            {
              version: version,
              target_version: next_major,
              direction: :forward,
              errors: removed_in_next,
              warnings: current_deprecations,
              error_count: removed_in_next.size,
              warning_count: current_deprecations.size
            }
          end

          # Return the full version matrix as a displayable structure
          def matrix
            SUPPORT_MATRIX.map do |version, info|
              {
                version: "Puppet #{version}",
                level: info[:level],
                label: info[:label],
                feature_count: (FEATURES[info[:features]] || []).size
              }
            end
          end

          private

          def extract_major(version)
            return version.to_s if version.to_s.match?(/\A\d\z/)

            version.to_s.split('.').first
          end
        end
      end
    end
  end
end
