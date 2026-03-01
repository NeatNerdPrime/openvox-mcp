# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'
require 'tempfile'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Shared behavior for all check_* tools.
        #
        # Provides: file access validation, renderer selection, response formatting,
        # puppet presence checks, and common input schema properties.
        module BaseCheck
          COMMON_PROPERTIES = {
            path: {
              type: 'string',
              description: 'Path to the file or directory to check'
            },
            content: {
              type: 'string',
              description: 'File content to check (alternative to path)'
            },
            format: {
              type: 'string',
              enum: %w[annotated_text json dot mermaid],
              description: 'Output format (default: annotated_text)',
              default: 'annotated_text'
            },
            suggestions: {
              type: 'boolean',
              description: 'Include fix suggestions (default: true)',
              default: true
            },
            references: {
              type: 'boolean',
              description: 'Include documentation references (default: true)',
              default: true
            }
          }.freeze

          private

          def ensure_puppet!
            PuppetPresence.ensure!
          end

          def check_file_access(path)
            unless File.exist?(path)
              return error_response("File not found: #{path}")
            end

            unless OpenvoxMCP::ProtectedFiles.modification_allowed?(path)
              reason = OpenvoxMCP::ProtectedFiles.protection_reason(path) || 'Protected file'
              return error_response("Access denied: #{reason}")
            end

            nil
          end

          def with_file_or_content(args, extension: '.pp')
            path = args['path']
            content = args['content']

            if path
              access_error = check_file_access(path)
              return access_error if access_error

              yield(path)
            elsif content
              Tempfile.create(['check', extension]) do |f|
                f.write(content)
                f.flush
                yield(f.path)
              end
            else
              error_response('Either path or content is required')
            end
          end

          def renderer_for(args)
            format = args['format'] || 'annotated_text'
            case format
            when 'json'           then Renderers::JsonRenderer.new
            when 'dot'            then Renderers::DotRenderer.new
            when 'mermaid'        then Renderers::MermaidRenderer.new
            else                       Renderers::AnnotatedText.new
            end
          end

          def render_result(check_result, args)
            renderer = renderer_for(args)
            rendered = renderer.render(check_result)

            response_data = check_result.to_h
            response_data[:rendered] = rendered

            if check_result.valid?
              success_response(response_data)
            else
              success_response(response_data)
            end
          end

          def render_pipeline_result(pipeline_result, args)
            renderer = renderer_for(args)
            rendered = renderer.render_pipeline(pipeline_result)

            response_data = pipeline_result.to_h
            response_data[:rendered] = rendered

            success_response(response_data)
          end

          def success_response(data)
            {
              content: [{
                type: 'text',
                text: JSON.pretty_generate(data)
              }]
            }
          end

          def error_response(message)
            {
              content: [{
                type: 'text',
                text: JSON.pretty_generate({
                  valid: false,
                  error: message
                })
              }],
              isError: true
            }
          end

          def run_command(cmd)
            output = `#{cmd} 2>&1`
            [output, $CHILD_STATUS.exitstatus]
          end
        end
      end
    end
  end
end
