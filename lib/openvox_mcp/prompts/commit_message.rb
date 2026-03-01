# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Prompts
    # Generate a properly formatted commit message with AI disclosure.
    module CommitMessage
      class << self
        def template(args)
          params = extract_params(args)
          tool_name, version = parse_tool_name(params[:ai_tool])
          commit_message = build_commit_message(params, tool_name, version)
          build_prompt_result(params, commit_message)
        end

        private

        def extract_params(args)
          %i[summary body ai_role ai_tool ai_provider author_name author_email].to_h do |key|
            [key, args[key] || args[key.to_s]]
          end
        end

        def parse_tool_name(ai_tool)
          parts = ai_tool.to_s.strip.split(/\s+/)
          if parts.size >= 2 && parts.last.match?(/\d/)
            [parts[0..-2].join(' '), parts.last]
          else
            [ai_tool, 'unknown']
          end
        end

        def build_commit_message(params, tool_name, version)
          lines = [params[:summary]]
          if params[:body] && !params[:body].strip.empty?
            lines << ''
            lines << params[:body]
          end
          lines << ''
          lines << Trailers.generate_trailer(
            params[:ai_role], tool: tool_name, version: version, provider: params[:ai_provider]
          )
          lines << "Signed-off-by: #{params[:author_name]} <#{params[:author_email]}>"
          lines.join("\n")
        end

        def build_prompt_result(params, commit_message)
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
                  - Summary line: #{params[:summary]}
                  - AI disclosure trailer: #{params[:ai_role]}
                  - DCO sign-off for #{params[:author_name]}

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
