# Plugin MCP Repositories — Protected-Files Lists

**Labels**: architecture, governance, plugin-design
**Priority**: Medium
**Area**: E — Scope Limitations
**Status**: Open — to be implemented per plugin repo

## Summary

Each depth plugin MCP repository (e.g., `openvox-mcp-puppet`, `openvox-mcp-server`, `openvox-mcp-modules`) must maintain its own protected-files list. This list defines files that AI tools can read but cannot modify within that repository.

## Context

The core `openvox-mcp` server defines a base protected-files list:
- `LICENSE`, `CODEOWNERS`/`OWNERS`, `GOVERNANCE.md`, `AI_POLICY.md`
- `.ai-provenance.yml`, `.ai-waiver.yml`, `DCO`, `SECURITY.md`
- `Gemfile.lock`, `LICENSES/**`
- `.openvox-mcp.yml`

Each plugin repository must additionally protect:
- Its own MCP configuration file (e.g., `.openvox-mcp-puppet.yml`)
- Any plugin-specific governance or policy files
- Any plugin-specific security configurations

## Requirements

1. Each plugin repo MUST include a protected-files list in its configuration
2. The list MUST include the plugin's own configuration file
3. The list SHOULD inherit the base protected-files from `openvox-mcp` core
4. The list MAY add additional plugin-specific protected files
5. The MCP server MUST merge the core and plugin protected-files lists at runtime

## Implementation Note

When the plugin architecture is implemented, the base `OpenvoxMCP::Governance` module should provide a method for plugins to register their protected files:

```ruby
module OpenvoxMCP
  module Puppet
    def self.register(server)
      server.add_protected_files([
        '.openvox-mcp-puppet.yml',
        # plugin-specific additions
      ])
      # ... register tools, resources, etc.
    end
  end
end
```

## Related

- AI Policy Area E: Scope Limitations (E1)
- Core protected-files list (defined in design session)
- Plugin architecture (Decision #6)
