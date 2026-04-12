# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Trailers do
  describe '.parse_ai_trailer' do
    it 'parses a valid AI trailer' do
      result = described_class.parse_ai_trailer(
        'Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>'
      )

      expect(result).to eq({
                             tool: 'Claude Opus',
                             version: '4.6',
                             provider: 'Anthropic',
                             email: 'noreply@anthropic.com'
                           })
    end

    it 'parses a self-hosted model trailer' do
      result = described_class.parse_ai_trailer(
        'Llama 3.3 (self-hosted) <noreply@localhost>'
      )

      expect(result).to eq({
                             tool: 'Llama',
                             version: '3.3',
                             provider: 'self-hosted',
                             email: 'noreply@localhost'
                           })
    end

    it 'returns nil for invalid format' do
      expect(described_class.parse_ai_trailer('invalid')).to be_nil
      expect(described_class.parse_ai_trailer('Claude')).to be_nil
      expect(described_class.parse_ai_trailer('')).to be_nil
    end
  end

  describe '.extract_trailers' do
    it 'extracts trailers from a commit message' do
      message = <<~MSG
        Add new feature

        This adds a cool new feature.

        AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
        Signed-off-by: Test User <test@example.com>
      MSG

      trailers = described_class.extract_trailers(message)

      expect(trailers).to have_key('AI-Co-Author')
      expect(trailers).to have_key('Signed-off-by')
      expect(trailers['AI-Co-Author'].first).to include('Claude')
    end

    it 'handles multiple trailers of the same type' do
      message = <<~MSG
        Merge changes

        Signed-off-by: User One <one@example.com>
        Signed-off-by: User Two <two@example.com>
      MSG

      trailers = described_class.extract_trailers(message)
      expect(trailers['Signed-off-by'].size).to eq(2)
    end

    it 'returns empty hash for messages without trailers' do
      expect(described_class.extract_trailers('Simple commit')).to eq({})
    end
  end

  describe '.has_ai_disclosure?' do
    it 'returns true when Style 1 AI trailer present' do
      trailers = { 'AI-Co-Author' => ['Claude (Anthropic)'] }
      expect(described_class.has_ai_disclosure?(trailers)).to be true
    end

    it 'returns true when Style 2 Co-authored-by identifies an AI tool' do
      trailers = { 'Co-authored-by' => ['Claude Opus 4.6 (1M context) <noreply@anthropic.com>'] }
      expect(described_class.has_ai_disclosure?(trailers)).to be true
    end

    it 'returns true for Co-authored-by with GPT reference' do
      trailers = { 'Co-authored-by' => ['GPT-4o <noreply@openai.com>'] }
      expect(described_class.has_ai_disclosure?(trailers)).to be true
    end

    it 'returns true for Co-authored-by with self-hosted model' do
      trailers = { 'Co-authored-by' => ['Llama 3.3 70B (self-hosted) <noreply@localhost>'] }
      expect(described_class.has_ai_disclosure?(trailers)).to be true
    end

    it 'returns false when Co-authored-by is a human co-author' do
      trailers = { 'Co-authored-by' => ['Jane Doe <jane@example.com>'] }
      expect(described_class.has_ai_disclosure?(trailers)).to be false
    end

    it 'returns false when no AI trailer' do
      trailers = { 'Signed-off-by' => ['User <email>'] }
      expect(described_class.has_ai_disclosure?(trailers)).to be false
    end

    it 'returns true when mixed human and AI Co-authored-by present' do
      trailers = {
        'Co-authored-by' => [
          'Jane Doe <jane@example.com>',
          'Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>'
        ]
      }
      expect(described_class.has_ai_disclosure?(trailers)).to be true
    end
  end

  describe '.ai_tool_value?' do
    it 'identifies Claude references' do
      expect(described_class.ai_tool_value?('Claude Opus 4.6 <noreply@anthropic.com>')).to be true
    end

    it 'identifies GPT references' do
      expect(described_class.ai_tool_value?('GPT-4o <noreply@openai.com>')).to be true
    end

    it 'identifies Gemini references' do
      expect(described_class.ai_tool_value?('Gemini Pro <noreply@google.com>')).to be true
    end

    it 'does not flag human names' do
      expect(described_class.ai_tool_value?('Jane Doe <jane@example.com>')).to be false
    end

    it 'does not flag human names with AI-like substrings' do
      expect(described_class.ai_tool_value?('Claire Smith <claire@example.com>')).to be false
    end
  end

  describe '.has_dco_signoff?' do
    it 'returns true when Signed-off-by present' do
      trailers = { 'Signed-off-by' => ['User <email>'] }
      expect(described_class.has_dco_signoff?(trailers)).to be true
    end

    it 'returns false when missing' do
      trailers = { 'AI-Co-Author' => ['Claude'] }
      expect(described_class.has_dco_signoff?(trailers)).to be false
    end
  end

  describe '.generate_trailer' do
    it 'generates a properly formatted trailer' do
      result = described_class.generate_trailer(
        'AI-Co-Author',
        tool: 'Claude',
        version: '4.6',
        provider: 'Anthropic'
      )

      expect(result).to eq(
        'AI-Co-Author: Claude 4.6 (Anthropic) <noreply@anthropic.com>'
      )
    end
  end
end
