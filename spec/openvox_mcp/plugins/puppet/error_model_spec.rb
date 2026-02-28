# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::ErrorModel do
  describe OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError do
    subject(:error) do
      described_class.new(
        severity: :error,
        message: 'Syntax error',
        file: '/tmp/test.pp',
        line: 10,
        column: 5,
        check_name: 'puppet_parser',
        suggestion: 'Fix the syntax',
        reference_uri: 'https://example.com'
      )
    end

    it 'stores all attributes' do
      expect(error.severity).to eq(:error)
      expect(error.message).to eq('Syntax error')
      expect(error.file).to eq('/tmp/test.pp')
      expect(error.line).to eq(10)
      expect(error.column).to eq(5)
    end

    it 'reports severity correctly' do
      expect(error).to be_error
      expect(error).not_to be_warning
      expect(error).not_to be_info
    end

    it 'formats location' do
      expect(error.location).to eq('/tmp/test.pp:10:5')
    end

    it 'converts to hash' do
      hash = error.to_h
      expect(hash).to include(severity: :error, message: 'Syntax error')
      expect(hash).not_to have_key(nil)
    end
  end

  describe OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult do
    subject(:result) do
      described_class.new(file_path: '/tmp/test.pp', check_name: 'test_check')
    end

    it 'starts empty and valid' do
      expect(result).to be_valid
      expect(result.total_count).to eq(0)
    end

    it 'tracks errors' do
      result.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(
        severity: :error, message: 'Bad'
      ))
      expect(result).not_to be_valid
      expect(result.error_count).to eq(1)
    end

    it 'separates errors, warnings, and infos' do
      result.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(severity: :error, message: 'E'))
      result.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(severity: :warning, message: 'W'))
      result.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(severity: :info, message: 'I'))

      expect(result.errors.size).to eq(1)
      expect(result.warnings.size).to eq(1)
      expect(result.infos.size).to eq(1)
      expect(result.total_count).to eq(3)
    end

    it 'converts to hash' do
      hash = result.to_h
      expect(hash).to include(:valid, :file_path, :check_name, :errors, :warnings, :infos)
    end
  end

  describe OpenvoxMCP::Plugins::Puppet::ErrorModel::MultiFileError do
    it 'tracks secondary locations' do
      secondary = OpenvoxMCP::Plugins::Puppet::ErrorModel::SecondaryLocation.new(
        file: '/tmp/other.pp', line: 20, role: 'dependency'
      )

      error = described_class.new(
        severity: :error,
        message: 'Cross-file issue',
        file: '/tmp/main.pp',
        line: 10,
        secondary_locations: [secondary],
        waiver_text: 'May have downstream effects'
      )

      expect(error).to be_multi_file
      expect(error.secondary_locations.size).to eq(1)
      expect(error.waiver_text).to include('downstream')
    end
  end

  describe OpenvoxMCP::Plugins::Puppet::ErrorModel::PipelineResult do
    subject(:pipeline) { described_class.new }

    it 'starts with no results' do
      expect(pipeline.results_by_level).to be_empty
    end

    it 'tracks results by level' do
      result = OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult.new(
        file_path: '/tmp/test.pp', check_name: 'syntax'
      )
      pipeline.add_result(1, result)

      expect(pipeline.results_by_level).to have_key(1)
      expect(pipeline.overall_status).to eq(:passed)
    end

    it 'reports failure when any level has errors' do
      good = OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult.new(
        file_path: '/tmp/test.pp', check_name: 'syntax'
      )
      bad = OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult.new(
        file_path: '/tmp/test.pp', check_name: 'lint'
      )
      bad.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(
        severity: :error, message: 'Lint failure'
      ))

      pipeline.add_result(1, good)
      pipeline.add_result(2, bad)

      expect(pipeline.overall_status).to eq(:failed)
      expect(pipeline.passed_levels).to eq([1])
      expect(pipeline.failed_levels).to eq([2])
    end
  end
end
