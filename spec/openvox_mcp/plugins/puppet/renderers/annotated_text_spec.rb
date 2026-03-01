# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Renderers::AnnotatedText do
  subject(:renderer) { described_class.new }

  let(:check_result) do
    result = OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult.new(
      file_path: '/tmp/test.pp',
      check_name: 'test_check'
    )
    result.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(
      severity: :error,
      message: 'Unexpected token',
      file: '/tmp/test.pp',
      line: 5,
      column: 10,
      check_name: 'puppet_parser',
      suggestion: 'Check syntax near line 5',
      reference_uri: 'https://example.com/docs'
    ))
    result
  end

  describe '#render' do
    it 'produces annotated text output' do
      output = renderer.render(check_result)
      expect(output).to include('test_check')
      expect(output).to include('ERROR')
      expect(output).to include('Unexpected token')
    end

    it 'includes suggestions' do
      output = renderer.render(check_result)
      expect(output).to include('Suggestion:')
    end

    it 'includes references' do
      output = renderer.render(check_result)
      expect(output).to include('Reference:')
    end

    it 'shows pass for valid results' do
      valid = OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult.new(
        file_path: '/tmp/ok.pp', check_name: 'test'
      )
      output = renderer.render(valid)
      expect(output).to include('No issues found')
    end
  end

  describe '#render_pipeline' do
    it 'produces pipeline output with mermaid graph' do
      pipeline = OpenvoxMCP::Plugins::Puppet::ErrorModel::PipelineResult.new
      pipeline.add_result(1, check_result)

      output = renderer.render_pipeline(pipeline)
      expect(output).to include('Pipeline Results')
      expect(output).to include('mermaid')
    end
  end
end
