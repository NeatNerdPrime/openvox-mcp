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
        register_validation_tools(server)
        register_policy_tools(server)
        register_provenance_tools(server)
      end

      def register_validation_tools(server)
        register_validate_commit(server)
        register_check_disclosure(server)
        register_check_file_access(server)
      end

      def register_policy_tools(server)
        register_get_policy(server)
        register_get_tier(server)
        register_format_trailer(server)
        register_validate_license(server)
      end

      def register_provenance_tools(server)
        register_record_provenance(server)
      end

      def register_validate_commit(server)
        server.define_tool(
          name: 'validate_commit',
          description: 'ALWAYS call this before creating any git commit. Validates the commit message for ' \
                       'required AI disclosure trailers, DCO sign-off, and policy compliance. Returns specific ' \
                       "issues to fix. Use stage: 'development' to skip merge-time checks like Human-Reviewed-By.",
          input_schema: validate_commit_schema,
          annotations: { read_only_hint: true }
        ) do |message:, author_email: nil, tier: 'external', stage: 'merge', **_|
          Tools::ValidateCommit.call(message: message, author_email: author_email, tier: tier, stage: stage)
        end
      end

      def register_check_disclosure(server)
        server.define_tool(
          name: 'check_disclosure',
          description: 'Check if AI disclosure trailers are correctly formatted in a commit message. ' \
                       'Use this to verify trailer format before committing.',
          input_schema: check_disclosure_schema,
          annotations: { read_only_hint: true }
        ) do |message:, **_|
          Tools::CheckDisclosure.call(message: message)
        end
      end

      def register_check_file_access(server)
        server.define_tool(
          name: 'check_file_access',
          description: 'ALWAYS call this before reading or modifying any file. Returns whether the file is ' \
                       'protected, on the deny-list, or freely accessible. Some files are append-only via ' \
                       'specific tools.',
          input_schema: check_file_access_schema,
          annotations: { read_only_hint: true }
        ) do |path:, operation: 'read', **_|
          Tools::CheckFileAccess.call(path: path, operation: operation)
        end
      end

      def register_get_policy(server)
        server.define_tool(
          name: 'get_policy',
          description: 'Get the OpenVox AI governance policy. Call this at the start of any session to ' \
                       'understand disclosure requirements, license rules, and coding standards for this project.',
          input_schema: policy_schema,
          annotations: { read_only_hint: true }
        ) do |area: 'all', **_|
          Tools::GetPolicy.call(area: area)
        end
      end

      def register_get_tier(server)
        server.define_tool(
          name: 'get_tier',
          description: 'Call this at the start of any session to determine the project\'s governance tier ' \
                       '(core/community/external). The tier determines which policy requirements are mandatory.',
          input_schema: tier_schema,
          annotations: { read_only_hint: true }
        ) do |repo_path:, **_|
          Tools::GetTier.call(repo_path: repo_path)
        end
      end

      def register_format_trailer(server)
        server.define_tool(
          name: 'format_trailer',
          description: 'Generate a properly formatted AI disclosure trailer for git commits. Use this when ' \
                       'preparing commit messages to ensure correct trailer format.',
          input_schema: format_trailer_schema,
          annotations: { read_only_hint: true }
        ) do |type:, tool:, provider:, email: nil, **_|
          Tools::FormatTrailer.call(type: type, tool: tool, provider: provider, email: email)
        end
      end

      def register_validate_license(server)
        server.define_tool(
          name: 'validate_license',
          description: 'Check if a license SPDX identifier is allowed by OpenVox policy. Call this when ' \
                       'creating new files or evaluating dependencies.',
          input_schema: validate_license_schema,
          annotations: { read_only_hint: true }
        ) do |spdx_id:, **_|
          Tools::ValidateLicense.call(spdx_id: spdx_id)
        end
      end

      def register_record_provenance(server)
        server.define_tool(
          name: 'record_provenance',
          description: 'ALWAYS call this after every git commit that involved AI assistance. Records which ' \
                       'files were changed, what AI sources were used, and the contributor information. ' \
                       'Required for governance compliance.',
          input_schema: record_provenance_schema,
          annotations: { destructive_hint: true }
        ) do |repo_path:, commit:, contributor:, ai_tool:, ai_role:, files: [], **_|
          Tools::RecordProvenance.call(
            repo_path: repo_path, commit: commit, contributor: contributor,
            ai_tool: ai_tool, ai_role: ai_role, files: files
          )
        end
      end

      # --- Input Schemas ---

      def validate_commit_schema
        {
          type: 'object',
          properties: {
            message: { type: 'string', description: 'The commit message to validate' },
            author_email: { type: 'string', description: "The commit author's email" },
            tier: { type: 'string', enum: %w[core community external], description: 'Project tier' },
            stage: { type: 'string', enum: %w[development review merge],
                     description: 'Validation stage (development skips merge-time checks)' }
          },
          required: ['message']
        }
      end

      def check_disclosure_schema
        {
          type: 'object',
          properties: {
            message: { type: 'string', description: 'The commit message to check' }
          },
          required: ['message']
        }
      end

      def check_file_access_schema
        {
          type: 'object',
          properties: {
            path: { type: 'string', description: 'The file path to check' },
            operation: { type: 'string', enum: %w[read write], description: 'The intended operation' }
          },
          required: ['path']
        }
      end

      def policy_schema
        {
          type: 'object',
          properties: {
            area: { type: 'string', description: "Policy area code (A-I) or 'all' for full policy" }
          }
        }
      end

      def tier_schema
        {
          type: 'object',
          properties: {
            repo_path: { type: 'string', description: 'Repository path or remote URL' }
          },
          required: ['repo_path']
        }
      end

      def format_trailer_schema
        {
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
        }
      end

      def validate_license_schema
        {
          type: 'object',
          properties: {
            spdx_id: { type: 'string', description: 'SPDX license identifier' }
          },
          required: ['spdx_id']
        }
      end

      def record_provenance_schema
        {
          type: 'object',
          properties: {
            repo_path: { type: 'string', description: 'Repository path' },
            commit: { type: 'string', description: 'Commit SHA (can be partial)' },
            contributor: { type: 'string', description: "Contributor in 'Name <email>' format" },
            ai_tool: { type: 'string', description: "AI tool used (e.g., 'Claude Opus 4.6 (Anthropic)')" },
            ai_role: { type: 'string', description: 'AI role (AI-Co-Author, AI-Assisted-By, etc.)' },
            files: provenance_files_schema
          },
          required: %w[repo_path commit contributor ai_tool ai_role]
        }
      end

      def provenance_files_schema
        {
          type: 'array',
          items: {
            type: 'object',
            properties: { path: { type: 'string' }, sources: provenance_sources_schema },
            required: ['path']
          },
          description: 'Files and their AI sources'
        }
      end

      def provenance_sources_schema
        {
          type: 'array',
          items: {
            type: 'object',
            properties: {
              type: { type: 'string', enum: Provenance::SOURCE_TYPES },
              reference: { type: 'string' },
              url: { type: 'string' },
              author: { type: 'string', description: 'Author of referenced content (blog posts, forum answers)' }
            },
            required: %w[type reference]
          }
        }
      end

      # --- Resources & Prompts ---

      def register_resources(server)
        Resources.register_governance_resources(server)
      end

      def register_prompts(server)
        server.define_prompt(
          name: 'commit_message',
          description: 'Generate a properly formatted commit message with AI disclosure',
          arguments: commit_prompt_arguments
        ) do |args, **_|
          Prompts::CommitMessage.template(args)
        end
      end

      def commit_prompt_arguments
        [
          MCP::Prompt::Argument.new(name: 'summary', description: 'Brief summary of the change', required: true),
          MCP::Prompt::Argument.new(name: 'body', description: 'Detailed description of the change', required: false),
          MCP::Prompt::Argument.new(
            name: 'ai_role', description: 'AI role (AI-Co-Author, AI-Assisted-By, etc.)', required: true
          ),
          MCP::Prompt::Argument.new(name: 'ai_tool', description: 'AI tool used', required: true),
          MCP::Prompt::Argument.new(name: 'ai_provider', description: 'AI provider', required: true),
          MCP::Prompt::Argument.new(name: 'author_name', description: 'Commit author name', required: true),
          MCP::Prompt::Argument.new(name: 'author_email', description: 'Commit author email', required: true)
        ]
      end
    end
  end
end
