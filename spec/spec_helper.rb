# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

# SimpleCov must be started before any application code is loaded
require 'simplecov'
require 'simplecov-cobertura'

SimpleCov.start do
  enable_coverage :branch
  add_filter '/spec/'
  add_filter '/vendor/'

  add_group 'Core', 'lib/openvox_mcp'
  add_group 'Governance', 'lib/openvox_mcp/governance'
  add_group 'Transport', 'lib/openvox_mcp/transport'
  add_group 'Plugins', 'lib/openvox_mcp/plugins'

  # Generate both HTML and Cobertura (for CI)
  formatter SimpleCov::Formatter::MultiFormatter.new([
                                                       SimpleCov::Formatter::HTMLFormatter,
                                                       SimpleCov::Formatter::CoberturaFormatter
                                                     ])
end

require 'bundler/setup'
require 'openvox_mcp'
require 'json'

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed

  # Reset configuration between tests
  config.before do
    OpenvoxMCP.reset_configuration!
  end
end
