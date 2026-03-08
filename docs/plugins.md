# Plugin Guide

**SPDX-License-Identifier**: GPL-3.0-only

## Overview

The OpenVox MCP Server uses a plugin architecture (FD-6) where the core gem
provides governance and the plugin loader, while depth plugins provide
domain-specific tools and resources. Governance is always loaded and cannot be
bypassed regardless of which plugins are active.

```
openvox-mcp              (core gem --- governance, always loaded)
openvox-mcp-puppet       (plugin gem --- Puppet language and agent)
openvox-mcp-server       (plugin gem --- OpenVox Server infrastructure)
openvox-mcp-modules      (plugin gem --- Voxpupuli module development)
```

## Available Plugins

| Plugin | Gem | Version | Tools | Resources |
|--------|-----|---------|-------|-----------|
| Puppet | [`openvox-mcp-puppet`](https://github.com/OpenVoxProject/openvox-mcp-puppet) | 0.2.0 | 15 | 6 |
| Server | `openvox-mcp-server` (planned) | Design complete | ~11 | 6 |
| Modules | `openvox-mcp-modules` (planned) | Design pending | TBD | TBD |

## Installing Plugins

External plugins are distributed as Ruby gems:

```bash
# Install the puppet plugin
gem install openvox-mcp-puppet

# Or add to the server's Gemfile
gem 'openvox-mcp-puppet', '~> 0.2'
```

After installation, restart the server. The plugin is discovered and loaded
automatically via gem naming convention --- no code changes required.

### Verifying Installation

```bash
# Check that the gem is installed
gem list openvox-mcp-puppet

# Start with explicit plugin loading (optional --- auto-discovery also works)
bin/openvox-mcp-stdio --plugin puppet
```

## MCP Client Configuration

The MCP specification defines the wire protocol between clients and servers but
does **not** define how clients configure or launch servers. Each MCP client has
its own configuration format and file location. See
[design/issues/026](../design/issues/026-mcp-client-configuration-portability.md)
for the full portability analysis.

> **Important:** Always use absolute paths. The `cwd` field is not supported by
> any known MCP client (see design issue #026).

### stdio Transport

For local development, use the stdio transport. The client launches the server
process and communicates via stdin/stdout.

#### Claude Code

File: `.mcp.json` in project root, or `~/.claude/settings.json` for global.

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

#### VS Code (GitHub Copilot)

File: `.vscode/mcp.json` in the workspace.

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "stdio",
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

#### Cursor

File: `~/.cursor/mcp.json` or `.cursor/mcp.json` in the project.

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

#### Windsurf

File: `~/.codeium/windsurf/mcp_config.json`

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

#### Claude Desktop

File: platform-dependent (e.g., `~/Library/Application Support/Claude/` on macOS).

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

### HTTP Transport

For shared or centralized deployments, use the HTTP transport. Start the server
once and point MCP clients to the HTTP endpoint.

```bash
# 1. Generate a key for this client
bin/openvox-mcp-server --generate-key --name claude-code
# Save the key it prints — you'll need it below.

# 2. Start the HTTP server
bin/openvox-mcp-server --port 9393
```

> **Authentication is required by default.** The server rejects unauthenticated
> requests with `401 Unauthorized`. Pass the API key in the `Authorization` header
> as shown below. Environment variable expansion (`${VAR}`) is supported by
> Claude Code and VS Code, so you can avoid hardcoding keys.

#### Claude Code (HTTP)

File: `.mcp.json` in project root, or `~/.claude/settings.json` for global.

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer ${OPENVOX_MCP_API_KEY}"
      }
    }
  }
}
```

Or with the key inline (less secure but simpler for local dev):

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer ovmcp_your_key_here"
      }
    }
  }
}
```

You can also add via the CLI:

```bash
claude mcp add --transport http openvox-mcp http://localhost:9393 \
  --header "Authorization: Bearer ovmcp_your_key_here"
```

#### VS Code / GitHub Copilot (HTTP)

