# Tool Discoverability for AI Clients

**Labels**: governance, UX
**Priority**: High
**Area**: Cross-cutting (all tools)
**Status**: Resolved (2026-03-02)

## Summary

End users report that AI tools (Claude Code, Cursor, etc.) do not
automatically discover and use MCP tools despite the server being correctly
loaded. Users must explicitly instruct the AI to call MCP endpoints, which
undermines the value proposition of MCP integration.

## Problem

The MCP specification defines `tools/list` for tool discovery, and AI
clients do receive the tool list. However, whether the AI **proactively
uses** these tools depends entirely on the **tool descriptions**. The
tool descriptions in openvox-mcp v0.1.0 were passive and generic:

| Tool | Old description |
|------|-----------------|
| `validate_commit` | `"Validate a commit message for AI policy compliance (trailers, DCO, disclosure)"` |
| `check_file_access` | `"Check if a file can be accessed/modified by AI tools"` |
| `record_provenance` | `"Record AI provenance information for a contribution"` |

These descriptions tell the AI **what** the tool does but not **when** to
use it. An AI client has no reason to proactively call `check_file_access`
before every file modification unless the description explicitly says so.

## Investigation

This is an MCP specification limitation, not an openvox-mcp bug:

- MCP servers expose tools via `tools/list`
- AI clients receive the list and can call tools
- MCP **prompts** are user-invocable (not auto-injected)
- Tool **descriptions** are the only passive mechanism that works across
  all AI clients without user action

The standard MCP pattern for guiding AI tool usage is to include usage
triggers in the tool description itself.

## Resolution

**Resolved**: 2026-03-02, branch `feature/puppet-plugin-implementation`

All 8 governance tool descriptions rewritten to be action-oriented:

| Tool | New description (abbreviated) |
|------|-------------------------------|
| `validate_commit` | `"ALWAYS call this before creating any git commit..."` |
| `check_disclosure` | `"Check if AI disclosure trailers are correctly formatted..."` |
| `check_file_access` | `"ALWAYS call this before reading or modifying any file..."` |
| `get_policy` | `"...Call this at the start of any session..."` |
| `get_tier` | `"Call this at the start of any session..."` |
| `format_trailer` | `"...Use this when preparing commit messages..."` |
| `validate_license` | `"...Call this when creating new files or evaluating dependencies."` |
| `record_provenance` | `"ALWAYS call this after every git commit that involved AI assistance..."` |

Key change: `"ALWAYS call this..."` prefix on tools that should be used
proactively (`validate_commit`, `check_file_access`, `get_tier`,
`record_provenance`).

### Design decision

Descriptions only — no additional MCP prompts. MCP prompts are
user-invocable and not auto-injected by AI clients. A
`governance_checklist` prompt can be added later if descriptions prove
insufficient.

### Files changed

- `lib/openvox_mcp/governance.rb` — All 8 tool description strings rewritten

## Related

- MCP specification: tool descriptions are the primary passive discovery mechanism
- End user report: AI tools not using MCP endpoints without explicit instruction
- Observed in: multiple user sessions (2026-03-02)
