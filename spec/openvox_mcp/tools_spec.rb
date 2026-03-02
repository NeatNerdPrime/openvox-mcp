# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Tools do
  describe OpenvoxMCP::Tools::ValidateCommit do
    it 'validates a compliant commit' do
      message = <<~MSG
        Add new feature

        AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
        Signed-off-by: Test User <test@example.com>
        Human-Reviewed-By: Reviewer <reviewer@example.com>
      MSG

      response = described_class.call(
        message: message,
        author_email: 'test@example.com',
        tier: 'core'
      )

      result = JSON.parse(response.content.first[:text])
      expect(result['valid']).to be true
    end

    it 'detects missing DCO' do
      message = 'Simple commit without DCO'

      response = described_class.call(message: message, tier: 'external')
      result = JSON.parse(response.content.first[:text])

      expect(result['valid']).to be false
      expect(result['issues']).to include(match(/DCO sign-off/))
    end
  end

  describe OpenvoxMCP::Tools::ValidateLicense do
    it 'accepts GPL-3.0-only' do
      response = described_class.call(spdx_id: 'GPL-3.0-only')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be true
      expect(result['status']).to eq('preferred')
    end

    it 'accepts MIT' do
      response = described_class.call(spdx_id: 'MIT')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be true
      expect(result['status']).to eq('accepted')
    end

    it 'rejects BSL-1.1' do
      response = described_class.call(spdx_id: 'BSL-1.1')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result['status']).to eq('rejected')
    end
  end

  describe OpenvoxMCP::Tools::CheckFileAccess do
    it 'allows access to normal files' do
      response = described_class.call(path: '/project/lib/foo.rb', operation: 'write')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be true
    end

    it 'denies access to deny-listed files' do
      response = described_class.call(path: '/home/user/.ssh/id_rsa', operation: 'read')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result['reason']).to eq('deny_list')
    end

    it 'allows read but denies write to protected files' do
      read_response = described_class.call(path: '/project/LICENSE', operation: 'read')
      read_result = JSON.parse(read_response.content.first[:text])
      expect(read_result['allowed']).to be true

      write_response = described_class.call(path: '/project/LICENSE', operation: 'write')
      write_result = JSON.parse(write_response.content.first[:text])
      expect(write_result['allowed']).to be false
    end

    it 'returns append_via_tool for .ai-provenance.yml write' do
      response = described_class.call(path: '/project/.ai-provenance.yml', operation: 'write')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result['append_via_tool']).to be true
      expect(result['tool']).to eq('record_provenance')
      expect(result['success']).to be true
    end

    it 'allows read access to .ai-provenance.yml' do
      response = described_class.call(path: '/project/.ai-provenance.yml', operation: 'read')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be true
      expect(result['protected']).to be true
    end

    it 'still denies write for .ai-waiver.yml (not append-only)' do
      response = described_class.call(path: '/project/.ai-waiver.yml', operation: 'write')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result).not_to have_key('append_via_tool')
    end
  end

  describe OpenvoxMCP::Tools::GetPolicy do
    it 'returns full policy with area=all' do
      response = described_class.call(area: 'all')
      result = JSON.parse(response.content.first[:text])

      expect(result['version']).not_to be_nil
      expect(result['areas']).to have_key('A')
    end

    it 'returns specific area' do
      response = described_class.call(area: 'A')
      result = JSON.parse(response.content.first[:text])

      expect(result['area']['name']).to eq('Attribution & Disclosure')
    end
  end

  describe OpenvoxMCP::Tools::GetTier do
    it 'classifies OpenVox repos as Tier 1' do
      response = described_class.call(repo_path: 'https://github.com/OpenVoxProject/openvox-mcp')
      result = JSON.parse(response.content.first[:text])

      expect(result['tier']).to eq('core')
      expect(result['mandatory_enforcement']).to be true
    end

    it 'classifies other repos as Tier 3' do
      response = described_class.call(repo_path: '/home/user/my-project')
      result = JSON.parse(response.content.first[:text])

      expect(result['tier']).to eq('external')
      expect(result['mandatory_enforcement']).to be false
    end
  end

  describe OpenvoxMCP::Tools::FormatTrailer do
    it 'formats an AI-Co-Author trailer' do
      response = described_class.call(
        type: 'AI-Co-Author',
        tool: 'Claude Opus 4.6',
        provider: 'Anthropic'
      )
      result = JSON.parse(response.content.first[:text])

      expect(result['trailer']).to include('AI-Co-Author:')
      expect(result['trailer']).to include('Anthropic')
    end

    it 'rejects invalid trailer types' do
      response = described_class.call(
        type: 'Invalid-Type',
        tool: 'Claude',
        provider: 'Anthropic'
      )
      result = JSON.parse(response.content.first[:text])

      expect(result['success']).to be false
    end
  end
end
