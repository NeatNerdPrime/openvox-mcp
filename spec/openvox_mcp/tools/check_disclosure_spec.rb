# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'json'

RSpec.describe OpenvoxMCP::Tools::CheckDisclosure do
  describe '.call' do
    context 'with a valid AI-Co-Author trailer' do
      let(:message) do
        <<~MSG
          Add new feature

          AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
          Signed-off-by: Developer <dev@example.com>
        MSG
      end

      it 'returns a non-error response' do
        result = described_class.call(message: message)
        expect(result.error?).to be false
      end

      it 'reports has_disclosure: true' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['has_disclosure']).to be true
      end

      it 'reports all_formats_valid: true' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['all_formats_valid']).to be true
      end

      it 'does not include format_issues key' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data).not_to have_key('format_issues')
      end

      it 'reports disclosure_count of 1' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['disclosure_count']).to eq(1)
      end

      it 'builds a complete disclosure structure' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        disclosure = data['disclosures'].first
        expect(disclosure['type']).to eq('AI-Co-Author')
        expect(disclosure['tool']).to eq('Claude Opus')
        expect(disclosure['version']).to eq('4.6')
        expect(disclosure['provider']).to eq('Anthropic')
        expect(disclosure['email']).to eq('noreply@anthropic.com')
        expect(disclosure['raw']).to eq('Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>')
        expect(disclosure['valid']).to be true
      end

      it 'includes the description from AI_TRAILERS constant' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        disclosure = data['disclosures'].first
        expect(disclosure['description']).to eq(OpenvoxMCP::Trailers::AI_TRAILERS['AI-Co-Author'])
      end
    end

    context 'with multiple valid AI trailers' do
      let(:message) do
        <<~MSG
          Add new feature

          AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
          AI-Reviewed-By: GPT-4 1.0 (OpenAI) <noreply@openai.com>
          Signed-off-by: Developer <dev@example.com>
        MSG
      end

      it 'reports disclosure_count of 2' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['disclosure_count']).to eq(2)
      end

      it 'reports has_disclosure: true' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['has_disclosure']).to be true
      end

      it 'reports all_formats_valid: true' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['all_formats_valid']).to be true
      end

      it 'includes both disclosures with correct types' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        types = data['disclosures'].map { |d| d['type'] }
        expect(types).to include('AI-Co-Author', 'AI-Reviewed-By')
      end
    end

    context 'with an invalid format trailer' do
      let(:message) do
        <<~MSG
          Add new feature

          AI-Co-Author: just some text without proper format
          Signed-off-by: Developer <dev@example.com>
        MSG
      end

      it 'returns a non-error response' do
        result = described_class.call(message: message)
        expect(result.error?).to be false
      end

      it 'reports has_disclosure: true (trailer was found)' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['has_disclosure']).to be true
      end

      it 'reports all_formats_valid: false' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['all_formats_valid']).to be false
      end

      it 'includes format_issues' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data).to have_key('format_issues')
        expect(data['format_issues']).not_to be_empty
      end

      it 'format_issues contains type, value, and expected_format' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        issue = data['format_issues'].first
        expect(issue['type']).to eq('AI-Co-Author')
        expect(issue['value']).to eq('just some text without proper format')
        expect(issue['expected_format']).to include('Tool Name Version')
      end

      it 'includes an invalid disclosure entry' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        invalid = data['disclosures'].find { |d| d['valid'] == false }
        expect(invalid).not_to be_nil
        expect(invalid['type']).to eq('AI-Co-Author')
        expect(invalid['raw']).to eq('just some text without proper format')
      end
    end

    context 'with no AI trailers' do
      let(:message) do
        <<~MSG
          Add new feature

          Signed-off-by: Developer <dev@example.com>
        MSG
      end

      it 'returns a non-error response' do
        result = described_class.call(message: message)
        expect(result.error?).to be false
      end

      it 'reports has_disclosure: false' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['has_disclosure']).to be false
      end

      it 'reports disclosure_count of 0' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['disclosure_count']).to eq(0)
      end

      it 'reports all_formats_valid: true (no issues)' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['all_formats_valid']).to be true
      end

      it 'returns an empty disclosures array' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['disclosures']).to be_empty
      end
    end

    context 'with mix of valid and invalid trailers' do
      let(:message) do
        <<~MSG
          Add new feature

          AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
          AI-Assisted-By: badformat no parens
          Signed-off-by: Developer <dev@example.com>
        MSG
      end

      it 'reports has_disclosure: true' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['has_disclosure']).to be true
      end

      it 'reports all_formats_valid: false' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['all_formats_valid']).to be false
      end

      it 'reports disclosure_count of 2' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['disclosure_count']).to eq(2)
      end

      it 'has exactly one format issue' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['format_issues'].length).to eq(1)
      end

      it 'the format issue is for AI-Assisted-By' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['format_issues'].first['type']).to eq('AI-Assisted-By')
      end

      it 'has one valid and one invalid disclosure' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        valid_count = data['disclosures'].count { |d| d['valid'] == true }
        invalid_count = data['disclosures'].count { |d| d['valid'] == false }
        expect(valid_count).to eq(1)
        expect(invalid_count).to eq(1)
      end
    end

    context 'with AI-Generated-By trailer' do
      let(:message) do
        <<~MSG
          feat: auto-generated code

          AI-Generated-By: Claude 3.5 (Anthropic) <noreply@anthropic.com>
          Signed-off-by: Bot <bot@example.com>
        MSG
      end

      it 'correctly identifies AI-Generated-By type' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        expect(data['disclosures'].first['type']).to eq('AI-Generated-By')
      end

      it 'parses tool and version for simple tool name' do
        result = described_class.call(message: message)
        data = JSON.parse(result.content.first[:text])
        disclosure = data['disclosures'].first
        expect(disclosure['tool']).to eq('Claude')
        expect(disclosure['version']).to eq('3.5')
      end
    end

    context 'when response structure' do
      let(:message) do
        <<~MSG
          Simple commit

          AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
          Signed-off-by: Dev <dev@example.com>
        MSG
      end

      it 'returns a ResponseHelper-compatible object' do
        result = described_class.call(message: message)
        expect(result).to respond_to(:error?)
        expect(result).to respond_to(:content)
      end

      it 'content is an array with text entry' do
        result = described_class.call(message: message)
        expect(result.content).to be_an(Array)
        expect(result.content.first[:type]).to eq('text')
      end

      it 'text is valid JSON' do
        result = described_class.call(message: message)
        expect { JSON.parse(result.content.first[:text]) }.not_to raise_error
      end
    end
  end
end
