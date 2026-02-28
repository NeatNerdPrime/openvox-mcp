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

### openvox-mcp-puppet Decisions (P1-P6 COMPLETE)

| Question | Decision | Rationale | Date |
|----------|----------|-----------|------|
| **P1** | **Option C — Full suite 8+ tools** | Depth over breadth; v1 should be a "banger"; no compromise on tooling depth | 2026-02-27 |
| **P1a** | **~~Auto-detect + configurable fallback~~ AMENDED → Config first, auto-detect fallback** | Amended by P4a: explicit user intent > auto-detection | 2026-02-27 (amended 2026-02-28) |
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
| **P4** | **Version matrix confirmed + bidirectional validation** | Puppet 7-8 full, 6 limited, 9 via --upcoming flag; binary selector + deprecation DB | 2026-02-28 |
| **P4a** | **Config first, auto-detect fallback** | Amends P1a; explicit user intent > convenience | 2026-02-28 |
| **P4b** | **Error + fail with deterministic guidance** | Deprecation DB lookup (not AI suggestions); distinct from P3c | 2026-02-28 |
| **P4c** | **Separate migration tool** | Migration = deliberate action; validation targets one version only | 2026-02-28 |
| **P5** | **Expanded tool list + unified check_* namespace** | Added rubocop, yamllint, metadata-json-lint, puppet-syntax, mutant; unified under puppet/check_* | 2026-02-28 |
| **P5a** | **PDK not supported — migration only** | Perforce product, uncertain future; VDK may replace; only migrate away | 2026-02-28 |
| **P5b** | **Puppetfile-only (conservative)** | r10k environment awareness deferred to community discussion (Issue #019) | 2026-02-28 |
| **P5c** | **Split by concern** | Puppet plugin: dev-time Hiera (syntax, structure, data, facterdb-powered lookup); Server plugin: production-time Hiera (backends, coverage, live lookup) | 2026-02-28 |
| **P6** | **Option C enhanced: annotated text + swappable renderers** | Internal error model separated from rendering; format change cost = near zero | 2026-02-28 |
| **P6a** | **Configurable, default deterministic** | Three modes: deterministic (default), always (pattern-matched), never; `always` uses rule-based suggestions not AI | 2026-02-28 |
| **P6b** | **Configurable, default via-resource-uri** | Self-contained MCP resource URIs (offline-safe); also supports always, when-available, never | 2026-02-28 |
| **P6c** | **Primary + secondary with waiver** | Multi-file errors show root cause + affected locations; advisory waiver on cross-file analysis | 2026-02-28 |
| **Error graphs** | **Both types in v1: relationship + pipeline flow** | Mermaid embedded in annotated text; standalone DOT/Mermaid via --format flag | 2026-02-28 |

### Additional Decisions

| Item | Decision | Rationale | Date |
|------|----------|-----------|------|
| **Voxbox fallback** | Limited starting point with explicit warning | "Results may vary"; recommend full dev kit; VDK under community discussion | 2026-02-27 |
| **Runtime indexing** | Background indexing with TTY spinner | Configurable; 30s acceptable for large repos — "small price for excellence" | 2026-02-27 |
| **AI resolution suggestions** | Roadmap item (post-v1) | Too ambitious for v1; core functionality is error + fail | 2026-02-27 |
| **Bidirectional validation** | Binary selector + deprecation DB | Forward validation via --upcoming flag; Issue #017 | 2026-02-28 |
| **Mutation testing** | Scope A+B in v1, Scope C (DSL mutator) as design issue | Ruby-layer mutant + AI test quality gate; Puppet DSL mutator = Issue #018 | 2026-02-28 |
| **Unified check namespace** | `puppet/check_*` with meta-tool `puppet/check` | Flags: --quick, --full, --no-mutant, --changed-only --since=REF | 2026-02-28 |
| **Incremental testing** | Git-based, convention-mapped | --changed-only uses git diff + Puppet path conventions; no custom state needed | 2026-02-28 |
| **Hiera in puppet plugin** | facterdb-powered lookup simulation | rspec-puppet + facterdb + rspec-puppet-facts chain; no server needed | 2026-02-28 |
| **Error model architecture** | Internal objects + swappable renderers | Format change = hours not days; separation of concerns | 2026-02-28 |
| **Error graphs** | Graphviz DOT + Mermaid (both in v1) | Relationship graphs embedded in annotated text; pipeline flow for meta-tool | 2026-02-28 |
| **Waiver warning** | On multi-file errors and best-effort suggestions | Configurable via --no-waiver; not shown on single-file errors | 2026-02-28 |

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

## P4: Puppet Version Support — COMPLETE

**Question**: Which Puppet versions should the plugin support?

### Version Matrix (confirmed)

| Version | Release | EOL | Support Level |
|---------|---------|-----|---------------|
| OpenVox Puppet 9 | TBD | — | Via `--upcoming` flag (forward validation) |
| Puppet 8 / OpenVox | 2023 | — | Full |
| Puppet 7 | 2020 | 2026 | Full |
| Puppet 6 | 2018 | 2023 | Limited (syntax only) |
| Puppet 5 | 2017 | 2021 | None |

### Bidirectional Validation

The plugin supports both backward and forward validation:

- **Backward** (default): validates against current/established version
- **Forward** (`--upcoming` flag): validates against next major version

Forward validation flips the polarity: deprecation warnings become errors (will break),
and unknown features become warnings (available in next version).

Implementation: binary selector (low cost) + deprecation database (medium cost).
See Issue #017 for full analysis.

### Sub-decisions

**P4a**: Config first, auto-detect fallback

User-specified configuration takes priority. If no config is found, the plugin
auto-detects from metadata.json or the Puppet binary.

**Note**: This amends P1a (which originally said "auto-detect + configurable fallback").
The reversal is deliberate — explicit user intent should always take priority over
auto-detection. P1a is hereby amended to match P4a.

**P4b**: Error + fail with deterministic version guidance

Version-specific feature mismatches are errors. The plugin provides an immediate
improvement path via a curated deprecation database (e.g., "feature X requires
version Y; migrate to Z"). This is a deterministic table lookup, NOT the AI
resolution suggestions deferred in P3c.

**P4c**: Yes, as a separate tool

Migration guidance is a deliberate, intentional action — not a side effect of
validation. A dedicated migration tool ensures the user consciously chooses to
migrate. Validation applies only to the targeted version.

---

## P5: Integration Points — COMPLETE

**Question**: How should the plugin integrate with the Puppet ecosystem?

### Expanded Integration Tool List (confirmed)

| Tool | Integration | Priority | Namespace |
|------|------------|----------|-----------|
| puppet-lint | Lint checking | High | `puppet/check_lint` |
| rubocop | Ruby style/quality | High | `puppet/check_style` |
| yamllint | YAML validation | High | `puppet/check_style` (combined) |
| metadata-json-lint | metadata.json validation | High | `puppet/check_lint` (combined) |
| puppet-syntax | Manifest + ERB syntax | High | `puppet/check_syntax` |
| mutant | Mutation testing (Ruby layer) | High | `puppet/check_mutation` |
| rspec-puppet | Unit testing | High | `puppet/check_unit` |
| beaker | Acceptance testing | High | `puppet/check_acceptance` |
| voxpupuli-test | Test helper (wraps several above) | Medium | Internal dependency |
| r10k / Puppetfile | Dependency resolution | Medium | `puppet/check_dependencies` |
| Hiera | Data validation | Medium | `puppet/check_hiera_*` (4 tools) |
| PDK | NOT SUPPORTED — migration only | — | Migration tool only |
| Bolt | Task/plan context | Low | Deferred or separate plugin |
| onceover | Control repo testing | Low | Deferred |

### Unified Check Namespace (confirmed)

| Tool | Level | Speed |
|------|-------|-------|
| `puppet/check_syntax` | 1 | Fast |
| `puppet/check_lint` | 2 | Fast |
| `puppet/check_style` | 3 | Fast |
| `puppet/check_catalog` | 4 | Medium |
| `puppet/check_unit` | 5 | Medium |
| `puppet/check_acceptance` | 6 | Slow |
| `puppet/check_mutation` | 7 | Slow |
| `puppet/check` | Meta | Configurable |

Meta-tool flags: `--quick` (1-2), `--full` (1-7), `--no-mutant`, `--changed-only --since=REF`

### Hiera Split (confirmed)

| Tool | Plugin | Mechanism |
|------|--------|-----------|
| `puppet/check_hiera_syntax` | puppet | YAML validation |
| `puppet/check_hiera_structure` | puppet | Hierarchy validity |
| `puppet/check_hiera_data` | puppet | Data types vs parameter declarations |
| `puppet/check_hiera_lookup` | puppet | facterdb-powered lookup simulation |
| `server/check_hiera_backends` | server | eyaml, vault, etc. |
| `server/check_hiera_coverage` | server | Full hierarchy analysis |
| `server/check_hiera_live` | server | Live server lookup |

---

## P6: Error Messages — COMPLETE

**Question**: How should error messages be formatted for AI consumption?

### Error Format (confirmed: Option C enhanced)

Internal error model separated from rendering. Renderers are swappable:

| Renderer | Format | Status |
|----------|--------|--------|
| Annotated text | Human-readable with line context | v1 (default) |
| JSON | Structured data | v1 |
| Graphviz DOT | Machine-readable graph | v1 |
| Mermaid | Embeddable graph (GitHub/GitLab markdown) | v1 |
| SARIF | Static analysis standard | Future |
| JUnit XML | CI-compatible | Future |

Format change cost: **near zero** — renderers are independent of error collection.
Adding a new renderer is hours, not days.

### Fix Suggestions (P6a: configurable, default deterministic)

| Mode | Flag | Behaviour |
|------|------|-----------|
| `deterministic` (default) | `--suggestions=deterministic` | Only unambiguous, tool-provided fixes |
| `always` | `--suggestions=always` | Best-effort suggestions (pattern-matched, may be wrong) |
| `never` | `--suggestions=never` | Error only, no suggestions |

The `always` mode uses rule-based suggestions (puppet-lint --fix, rubocop auto-correct,
deprecation database). NOT the deferred AI suggestions from P3c.

### Documentation URLs (P6b: configurable, default resource URI)

| Mode | Flag | Behaviour |
|------|------|-----------|
| `via-resource-uri` (default) | `--references=resource-uri` | MCP resource URIs (self-contained, works offline) |
| `always` | `--references=always` | External documentation URLs |
| `when-available` | `--references=when-available` | URL only if the rule has a doc page |
| `never` | `--references=never` | No references |

### Multi-File Errors (P6c: primary + secondary with waiver)

Errors that span multiple files use primary + secondary locations with a waiver warning:

```
ERROR [primary] manifests/webserver.pp:5
  Class 'apache' not found in module dependencies

  Related locations:
    - manifests/vhost.pp:12 (includes apache::vhost)
    - manifests/service.pp:3 (requires Class['apache'])

  ⚠ Advisory: This analysis may have additional downstream side effects
    or upstream causes not captured here. Cross-file analysis is
    inherently best-effort. Verify the full dependency chain before
    applying fixes.

  Reference: openvox://puppet/check-rules/missing-dependency
```

Waiver scoping:
- Single-file errors: no waiver
- Multi-file errors: waiver shown
- `--suggestions=always`: waiver shown
- `--no-waiver` flag to disable

### Error Relationship Graphs (both types in v1)

**Type 1: Error relationship graph** — shows primary → secondary → affected files
for multi-file errors. Embedded as mermaid block in annotated text output.
Available as standalone DOT or Mermaid via `--format=dot` / `--format=mermaid`.

**Type 2: Pipeline flow graph** — shows check pipeline status
(passed/failed/skipped). Included when running the meta-tool `puppet/check`.

---

## P7-P8: PENDING

*(Questions prepared in original questionnaire document)*

---

# PLUGIN 2: openvox-mcp-server — PENDING

*(Full questionnaire in design/questionnaires/openvox-mcp-server.md)*

---

# PLUGIN 3: openvox-mcp-modules-voxpupuli — PENDING

*(Full questionnaire in design/questionnaires/openvox-mcp-modules-voxpupuli.md)*

---

## Session Resume Point

**Last completed**: P6 (Error Messages) for openvox-mcp-puppet
**Next question**: P7 (Testing Integration)
**Questions remaining**: P7-P8 (puppet), S1-S8 (server), M1-M8 (modules)

To resume: Continue with P7a, P7b, P7c, then proceed to P8.

---

*Session resumed: 2026-02-28*
*Workstation: secondary (converged from primary workstation session)*
*P4 completed with bidirectional validation design (Issue #017)*
*P5 completed with expanded tool list, unified namespace, mutation testing, Hiera split*
*P6 completed with annotated output, swappable renderers, error graphs (DOT + Mermaid)*
