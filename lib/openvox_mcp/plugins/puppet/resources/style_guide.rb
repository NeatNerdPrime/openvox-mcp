# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      module Resources
        # Puppet style guide (extracted from inline content).
        module StyleGuide
          class << self
            def register(server)
              server.register_resource(
                uri: 'openvox://puppet/style-guide',
                name: 'Puppet Style Guide',
                description: 'Puppet coding style guidelines and best practices',
                mime_type: 'text/markdown'
              ) do
                { contents: content }
              end
            end

            def content
              <<~MARKDOWN
                # Puppet Style Guide

                ## File Structure

                - One class per file
                - File name matches class name (e.g., `init.pp` for main class)
                - Use `manifests/` for Puppet code, `files/` for static files
                - Use `templates/` for ERB/EPP templates
                - Use `lib/` for custom types, providers, facts, and functions

                ## Module Layout

                ```
                mymodule/
                ├── manifests/
                │   ├── init.pp          # Main class (mymodule)
                │   ├── config.pp        # Configuration (mymodule::config)
                │   ├── install.pp       # Package installation (mymodule::install)
                │   └── service.pp       # Service management (mymodule::service)
                ├── templates/
                │   └── config.epp       # EPP template (preferred over ERB)
                ├── files/
                │   └── script.sh        # Static files
                ├── lib/
                │   ├── puppet/
                │   │   ├── type/        # Custom types
                │   │   └── provider/    # Custom providers
                │   └── facter/          # Custom facts
                ├── spec/
                │   ├── classes/         # Class specs
                │   ├── defines/         # Defined type specs
                │   └── spec_helper.rb
                ├── data/                # Hiera data (module layer)
                ├── hiera.yaml           # Module-level Hiera config
                ├── metadata.json        # Module metadata
                └── REFERENCE.md         # Generated reference docs
                ```

                ## Naming Conventions

                - Classes and defined types: lowercase with underscores (`my_module::my_class`)
                - Variables: lowercase with underscores (`$my_variable`)
                - Parameters: lowercase with underscores
                - Module names: lowercase, no hyphens (underscores only)
                - Facts: lowercase with underscores

                ## Resource Declarations

                ```puppet
                # Good: explicit parameters, one per line, trailing comma
                file { '/etc/myapp/config':
                  ensure  => file,
                  owner   => 'root',
                  group   => 'root',
                  mode    => '0644',
                  content => epp('myapp/config.epp'),
                }
                ```

                ## Class Parameters

                ```puppet
                # Good: typed parameters with defaults
                class myapp (
                  String           $version   = '1.0.0',
                  Boolean          $enabled   = true,
                  Optional[String] $api_key   = undef,
                ) {
                  # class body
                }
                ```

                ## Data Types

                Always use Puppet data types for parameters:
                - `String` — text values
                - `Integer` — whole numbers
                - `Boolean` — true/false
                - `Array[String]` — typed arrays
                - `Hash[String, Any]` — typed hashes
                - `Optional[String]` — nullable values
                - `Enum['present', 'absent']` — constrained strings
                - `Variant[String, Array[String]]` — union types
                - `Stdlib::Absolutepath` — file paths (from stdlib)

                ## Conditionals

                - Use `case` for multiple conditions
                - Use `if` for simple boolean checks
                - Avoid deeply nested conditionals
                - Prefer Hiera data over hardcoded conditionals

                ```puppet
                # Good: case statement for OS family
                case $facts['os']['family'] {
                  'Debian': { $pkg = 'apache2' }
                  'RedHat': { $pkg = 'httpd' }
                  default:  { fail("Unsupported OS: ${facts['os']['family']}") }
                }
                ```

                ## Dependencies and Ordering

                - Use `require` for ordering, not `before`/`after` unless necessary
                - Prefer `contain` over `include` in profiles
                - Document inter-class dependencies
                - Use the standard pattern: Package → Config → Service

                ```puppet
                # Good: contain pattern in profile
                class profile::myapp {
                  contain myapp::install
                  contain myapp::config
                  contain myapp::service

                  Class['myapp::install']
                  -> Class['myapp::config']
                  ~> Class['myapp::service']
                }
                ```

                ## Facts Access

                Always use the `$facts` hash (structured facts):

                ```puppet
                # Good
                $facts['os']['family']
                $facts['networking']['ip']

                # Bad (legacy top-scope facts)
                $osfamily
                $ipaddress
                ```

                ## String Interpolation

                ```puppet
                # Good: use double quotes only when interpolating
                $greeting = "Hello, ${name}"
                $static   = 'No interpolation needed'

                # Bad: unnecessary double quotes
                $path = "/etc/myapp"  # should be single quotes
                ```

                ## EPP Templates (Preferred)

                ```puppet
                # Prefer EPP over ERB
                content => epp('mymodule/config.epp', {
                  'port'    => $port,
                  'workers' => $workers,
                }),
                ```

                See: https://puppet.com/docs/puppet/latest/style_guide.html
              MARKDOWN
            end
          end
        end
      end
    end
  end
end
