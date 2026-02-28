# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Renderers::JsonRenderer do
  subject(:renderer) { described_class.new }

  let(:check_result) do
    OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult.new(
      file_path: '/tmp/test.pp',
      check_name: 'test_check'
    )
  end

  describe '#render' do
    it 'produces valid JSON' do
      output = renderer.render(check_result)
      parsed = JSON.parse(output)
      expect(parsed).to include('valid' => true)
    end

    it 'includes errors in JSON' do
      check_result.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(
        severity: :error, message: 'Bad syntax'
      ))
      output = renderer.render(check_result)
      parsed = JSON.parse(output)
      expect(parsed['errors']).not_to be_empty
    end
  end

  describe '#render_pipeline' do
    it 'produces valid JSON for pipeline' do
      pipeline = OpenvoxMCP::Plugins::Puppet::ErrorModel::PipelineResult.new
      pipeline.add_result(1, check_result)

      output = renderer.render_pipeline(pipeline)
      parsed = JSON.parse(output)
      expect(parsed).to include('status')
    end
  end
end
