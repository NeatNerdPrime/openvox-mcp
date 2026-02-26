# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'server/tools/validate_puppetfile'
require_relative 'server/tools/check_environment'
require_relative 'server/tools/get_server_config'
require_relative 'server/tools/validate_hiera'

module OpenvoxMCP
  module Plugins
    # OpenVox Server depth plugin
    #
    # Provides tools for working with OpenVox/Puppet Server configuration,
    # environments, and Puppetfiles.
    module Server
      PLUGIN_NAME = 'server'
      PLUGIN_VERSION = '0.1.0'

      class << self
        def register(server)
          register_tools(server)
          register_resources(server)
        end

        def available?
          # Check if r10k is available (common server tool)
          system('which r10k > /dev/null 2>&1') ||
            File.exist?('/etc/puppetlabs/puppetserver')
        end

        private

        def register_tools(server)
          Tools::ValidatePuppetfile.register(server)
          Tools::CheckEnvironment.register(server)
          Tools::GetServerConfig.register(server)
          Tools::ValidateHiera.register(server)
        end

        def register_resources(server)
          server.register_resource(
            uri: 'openvox://server/puppetfile-guide',
            name: 'Puppetfile Guide',
            description: 'Guide to writing and managing Puppetfiles',
            mime_type: 'text/markdown'
          ) do
            { contents: puppetfile_guide_content }
          end

          server.register_resource(
            uri: 'openvox://server/hiera-guide',
            name: 'Hiera Configuration Guide',
            description: 'Guide to Hiera hierarchy and data management',
            mime_type: 'text/markdown'
          ) do
            { contents: hiera_guide_content }
          end
        end

        def puppetfile_guide_content
          <<~MARKDOWN
            # Puppetfile Guide

            ## Overview

            A Puppetfile declares the modules to be installed in an environment.
            It is processed by r10k or Code Manager.

            ## Basic Structure

            ```ruby
            # Puppetfile
            forge 'https://forge.puppet.com'

            # Forge modules
            mod 'puppetlabs-stdlib', '9.0.0'
            mod 'puppetlabs-apt', '9.4.0'

            # Git modules
            mod 'mymodule',
              :git => 'https://github.com/org/puppet-mymodule.git',
              :tag => 'v1.0.0'

            # Local modules (for development)
            mod 'localmod',
              :local => true
            ```

            ## Version Constraints

            ```ruby
            # Exact version
            mod 'puppetlabs-stdlib', '9.0.0'

            # Version range
            mod 'puppetlabs-stdlib', '>= 8.0.0 < 10.0.0'

            # Latest
            mod 'puppetlabs-stdlib', :latest
            ```

            ## Git Sources

            ```ruby
            # By tag
            mod 'mymod', :git => 'url', :tag => 'v1.0.0'

            # By branch
            mod 'mymod', :git => 'url', :branch => 'main'

            # By commit
            mod 'mymod', :git => 'url', :ref => 'abc123'
            ```

            ## Best Practices

            1. Pin versions explicitly (avoid `:latest` in production)
            2. Use tags for git modules, not branches
            3. Document why specific versions are required
            4. Test Puppetfile changes before deployment

            See: https://www.puppet.com/docs/pe/latest/puppetfile.html
          MARKDOWN
        end

        def hiera_guide_content
          <<~MARKDOWN
            # Hiera Configuration Guide

            ## Overview

            Hiera is Puppet's built-in data lookup system. It separates data
            from code, allowing the same Puppet code to manage different
            configurations.

            ## Hierarchy Configuration (hiera.yaml)

            ```yaml
            # hiera.yaml (environment level)
            ---
            version: 5

            defaults:
              datadir: data
              data_hash: yaml_data

            hierarchy:
              - name: "Per-node data"
                path: "nodes/%{trusted.certname}.yaml"

              - name: "Per-OS data"
                path: "os/%{facts.os.family}.yaml"

              - name: "Common data"
                path: "common.yaml"
            ```

            ## Data Files

            ```yaml
            # data/common.yaml
            ---
            ntp::servers:
              - 0.pool.ntp.org
              - 1.pool.ntp.org

            profile::base::packages:
              - vim
              - curl
            ```

            ## Lookup Functions

            ```puppet
            # Automatic parameter lookup
            class myclass (
              String $setting,  # Looks up myclass::setting
            ) { }

            # Explicit lookup
            $value = lookup('myclass::setting')

            # With default
            $value = lookup('myclass::setting', String, 'first', 'default')
            ```

            ## Best Practices

            1. Use role/profile pattern
            2. Keep hierarchy shallow (5-7 levels max)
            3. Document data structure in module README
            4. Use eyaml for sensitive data

            See: https://www.puppet.com/docs/puppet/latest/hiera.html
          MARKDOWN
        end
      end
    end
  end
end
