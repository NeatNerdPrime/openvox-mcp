# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Modules
      module Tools
        # Retrieves information about a Puppet module
        module GetModuleInfo
          class << self
            def register(server)
              server.register_tool(
                name: 'modules/get_info',
                description: 'Get information about a Puppet module from path or Forge',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to local module directory'
                    },
                    forge_name: {
                      type: 'string',
                      description: 'Forge module name (e.g., puppetlabs-stdlib)'
                    },
                    include_classes: {
                      type: 'boolean',
                      description: 'List all classes defined in the module',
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
              forge_name = args['forge_name']
              include_classes = args['include_classes'] || false

              if path
                get_local_module_info(path, include_classes)
              elsif forge_name
                get_forge_module_info(forge_name)
              else
                error_response('Either path or forge_name is required')
              end
            end

            private

            def get_local_module_info(path, include_classes)
              return error_response("Not a directory: #{path}") unless File.directory?(path)

              metadata_path = File.join(path, 'metadata.json')
              return error_response("No metadata.json found in #{path}") unless File.exist?(metadata_path)

              begin
                metadata = JSON.parse(File.read(metadata_path))
              rescue JSON::ParserError => e
                return error_response("Invalid metadata.json: #{e.message}")
              end

              info = {
                name: metadata['name'],
                version: metadata['version'],
                author: metadata['author'],
                license: metadata['license'],
                summary: metadata['summary'],
                source: metadata['source'],
                dependencies: metadata['dependencies'] || [],
                operatingsystem_support: metadata['operatingsystem_support'] || [],
                local_path: path
              }

              # Add file statistics
              info[:statistics] = collect_statistics(path)

              # Add class list if requested
              if include_classes
                info[:classes] = find_classes(path)
                info[:defined_types] = find_defined_types(path)
              end

              success_response(info)
            end

            def get_forge_module_info(forge_name)
              # Use Forge API to get module info
              # For now, return a template since we don't want to make network requests
              success_response({
                                 name: forge_name,
                                 source: 'forge',
                                 forge_url: "https://forge.puppet.com/modules/#{forge_name.sub('-', '/')}",
                                 note: 'Use `puppet module` CLI or Forge API for full details',
                                 api_endpoint: "https://forgeapi.puppet.com/v3/modules/#{forge_name}"
                               })
            end

            def collect_statistics(path)
              stats = {
                manifests: count_files(path, 'manifests', '*.pp'),
                templates: count_files(path, 'templates', '*'),
                files: count_files(path, 'files', '*'),
                specs: count_files(path, 'spec', '*_spec.rb'),
                types: count_files(path, 'types', '*.pp'),
                functions: count_files(path, 'lib/puppet/functions', '*.rb'),
                tasks: count_files(path, 'tasks', '*')
              }

              stats[:total_manifests_loc] = count_lines(path, 'manifests', '*.pp')
              stats[:total_spec_loc] = count_lines(path, 'spec', '*_spec.rb')

              stats
            end

            def count_files(base, subdir, pattern)
              dir = File.join(base, subdir)
              return 0 unless File.directory?(dir)

              Dir.glob(File.join(dir, '**', pattern)).count { |f| File.file?(f) }
            end

            def count_lines(base, subdir, pattern)
              dir = File.join(base, subdir)
              return 0 unless File.directory?(dir)

              total = 0
              Dir.glob(File.join(dir, '**', pattern)).each do |file|
                next unless File.file?(file)

                total += File.readlines(file).count { |line| !line.strip.empty? && !line.strip.start_with?('#') }
              end
              total
            end

            def find_classes(path)
              manifests_dir = File.join(path, 'manifests')
              return [] unless File.directory?(manifests_dir)

              classes = []
              Dir.glob(File.join(manifests_dir, '**', '*.pp')).each do |file|
                content = File.read(file)
                content.scan(/^class\s+([a-z][a-z0-9_]*(?:::[a-z][a-z0-9_]*)*)\s*[({]/) do |match|
                  classes << match[0]
                end
              end
              classes.sort
            end

            def find_defined_types(path)
              manifests_dir = File.join(path, 'manifests')
              return [] unless File.directory?(manifests_dir)

              types = []
              Dir.glob(File.join(manifests_dir, '**', '*.pp')).each do |file|
                content = File.read(file)
                content.scan(/^define\s+([a-z][a-z0-9_]*(?:::[a-z][a-z0-9_]*)*)\s*[({]/) do |match|
                  types << match[0]
                end
              end
              types.sort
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