File: `.vscode/mcp.json` in the workspace.

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer ${OPENVOX_MCP_API_KEY}"
      }
    }
  }
}
```

#### Cursor (HTTP)

File: `~/.cursor/mcp.json` or `.cursor/mcp.json` in the project.

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer ${OPENVOX_MCP_API_KEY}"
      }
    }
  }
}
```

### Portable Common Denominator

The only fields portable across all known MCP clients:

```json
{
  "mcpServers": {
    "name": {
      "command": "absolute-path-to-executable",
      "args": ["array", "of", "strings"]
    }
  }
}
```

Even `env` support varies. When in doubt, set environment variables before
launching the client rather than relying on the `env` field.

### Loading Multiple Plugins

Use the `--plugin` flag multiple times:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet", "--plugin", "server", "--plugin", "modules"]
    }
  }
}
```

Or omit `--plugin` entirely to auto-discover all installed plugin gems:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio"
    }
  }
}
```

### Using a Configuration File

Point the server to a `.openvox-mcp.yml` for project-specific settings:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--config", "/absolute/path/to/project/.openvox-mcp.yml"]
    }
  }
}
```

## Plugin Configuration

Plugin-specific settings go in `.openvox-mcp.yml` in the project root.

### Puppet Plugin

```yaml
# .openvox-mcp.yml
plugins:
  puppet:
    # Target Puppet version (auto-detected from metadata.json if absent)
    target_version: "8"

    # Path to puppet binary (auto-detected from PATH if absent)
    puppet_binary_path: "/opt/puppetlabs/bin/puppet"

    # Use container instead of local binary
    container_mode: false
    container_image: "ghcr.io/openvoxproject/voxbox:latest"

    # Check tool defaults
    strictness: warning          # warning | error
    suggestion_mode: deterministic  # deterministic | always | never
    reference_mode: resource_uri    # resource_uri | inline | none
    waiver_mode: advisory           # advisory | strict
    renderer: annotated_text        # annotated_text | json | dot | mermaid
```

All settings are optional. The plugin auto-detects from `metadata.json` and
the `puppet` binary on PATH when no explicit configuration is present.

### Server Plugin

```yaml
plugins:
  server:
    # Deployment mode: bare-metal, docker, podman, kubernetes (auto-detected if absent)
    deployment_mode: auto

    # PuppetDB connection
    puppetdb:
      server_urls: "https://puppetdb.example.com:8081"
      # Token from env var PUPPETDB_TOKEN or config — never from tool parameters
      # token: "..."  # or use PUPPETDB_TOKEN env var
      cache_ttl: 0              # 0 = no caching (default); seconds for TTL cache
      pii_deny_list:            # Extend default PII deny-list
        - "custom_fact_with_pii*"

    # Certificate validation
    certificates:
      # deny_list extends defaults (CA private keys, PuppetDB SSL, etc.)
      deny_list:
        add:
          - "*/custom/secret/path/*"
        # remove_defaults:      # Explicitly override defaults (use with caution)
        #   - "*/puppetdb/ssl/*"

    # r10k validation (via ra10ke)
    r10k:
      validate_refs: false      # Check URL reachability (opt-in)
      check_outdated: false     # Check for outdated modules (opt-in)
      check_deprecated: false   # Check for deprecated modules (opt-in)

    # Hiera (production-time)
    hiera:
      custom_backends: []       # Declare custom backends for validation
      # e.g., ["eyaml", "vault", "aws_secretsmanager"]

    # Security warnings
    security:
      warn_insecure: true       # Active warnings for insecure configurations
      # Severity levels: CRITICAL, WARNING, INFO
```

### Modules Plugin

```yaml
plugins:
  modules:
    # Modules plugin configuration (pending M1-M8 design)
```

## Plugin Discovery

The plugin loader in `lib/openvox_mcp/plugins.rb` supports two discovery
mechanisms:

### 1. Built-in Registry

Plugins defined in the openvox-mcp repository are registered directly:

```ruby
# lib/openvox_mcp/plugins.rb
Plugins.register(:server, Plugins::Server)
Plugins.register(:modules, Plugins::Modules)
```

### 2. Gem Discovery

External plugin gems are discovered automatically:

```ruby
Gem::Specification.each do |spec|
  if spec.name.start_with?('openvox-mcp-') && spec.name != 'openvox-mcp'
    plugin_name = spec.name.sub('openvox-mcp-', '')
    # => :puppet for openvox-mcp-puppet
  end
