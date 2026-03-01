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
| Server | Built-in | 0.1.0 | 4 | 2 |
| Modules | Built-in | 0.1.0 | 4 | 3 |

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
# Start the HTTP server
bin/openvox-mcp-server --port 9393 --plugin puppet
```

#### Claude Code (HTTP)

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "sse",
      "url": "http://localhost:9393"
    }
  }
}
```

#### VS Code (HTTP)

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "sse",
      "url": "http://localhost:9393"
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
    # Server plugin configuration (pending S1-S8 design)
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
| Tool namespace | `{name}/*` | `puppet/check_syntax` |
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
module OpenvoxMCP
  module Plugins
    module Example
      def self.register(server)
        # Register tools
        server.register_tool(name: 'example/my_tool', description: '...') do |args|
          # Tool implementation
        end

        # Register resources
        server.register_resource(
          uri: 'openvox://example/my-resource',
          name: 'My Resource',
          description: '...'
        ) do
          # Resource content
        end
      end
    end
  end
end
```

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
