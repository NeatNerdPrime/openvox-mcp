# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Server
      module Tools
        # Validates Puppetfile syntax and module declarations
        module ValidatePuppetfile
          class << self
            def register(server)
              server.register_tool(
                name: 'server/validate_puppetfile',
                description: 'Validate Puppetfile syntax and module declarations',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to the Puppetfile'
                    },
                    content: {
                      type: 'string',
                      description: 'Puppetfile content (alternative to path)'
                    },
                    check_versions: {
                      type: 'boolean',
                      description: 'Verify module versions exist on Forge',
                      default: false
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              path = args['path']
              content = args['content']

              content ||= read_puppetfile(path) if path

              return error_response('Either path or content is required') unless content

              validate_puppetfile(content, path)
            end

            private

            def read_puppetfile(path)
              return nil unless File.exist?(path)

              access_check = OpenvoxMCP::ProtectedFiles.modification_allowed?(path, :read)
              return nil unless access_check[:allowed]

              File.read(path)
            end

            def validate_puppetfile(content, path)
              issues = []
              warnings = []
              modules = []

              content.each_line.with_index(1) do |line, line_num|
                line = line.strip
                next if line.empty? || line.start_with?('#')

                # Check forge declaration
                if line.start_with?('forge ')
                  validate_forge(line, line_num, warnings)
                  next
                end

                # Check mod declaration
                if line.start_with?('mod ')
                  mod_info = parse_mod(line, line_num, issues, warnings)
                  modules << mod_info if mod_info
                end
              end

              # Check for common issues
              check_duplicate_modules(modules, issues)
              check_unpinned_versions(modules, warnings)

              success_response({
                                 valid: issues.empty?,
                                 path: path,
                                 modules: modules.map { |m| m.slice(:name, :version, :source) },
                                 module_count: modules.size,
                                 issues: issues,
                                 warnings: warnings
                               })
            end

            def validate_forge(line, line_num, warnings)
              return if line.include?('forge.puppet.com')

              warnings << {
                line: line_num,
                message: 'Non-standard forge URL. Ensure it is intentional.'
              }
            end

            def parse_mod(line, line_num, issues, warnings)
              # Simple parser for mod declarations
              if line =~ /mod\s+['"]([^'"]+)['"]/
                name = ::Regexp.last_match(1)
                version = nil
                source = :forge

                # Check for version
                if line =~ /,\s*['"]([^'"]+)['"]/
                  version = ::Regexp.last_match(1)
                elsif line.include?(':latest')
                  version = 'latest'
                  warnings << {
                    line: line_num,
                    message: "Module '#{name}' uses :latest. Pin to specific version for stability."
                  }
                end

                # Check for git source
                if line.include?(':git')
                  source = :git
                  version = extract_git_ref(line)
                end

                { name: name, version: version, source: source, line: line_num }
              else
                issues << {
                  line: line_num,
                  message: "Could not parse mod declaration: #{line}"
                }
                nil
              end
            end

            def extract_git_ref(line)
              case line
              when /:tag\s*=>\s*['"]([^'"]+)['"]/
                "tag:#{::Regexp.last_match(1)}"
              when /:branch\s*=>\s*['"]([^'"]+)['"]/
                "branch:#{::Regexp.last_match(1)}"
              when /:ref\s*=>\s*['"]([^'"]+)['"]/
                "ref:#{::Regexp.last_match(1)}"
              else
                'HEAD'
              end
            end

            def check_duplicate_modules(modules, issues)
              seen = {}
              modules.each do |mod|
                if seen[mod[:name]]
                  issues << {
                    line: mod[:line],
                    message: "Duplicate module declaration: '#{mod[:name]}'"
                  }
                end
                seen[mod[:name]] = true
              end
            end

            def check_unpinned_versions(modules, warnings)
              modules.each do |mod|
                next if mod[:source] == :git

                next if mod[:version] && mod[:version] != 'latest'

                warnings << {
                  line: mod[:line],
                  message: "Module '#{mod[:name]}' should have a pinned version"
                }
              end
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
                  text: JSON.pretty_generate({ error: message })
                }],
                isError: true
              }
            end
          end
        end
      end
    end
  end
end
