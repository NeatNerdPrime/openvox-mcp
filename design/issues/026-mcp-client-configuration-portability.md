# MCP Client Configuration Portability

**Labels**: architecture, interoperability, standards-gap, documentation
**Priority**: High
**Area**: Cross-client / Deployment
**Status**: Open — standards gap identified, mitigations proposed

## Summary

The MCP specification (2025-11-25) defines the wire protocol between
clients and servers but does NOT define how clients configure, discover,
or launch servers. Each MCP client has invented its own configuration
format. This creates a portability problem: a server configuration
written for Claude Code does not work in Cursor, VS Code, or Windsurf
without manual translation.

This issue tracks the gap, documents current client formats, and proposes
mitigations for openvox-mcp.

## The Gap

The MCP specification covers:

- JSON-RPC message format (requests, responses, notifications)
- Capability negotiation (initialize handshake)
- Tool, resource, and prompt schemas
- Transport protocols (stdio, Streamable HTTP)

The MCP specification does NOT cover:

- Client-side configuration file format
- Server discovery mechanism
- Server launch parameters (command, args, env, working directory)
- Configuration file location conventions
- Sharing configurations across tools

## Current Client Formats (as of 2026-02-28)

### Claude Code (`.mcp.json` or `settings.json`)

```json
{
  "mcpServers": {
    "server-name": {
      "command": "/path/to/server",
      "args": ["--flag", "value"],
      "env": { "KEY": "value" }
    }
  }
}
```

Location: project root (`.mcp.json`) or `~/.claude/settings.json`

Supported fields: `command`, `args`, `env`, `type`, `url`, `headers`
NOT supported: `cwd`, `workingDirectory`

### VS Code (GitHub Copilot)

```json
{
  "mcpServers": {
    "server-name": {
      "type": "stdio",
      "command": "/path/to/server",
      "args": ["--flag"],
      "env": { "KEY": "value" }
    }
  }
}
```

Location: `.vscode/mcp.json`

Supported fields: `type`, `command`, `args`, `env`, `envFile`, `url`
NOT supported: `cwd`

### Cursor

```json
{
  "mcpServers": {
    "server-name": {
      "command": "/path/to/server",
      "args": [],
      "env": {}
    }
  }
}
```

Location: `~/.cursor/mcp.json` or project `.cursor/mcp.json`

### Windsurf

```json
{
  "mcpServers": {
    "server-name": {
      "command": "/path/to/server",
      "args": [],
      "env": {},
      "serverUrl": "http://...",
      "disabledTools": []
    }
  }
}
```

Location: `~/.codeium/windsurf/mcp_config.json`

### Claude Desktop

```json
{
  "mcpServers": {
    "server-name": {
      "command": "/path/to/server",
      "args": [],
      "env": {}
    }
  }
}
```

Location: platform-dependent (`~/Library/Application Support/Claude/`)

## Common Denominator

The lowest common denominator across all clients:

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

This is ALL that is portable today. Even `env` support varies.

## Hallucination Risk

The `cwd` field was included in a previous AI-generated `.mcp.json`
configuration for this project. It is NOT supported by any known MCP
client. This is a documented instance of AI hallucination producing a
plausible but non-functional configuration field.

A community proposal exists (modelcontextprotocol/modelcontextprotocol
Discussion #2218) that suggests standardizing `cwd`, but it has not been
adopted into the specification.

**Lesson**: MCP client configuration is under-documented enough that AI
models confidently generate invalid fields. This is a standards problem,
not just an AI problem — insufficient documentation creates the
conditions for hallucination.

## Proposed Mitigations for openvox-mcp

### 1. Ship example configurations for every known client

```
examples/
├── claude-code.mcp.json
├── claude-desktop.json
├── cursor.mcp.json
├── vscode.mcp.json
└── windsurf.mcp.json
```

### 2. Use only absolute paths in all examples

Never use relative paths. Never depend on `cwd`. The executable must be
locatable regardless of where the client process runs.

### 3. Make the stdio entry point self-contained

`bin/openvox-mcp-stdio` already uses `require_relative`, so it resolves
dependencies relative to the script file, not the working directory.
This is correct and must be preserved.

### 4. Provide a setup command

```bash
# Generates .mcp.json for the current project
openvox-mcp setup --client claude-code --output .mcp.json

# Generates for all known clients
openvox-mcp setup --all
```

### 5. Document the gap prominently

The README and getting-started documentation should explicitly warn that
`.mcp.json` is not standardized and provide copy-paste configurations
for each supported client.

### 6. Participate in standardization

Track and contribute to Discussion #2218 or successor proposals for
configuration standardization. Advocate for:

- Standard config file format with JSON Schema
- `cwd` as a supported field
- Discovery mechanism (e.g., well-known file locations)
- Cross-client configuration sharing

## Related

- Issue #022: Transport selection guidance
- Issue #023: Network deployment architecture
- MCP Specification: https://modelcontextprotocol.io/specification/2025-11-25
- Standardization proposal: modelcontextprotocol/modelcontextprotocol#2218
