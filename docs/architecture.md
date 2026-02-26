# Architecture

**SPDX-License-Identifier**: GPL-3.0-only

## Overview

The OpenVox MCP Server is a single-process MCP server with a plugin architecture. It implements the [Model Context Protocol](https://modelcontextprotocol.io/) specification (v2025-11-25) using the [MCP Ruby SDK](https://github.com/modelcontextprotocol/ruby-sdk) v0.7.1.

### Design Principle

Governance is always loaded. Depth plugins are optional. This ensures that governance policies cannot be bypassed by selectively loading plugins.

## Component Structure

```
openvox-mcp
├── lib/openvox_mcp/
│   ├── server.rb              # Main server setup and plugin loading
│   ├── version.rb             # Version constant
│   ├── tools/
│   │   ├── governance/        # Governance tools (always loaded)
│   │   ├── openvox/           # OpenVox core tools (plugin)
│   │   └── voxpupuli/         # Voxpupuli tools (plugin)
│   ├── resources/
│   │   ├── governance/        # Policy resources (always loaded)
│   │   ├── openvox/           # OpenVox resources (plugin)
│   │   └── voxpupuli/         # Voxpupuli resources (plugin)
│   └── prompts/               # MCP prompts (policy templates)
├── bin/
│   ├── openvox-mcp-server     # HTTP entry point (Rack/Puma)
│   └── openvox-mcp-stdio      # stdio entry point
└── spec/                      # Tests
```

## Plugin Architecture

```ruby
server = MCP::Server.new(name: "openvox-mcp")

# Governance is always loaded — cannot be bypassed
OpenvoxMCP::Governance.register(server)

# Depth plugins loaded conditionally
OpenvoxMCP::Puppet.register(server)    if available?(:puppet)
OpenvoxMCP::Server.register(server)    if available?(:server)
OpenvoxMCP::Modules.register(server)   if available?(:modules)
```

Plugins register their tools, resources, and prompts with the shared server instance. The governance plugin has access to all registered components for cross-cutting validation.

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
transport: http
port: 8080
log_level: minimal  # minimal | standard | full

plugins:
  puppet: true
  server: true
  modules: true

security:
  deny_list: default  # default | custom path
  network_allowlist:
    - "https://forge.puppet.com/*"
    - "https://api.github.com/*"
    - "https://rubygems.org/*"
```

## For Contributors

See `CONTRIBUTING.md` for the development workflow. The plugin development guide will be added as the plugin API stabilizes.
