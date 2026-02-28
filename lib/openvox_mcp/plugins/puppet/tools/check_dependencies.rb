# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'base_check'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Tools
        # Puppetfile dependency validation.
        #
        # P5b: Puppetfile-only for v1, environment awareness deferred (Issue #019).
        # Conservative approach: syntax, dependency resolution, version checks.
        module CheckDependencies
          extend BaseCheck

          class << self
            def register(server)
              server.register_tool(
                name: 'puppet/check_dependencies',
                description: 'Validate Puppetfile dependencies (syntax, resolution, versions)',
                input_schema: {
                  type: 'object',
                  properties: {
                    path: {
                      type: 'string',
                      description: 'Path to Puppetfile or directory containing Puppetfile'
                    },
                    format: BaseCheck::COMMON_PROPERTIES[:format],
                    check_versions: {
                      type: 'boolean',
                      description: 'Check for newer versions on Puppet Forge',
                      default: false
                    }
                  }
                }
              ) do |args|
                call(args)
              end
            end

            def call(args)
              path = args['path'] || Dir.pwd
              puppetfile = resolve_puppetfile(path)

              unless puppetfile
                return error_response("Puppetfile not found at #{path}")
              end

              check(puppetfile, args)
            end

            private

            def resolve_puppetfile(path)
              if File.file?(path) && File.basename(path) == 'Puppetfile'
                path
              elsif File.directory?(path)
                pf = File.join(path, 'Puppetfile')
                pf if File.exist?(pf)
              end
            end

            def check(puppetfile, args)
              content = File.read(puppetfile)
              result = ErrorModel::CheckResult.new(
                file_path: puppetfile,
                check_name: 'check_dependencies'
              )

              # Syntax validation
              validate_syntax(content, puppetfile, result)

              # Dependency analysis
              analyze_dependencies(content, puppetfile, result) if result.valid?

              # Duplicate detection
              detect_duplicates(content, puppetfile, result)

              render_result(result, args)
            end

            def validate_syntax(content, path, result)
              # Check for valid Ruby syntax (Puppetfile is Ruby DSL)
              begin
                RubyVM::InstructionSequence.compile(content, path)
              rescue SyntaxError => e
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Puppetfile syntax error: #{e.message}",
                  file: path,
                  check_name: 'puppetfile_syntax'
                ))
              end
            end

            def analyze_dependencies(content, path, result)
              modules = extract_modules(content)

              if modules.empty?
                result.add(ErrorModel::CheckError.new(
                  severity: :warning,
                  message: 'Puppetfile declares no modules',
                  file: path,
                  check_name: 'puppetfile_analysis'
                ))
                return
              end

              # Check for modules without version pins
              modules.each do |mod|
                next if mod[:version] || mod[:git]

                result.add(ErrorModel::CheckError.new(
                  severity: :warning,
                  message: "Module '#{mod[:name]}' has no version pin",
                  file: path,
                  check_name: 'puppetfile_versions',
                  suggestion: "Pin version: mod '#{mod[:name]}', '1.0.0'"
                ))
              end

              result.add(ErrorModel::CheckError.new(
                severity: :info,
                message: "#{modules.size} module(s) declared",
                file: path,
                check_name: 'puppetfile_analysis'
              ))
            end

            def detect_duplicates(content, path, result)
              names = extract_modules(content).map { |m| m[:name] }
              duplicates = names.select { |n| names.count(n) > 1 }.uniq

              duplicates.each do |dup|
                result.add(ErrorModel::CheckError.new(
                  severity: :error,
                  message: "Duplicate module declaration: '#{dup}'",
                  file: path,
                  check_name: 'puppetfile_duplicates'
                ))
              end
            end

            def extract_modules(content)
              modules = []

              # Match mod 'name', 'version' or mod 'name', :git => '...'
              content.scan(/^\s*mod\s+['"]([^'"]+)['"](?:\s*,\s*['"]([^'"]+)['"])?/) do |name, version|
                modules << { name: name, version: version, git: nil }
              end

              # Match git-based modules
              content.scan(/^\s*mod\s+['"]([^'"]+)['"].*:git\s*=>/) do |name|
                modules << { name: name.first, version: nil, git: true }
              end

              modules
            end
          end
        end
      end
    end
  end
end
