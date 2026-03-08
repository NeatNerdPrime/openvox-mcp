# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  # JSON Schema definitions for governance tool input validation.
  # Extracted from Governance to keep modules within size limits.
  module Schemas
    class << self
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

      def generate_api_key_schema
        {
          type: 'object',
          properties: {
            key_name: { type: 'string', description: 'Optional label for the key (e.g., client name)' },
            length: { type: 'integer', description: 'Key length in bytes (default: 32)', minimum: 16, maximum: 64 }
          }
        }
      end
    end
  end
end
