# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

source 'https://rubygems.org'

gemspec

# Security: json < 2.19.2 has format string injection (CVE-2026-33210)
gem 'json', '>= 2.19.2'

group :development, :test do
  # Plugin gems — local path for co-development, skipped in CI.
  # For cross-repo work: bundle config local.openvox-mcp-puppet /path/to/checkout
  # Release-time packaging deferred to roadmap (see design/issues/031).
  gem 'openvox-mcp-puppet', path: '../openvox-mcp-puppet' if File.directory?('../openvox-mcp-puppet')

  # Testing
  gem 'rack-test', '~> 2.1'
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
  gem 'ruby_audit', '~> 3.1'

  # Git hooks
  gem 'overcommit', '~> 0.64'

  # Integration testing (packaging verification)
  # Pinned: kitchen-vagrant 2.x+ requires Vagrant 2.4+ (BSL-licensed).
  # We use Vagrant 2.3.6 (last MPL-2.0 release).
  gem 'kitchen-inspec', '~> 2.6'
  gem 'kitchen-vagrant', '~> 1.14'
  gem 'test-kitchen', '~> 3.6'
end
