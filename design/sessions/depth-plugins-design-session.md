# Depth Plugins — Design Session

**Status**: IN PROGRESS — Paused at P4
**Date started**: 2026-02-27
**Participants**: Hugo Antonio Sepulveda Manriquez (project lead), Claude Opus 4.5 (AI design assistant)
**Method**: Interactive Q&A dialog with critical challenge on each decision

---

## Session Overview

This design session covers the three depth plugins for the OpenVox MCP Server.
Each plugin inherits core governance from openvox-mcp (always loaded).

### Current Implementation Status

| Plugin | Tools | Resources | Status |
|--------|-------|-----------|--------|
| puppet | 4 | 2 | Scaffolded |
| server | 4 | 2 | Scaffolded |
| modules | 4 | 3 | Scaffolded |

### Design Principles (inherited from core)

1. **Depth over breadth** — deep knowledge prioritized
2. **Governance always present** — cannot be bypassed
3. **Security, reliability, robustness** — prioritized
4. **"If you contribute, contribute value"** — no low-effort contributions
5. **Configurable with sensible defaults** — flexibility for environments
6. **The community decides** — major changes via community vote

---

## Decision Log

### openvox-mcp-puppet Decisions (P1-P3 COMPLETE)

| Question | Decision | Rationale | Date |
|----------|----------|-----------|------|
| **P1** | **Option C — Full suite 8+ tools** | Depth over breadth; v1 should be a "banger"; no compromise on tooling depth | 2026-02-27 |
| **P1a** | **Auto-detect + configurable fallback** | Auto-detect from metadata; user can pin version explicitly; recommend latest | 2026-02-27 |
| **P1b** | **Required (Puppet installation)** | Guarantees custom type discoverability; makes circumvention difficult; clear expectation to end user | 2026-02-27 |
| **P1c** | **Warning** | By definition: deprecation = "works now, will stop in future release"; allows migration time | 2026-02-27 |
| **P2** | **All proposed + custom resources/functions/facts/types** | Comprehensive coverage of all implementation possibilities in Puppet language | 2026-02-27 |
| **P2a** | **Single URI (not versioned)** | Puppet language is stable; breaking changes only on major versions and rare by design | 2026-02-27 |
| **P2b** | **Yes, discoverable + runtime topography** | Custom resources matter (user invested time); compute full topography at initial runtime | 2026-02-27 |
| **P2c** | **Dual format** | Markdown for humans, JSON for AI tools (better parseability) | 2026-02-27 |
| **P3** | **Add Level 6 idempotency (Beaker)** | MCP is THE tool for top-quality Puppet module dev; idempotency assurance raises value | 2026-02-27 |
| **P3a** | **Separated by default, configurable chaining** | Fine control + convenience for chaining distinct tools | 2026-02-27 |
| **P3b** | **Required, binary OR container** | Flexibility in Puppet presence (binary or container like voxbox) | 2026-02-27 |
| **P3c** | **Error + fail immediately** | Strict; AI resolution suggestions deferred to roadmap (too ambitious for v1) | 2026-02-27 |
| **Acceptance Testing** | **Beaker primary, Litmus supported** | voxpupuli-acceptance uses Beaker; cfgmgmtcamp 2026 consensus; Litmus = Perforce-maintained | 2026-02-27 |

### Additional Decisions

| Item | Decision | Rationale | Date |
|------|----------|-----------|------|
| **Voxbox fallback** | Limited starting point with explicit warning | "Results may vary"; recommend full dev kit; VDK under community discussion | 2026-02-27 |
| **Runtime indexing** | Background indexing with TTY spinner | Configurable; 30s acceptable for large repos — "small price for excellence" | 2026-02-27 |
| **AI resolution suggestions** | Roadmap item (post-v1) | Too ambitious for v1; core functionality is error + fail | 2026-02-27 |

### Roadmap Items Identified

| Item | Description | Target |
|------|-------------|--------|
| AI resolution suggestions | Suggest modules/fixes for dependency errors | v2+ |
| VDK integration | Vox Development Kit integration point | TBD |

### Design Issues to Create

| Issue | Description |
|-------|-------------|
| #016 | VDK (Vox Development Kit) integration |

---

# PLUGIN 1: openvox-mcp-puppet

## P1-P3: COMPLETE (see Decision Log above)

---

## P4: Puppet Version Support — PENDING

**Question**: Which Puppet versions should the plugin support?

### Version Matrix

| Version | Release | EOL | Proposed Support |
|---------|---------|-----|------------------|
| Puppet 8 / OpenVox | 2023 | — | Full |
| Puppet 7 | 2020 | 2026 | Full |
| Puppet 6 | 2018 | 2023 | Limited |
| Puppet 5 | 2017 | 2021 | None |

### Sub-questions

**P4a**: Should version detection be automatic or configurable?

| Option | Description | Trade-off |
|--------|-------------|-----------|
| Auto | Detect from metadata | Convenient, may guess wrong |
| Config | User specifies | Explicit, more work |
| Both | Auto with override | Flexible, complex |

**P4b**: How handle version-specific features (deferred functions, etc.)?

| Option | Description | Trade-off |
|--------|-------------|-----------|
| Error if unsupported | Strict | May block valid code |
| Warning | Flag it | Balanced |
| Document only | Show in docs | May miss issues |

**P4c**: Should migration guidance from older versions be included?

| Option | Description | Trade-off |
|--------|-------------|-----------|
| Yes, integrated | Part of validation | Helpful, scope creep |
| Yes, separate tool | Dedicated migration | Clear separation |
| No | Out of scope | Simpler, less value |

---

## P5-P8: PENDING

*(Questions prepared in original questionnaire document)*

---

# PLUGIN 2: openvox-mcp-server — PENDING

*(Full questionnaire in design/questionnaires/openvox-mcp-server.md)*

---

# PLUGIN 3: openvox-mcp-modules-voxpupuli — PENDING

*(Full questionnaire in design/questionnaires/openvox-mcp-modules-voxpupuli.md)*

---

## Session Resume Point

**Last completed**: P3 (Validation Depth) for openvox-mcp-puppet
**Next question**: P4 (Puppet Version Support)
**Questions remaining**: P4-P8 (puppet), S1-S8 (server), M1-M8 (modules)

To resume: Continue with P4a, P4b, P4c, then proceed to P5.

---

*Session paused: 2026-02-27*
*Reason: Precautionary save due to filesystem watch error*
