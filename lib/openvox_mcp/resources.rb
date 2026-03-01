# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # MCP Resources for governance policy documents.
  # Exposes policy via openvox://policy/* URIs.
  module Resources
    RESOURCE_DEFINITIONS = [
      { uri: 'openvox://policy/summary', name: 'policy-summary', title: 'AI Policy Summary',
        description: 'Summary of the OpenVox AI governance policy', mime_type: 'text/plain' },
      { uri: 'openvox://policy/full', name: 'policy-full', title: 'Full AI Policy',
        description: 'Complete AI governance policy (all 9 areas)', mime_type: 'application/json' },
      { uri: 'openvox://policy/licenses', name: 'policy-licenses', title: 'License Allowlist',
        description: 'Accepted and rejected licenses for contributions', mime_type: 'application/json' },
      { uri: 'openvox://policy/dco', name: 'policy-dco', title: 'Developer Certificate of Origin',
        description: 'DCO v1.1 text', mime_type: 'text/plain' },
      { uri: 'openvox://policy/provenance-format', name: 'policy-provenance-format',
        title: 'AI Provenance Format',
        description: 'Format specification for .ai-provenance.yml files', mime_type: 'application/json' },
      { uri: 'openvox://policy/trailers', name: 'policy-trailers', title: 'Commit Trailer Reference',
        description: 'Valid AI disclosure trailers and their formats', mime_type: 'application/json' },
      { uri: 'openvox://policy/deny-list', name: 'policy-deny-list', title: 'Security Deny List',
        description: 'File patterns AI tools must never access', mime_type: 'application/json' },
      { uri: 'openvox://policy/protected-files', name: 'policy-protected-files',
        title: 'Protected Files List',
        description: 'Files that are read-only for AI tools', mime_type: 'application/json' }
    ].freeze

    class << self
      def register_governance_resources(server)
        RESOURCE_DEFINITIONS.each do |defn|
          server.resources << MCP::Resource.new(**defn)
        end

        server.resources_read_handler do |params|
          read_resource(params[:uri])
        end
      end

      def read_resource(uri)
        handler = resource_handlers[uri]
        return [] unless handler

        [{ uri: uri, mimeType: handler[:mime], text: handler[:content].call }]
      end

      private

      def resource_handlers
        @resource_handlers ||= policy_text_handlers.merge(policy_json_handlers)
      end

      def policy_text_handlers
        {
          'openvox://policy/summary' => {
            mime: 'text/plain',
            content: -> { Policy.instructions_summary }
          },
          'openvox://policy/dco' => {
            mime: 'text/plain',
            content: -> { dco_text }
          }
        }
      end

      def policy_json_handlers
        {
          'openvox://policy/full' => { mime: 'application/json', content: -> { full_policy_json } },
          'openvox://policy/licenses' => { mime: 'application/json', content: -> { licenses_json } },
          'openvox://policy/provenance-format' => {
            mime: 'application/json', content: -> { JSON.pretty_generate(provenance_format_spec) }
          },
          'openvox://policy/trailers' => {
            mime: 'application/json', content: -> { JSON.pretty_generate(trailers_spec) }
          },
          'openvox://policy/deny-list' => {
            mime: 'application/json', content: -> { JSON.pretty_generate(DenyList.patterns_by_category) }
          },
          'openvox://policy/protected-files' => {
            mime: 'application/json', content: -> { JSON.pretty_generate(protected_files_data) }
          }
        }
      end

      def full_policy_json
        JSON.pretty_generate(
          version: Policy::VERSION,
          principles: Policy::PRINCIPLES,
          areas: Policy.areas
        )
      end

      def licenses_json
        JSON.pretty_generate(
          preferred: Policy::PREFERRED_LICENSE,
          accepted: Policy::ACCEPTED_LICENSES,
          rejected: Policy::REJECTED_LICENSES
        )
      end

      def protected_files_data
        {
          governance_files: ProtectedFiles::GOVERNANCE_FILES,
          ai_files: ProtectedFiles::AI_FILES,
          lock_files: ProtectedFiles::LOCK_FILES,
          config_files: ProtectedFiles::CONFIG_FILES,
          license_patterns: ProtectedFiles::LICENSE_PATTERNS
        }
      end

      def dco_text
        <<~DCO
          Developer Certificate of Origin
          Version 1.1

          Copyright (C) 2004, 2006 The Linux Foundation and its contributors.

          Everyone is permitted to copy and distribute verbatim copies of this
          license document, but changing it is not allowed.

          Developer's Certificate of Origin 1.1

          By making a contribution to this project, I certify that:

          (a) The contribution was created in whole or in part by me and I
              have the right to submit it under the open source license
              indicated in the file; or

          (b) The contribution is based upon previous work that, to the best
              of my knowledge, is covered under an appropriate open source
              license and I have the right under that license to submit that
              work with modifications, whether created in whole or in part
              by me, under the same open source license (unless I am
              permitted to submit under a different license), as indicated
              in the file; or

          (c) The contribution was provided directly to me by some other
              person who certified (a), (b) or (c) and I have not modified
              it.

          (d) I understand and agree that this project and the contribution
              are public and that a record of the contribution (including all
              personal information I submit with it, including my sign-off) is
              maintained indefinitely and may be redistributed consistent with
              this project or the open source license(s) involved.
        DCO
      end

      def provenance_format_spec
        {
          version: Provenance::PROVENANCE_VERSION,
          file_name: Provenance::PROVENANCE_FILE,
          source_types: Provenance::SOURCE_TYPES,
          schema: provenance_json_schema
        }
      end

      def provenance_json_schema
        {
          type: 'object',
          properties: {
            version: { type: 'string' },
            entries: { type: 'array', items: provenance_entry_schema }
          }
        }
      end

      def provenance_entry_schema
        {
          type: 'object',
          properties: {
            commit: { type: 'string', description: 'Commit SHA' },
            date: { type: 'string', format: 'date' },
            contributor: { type: 'string', description: 'Name <email>' },
            ai_tool: { type: 'string', description: 'Tool Version (Provider)' },
            ai_role: { type: 'string', enum: Trailers::AI_TRAILERS.keys },
            files: { type: 'array', items: provenance_file_schema }
          },
          required: %w[commit contributor ai_tool ai_role]
        }
      end

      def provenance_file_schema
        {
          type: 'object',
          properties: {
            path: { type: 'string' },
            sources: {
              type: 'array',
              items: {
                type: 'object',
                properties: {
                  type: { type: 'string', enum: Provenance::SOURCE_TYPES },
                  reference: { type: 'string' },
                  url: { type: 'string' },
                  lines: { type: 'string' }
                },
                required: %w[type reference]
              }
            }
          },
          required: ['path']
        }
      end

      def trailers_spec
        {
          ai_trailers: Trailers::AI_TRAILERS,
          format: 'Trailer: Tool Name Version (Provider) <email>',
          examples: [
            'AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>',
            'AI-Assisted-By: GPT-4 Turbo (OpenAI) <noreply@openai.com>',
            'AI-Generated-By: Llama 3.3 70B (self-hosted) <noreply@localhost>',
            'AI-Reviewed-By: Gemini 2.5 (Google) <noreply@google.com>'
          ],
          other_trailers: {
            Trailers::DCO_TRAILER => 'DCO sign-off (required)',
            Trailers::HUMAN_REVIEW_TRAILER => 'Human review attestation (required Tier 1/2)',
            Trailers::DEPENDENCY_APPROVAL_TRAILER => 'New dependency approval',
            Trailers::DATA_POLICY_TRAILER => 'AI provider data policy acknowledgment'
          }
        }
      end
    end
  end
end
