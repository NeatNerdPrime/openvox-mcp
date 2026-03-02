# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

source 'https://rubygems.org'

gemspec

# Plugin gems (local paths during development, gem deps when published)
gem 'openvox-mcp-puppet', path: '../openvox-mcp-puppet'

group :development, :test do
  # Testing
  gem 'rspec', '~> 3.13'
  gem 'rspec_junit_formatter', '~> 0.6'
  gem 'simplecov', '~> 0.22'
  gem 'simplecov-cobertura', '~> 2.1'

  # Mutation testing - especially valuable for AI-generated code
  gem 'mutant-rspec', '~> 0.12'

  # License compliance
  gem 'license_finder', '~> 7.2'

  # Code quality
  gem 'flay', '~> 2.13'
  gem 'reek', '~> 6.3'
  gem 'rubocop', '~> 1.71'
  gem 'rubocop-rspec', '~> 3.3'

  # Security scanning
  gem 'bundler-audit', '~> 0.9'
  gem 'ruby_audit', '~> 2.3'
end
