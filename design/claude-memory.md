# Claude Session Memory — OpenVox MCP Project

**Purpose**: Portable session context for resuming design work on any workstation.
This file captures the state of the design session so Claude Code can pick up
where it left off without relying on workstation-local memory files.

## Design Session — COMPLETE

All design questions (Q1-Q8) resolved. Gap review complete.

## Implementation Status — CORE SERVER FUNCTIONAL

The core MCP server is now implemented and tested.

### Verification Results

```bash
# Server loads successfully
ruby -e "require 'openvox_mcp'; puts OpenvoxMCP::VERSION"
# => 0.1.0

# Server builds with all tools and resources
server = OpenvoxMCP::Server.build
# => 8 tools, 8 resources, instructions present

# All 74 specs pass
bundle exec rspec
# => 74 examples, 0 failures

# MCP protocol verified
echo '{"jsonrpc":"2.0","id":1,"method":"ping"}' | ruby bin/openvox-mcp-stdio
# => {"jsonrpc":"2.0","id":1,"result":{}}
```

### Implemented Components

| Layer | Component | Status |
|-------|-----------|--------|
| Core | Configuration | ✅ Done |
| Core | Tier classification | ✅ Done |
| Core | Trailers parsing | ✅ Done |
| Core | Policy (9 areas) | ✅ Done |
| Core | Deny-list | ✅ Done |
| Core | Protected files | ✅ Done |
| Core | Provenance tracking | ✅ Done |
| Governance | 8 validation tools | ✅ Done |
| Governance | 8 policy resources | ✅ Done |
| Governance | Commit message prompt | ✅ Done |
| Transport | stdio | ✅ Done |
| Transport | HTTP (Streamable) | ✅ Done |
| Extensibility | Plugin architecture | ✅ Done |

### Next Steps

1. ~~Write remaining documentation (18 docs)~~ — DONE
2. ~~Implement plugin questionnaires~~ — DONE (see design/questionnaires/)
3. ~~Set up CI/CD~~ — DONE (GitHub Actions + enhanced GitLab CI)
4. Community review and feedback — IN PROGRESS
5. **Depth plugin design session** — IN PROGRESS (P1-P3 complete, paused at P4)

### Active Design Session

**Location**: `design/sessions/depth-plugins-design-session.md`
**Decisions**: `design/sessions/depth-plugins-decisions.md`
**Status**: Paused at P4 (Puppet Version Support)
**Branch**: `feature/gitlab-cicd-enhanced`

#### Progress
- openvox-mcp-puppet: P1-P3 ✅ | P4-P8 ⏳
- openvox-mcp-server: S1-S8 ⏳
- openvox-mcp-modules: M1-M8 ⏳

#### Key Decisions Made (P1-P3)
- Full 8+ tool suite (no compromise)
- Required Puppet installation (binary OR container)
- Beaker primary for acceptance testing
- Background indexing with TTY spinner
- Dual format resources (MD + JSON)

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
| `openvox-mcp` | Core server + governance | Complete, v0.1.0 |
| `openvox-mcp-puppet` | Puppet agent/language depth | Questionnaire ready (design/questionnaires/) |
| `openvox-mcp-server` | Server/PuppetDB/containers depth | Questionnaire ready (design/questionnaires/) |
| `openvox-mcp-modules-voxpupuli` | Voxpupuli ecosystem depth | Questionnaire ready (design/questionnaires/) |

### Plugin Questionnaires

Design questionnaires for depth plugins are located in `design/questionnaires/`:

| Questionnaire | Questions | Status |
|---------------|-----------|--------|
| `openvox-mcp-puppet.md` | P1-P8 (24 sub-questions) | Ready for design session |
| `openvox-mcp-server.md` | S1-S8 (24 sub-questions) | Ready for design session |
| `openvox-mcp-modules-voxpupuli.md` | M1-M8 (24 sub-questions) | Ready for design session |

### Cross-Project Standards

See `design/license-compliance-enforcement.md` in this repo.

### Related Paths (workstation-specific, not portable)

These are reference paths for the primary development workstation:

| Path | Description |
|------|-------------|
| `~/git/Community/OpenVoxProject/` | All OpenVoxProject repos (~80) |
| `~/git/Community/Voxpupuli/` | All Voxpupuli repos (379) |
| `~/git/Community/Github/modelcontextprotocol/ruby-sdk/` | MCP Ruby SDK |
| `~/git/Community/Github/modelcontextprotocol/modelcontextprotocol/` | MCP Spec |
