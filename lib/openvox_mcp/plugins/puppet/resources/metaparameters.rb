# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Resources
        # Puppet metaparameter documentation.
        module Metaparameters
          METAPARAMETERS = {
            'alias' => {
              description: 'Creates an alias for a resource, allowing it to be referenced by alternative names',
              example: "file { '/etc/myapp.conf':\n  alias => 'myapp-config',\n}"
            },
            'audit' => {
              description: 'Audits specified attributes, logging changes without enforcing state',
              example: "file { '/etc/important.conf':\n  audit => ['content', 'mode'],\n}"
            },
            'before' => {
              description: 'Declares that this resource must be applied before the target',
              example: "package { 'httpd':\n  before => Service['httpd'],\n}"
            },
            'loglevel' => {
              description: 'Sets the log level for resource messages (debug, info, notice, warning, err, alert, emerg, crit)',
              example: "exec { 'noisy-command':\n  loglevel => 'debug',\n}"
            },
            'noop' => {
              description: 'Sets noop mode for individual resource (simulates changes)',
              example: "service { 'myapp':\n  noop => true,\n}"
            },
            'notify' => {
              description: 'Declares that this resource sends notifications to the target on change',
              example: "file { '/etc/httpd/httpd.conf':\n  notify => Service['httpd'],\n}"
            },
            'require' => {
              description: 'Declares that this resource requires the target to be applied first',
              example: "service { 'httpd':\n  require => Package['httpd'],\n}"
            },
            'schedule' => {
              description: 'Limits when a resource can be applied, referencing a schedule resource',
              example: "exec { 'weekly-cleanup':\n  schedule => 'weekly',\n}"
            },
            'stage' => {
              description: 'Assigns class to a run stage (default: main)',
              example: "class { 'apt::update':\n  stage => 'setup',\n}"
            },
            'subscribe' => {
              description: 'Declares that this resource should refresh when the target changes',
              example: "service { 'httpd':\n  subscribe => File['/etc/httpd/httpd.conf'],\n}"
            },
            'tag' => {
              description: 'Adds tags to a resource for selective application',
              example: "file { '/etc/motd':\n  tag => ['production', 'baseline'],\n}"
            }
          }.freeze

          class << self
            def register(server)
              server.register_resource(
                uri: 'openvox://puppet/metaparameters',
                name: 'Puppet Metaparameters',
                description: 'Metaparameter reference for all resource types',
                mime_type: 'application/json'
              ) do
                { contents: generate }
              end
            end

            def generate
              JSON.pretty_generate({
                metaparameters: METAPARAMETERS.map { |name, info| { name: name, **info } },
                count: METAPARAMETERS.size,
                note: 'Metaparameters are available on all resource types',
                reference: 'https://www.puppet.com/docs/puppet/latest/metaparameter.html'
              })
            end
          end
        end
      end
    end
  end
end
