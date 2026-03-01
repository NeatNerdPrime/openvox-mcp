# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Resources
        # Core facts schema reference (rewrite of get_facts_schema).
        module Facts
          CORE_FACTS = {
            'os' => {
              type: 'hash',
              description: 'Operating system information',
              subkeys: {
                'name' => 'OS name (e.g., Ubuntu, CentOS)',
                'family' => 'OS family (e.g., Debian, RedHat)',
                'release' => 'Release information hash (major, minor, full)',
                'architecture' => 'System architecture (x86_64, aarch64)',
                'hardware' => 'Hardware model',
                'distro' => 'Distribution details (codename, description, id, release)'
              }
            },
            'networking' => {
              type: 'hash',
              description: 'Network configuration',
              subkeys: {
                'hostname' => 'System hostname',
                'domain' => 'DNS domain',
                'fqdn' => 'Fully qualified domain name',
                'ip' => 'Primary IP address',
                'ip6' => 'Primary IPv6 address',
                'mac' => 'Primary MAC address',
                'interfaces' => 'Hash of network interfaces',
                'primary' => 'Primary interface name'
              }
            },
            'kernel' => { type: 'string', description: 'Kernel name (e.g., Linux, Darwin, windows)' },
            'kernelversion' => { type: 'string', description: 'Kernel version string' },
            'kernelrelease' => { type: 'string', description: 'Kernel release string' },
            'kernelmajversion' => { type: 'string', description: 'Kernel major version' },
            'processors' => {
              type: 'hash',
              description: 'CPU information',
              subkeys: {
                'count' => 'Number of logical processors',
                'models' => 'Array of processor model names',
                'physicalcount' => 'Number of physical CPUs',
                'isa' => 'Instruction set architecture'
              }
            },
            'memory' => {
              type: 'hash',
              description: 'Memory information',
              subkeys: {
                'system' => 'System memory (total, available, used, capacity)',
                'swap' => 'Swap memory (total, available, used, capacity)'
              }
            },
            'disks' => { type: 'hash', description: 'Disk information (size, model, vendor per disk)' },
            'partitions' => { type: 'hash', description: 'Partition information' },
            'ruby' => {
              type: 'hash',
              description: 'Ruby interpreter information',
              subkeys: {
                'platform' => 'Ruby platform string',
                'version' => 'Ruby version',
                'sitedir' => 'Ruby site directory'
              }
            },
            'puppet_agent_pid' => { type: 'integer', description: 'PID of the Puppet agent process' },
            'puppetversion' => { type: 'string', description: 'Puppet version string' },
            'facterversion' => { type: 'string', description: 'Facter version string' },
            'virtual' => { type: 'string', description: 'Virtualization platform (physical, vmware, kvm, docker, etc.)' },
            'is_virtual' => { type: 'boolean', description: 'Whether the system is virtualized' },
            'cloud' => { type: 'hash', description: 'Cloud provider metadata (provider, region, instance_id)' },
            'identity' => {
              type: 'hash',
              description: 'User identity information',
              subkeys: {
                'user' => 'Current username',
                'uid' => 'Current user ID',
                'group' => 'Current group name',
                'gid' => 'Current group ID',
                'privileged' => 'Whether running as root/admin'
              }
            },
            'timezone' => { type: 'string', description: 'System timezone' },
            'uptime' => { type: 'string', description: 'System uptime as human-readable string' },
            'uptime_seconds' => { type: 'integer', description: 'System uptime in seconds' },
            'path' => { type: 'string', description: 'System PATH variable' }
          }.freeze

          CATEGORIES = {
            'system' => %w[os kernel kernelversion kernelrelease kernelmajversion virtual is_virtual identity timezone uptime uptime_seconds path],
            'networking' => %w[networking],
            'hardware' => %w[processors memory disks partitions],
            'puppet' => %w[puppet_agent_pid puppetversion facterversion ruby],
            'cloud' => %w[cloud]
          }.freeze

          class << self
            def register(server)
              server.register_resource(
                uri: 'openvox://puppet/facts',
                name: 'Puppet Facts Schema',
                description: 'Core Facter facts schema reference',
                mime_type: 'application/json'
              ) do
                { contents: generate }
              end
            end

            def generate
              JSON.pretty_generate({
                facts: CORE_FACTS.map { |name, info| { name: name, **info } },
                categories: CATEGORIES,
                count: CORE_FACTS.size,
                reference: 'https://www.puppet.com/docs/puppet/latest/core_facts.html'
              })
            end
          end
        end
      end
    end
  end
end
