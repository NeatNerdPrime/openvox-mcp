# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Prompts::CommitMessage do
  let(:base_args) do
    {
      'summary' => 'Add new feature',
      'ai_role' => 'AI-Co-Author',
      'ai_tool' => 'Claude Opus 4.6',
      'ai_provider' => 'Anthropic',
      'author_name' => 'Test Developer',
      'author_email' => 'dev@example.com'
    }
  end

  describe '.template' do
    context 'with all required fields' do
      it 'returns an MCP::Prompt::Result' do
        result = described_class.template(base_args)
        expect(result).to be_a(MCP::Prompt::Result)
      end

      it 'has exactly one message' do
        result = described_class.template(base_args)
        expect(result.messages.length).to eq(1)
      end

      it 'message has role assistant' do
        result = described_class.template(base_args)
        expect(result.messages.first.role).to eq('assistant')
      end

      it 'description is set' do
        result = described_class.template(base_args)
        expect(result.description).to eq('Commit message with AI disclosure')
      end

      it 'content text includes the summary line' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('Add new feature')
      end

      it 'content text includes the ai_role' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('AI-Co-Author')
      end

      it 'content text includes the author_name' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('Test Developer')
      end
    end

    context 'when parse_tool_name' do
      it 'parses "Claude 4.6" into tool=Claude, version=4.6' do
        args = base_args.merge('ai_tool' => 'Claude 4.6')
        result = described_class.template(args)
        text = result.messages.first.content.text
        # Trailer should include "Claude" (not "Claude Opus") and version 4.6
        expect(text).to include('Claude 4.6')
        expect(text).not_to include('Claude Opus 4.6')
      end

      it 'parses "Claude Opus 4.6" into tool="Claude Opus", version=4.6' do
        args = base_args.merge('ai_tool' => 'Claude Opus 4.6')
        result = described_class.template(args)
        text = result.messages.first.content.text
        expect(text).to include('Claude Opus 4.6')
      end

      it 'parses "Claude" (no version) into tool=Claude, version=unknown' do
        args = base_args.merge('ai_tool' => 'Claude')
        result = described_class.template(args)
        text = result.messages.first.content.text
        expect(text).to include('unknown')
      end

      it 'handles multi-word tool name with version correctly' do
        args = base_args.merge('ai_tool' => 'GPT 4o 1.0')
        result = described_class.template(args)
        text = result.messages.first.content.text
        # "GPT 4o" is the tool, "1.0" is the version
        expect(text).to include('GPT 4o')
        expect(text).to include('1.0')
      end
    end

    context 'when build_commit_message with body' do
      it 'includes a blank line between summary and body' do
        args = base_args.merge('body' => 'This is the detailed description.')
        result = described_class.template(args)
        text = result.messages.first.content.text
        # The commit message block between ``` markers should have blank line
        commit_block = text.scan(/```\n(.*?)```/m).first&.first
        expect(commit_block).not_to be_nil
        expect(commit_block).to include("Add new feature\n\nThis is the detailed description.")
      end

      it 'includes the body text' do
        args = base_args.merge('body' => 'Detailed body content here.')
        result = described_class.template(args)
        text = result.messages.first.content.text
        expect(text).to include('Detailed body content here.')
      end
    end

    context 'when build_commit_message without body' do
      it 'does not include an extra blank line when body is nil' do
        args = base_args.dup
        args.delete('body')
        result = described_class.template(args)
        text = result.messages.first.content.text
        commit_block = text.scan(/```\n(.*?)```/m).first&.first
        expect(commit_block).not_to be_nil
        # Should not have two consecutive blank lines from missing body
        expect(commit_block).not_to match(/\n\n\n/)
      end
    end

    context 'when build_commit_message with empty body' do
      it 'treats an empty body as absent' do
        args = base_args.merge('body' => '')
        result = described_class.template(args)
        text = result.messages.first.content.text
        commit_block = text.scan(/```\n(.*?)```/m).first&.first
        expect(commit_block).not_to be_nil
        expect(commit_block).not_to match(/\n\n\n/)
      end

      it 'treats a whitespace-only body as absent' do
        args = base_args.merge('body' => '   ')
        result = described_class.template(args)
        text = result.messages.first.content.text
        commit_block = text.scan(/```\n(.*?)```/m).first&.first
        expect(commit_block).not_to match(/\n\n\n/)
      end
    end

    context 'when trailer generation' do
      it 'includes the ai_role in the generated trailer' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('AI-Co-Author:')
      end

      it 'includes the provider in the generated trailer' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('Anthropic')
      end

      it 'works with AI-Generated-By role' do
        args = base_args.merge('ai_role' => 'AI-Generated-By')
        result = described_class.template(args)
        text = result.messages.first.content.text
        expect(text).to include('AI-Generated-By:')
      end
    end

    context 'when DCO sign-off line' do
      it 'includes Signed-off-by with author_name' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('Signed-off-by: Test Developer')
      end

      it 'includes Signed-off-by with author_email' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('<dev@example.com>')
      end

      it 'formats as "Signed-off-by: Name <email>"' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('Signed-off-by: Test Developer <dev@example.com>')
      end
    end

    context 'when extract_params with string keys' do
      it 'accesses string-keyed args correctly' do
        result = described_class.template(base_args)
        text = result.messages.first.content.text
        expect(text).to include('Add new feature')
        expect(text).to include('Test Developer')
      end
    end

    context 'when extract_params with symbol keys' do
      let(:symbol_args) do
        {
          summary: 'Symbol key summary',
          ai_role: 'AI-Assisted-By',
          ai_tool: 'GPT-4 1.0',
          ai_provider: 'OpenAI',
          author_name: 'Symbol Author',
          author_email: 'symbol@example.com'
        }
      end

      it 'accesses symbol-keyed args correctly' do
        result = described_class.template(symbol_args)
        text = result.messages.first.content.text
        expect(text).to include('Symbol key summary')
        expect(text).to include('Symbol Author')
        expect(text).to include('AI-Assisted-By:')
      end

      it 'includes the correct email' do
        result = described_class.template(symbol_args)
        text = result.messages.first.content.text
        expect(text).to include('symbol@example.com')
      end
    end

    context 'with mixed string and symbol keys' do
      it 'prefers symbol key when both present by checking symbol first via ||' do
        mixed_args = base_args.merge(summary: 'Symbol summary takes precedence')
        result = described_class.template(mixed_args)
        text = result.messages.first.content.text
        # Symbol key is checked first, so symbol summary wins
        expect(text).to include('Symbol summary takes precedence')
      end
    end
  end
end
