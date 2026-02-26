# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # Governance module — always loaded with the MCP server.
  # Implements the declaration layer of the three-layer governance system.
  module Governance
    class << self
      # Register governance tools and resources on an MCP server
      def register(server)
        register_tools(server)
        register_resources(server)
        register_prompts(server)
      end

      private

      def register_tools(server)
        # Validation tools
        server.define_tool(
          name: 'validate_commit',
          description: 'Validate a commit message for AI policy compliance (trailers, DCO, disclosure)',
          input_schema: {
            type: 'object',
            properties: {
              message: { type: 'string', description: 'The commit message to validate' },
              author_email: { type: 'string', description: "The commit author's email" },
              tier: { type: 'string', enum: %w[core community external], description: 'Project tier' }
            },
            required: ['message']
          },
          annotations: { read_only_hint: true }
        ) do |message:, server_context:, author_email: nil, tier: 'external'|
          Tools::ValidateCommit.call(message: message, author_email: author_email, tier: tier)
        end

        server.define_tool(
          name: 'check_disclosure',
          description: 'Check if AI disclosure trailers are present and correctly formatted',
          input_schema: {
            type: 'object',
            properties: {
              message: { type: 'string', description: 'The commit message to check' }
            },
            required: ['message']
          },
          annotations: { read_only_hint: true }
        ) do |message:, server_context:|
          Tools::CheckDisclosure.call(message: message)
        end

        server.define_tool(
          name: 'check_file_access',
          description: 'Check if a file can be accessed/modified by AI tools',
          input_schema: {
            type: 'object',
            properties: {
              path: { type: 'string', description: 'The file path to check' },
              operation: { type: 'string', enum: %w[read write], description: 'The intended operation' }
            },
            required: ['path']
          },
          annotations: { read_only_hint: true }
        ) do |path:, server_context:, operation: 'read'|
          Tools::CheckFileAccess.call(path: path, operation: operation)
        end

        server.define_tool(
          name: 'get_policy',
          description: 'Get AI policy information for a specific area or the full policy',
          input_schema: {
            type: 'object',
            properties: {
              area: { type: 'string', description: "Policy area code (A-I) or 'all' for full policy" }
            }
          },
          annotations: { read_only_hint: true }
        ) do |server_context:, area: 'all'|
          Tools::GetPolicy.call(area: area)
        end

        server.define_tool(
          name: 'get_tier',
          description: 'Determine the tier classification for a repository',
          input_schema: {
            type: 'object',
            properties: {
              repo_path: { type: 'string', description: 'Repository path or remote URL' }
            },
            required: ['repo_path']
          },
          annotations: { read_only_hint: true }
        ) do |repo_path:, server_context:|
          Tools::GetTier.call(repo_path: repo_path)
        end

        server.define_tool(
          name: 'format_trailer',
          description: 'Generate a properly formatted AI disclosure trailer',
          input_schema: {
            type: 'object',
            properties: {
              type: {
                type: 'string',
                enum: %w[AI-Generated-By AI-Co-Author AI-Assisted-By AI-Reviewed-By],
                description: 'The type of AI involvement'
              },
              tool: { type: 'string', description: "AI tool name (e.g., 'Claude Opus 4.6')" },
              provider: { type: 'string', description: "AI provider (e.g., 'Anthropic')" },
              email: { type: 'string', description: 'Contact email (optional, will use provider default)' }
            },
            required: %w[type tool provider]
          },
          annotations: { read_only_hint: true }
        ) do |type:, tool:, provider:, server_context:, email: nil|
          Tools::FormatTrailer.call(type: type, tool: tool, provider: provider, email: email)
        end

        server.define_tool(
          name: 'validate_license',
          description: 'Check if a license SPDX identifier is allowed',
          input_schema: {
            type: 'object',
            properties: {
              spdx_id: { type: 'string', description: 'SPDX license identifier' }
            },
            required: ['spdx_id']
          },
          annotations: { read_only_hint: true }
        ) do |spdx_id:, server_context:|
          Tools::ValidateLicense.call(spdx_id: spdx_id)
        end

        server.define_tool(
          name: 'record_provenance',
          description: 'Record AI provenance information for a contribution',
          input_schema: {
            type: 'object',
            properties: {
              repo_path: { type: 'string', description: 'Repository path' },
              commit: { type: 'string', description: 'Commit SHA (can be partial)' },
              contributor: { type: 'string', description: "Contributor in 'Name <email>' format" },
              ai_tool: { type: 'string', description: "AI tool used (e.g., 'Claude Opus 4.6 (Anthropic)')" },
              ai_role: { type: 'string', description: 'AI role (AI-Co-Author, AI-Assisted-By, etc.)' },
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
                          url: { type: 'string' }
                        },
                        required: %w[type reference]
                      }
                    }
                  },
                  required: ['path']
                },
                description: 'Files and their AI sources'
              }
            },
            required: %w[repo_path commit contributor ai_tool ai_role]
          },
          annotations: { destructive_hint: true }
        ) do |repo_path:, commit:, contributor:, ai_tool:, ai_role:, server_context:, files: []|
          Tools::RecordProvenance.call(
            repo_path: repo_path,
            commit: commit,
            contributor: contributor,
            ai_tool: ai_tool,
            ai_role: ai_role,
            files: files
          )
        end
      end

      def register_resources(server)
        # Resources will be registered through the Resources module
        Resources.register_governance_resources(server)
      end

      def register_prompts(server)
        # Commit message template prompt
        server.define_prompt(
          name: 'commit_message',
          description: 'Generate a properly formatted commit message with AI disclosure',
          arguments: [
            MCP::Prompt::Argument.new(
              name: 'summary',
              description: 'Brief summary of the change',
              required: true
            ),
            MCP::Prompt::Argument.new(
              name: 'body',
              description: 'Detailed description of the change',
              required: false
            ),
            MCP::Prompt::Argument.new(
              name: 'ai_role',
              description: 'AI role (AI-Co-Author, AI-Assisted-By, etc.)',
              required: true
            ),
            MCP::Prompt::Argument.new(
              name: 'ai_tool',
              description: 'AI tool used',
              required: true
            ),
            MCP::Prompt::Argument.new(
              name: 'ai_provider',
              description: 'AI provider',
              required: true
            ),
            MCP::Prompt::Argument.new(
              name: 'author_name',
              description: 'Commit author name',
              required: true
            ),
            MCP::Prompt::Argument.new(
              name: 'author_email',
              description: 'Commit author email',
              required: true
            )
          ]
        ) do |args, server_context:|
          Prompts::CommitMessage.template(args)
        end
      end
    end
  end
end