end
```

The loader then:

1. Requires `openvox_mcp_puppet` (gem name with underscores)
2. Looks up `OpenvoxMCP::Plugins::Puppet` (CamelCase)
3. Calls `Puppet.register(server)` to register tools and resources

### Naming Convention

| Aspect | Convention | Example |
|--------|-----------|---------|
| Gem name | `openvox-mcp-{name}` | `openvox-mcp-puppet` |
| Require path | `openvox_mcp_{name}` | `openvox_mcp_puppet` |
| Module | `OpenvoxMCP::Plugins::{Name}` | `OpenvoxMCP::Plugins::Puppet` |
| Tool namespace | `{name}.*` | `puppet.check_syntax` |
| Resource namespace | `openvox://{name}/*` | `openvox://puppet/resource-types` |

## Developing a Plugin

### Gem Structure

```
openvox-mcp-example/
├── lib/
│   ├── openvox_mcp_example.rb                 # Gem entry point (shim)
│   └── openvox_mcp/plugins/
│       └── example.rb                          # Plugin module
│           └── example/
│               ├── version.rb                  # VERSION constant
│               ├── tools/                      # Tool implementations
│               └── resources/                  # Resource implementations
├── spec/
├── openvox-mcp-example.gemspec
└── Gemfile
```

### Entry Point Shim

```ruby
# lib/openvox_mcp_example.rb
require_relative 'openvox_mcp/plugins/example'
```

### Plugin Module

```ruby
# lib/openvox_mcp/plugins/example.rb
require 'mcp'

module OpenvoxMCP
  module Plugins
    module Example
      def self.register(server)
        register_tools(server)
        register_resources(server)
      end

      def self.register_tools(server)
        # MCP Ruby SDK uses define_tool (not register_tool)
        # Block receives keyword args — convert to string keys if needed
        server.define_tool(
          name: 'example.my_tool',   # dot separator, NOT slash
          description: 'My tool description',
          input_schema: {
            type: 'object',
            properties: {
              path: { type: 'string', description: 'Target path' }
            }
          }
        ) do |**args|
          # args has symbol keys from SDK; convert if your code uses string keys
          string_args = args.transform_keys(&:to_s)
          # Tool implementation here
          { content: [{ type: 'text', text: 'result' }] }
        end
      end

      def self.register_resources(server)
        # Resources are added to the server's array (not via register_resource)
        server.resources << MCP::Resource.new(
          uri: 'openvox://example/my-resource',
          name: 'My Resource',
          description: 'Resource description',
          mime_type: 'application/json'
        )

        # Register a read handler for your resources
        server.resources_read_handler do |params|
          case params[:uri]
          when 'openvox://example/my-resource'
            [{ uri: params[:uri], mimeType: 'application/json',
               text: '{"key": "value"}' }]
          else
            # Fall through to core handler for governance resources
            OpenvoxMCP::Resources.read_resource(params[:uri])
          end
        end
      end
    end
  end
end
```

> **API Note:** The MCP Ruby SDK v0.7.1 uses `define_tool` (not `register_tool`),
> `server.resources <<` (not `register_resource`), and `resources_read_handler`
> for content dispatch. Tool names must match `/\A[A-Za-z\d_\-\.]+\z/` — use dots
> as namespace separators, not slashes.

### Gemspec

```ruby
spec.add_dependency 'openvox-mcp', '~> 0.1'
```

The plugin gem must declare `openvox-mcp` as a runtime dependency to ensure
the core governance layer and plugin base classes are available.

### Cross-boundary References

Plugin tools may reference core modules. For example, the puppet plugin's
`base_check.rb` uses `OpenvoxMCP::ProtectedFiles` from core to enforce
file access restrictions:

```ruby
unless OpenvoxMCP::ProtectedFiles.modification_allowed?(path)
  reason = OpenvoxMCP::ProtectedFiles.protection_reason(path)
  return error_response("Access denied: #{reason}")
end
```

This is the intended integration point --- governance enforcement in plugin tools.
