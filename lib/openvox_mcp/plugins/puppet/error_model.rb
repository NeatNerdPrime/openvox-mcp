# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      # P6: Internal error model for all check_* tools.
      #
      # Provides structured error objects that are rendered through
      # swappable renderers (annotated_text, json, dot, mermaid).
      module ErrorModel
        # Individual check error/warning/info
        class CheckError
          attr_reader :severity, :message, :file, :line, :column,
                      :check_name, :suggestion, :reference_uri

          # @param severity [Symbol] :error, :warning, or :info
          # @param message [String] Human-readable error message
          # @param file [String, nil] File path
          # @param line [Integer, nil] Line number
          # @param column [Integer, nil] Column number
          # @param check_name [String, nil] Name of the check that produced this
          # @param suggestion [String, nil] Deterministic fix suggestion
          # @param reference_uri [String, nil] Documentation reference
          def initialize(severity:, message:, file: nil, line: nil, column: nil,
                         check_name: nil, suggestion: nil, reference_uri: nil)
            @severity = severity.to_sym
            @message = message
            @file = file
            @line = line
            @column = column
            @check_name = check_name
            @suggestion = suggestion
            @reference_uri = reference_uri
          end

          def error?
            @severity == :error
          end

          def warning?
            @severity == :warning
          end

          def info?
            @severity == :info
          end

          def location
            parts = [@file]
            parts << @line if @line
            parts << @column if @column
            parts.compact.join(':')
          end

          def to_h
            {
              severity: @severity,
              message: @message,
              file: @file,
              line: @line,
              column: @column,
              check_name: @check_name,
              suggestion: @suggestion,
              reference_uri: @reference_uri
            }.compact
          end
        end

        # Result from a single check operation on a single file
        class CheckResult
          attr_reader :entries, :file_path, :check_name, :duration

          def initialize(file_path:, check_name:, duration: nil)
            @entries = []
            @file_path = file_path
            @check_name = check_name
            @duration = duration
          end

          def add(entry)
            @entries << entry
            self
          end

          def errors
            @entries.select(&:error?)
          end

          def warnings
            @entries.select(&:warning?)
          end

          def infos
            @entries.select(&:info?)
          end

          def valid?
            errors.empty?
          end

          def error_count
            errors.size
          end

          def warning_count
            warnings.size
          end

          def total_count
            @entries.size
          end

          def to_h
            {
              valid: valid?,
              file_path: @file_path,
              check_name: @check_name,
              duration: @duration,
              errors: errors.map(&:to_h),
              warnings: warnings.map(&:to_h),
              infos: infos.map(&:to_h),
              error_count: error_count,
              warning_count: warning_count
            }.compact
          end
        end

        # P6c: Multi-file error with primary + secondary locations and waiver
        class MultiFileError < CheckError
          attr_reader :secondary_locations, :waiver_text

          def initialize(secondary_locations: [], waiver_text: nil, **kwargs)
            super(**kwargs)
            @secondary_locations = secondary_locations
            @waiver_text = waiver_text
          end

          def multi_file?
            !@secondary_locations.empty?
          end

          def to_h
            super.merge({
              secondary_locations: @secondary_locations.map(&:to_h),
              waiver_text: @waiver_text
            }.compact)
          end
        end

        # Secondary location reference for multi-file errors
        class SecondaryLocation
          attr_reader :file, :line, :column, :role

          def initialize(file:, line: nil, column: nil, role: nil)
            @file = file
            @line = line
            @column = column
            @role = role
          end

          def to_h
            { file: @file, line: @line, column: @column, role: @role }.compact
          end
        end

        # Pipeline result aggregating multiple check levels
        class PipelineResult
          attr_reader :results_by_level, :started_at

          def initialize
            @results_by_level = {}
            @started_at = Time.now
          end

          def add_result(level, result)
            @results_by_level[level] = result
            self
          end

          def overall_status
            if @results_by_level.values.all?(&:valid?)
              :passed
            else
              :failed
            end
          end

          def passed_levels
            @results_by_level.select { |_, r| r.valid? }.keys
          end

          def failed_levels
            @results_by_level.reject { |_, r| r.valid? }.keys
          end

          def total_errors
            @results_by_level.values.sum(&:error_count)
          end

          def total_warnings
            @results_by_level.values.sum(&:warning_count)
          end

          def duration
            Time.now - @started_at
          end

          def to_h
            {
              status: overall_status,
              levels: @results_by_level.transform_values(&:to_h),
              passed: passed_levels,
              failed: failed_levels,
              total_errors: total_errors,
              total_warnings: total_warnings,
              duration: duration
            }
          end
        end
      end
    end
  end
end
