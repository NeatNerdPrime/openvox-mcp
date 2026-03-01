# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Prompts
    # Generate a properly formatted commit message with AI disclosure.
    module CommitMessage
      class << self
        def template(args)
          summary = args[:summary] || args['summary']
          body = args[:body] || args['body']
          ai_role = args[:ai_role] || args['ai_role']
          ai_tool = args[:ai_tool] || args['ai_tool']
          ai_provider = args[:ai_provider] || args['ai_provider']
          author_name = args[:author_name] || args['author_name']
          author_email = args[:author_email] || args['author_email']

          # Parse tool name and version
          tool_parts = ai_tool.to_s.strip.split(/\s+/)
          if tool_parts.size >= 2 && tool_parts.last.match?(/\d/)
            version = tool_parts.pop
            tool_name = tool_parts.join(' ')
          else
            tool_name = ai_tool
            version = 'unknown'
          end

          # Build the commit message
          message_lines = [summary]

          if body && !body.strip.empty?
            message_lines << ''
            message_lines << body
          end

          message_lines << ''

          # AI trailer
          ai_trailer = Trailers.generate_trailer(
            ai_role,
            tool: tool_name,
            version: version,
            provider: ai_provider
          )
          message_lines << ai_trailer

          # DCO sign-off
          message_lines << "Signed-off-by: #{author_name} <#{author_email}>"

          commit_message = message_lines.join("\n")

          MCP::Prompt::Result.new(
            description: 'Commit message with AI disclosure',
            messages: [
              MCP::Prompt::Message.new(
                role: 'assistant',
                content: MCP::Content::Text.new(<<~RESPONSE)
                  Here is your properly formatted commit message with AI disclosure:

                  ```
                  #{commit_message}
                  ```

                  This commit message includes:
                  - Summary line: #{summary}
                  - AI disclosure trailer: #{ai_role}
                  - DCO sign-off for #{author_name}

                  You can copy this message directly for your commit.
                RESPONSE
              )
            ]
          )
        end
      end
    end
  end
end
