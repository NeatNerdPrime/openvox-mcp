# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # MCP Resources for governance policy documents.
  # Exposes policy via openvox://policy/* URIs.
  module Resources
    class << self
      def register_governance_resources(server)
        # Register static resource definitions
        resources = [
          MCP::Resource.new(
            uri: 'openvox://policy/summary',
            name: 'policy-summary',
            title: 'AI Policy Summary',
            description: 'Summary of the OpenVox AI governance policy',
            mime_type: 'text/plain'
          ),
          MCP::Resource.new(
            uri: 'openvox://policy/full',
            name: 'policy-full',
            title: 'Full AI Policy',
            description: 'Complete AI governance policy (all 9 areas)',
            mime_type: 'application/json'
          ),
          MCP::Resource.new(
            uri: 'openvox://policy/licenses',
            name: 'policy-licenses',
            title: 'License Allowlist',
            description: 'Accepted and rejected licenses for contributions',
            mime_type: 'application/json'
          ),
          MCP::Resource.new(
            uri: 'openvox://policy/dco',
            name: 'policy-dco',
            title: 'Developer Certificate of Origin',
            description: 'DCO v1.1 text',
            mime_type: 'text/plain'
          ),
          MCP::Resource.new(
            uri: 'openvox://policy/provenance-format',
            name: 'policy-provenance-format',
            title: 'AI Provenance Format',
            description: 'Format specification for .ai-provenance.yml files',
            mime_type: 'application/json'
          ),
          MCP::Resource.new(
            uri: 'openvox://policy/trailers',
            name: 'policy-trailers',
            title: 'Commit Trailer Reference',
            description: 'Valid AI disclosure trailers and their formats',
            mime_type: 'application/json'
          ),
          MCP::Resource.new(
            uri: 'openvox://policy/deny-list',
            name: 'policy-deny-list',
            title: 'Security Deny List',
            description: 'File patterns AI tools must never access',
            mime_type: 'application/json'
          ),
          MCP::Resource.new(
            uri: 'openvox://policy/protected-files',
            name: 'policy-protected-files',
            title: 'Protected Files List',
            description: 'Files that are read-only for AI tools',
            mime_type: 'application/json'
          )
        ]

        # Add resources to server
        resources.each { |r| server.resources << r }

        # Set up the read handler
        server.resources_read_handler do |params|
          uri = params[:uri]
          read_resource(uri)
        end
      end

      def read_resource(uri)
        case uri
        when 'openvox://policy/summary'
          [{
            uri: uri,
            mimeType: 'text/plain',
            text: Policy.instructions_summary
          }]
        when 'openvox://policy/full'
          [{
            uri: uri,
            mimeType: 'application/json',
            text: JSON.pretty_generate({
                                         version: Policy::VERSION,
                                         principles: Policy::PRINCIPLES,
                                         areas: Policy.areas
                                       })
          }]
        when 'openvox://policy/licenses'
          [{
            uri: uri,
            mimeType: 'application/json',
            text: JSON.pretty_generate({
                                         preferred: Policy::PREFERRED_LICENSE,
                                         accepted: Policy::ACCEPTED_LICENSES,
                                         rejected: Policy::REJECTED_LICENSES
                                       })
          }]
        when 'openvox://policy/dco'
          [{
            uri: uri,
            mimeType: 'text/plain',
            text: dco_text
          }]
        when 'openvox://policy/provenance-format'
          [{
            uri: uri,
            mimeType: 'application/json',
            text: JSON.pretty_generate(provenance_format_spec)
          }]
        when 'openvox://policy/trailers'
          [{
            uri: uri,
            mimeType: 'application/json',
            text: JSON.pretty_generate(trailers_spec)
          }]
        when 'openvox://policy/deny-list'
          [{
            uri: uri,
            mimeType: 'application/json',
            text: JSON.pretty_generate(DenyList.patterns_by_category)
          }]
        when 'openvox://policy/protected-files'
          [{
            uri: uri,
            mimeType: 'application/json',
            text: JSON.pretty_generate({
                                         governance_files: ProtectedFiles::GOVERNANCE_FILES,
                                         ai_files: ProtectedFiles::AI_FILES,
                                         lock_files: ProtectedFiles::LOCK_FILES,
                                         config_files: ProtectedFiles::CONFIG_FILES,
                                         license_patterns: ProtectedFiles::LICENSE_PATTERNS
                                       })
          }]
        else
          # Unknown resource
          []
        end
      end

      private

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
          schema: {
            type: 'object',
            properties: {
              version: { type: 'string' },
              entries: {
                type: 'array',
                items: {
                  type: 'object',
                  properties: {
                    commit: { type: 'string', description: 'Commit SHA' },
                    date: { type: 'string', format: 'date' },
                    contributor: { type: 'string', description: 'Name <email>' },
                    ai_tool: { type: 'string', description: 'Tool Version (Provider)' },
                    ai_role: { type: 'string', enum: Trailers::AI_TRAILERS.keys },
                    files: {
                      type: 'array',
                      items: {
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
                    }
                  },
                  required: %w[commit contributor ai_tool ai_role]
                }
              }
            }
          }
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
