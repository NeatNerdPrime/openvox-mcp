# Claude Session Memory — OpenVox MCP Project

**Purpose**: Portable session context for resuming design work on any workstation.
This file captures the state of the design session so Claude Code can pick up
where it left off without relying on workstation-local memory files.

## Design Session — COMPLETE

All design questions (Q1-Q8) resolved. Gap review complete. Ready for implementation.

### All Decisions

| Decision | Choice |
|----------|--------|
| Language | Ruby (MCP Ruby SDK v0.7.1) |
| License | GPL-3.0-only (preferred), with allowlist |
| Transport | Both stdio and HTTP (HTTP primary) |
| Architecture | Plugin pattern — openvox-mcp core + openvox-mcp-* plugins |
| Governance | Tightly coupled, 3-layer (declaration, integration, enforcement) |
| Voxpupuli | Peer model (FD-5) |
| AI Policy | 9 areas (A-I), 36 sub-questions |
| Documentation | 18 documents in v1 |
| Policy versioning | Git-based (tags + runtime reload) |
| Philosophy | "The community is what drives the ecosystem, not the platform" — Ben Ford |

### Key Documents (all in this repo)

| Document | Path |
|----------|------|
| Design session | `design/session.md` |
| Decision log (13 Mermaid diagrams) | `design/decisions.md` |
| Design history | `design/history.md` |
| Design issues (15) | `design/issues/001-015` |
| AI Policy | `AI_POLICY.md` |
| Governance | `GOVERNANCE.md` |
| Architecture | `docs/architecture.md` |

### Open Issues (15)

| Range | Description |
|-------|-------------|
| 001-009 | Core policy issues |
| 010 | Local/self-hosted AI models |
| 011 | Training data opt-out |
| 012 | Forge publication |
| 013 | AAIF alignment |
| 014 | Metrics and reporting |
| 015 | Module migration |

### Plugin Repositories

| Repository | Scope | Design Status |
|------------|-------|---------------|
| `openvox-mcp` | Core server + governance | Scaffolded, pushed |
| `openvox-mcp-puppet` | Puppet agent/language depth | Scaffolded, questionnaire pending |
| `openvox-mcp-server` | Server/PuppetDB/containers depth | Scaffolded, questionnaire pending |
| `openvox-mcp-modules-voxpupuli` | Voxpupuli ecosystem depth | Scaffolded, questionnaire pending |

### Cross-Project Standards

See `design/scancode-license-enforcement.md` in this repo.

### Related Paths (workstation-specific, not portable)

These are reference paths for the primary development workstation:

| Path | Description |
|------|-------------|
| `~/git/Community/OpenVoxProject/` | All OpenVoxProject repos (~80) |
| `~/git/Community/Voxpupuli/` | All Voxpupuli repos (379) |
| `~/git/Community/Github/modelcontextprotocol/ruby-sdk/` | MCP Ruby SDK |
| `~/git/Community/Github/modelcontextprotocol/modelcontextprotocol/` | MCP Spec |
