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
        register_security_tools(server)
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

      def register_security_tools(server)
        register_generate_api_key(server)
      end

      def register_validate_commit(server)
        server.define_tool(
          name: 'validate_commit',
          description: 'ALWAYS call this before creating any git commit. Validates the commit message for ' \
                       'required AI disclosure trailers, DCO sign-off, and policy compliance. Returns specific ' \
                       "issues to fix. Use stage: 'development' to skip merge-time checks like Human-Reviewed-By.",
          input_schema: Schemas.validate_commit_schema,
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
          input_schema: Schemas.check_disclosure_schema,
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
          input_schema: Schemas.check_file_access_schema,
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
          input_schema: Schemas.policy_schema,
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
          input_schema: Schemas.tier_schema,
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
          input_schema: Schemas.format_trailer_schema,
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
          input_schema: Schemas.validate_license_schema,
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
          input_schema: Schemas.record_provenance_schema,
          annotations: { destructive_hint: true }
        ) do |repo_path:, commit:, contributor:, ai_tool:, ai_role:, files: [], **_|
          Tools::RecordProvenance.call(
            repo_path: repo_path, commit: commit, contributor: contributor,
            ai_tool: ai_tool, ai_role: ai_role, files: files
          )
        end
      end

      def register_generate_api_key(server)
        server.define_tool(
          name: 'generate_api_key',
          description: 'Generate a cryptographically secure API key for HTTP transport authentication. ' \
                       'Returns the key value and instructions for configuration. The key is NOT persisted — ' \
                       'the operator must store it in an environment variable or config file.',
          input_schema: Schemas.generate_api_key_schema,
          annotations: { destructive_hint: true }
        ) do |key_name: nil, length: 32, **_|
          Tools::GenerateApiKey.call(key_name: key_name, length: length)
        end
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
