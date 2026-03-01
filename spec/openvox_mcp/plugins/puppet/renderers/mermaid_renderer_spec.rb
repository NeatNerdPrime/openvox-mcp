# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::Renderers::MermaidRenderer do
  subject(:renderer) { described_class.new }

  let(:check_result) do
    result = OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckResult.new(
      file_path: '/tmp/test.pp',
      check_name: 'test'
    )
    result.add(OpenvoxMCP::Plugins::Puppet::ErrorModel::CheckError.new(
      severity: :warning, message: 'Style issue'
    ))
    result
  end

  describe '#render' do
    it 'produces mermaid graph syntax' do
      output = renderer.render(check_result)
      expect(output).to include('```mermaid')
      expect(output).to include('flowchart TD')
    end
  end

  describe '#render_pipeline' do
    it 'produces mermaid pipeline graph' do
      pipeline = OpenvoxMCP::Plugins::Puppet::ErrorModel::PipelineResult.new
      pipeline.add_result(1, check_result)

      output = renderer.render_pipeline(pipeline)
      expect(output).to include('```mermaid')
      expect(output).to include('flowchart LR')
    end
  end
end
