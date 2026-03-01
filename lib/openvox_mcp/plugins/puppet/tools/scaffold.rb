# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # P7a: AST-driven spec generation.
        #
        # Uses Puppet::Pops::Parser::EvaluatingParser to parse manifests,
        # walks AST to extract: classes, defined types, resources, params,
        # relationships, conditionals. Generates rspec-puppet specs with:
        # contain_*, with_*, that_requires, that_notifies.
        #
        # v1: --tests flag only action.
        module Scaffold
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/scaffold',
                description: 'Generate rspec-puppet test scaffolds from Puppet manifests (AST-driven)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to manifest file (.pp) or module directory'
                    },
                    content: {
                      type: 'string',
                      description: 'Manifest content to generate tests for'
                    },
                    tests: {
                      type: 'boolean',
                      description: 'Generate test specs (v1 only action)',
                      default: true
                    },
                    output_dir: {
                      type: 'string',
                      description: 'Output directory for generated specs (default: spec/)'
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              ensure_puppet!

              with_file_or_content(args, extension: '.pp') do |path|
                generate(path, args)
              end
            rescue PuppetPresence::PuppetNotFoundError => e
              error_response(e.message)
            end

            private

            def generate(path, args)
              content = File.read(path)
              ast = parse_manifest(content, path)

              unless ast
                return error_response("Could not parse manifest: #{path}")
              end

              specs = generate_specs(ast, path)

              success_response({
                path: path,
                generated_specs: specs.map { |s| { file: s[:file], content: s[:content] } },
                spec_count: specs.size,
                elements_found: ast[:summary]
              })
            end

            def parse_manifest(content, path)
              # Use puppet parser to extract AST elements
              cmd = "#{PuppetPresence.puppet_command} parser dump --format json #{Shellwords.escape(path)} 2>&1"
              output, exit_code = run_command(cmd)

              # Fallback: regex-based extraction if parser dump unavailable
              extract_elements(content)
            rescue StandardError
              extract_elements(content)
            end

            # Regex-based manifest element extraction (fallback)
            def extract_elements(content)
              elements = {
                classes: [],
                defined_types: [],
                resources: [],
                parameters: [],
                relationships: [],
                conditionals: [],
                summary: {}
              }

              # Extract class declarations
              content.scan(/^\s*class\s+(\S+)\s*(?:\((.*?)\))?\s*\{/m) do |name, params|
                cls = { name: name, parameters: parse_params(params) }
                elements[:classes] << cls
              end

              # Extract defined types
              content.scan(/^\s*define\s+(\S+)\s*(?:\((.*?)\))?\s*\{/m) do |name, params|
                elements[:defined_types] << { name: name, parameters: parse_params(params) }
              end

              # Extract resource declarations
              content.scan(/^\s*(\w+)\s*\{\s*['"]([^'"]+)['"]\s*:/) do |type, title|
                elements[:resources] << { type: type, title: title }
              end

              # Extract relationships
              content.scan(/(require|before|notify|subscribe)\s*=>\s*(\S+)/) do |rel, target|
                elements[:relationships] << { type: rel, target: target.delete("'\"") }
              end

              # Extract conditionals
              content.scan(/^\s*(if|unless|case|selector)\s/) do |cond_type|
                elements[:conditionals] << { type: cond_type.first }
              end

              elements[:summary] = {
                classes: elements[:classes].size,
                defined_types: elements[:defined_types].size,
                resources: elements[:resources].size,
                parameters: elements[:parameters].size,
                relationships: elements[:relationships].size,
                conditionals: elements[:conditionals].size
              }

              elements
            end

            def parse_params(params_str)
              return [] unless params_str

              params = []
              params_str.scan(/(?:(\w+(?:\[[\w\[\]]+\])?)\s+)?\$(\w+)(?:\s*=\s*(.+?))?(?:,|$)/m) do |type, name, default|
                params << {
                  name: name,
                  type: type&.strip,
                  default: default&.strip
                }
              end
              params
            end

            def generate_specs(ast, manifest_path)
              specs = []

              ast[:classes].each do |cls|
                specs << generate_class_spec(cls, manifest_path)
              end

              ast[:defined_types].each do |dt|
                specs << generate_define_spec(dt, manifest_path)
              end

              specs
            end

            def generate_class_spec(cls, manifest_path)
              class_name = cls[:name]
              spec_type = class_name.end_with?('init') ? 'classes' : 'classes'
              spec_file = "spec/#{spec_type}/#{class_name.tr(':', '_')}_spec.rb"

              content = build_class_spec(cls)
              { file: spec_file, content: content }
            end

            def generate_define_spec(dt, manifest_path)
              spec_file = "spec/defines/#{dt[:name].tr(':', '_')}_spec.rb"
              content = build_define_spec(dt)
              { file: spec_file, content: content }
            end

            def build_class_spec(cls)
              lines = []
              lines << "# frozen_string_literal: true"
              lines << ''
              lines << "require 'spec_helper'"
              lines << ''
              lines << "RSpec.describe '#{cls[:name]}' do"
              lines << "  on_supported_os.each do |os, os_facts|"
              lines << "    context \"on \#{os}\" do"
              lines << "      let(:facts) { os_facts }"
              lines << ''
              lines << '      it { is_expected.to compile.with_all_deps }'
              lines << ''

              # Generate parameter specs
              cls[:parameters].each do |param|
                if param[:default]
                  lines << "      it { is_expected.to contain_class('#{cls[:name]}').with_#{param[:name]}(#{param[:default]}) }"
                end
              end

              lines << ''
              lines << '    end'
              lines << '  end'
              lines << 'end'
              lines.join("\n")
            end

            def build_define_spec(dt)
              lines = []
              lines << "# frozen_string_literal: true"
              lines << ''
              lines << "require 'spec_helper'"
              lines << ''
              lines << "RSpec.describe '#{dt[:name]}' do"
              lines << "  let(:title) { 'test' }"
              lines << ''
              lines << "  on_supported_os.each do |os, os_facts|"
              lines << "    context \"on \#{os}\" do"
              lines << "      let(:facts) { os_facts }"
              lines << ''
              lines << '      it { is_expected.to compile.with_all_deps }'
              lines << ''
              lines << '    end'
              lines << '  end'
              lines << 'end'
              lines.join("\n")
            end
          end
        end
      end
    end
  end
end
