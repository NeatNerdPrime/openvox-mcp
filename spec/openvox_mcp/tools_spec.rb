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
      expect(response.error?).to be false
    end

    it 'detects missing DCO at Tier 1 (mandatory)' do
      message = 'Simple commit without DCO'

      response = described_class.call(message: message, tier: 'core')
      result = JSON.parse(response.content.first[:text])

      expect(result['valid']).to be false
      expect(result['issues']).to include(match(/DCO sign-off/))
      expect(response.error?).to be false
    end

    it 'warns about missing DCO at Tier 3 (advisory)' do
      message = 'Simple commit without DCO'

      response = described_class.call(message: message, tier: 'external')
      result = JSON.parse(response.content.first[:text])

      expect(result['valid']).to be true
      expect(result['warnings']).to include(match(/DCO sign-off recommended/))
    end

    it 'includes remediation hints for issues' do
      message = 'Simple commit without DCO'

      response = described_class.call(message: message, tier: 'core')
      result = JSON.parse(response.content.first[:text])

      expect(result['remediations']).to be_an(Array)
      expect(result['remediations']).not_to be_empty
      dco_remediation = result['remediations'].find { |r| r['issue'].include?('DCO') }
      expect(dco_remediation['remediation']).to include('git commit -s')
    end

    context 'with stage parameter' do
      let(:message) do
        <<~MSG
          Add AI feature

          AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
          Signed-off-by: Test User <test@example.com>
        MSG
      end

      it 'skips Human-Reviewed-By check at development stage' do
        response = described_class.call(
          message: message,
          author_email: 'test@example.com',
          tier: 'core',
          stage: 'development'
        )

        result = JSON.parse(response.content.first[:text])
        expect(result['valid']).to be true
        expect(response.error?).to be false
      end

      it 'skips Human-Reviewed-By check at review stage' do
        response = described_class.call(
          message: message,
          author_email: 'test@example.com',
          tier: 'core',
          stage: 'review'
        )

        result = JSON.parse(response.content.first[:text])
        expect(result['valid']).to be true
      end

      it 'enforces Human-Reviewed-By at merge stage' do
        response = described_class.call(
          message: message,
          author_email: 'test@example.com',
          tier: 'core',
          stage: 'merge'
        )

        result = JSON.parse(response.content.first[:text])
        expect(result['valid']).to be false
        expect(result['issues']).to include(match(/Human review required/))
        expect(response.error?).to be false
      end

      it 'defaults to merge stage' do
        response = described_class.call(
          message: message,
          author_email: 'test@example.com',
          tier: 'core'
        )

        result = JSON.parse(response.content.first[:text])
        expect(result['valid']).to be false
        expect(result['issues']).to include(match(/Human review required/))
      end
    end

    context 'with GitHub-native Co-authored-by trailer (Style 2)' do
      it 'accepts Co-authored-by with AI tool identification as disclosure' do
        message = <<~MSG
          Add new feature

          Co-authored-by: Claude Opus 4.6 (1M context) <noreply@anthropic.com>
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
        expect(result['ai_disclosure_present']).to be true
      end

      it 'does not treat human Co-authored-by as AI disclosure' do
        message = <<~MSG
          Add feature with AI patterns

          Co-authored-by: Jane Doe <jane@example.com>
          Signed-off-by: Test User <test@example.com>
        MSG

        response = described_class.call(
          message: message,
          author_email: 'test@example.com',
          tier: 'core'
        )

        result = JSON.parse(response.content.first[:text])
        expect(result['ai_disclosure_present']).to be false
      end

      it 'does not validate Co-authored-by format against AI_TRAILER_PATTERN' do
        message = <<~MSG
          Fix bug

          Co-authored-by: Claude <noreply@anthropic.com>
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
        expect(result['issues']).to be_nil
      end
    end

    context 'with Tier 2 (Voxpupuli) advisory enforcement' do
      it 'does not fail on missing DCO at Tier 2' do
        message = 'Simple commit without DCO'

        response = described_class.call(message: message, tier: 'community')
        result = JSON.parse(response.content.first[:text])

        expect(result['valid']).to be true
        expect(result['mandatory_enforcement']).to be false
      end

      it 'warns about missing DCO at Tier 2' do
        message = 'Simple commit without DCO'

        response = described_class.call(message: message, tier: 'community')
        result = JSON.parse(response.content.first[:text])

        expect(result['warnings']).to include(match(/DCO sign-off recommended/))
      end

      it 'warns about missing human review at Tier 2' do
        message = <<~MSG
          Add AI feature

          AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
          Signed-off-by: Test User <test@example.com>
        MSG

        response = described_class.call(
          message: message,
          author_email: 'test@example.com',
          tier: 'community'
        )

        result = JSON.parse(response.content.first[:text])
        expect(result['valid']).to be true
        expect(result['warnings']).to include(match(/Human review recommended/))
      end
    end
  end

  describe OpenvoxMCP::Tools::ValidateLicense do
    it 'accepts GPL-3.0-only' do
      response = described_class.call(spdx_id: 'GPL-3.0-only')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be true
      expect(result['status']).to eq('preferred')
      expect(response.error?).to be false
    end

    it 'accepts MIT' do
      response = described_class.call(spdx_id: 'MIT')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be true
      expect(result['status']).to eq('accepted')
    end

    it 'rejects BSL-1.1 as a finding, not an error' do
      response = described_class.call(spdx_id: 'BSL-1.1')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result['status']).to eq('rejected')
      expect(response.error?).to be false
      expect(result['remediation']).to include('GPL-3.0-compatible')
    end

    it 'returns remediation for unknown licenses' do
      response = described_class.call(spdx_id: 'WTFPL')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result['status']).to eq('unknown')
      expect(response.error?).to be false
      expect(result['remediation']).to include('Consult maintainers')
    end
  end

  describe OpenvoxMCP::Tools::CheckFileAccess do
    it 'allows access to normal files' do
      response = described_class.call(path: '/project/lib/foo.rb', operation: 'write')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be true
      expect(response.error?).to be false
    end

    it 'denies access to deny-listed files as a finding' do
      response = described_class.call(path: '/home/user/.ssh/id_rsa', operation: 'read')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result['reason']).to eq('deny_list')
      expect(response.error?).to be false
      expect(result['remediation']).to include('deny-list')
    end

    it 'allows read but denies write to protected files' do
      read_response = described_class.call(path: '/project/LICENSE', operation: 'read')
      read_result = JSON.parse(read_response.content.first[:text])
      expect(read_result['allowed']).to be true

      write_response = described_class.call(path: '/project/LICENSE', operation: 'write')
      write_result = JSON.parse(write_response.content.first[:text])
      expect(write_result['allowed']).to be false
      expect(write_response.error?).to be false
      expect(write_result['remediation']).to include('human-authored commit')
    end

    it 'returns append_via_tool for .ai-provenance.yml write' do
      response = described_class.call(path: '/project/.ai-provenance.yml', operation: 'write')
      result = JSON.parse(response.content.first[:text])

      expect(result['allowed']).to be false
      expect(result['append_via_tool']).to be true
      expect(result['tool']).to eq('record_provenance')
      expect(result['success']).to be true
      expect(result['remediation']).to include('record_provenance')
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

    it 'returns unknown area as a finding, not an error' do
      response = described_class.call(area: 'Z')
      result = JSON.parse(response.content.first[:text])

      expect(result['success']).to be false
      expect(response.error?).to be false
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

    it 'rejects invalid trailer types as a finding' do
      response = described_class.call(
        type: 'Invalid-Type',
        tool: 'Claude',
        provider: 'Anthropic'
      )
      result = JSON.parse(response.content.first[:text])

      expect(result['success']).to be false
      expect(response.error?).to be false
    end
  end

  describe OpenvoxMCP::Tools::RecordProvenance do
    it 'returns error for non-existent repository path' do
      response = described_class.call(
        repo_path: '/nonexistent/path',
        commit: 'abc123',
        contributor: 'Test <test@example.com>',
        ai_tool: 'Claude Opus 4.6 (Anthropic)',
        ai_role: 'AI-Co-Author'
      )

      expect(response.error?).to be true
      result = JSON.parse(response.content.first[:text])
      expect(result['success']).to be false
    end

    it 'returns finding for invalid AI role' do
      response = described_class.call(
        repo_path: Dir.tmpdir,
        commit: 'abc123',
        contributor: 'Test <test@example.com>',
        ai_tool: 'Claude Opus 4.6 (Anthropic)',
        ai_role: 'Invalid-Role'
      )

      expect(response.error?).to be false
      result = JSON.parse(response.content.first[:text])
      expect(result['success']).to be false
    end
  end
end
