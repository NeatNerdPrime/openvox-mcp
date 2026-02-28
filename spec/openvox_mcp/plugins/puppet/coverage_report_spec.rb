# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::CoverageReport do
  let(:module_path) { Dir.mktmpdir }

  subject(:report) { described_class.new(module_path) }

  after { FileUtils.rm_rf(module_path) }

  describe '#generate' do
    it 'returns a structured report' do
      result = report.generate
      expect(result).to include(:module_path, :metrics, :summary, :generated_at)
    end

    it 'includes all 4 metrics' do
      result = report.generate
      metrics = result[:metrics]
      expect(metrics).to include(
        :line_coverage,
        :manifest_coverage,
        :resource_coverage,
        :mutation_score
      )
    end

    context 'with no data available' do
      it 'reports metrics as unavailable' do
        result = report.generate
        metrics = result[:metrics]
        expect(metrics[:line_coverage][:available]).to be false
        expect(metrics[:resource_coverage][:available]).to be false
        expect(metrics[:mutation_score][:available]).to be false
      end
    end

    context 'with manifests but no specs' do
      before do
        FileUtils.mkdir_p(File.join(module_path, 'manifests'))
        File.write(File.join(module_path, 'manifests', 'init.pp'), "class mymodule {}\n")
        FileUtils.mkdir_p(File.join(module_path, 'spec', 'classes'))
      end

      it 'reports manifest coverage' do
        result = report.generate
        manifest = result[:metrics][:manifest_coverage]
        expect(manifest[:available]).to be true
        expect(manifest[:total_manifests]).to eq(1)
        expect(manifest[:covered_manifests]).to eq(0)
        expect(manifest[:percentage]).to eq(0.0)
      end
    end
  end
end
