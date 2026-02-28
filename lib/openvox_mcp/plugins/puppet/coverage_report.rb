# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      # P7b: 4-metric combined coverage report.
      #
      # Metrics:
      # 1. SimpleCov line/branch coverage
      # 2. Manifest coverage (AST-based — classes/defines with specs)
      # 3. Resource coverage (catalog-based — resources exercised in tests)
      # 4. Mutation score (mutant survival rate)
      class CoverageReport
        attr_reader :module_path

        def initialize(module_path)
          @module_path = module_path
        end

        # Generate combined coverage report
        def generate
          {
            module_path: @module_path,
            metrics: {
              line_coverage: line_coverage,
              manifest_coverage: manifest_coverage,
              resource_coverage: resource_coverage,
              mutation_score: mutation_score
            },
            summary: summary,
            generated_at: Time.now.iso8601
          }
        end

        private

        # Metric 1: SimpleCov line/branch coverage
        def line_coverage
          coverage_path = File.join(@module_path, 'coverage', '.last_run.json')
          return { available: false, reason: 'No SimpleCov data found' } unless File.exist?(coverage_path)

          data = JSON.parse(File.read(coverage_path))
          {
            available: true,
            line: data.dig('result', 'line') || data.dig('result', 'covered_percent'),
            branch: data.dig('result', 'branch'),
            source: coverage_path
          }
        rescue StandardError => e
          { available: false, reason: e.message }
        end

        # Metric 2: Manifest coverage (classes/defines that have specs)
        def manifest_coverage
          manifests = Dir.glob(File.join(@module_path, 'manifests', '**', '*.pp'))
          specs = Dir.glob(File.join(@module_path, 'spec', '{classes,defines}', '**', '*_spec.rb'))

          return { available: false, reason: 'No manifests found' } if manifests.empty?

          # Extract class/define names from manifests
          manifest_names = manifests.map { |m| manifest_name(m) }.compact

          # Extract tested names from spec files
          spec_names = specs.map { |s| spec_name(s) }.compact

          covered = manifest_names.select { |n| spec_names.include?(n) }
          percentage = manifests.empty? ? 0.0 : (covered.size.to_f / manifest_names.size * 100).round(1)

          {
            available: true,
            total_manifests: manifest_names.size,
            covered_manifests: covered.size,
            uncovered: (manifest_names - covered),
            percentage: percentage
          }
        end

        # Metric 3: Resource coverage (placeholder — requires catalog compilation)
        def resource_coverage
          # This metric requires catalog compilation with coverage tracking
          # which is only available during rspec-puppet runs with
          # RSpec::Puppet::Coverage enabled
          coverage_file = File.join(@module_path, 'spec', 'coverage.json')

          if File.exist?(coverage_file)
            data = JSON.parse(File.read(coverage_file))
            {
              available: true,
              total_resources: data['total'] || 0,
              covered_resources: data['covered'] || 0,
              percentage: data['percentage'] || 0.0
            }
          else
            { available: false, reason: 'Enable RSpec::Puppet::Coverage in spec_helper.rb' }
          end
        rescue StandardError => e
          { available: false, reason: e.message }
        end

        # Metric 4: Mutation score
        def mutation_score
          # Check for mutant results
          mutant_log = Dir.glob(File.join(@module_path, '.mutant-output', '**', '*.json')).first

          if mutant_log
            data = JSON.parse(File.read(mutant_log))
            {
              available: true,
              total_mutations: data['total'] || 0,
              killed: data['killed'] || 0,
              survived: data['survived'] || 0,
              score: data['score'] || 0.0
            }
          else
            { available: false, reason: 'Run puppet/check_mutation to generate mutation data' }
          end
        rescue StandardError => e
          { available: false, reason: e.message }
        end

        def summary
          metrics = generate_raw_metrics
          available = metrics.select { |_, v| v[:available] }

          {
            metrics_available: available.size,
            metrics_total: 4,
            overall_health: calculate_health(available)
          }
        end

        def generate_raw_metrics
          {
            line: line_coverage,
            manifest: manifest_coverage,
            resource: resource_coverage,
            mutation: mutation_score
          }
        end

        def calculate_health(available_metrics)
          return 'unknown' if available_metrics.empty?

          scores = available_metrics.filter_map do |_key, data|
            data[:percentage] || data[:line] || data[:score]
          end

          return 'unknown' if scores.empty?

          avg = scores.sum / scores.size
          if avg >= 80
            'good'
          elsif avg >= 60
            'fair'
          else
            'needs_improvement'
          end
        end

        def manifest_name(path)
          relative = path.sub("#{@module_path}/manifests/", '').sub('.pp', '')
          relative.tr('/', '::')
        end

        def spec_name(path)
          relative = path.sub("#{@module_path}/spec/classes/", '')
                         .sub("#{@module_path}/spec/defines/", '')
                         .sub('_spec.rb', '')
          relative.tr('/', '::')
        end
      end
    end
  end
end
