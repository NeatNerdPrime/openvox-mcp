# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'lib/openvox_mcp/version'

Gem::Specification.new do |spec|
  spec.name = 'openvox-mcp'
  spec.version = OpenvoxMCP::VERSION
  spec.authors = ['Hugo Antonio Sepulveda Manriquez']
  spec.email = ['hugo@neatnerds.be']

  spec.summary = 'MCP server for the OpenVox Puppet ecosystem'
  spec.description = 'An open-source Model Context Protocol (MCP) server for OpenVox Puppet ' \
                     'and Voxpupuli, with built-in AI governance, transparency, and legal protection.'
  spec.homepage = 'https://github.com/OpenVoxProject/openvox-mcp'
  spec.license = 'GPL-3.0-only'
  spec.required_ruby_version = '>= 3.2.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?('spec/', 'design/', '.git')
    end
  end
  spec.bindir = 'bin'
  spec.executables = spec.files.grep(%r{\Abin/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  spec.add_dependency 'mcp', '>= 0.9.2', '< 1.0'
  spec.add_dependency 'puma', '~> 6.0'
  spec.add_dependency 'rackup', '~> 2.1'
  spec.add_dependency 'semantic_logger', '~> 4.17'
end
