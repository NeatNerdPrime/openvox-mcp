# Architecture

**SPDX-License-Identifier**: GPL-3.0-only

## Overview

The OpenVox MCP Server is a single-process MCP server with a plugin architecture. It implements the [Model Context Protocol](https://modelcontextprotocol.io/) specification (v2025-11-25) using the [MCP Ruby SDK](https://github.com/modelcontextprotocol/ruby-sdk) v0.7.1.

### Design Principle

Governance is always loaded. Depth plugins are optional. This ensures that governance policies cannot be bypassed by selectively loading plugins.

## Component Structure

```
openvox-mcp/
├── lib/openvox_mcp/
│   ├── server.rb              # Server builder
│   ├── version.rb             # Version constant (0.1.0)
│   ├── configuration.rb       # Configuration management
│   ├── governance.rb          # Tool/resource/prompt registration
│   ├── policy.rb              # 9 policy areas (A-I)
│   ├── tier.rb                # Tier classification (core/community/external)
│   ├── trailers.rb            # AI disclosure trailer parsing/generation
│   ├── deny_list.rb           # Security deny-list patterns
│   ├── protected_files.rb     # Protected files list
│   ├── provenance.rb          # AI provenance tracking
│   ├── plugins.rb             # Plugin architecture
│   ├── resources.rb           # Policy resources (openvox://policy/*)
│   ├── prompts.rb             # MCP prompts
│   ├── prompts/
│   │   └── commit_message.rb  # Commit message prompt template
│   └── tools/
│       ├── validate_commit.rb     # Commit validation
│       ├── check_disclosure.rb    # AI disclosure checks
│       ├── check_file_access.rb   # File access validation
│       ├── get_policy.rb          # Policy retrieval
│       ├── get_tier.rb            # Tier classification
│       ├── format_trailer.rb      # Trailer formatting
│       ├── validate_license.rb    # License validation
│       └── record_provenance.rb   # Provenance recording
├── bin/
│   ├── openvox-mcp-server     # HTTP entry point
│   └── openvox-mcp-stdio      # stdio entry point
├── spec/                      # 74 RSpec examples
└── design/                    # Design documentation
```

## Plugin Architecture

The server is built using `OpenvoxMCP.server`:

```ruby
# Basic usage — governance always loaded
server = OpenvoxMCP.server

# With depth plugins
server = OpenvoxMCP.server(plugins: [:puppet, :server, :modules])

# With custom configuration
server = OpenvoxMCP.server(
  config_path: '/path/to/.openvox-mcp.yml',
  plugins: [:puppet]
)
```

Internally, the server builder ensures governance is always loaded:

```ruby
# lib/openvox_mcp/server.rb
module OpenvoxMCP
  module Server
    def self.build(config_path: nil, plugins: [])
      server = MCP::Server.new(
        name: config.server_name,
        version: config.server_version,
        instructions: Policy.instructions_summary
      )

      Governance.register(server)  # Always loaded — cannot be bypassed
      Plugins.load_all(server, plugins) if config.plugins_enabled

      server
    end
  end
end
```

### Plugin Types

| Type | Location | Example |
|------|----------|---------|
| Built-in | `lib/openvox_mcp/plugins/` in this repo | server, modules |
| External gem | Separate `openvox-mcp-*` gem | [openvox-mcp-puppet](https://github.com/OpenVoxProject/openvox-mcp-puppet) |

Built-in plugins are registered directly in `plugins.rb`. External plugin gems
are discovered automatically via `Gem::Specification`.

### Plugin Discovery

External plugins follow a naming convention. The plugin loader:

1. Scans installed gems matching `openvox-mcp-*`
2. Requires `openvox_mcp_{name}` (gem name with underscores)
3. Looks up `OpenvoxMCP::Plugins::PluginName`
4. Calls `PluginName.register(server)`

```ruby
# Example: openvox-mcp-puppet gem

# lib/openvox_mcp_puppet.rb (gem entry point)
require_relative 'openvox_mcp/plugins/puppet'

# lib/openvox_mcp/plugins/puppet.rb (plugin module)
module OpenvoxMCP
  module Plugins
    module Puppet
      def self.register(server)
        # Register 15 tools, 6 resources
      end
    end
  end
end
```

See [docs/plugins.md](plugins.md) for the full plugin usage and development guide.

## Transport Layer

### HTTP (Primary)

- Streamable HTTP transport via Rack/Puma
- OAuth 2.1 authorization (per MCP spec)
- Policy runtime reload on Git tag push
- Entry point: `bin/openvox-mcp-server`

### stdio (Development)

- Standard input/output transport
- Policy embedded in gem at build time
- Entry point: `bin/openvox-mcp-stdio`

## Data Flow

1. AI tool connects via HTTP or stdio
2. MCP server delivers governance instructions on initialization
3. AI tool requests tools/resources as needed
4. Every tool response includes governance metadata
5. Validation tools check compliance before submission
6. CI gates enforce compliance at merge time

## Configuration

Configuration file: `.openvox-mcp.yml` in the project root.

```yaml
# Example configuration
server:
  name: openvox-mcp
  version: 0.1.0

transport: http
port: 8080
log_level: minimal  # minimal | standard | comprehensive

plugins:
  enabled: true
  load:
    - puppet
    - server
    - modules

security:
  deny_list: default  # default | custom path
  network_allowlist:
    - "https://forge.puppet.com/*"
    - "https://api.github.com/*"
    - "https://rubygems.org/*"
```

The `OpenvoxMCP::Configuration` class manages all settings with sensible defaults.

## Governance Layer

The governance layer provides 8 tools and 8 resources:

### Tools

| Tool | Input | Output |
|------|-------|--------|
| `validate_commit` | message, author_email, tier | valid, issues[], warnings[] |
| `check_disclosure` | message | has_disclosure, trailers[] |
| `check_file_access` | path, operation | allowed, reason |
| `get_policy` | area | policy content |
| `get_tier` | repo_path | tier, mandatory_enforcement |
| `format_trailer` | type, tool, provider | trailer string |
| `validate_license` | spdx_id | allowed, status, reason |
| `record_provenance` | entry | success, path |

### Resources

All resources are read-only and available at `openvox://policy/*` URIs.

## Tier Classification

Repositories are classified into three tiers:

| Tier | Name | Enforcement | Example |
|------|------|-------------|---------|
| 1 | Core | Mandatory | OpenVoxProject/* |
| 2 | Community | Mandatory | voxpupuli/* |
| 3 | External | Advisory | Personal/self-hosted |

Classification is determined by `OpenvoxMCP::Tier.classify(repo_path)`.

## For Contributors

See `CONTRIBUTING.md` for the development workflow and [docs/plugins.md](plugins.md) for the plugin development guide.
