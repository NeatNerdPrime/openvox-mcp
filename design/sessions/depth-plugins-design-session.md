# Depth Plugins — Design Session

**Status**: IN PROGRESS — Puppet plugin COMPLETE, Server plugin COMPLETE, Scaffolding next, then Modules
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

### openvox-mcp-puppet Decisions (P1-P8 COMPLETE)

| Question | Decision | Rationale | Date |
|----------|----------|-----------|------|
| **P1** | **Option C — Full suite (15 tools)** | Depth over breadth; v1 should be a "banger"; no compromise on tooling depth | 2026-02-27 (count updated 2026-02-28) |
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
| **P7** | **Testing integration** | Full scaffolding + mutation gate + combined coverage report | 2026-02-28 |
| **P7a** | **Full scaffolding + mutation gate** | Generate complete rspec-puppet from AST; validate with mutant; Puppet::Pops::Parser verified | 2026-02-28 |
| **P7b** | **Combined report with 4 metrics** | SimpleCov line/branch, manifest coverage, resource coverage, mutation score | 2026-02-28 |
| **P7c** | **Option B: validate + generate** | Validate .fixtures.yml vs metadata.json; generate from metadata; Option C deferred to VDK | 2026-02-28 |
| **P8** | **Expanded doc list + executable examples** | 8 documents; worked examples CI-tested via custom Rake task | 2026-02-28 |
| **P8a** | **Yes, executable + CI-tested (Path A)** | Custom Rake task with kramdown + rubocop-md; no viable Ruby doctest gem exists | 2026-02-28 |
| **P8b** | **Single docs with inline annotations** | 78 releases analyzed: zero language surface changes; versioned trees not warranted | 2026-02-28 |
| **P8c** | **Option C: full reference, runtime-generated** | Full detail from `puppet describe`; runtime = always accurate for installed version | 2026-02-28 |

### Additional Decisions

| Item | Decision | Rationale | Date |
|------|----------|-----------|------|
| **Voxbox fallback** | ~~Limited starting point with explicit warning~~ **REMOVED (CR-1)**: no fallback mode | Either puppet binary OR voxbox container required; error if neither (consistent with P1b, P3b) | 2026-02-27 (amended 2026-02-28) |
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
| PDK | NOT SUPPORTED — migration only | — | `puppet/migrate --from-pdk` |
| Bolt | Task/plan context | Low | Deferred or separate plugin |
| onceover | Control repo testing | Low | Deferred |

### Unified Check Namespace (confirmed)

| Tool | Level | Speed |
|------|-------|-------|
| `puppet/check_syntax` | 1 (includes P3 Level 3: `--strict`) | Fast |
| `puppet/check_lint` | 2 | Fast |
| `puppet/check_style` | 3 | Fast |
| `puppet/check_catalog` | 4 (`puppet apply --noop` + facterdb mock facts; Issue #020) | Medium |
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

## P7: Testing Integration — COMPLETE

**Question**: How should the plugin support Puppet testing workflows?

### P7a: Test Scaffolding — Full scaffolding + mutation gate (confirmed)

The plugin generates complete rspec-puppet specs from manifest AST analysis,
then validates their quality via mutation testing.

**How it works**:

1. Parse manifest with `Puppet::Pops::Parser::EvaluatingParser`
2. Walk AST to extract: classes, defined types, resources, parameters, relationships, conditionals
3. Generate rspec-puppet specs covering:
   - Resource existence (`contain_<type>`)
   - Parameter values (`with_<param>`)
   - Relationship chains (`that_requires`, `that_notifies`)
   - Conditional branches (positive + negative cases)
   - Template rendering (ERB/EPP)
4. Score generated specs with mutant (mutation testing quality gate)
5. Report mutation survival rate — surviving mutations = test gaps

**Puppet::Pops::Parser verification**: All 8 capability claims verified TRUE by
research agent analysis of the OpenVox Puppet source code. Key findings:

| Claim | Verified | Source |
|-------|----------|--------|
| `parse_string(s)` method | TRUE | `evaluating_parser.rb` |
| `parse_file(file)` method | TRUE | `evaluating_parser.rb` |
| Resource extraction via `ResourceExpression` | TRUE | `ast.rb` |
| Parameter access via `Parameter` nodes | TRUE | `ast.rb` |
| Class/defined type via `HostClassDefinition` | TRUE | `ast.rb` |
| Conditional branching (`IfExpression`, `CaseExpression`) | TRUE | `ast.rb` |
| Relationship access (`RelationshipExpression`) | TRUE | `ast.rb` |
| Visitor pattern for traversal | TRUE | `visitor.rb` |

All nodes support `_pcore_contents` (direct children) and `_pcore_all_contents`
(recursive traversal).

### P7b: Test Coverage — Combined report with 4 metrics (confirmed)

A unified coverage report combining all four metrics:

| Metric | Source | What it measures |
|--------|--------|-----------------|
| Line/branch coverage | SimpleCov | Ruby code path execution |
| Manifest coverage | Custom (AST-based) | Which manifests have specs |
| Resource coverage | Custom (catalog-based) | Which resources are tested |
| Mutation score | mutant | Test behavioural quality |

All four metrics appear in a single report. This is consistent with the
unified `puppet/check_*` namespace — the meta-tool `puppet/check` can
include coverage in its `--full` output.

### P7c: Test Fixtures — DECIDED (Option B: validate + generate)

**Question**: How should the plugin handle test fixtures?

**Decision**: Validation + generation (Option B). The plugin validates `.fixtures.yml`
against `metadata.json` and can generate/regenerate fixtures from metadata dependencies.

**What validation checks**:
- Missing fixture for declared dependency
- Fixture for undeclared dependency (warning, not error — may be intentional)
- Version mismatch between fixture ref and metadata version range
- Duplicate or conflicting fixtures

**What generation does**:
- Parses `metadata.json` dependencies → emits `.fixtures.yml` entries
- One-way sync: metadata → fixtures
- Generation is an explicit action (consistent with P4c: migration = deliberate)

**What is NOT in scope (v1)**:
- Transitive dependency resolution (Option C) — deferred, may revisit if VDK proceeds
- Transitive resolution is r10k/Puppetfile territory (consistent with P5b)

**Preservation behaviour**: Merge-not-overwrite (confirmed)
- Entries from metadata.json → generated/updated
- Hand-crafted entries (custom git refs, local symlinks, dev overrides) → preserved
- Entries for dependencies removed from metadata.json → flagged with warning, not silently removed
- Consistent with P4a (config first) — user's explicit intent is respected

## P8: Documentation — COMPLETE

**Question**: What documentation should the plugin provide?

### P8a: Worked Examples — Yes, executable and CI-tested (confirmed)

**Decision**: Documentation includes worked examples that are reproducible and
verified by the test suite (executable documentation).

**Implementation**: Custom Rake task (Path A — no viable Ruby doctest gem exists)

| Component | Tool | Role |
|-----------|------|------|
| Markdown parsing | `kramdown` (dev dep) | Extract tagged fenced code blocks |
| Syntax linting | `rubocop-md` (dev dep) | Lint Ruby code blocks in markdown |
| Execution | Custom Rake task | Run extracted blocks against fixture modules |
| Assertion | RSpec integration | Dynamically generated test cases from blocks |
| Fixtures | `spec/fixtures/examples/` | Canonical source material for examples |

**How it works (A+B hybrid)**:

1. Fixture modules live in `spec/fixtures/examples/` — single source of truth
2. Worked examples in `docs/workflows.md` reference those fixtures by path
3. Code blocks tagged ```` ```ruby:testable ```` are extracted by kramdown
4. CI job executes extracted blocks against fixtures, verifies output
5. `rubocop-md` lints all Ruby code blocks for style/syntax
6. If a fixture changes → test fails → doc must be updated (or vice versa)

**Research finding**: No well-maintained Ruby gem provides Python-style doctest
for markdown. `yard-doctest` (4.5M downloads) only works on YARD comments.
`goodread` does exactly what we need but is dead since 2017. The custom Rake
task approach with kramdown gives full control with minimal dependency risk.

**Documentation deliverables** (confirmed):

| Document | Purpose | Priority |
|----------|---------|----------|
| `README.md` | Overview, installation, quick start | Required |
| `docs/tools.md` | Tool reference (all puppet/check_* + scaffolding + migration) | Required |
| `docs/resources.md` | Resource URI reference | Required |
| `docs/puppet-versions.md` | Version matrix, bidirectional validation | Required |
| `docs/migration.md` | PDK migration, version migration | Required |
| `docs/workflows.md` | Worked examples: dev cycle, CI integration, coverage | Required |
| `docs/error-formats.md` | Error output format reference (renderers, graphs, waivers) | Recommended |
| `docs/configuration.md` | All configurable options in one place | Required |

### P8b: Documentation Versioning — Single docs with inline annotations (confirmed)

**Question**: Should documentation be versioned per Puppet version?

**Decision**: Single documentation set with inline annotations. No versioned trees.

**Research evidence** (78 releases analyzed, 7.0.0 through 8.25.0):

| Component | 7.0.0 | 8.25.0 | Added/Removed |
|-----------|-------|--------|---------------|
| Built-in functions | 89 | 89 | Zero |
| Resource types | 16 | 16 | Zero |
| Data types | 37 | 37 | Zero |
| Grammar changes | — | — | 1 trivial (7.x only) |
| Metaparameters | — | — | Zero |
| Legacy functions | 53 | 53 | Zero |

The Puppet language surface is **astonishingly stable**. The 7→8 major version
boundary changed defaults (strict, strict_variables, legacy facts), not the
language itself. Puppet's own reference doc generator (`rakelib/generate_references.rake`)
contains no version-specific logic and uses `canonical: "/puppet/latest/"` URLs.

**Inline annotation format**:
```markdown
> **Note:** In Puppet 7.x, `strict` defaults to `:warning`. In Puppet 8+, it defaults to `:error`.
> **Since Puppet 8.7:** The `xbps` package provider is available for Void Linux.
```

**Separate migration guide**: `docs/migration.md` documents behavioural default
changes at major version boundaries (already in doc deliverables list).

**Caveat — OpenVox divergence**: If OpenVox Puppet 9 or future versions diverge
more aggressively from upstream Puppet (adding new functions, types, syntax, or
language features), versioned documentation trees may become necessary. This
decision should be revisited when OpenVox Puppet 9 language features are
finalized. The trigger for versioned trees is: **any addition or removal of
built-in functions, resource types, data types, or syntax constructs** — the
very things that have been zero-change across 78 upstream releases.

### P8c: Resource Type Documentation Detail — Option C: Full reference, runtime-generated (confirmed)

**Question**: What level of detail is needed for resource type documentation?

**Decision**: Full reference (Option C), generated at runtime from the installed
Puppet binary.

**What "full reference" includes per resource type**:
- Parameter names, types, defaults, allowed values
- One-line and detailed descriptions
- Usage examples (1-2 per type)
- Parameter interactions (e.g., "content and source are mutually exclusive")
- Platform-specific behaviour
- Autorequire chains
- Provider details
- Edge cases

**Implementation**: Runtime generation via `puppet describe <type>` or equivalent
Puppet API calls. Output reformatted into MCP resource format (dual MD + JSON
per P2c).

**Why runtime generation**:
- Guarantees accuracy for the exact Puppet version installed (consistent with P1b)
- Eliminates doc versioning for resource types — output always matches reality
- Custom types from installed modules are automatically included (consistent with P2b)
- No static doc maintenance burden

---

# PLUGIN 2: openvox-mcp-server — IN PROGRESS

*(Full questionnaire in design/questionnaires/openvox-mcp-server.md)*

## S1: Tool Scope — DECIDED

**Decision**: Option C — Lean operations (~7 tools)

Each plugin is its own repository/gem, configured and called from the core `openvox-mcp`.
The server plugin focuses on *operating Puppet infrastructure*, not developing Puppet code.

### Server Plugin Tool Scope

| Area | Description | Est. Tools |
|------|-------------|-----------|
| Server Configuration | Validate puppetserver.conf, webserver.conf, auth.conf | ~2 |
| PuppetDB | PQL validation + read-only execution + PII stripping | ~2 |
| Certificate Management | Public cert chain validation, expiry, SANs (no private keys) | ~1 |
| r10k Deployment | r10k.yaml validation, deploy status | ~2 |

### S1 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S1** | Tool Scope | **Option C: Lean operations (~7 tools)** | Each plugin is its own repo; server = operating infrastructure, not developing code |
| **S1a** | PuppetDB Execution | **Validate + execute read-only + PII strip** | Must be useful (query real data) AND privacy-safe (strip PII per G3) |
| **S1b** | Certificate Security | **Read + validate public certs, no private keys** | Validate chains, expiry, SANs; deny-list enforces private key exclusion |
| **S1c** | Code Manager/r10k | **r10k only (open-source)** | No PE/Code Manager; r10k deployment validation included |

### Explicit Non-overlap with Puppet Plugin

| Concern | puppet plugin | server plugin |
|---------|---------------|---------------|
| Puppetfile | `puppet/check_dependencies` (syntax) | NOT included |
| Hiera | Dev-time (syntax, structure, data, lookup) | Production-time (live resolution, backends, resolution tree) |
| Environment | NOT included | r10k deployment validation |
| Server config | NOT included | puppetserver.conf, auth.conf |
| Certs | NOT included | Public cert chain, expiry |
| PuppetDB | NOT included | PQL validate + execute + PII strip |

## S2: Resource Types — DECIDED

**Decision**: 6 resources

| URI Pattern | Description |
|-------------|-------------|
| `openvox://server/config-reference` | OSS puppetserver config keys (no PE settings) |
| `openvox://server/pql-reference` | PQL syntax, operators, entity types, examples |
| `openvox://server/certificate-guide` | CA/cert management guidance |
| `openvox://server/r10k-reference` | r10k.yaml configuration and deployment patterns |
| `openvox://server/api-endpoints` | Server REST API docs with auth requirements + security warnings |
| `openvox://server/hiera-schema` | Hiera 5 schema + resolution patterns |

### S2 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S2** | Resources | **6 resources** | 4 core + API endpoints + Hiera schema (production-side Hiera per P5c) |
| **S2a** | PE settings | **Open-source only** | No PE dependency; clean OSS focus |
| **S2b** | Auth in API docs | **Yes, with security warnings** | Important for operators; marked as sensitive |
| **S2c** | Version-specific | **Single doc, inline annotations** | Consistent with P8b; mark by version introduced |

### Hiera Resolution Tree (server-side)

Production-time Hiera tools reinstated per P5c split. The graphical resolution tree
renders via Mermaid (consistent with puppet plugin P6 renderer architecture):

- Shows hierarchy levels consulted
- Marks where each key was found/not found
- Explains why a lookup resolved to a particular value
- Supports custom facts from real environment (not facterdb mock)

This brings the tool count to ~9 tools (was ~7 without Hiera).

## S3: Environment Management — DECIDED

**Decision**: Configurable with conservative defaults. r10k validation via ra10ke integration.

### S3 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S3a** | r10k.yaml validation | **Configurable: default schema-only, explicit full validation** | Full validation includes URL reachability; ra10ke provides modular tasks |
| **S3b** | Caching validation | **Configurable: default ignore, explicit enable** | Caching is operational; user must opt-in |
| **S3c** | Branch-to-env mapping | **Configurable: default document-only, explicit validate** | User must allow + configure git access; MCP does not set up git |

### ra10ke Integration Analysis

**ra10ke** (v4.5.0, Vox Pupuli, actively maintained) provides Rake tasks wrapping r10k:

| ra10ke Task | MCP Tool Mapping | Default |
|-------------|-----------------|---------|
| `r10k:syntax` | `server/check_r10k` (always) | Enabled |
| `r10k:validate` | `server/check_r10k --validate-refs` | Opt-in |
| `r10k:duplicates` | `server/check_r10k --duplicates` | Enabled |
| `r10k:dependencies` | `server/check_r10k --outdated` | Opt-in |
| `r10k:deprecation` | `server/check_r10k --deprecated` | Opt-in |
| `r10k:solve_dependencies` | `server/check_r10k --solve` | Opt-in (heavy) |
| `r10k:install` | NOT exposed | Side effects |
| `r10k:diff` | NOT exposed | Requires git checkouts |
| `r10k:print_git_conversion` | NOT exposed | Reporting only |

**Dependencies**: r10k ~>5.0, puppet_forge ~>6.0, git >=1.18, solve ~>4.0
**Pattern**: Same --only/opt-in flag pattern as puppet plugin (Issue #8)

## S4: Hiera Integration (Production-Time) — DECIDED

**Decision**: Full production-time Hiera with live resolution + Mermaid resolution tree

### S4 Tools

| Tool | Description |
|------|-------------|
| `server/check_hiera_backends` | Backend health: are yaml, eyaml, custom backends configured and accessible? |
| `server/check_hiera_live` | Live resolution: `puppet lookup` on real server with actual facts |
| `server/hiera_resolution_tree` | Visual Mermaid graph of hierarchy traversal for a key lookup |

### S4 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S4a** | eyaml validation | **Validate structure (no decryption)** | Check ENC[...] markers/format; catches malformed encryption |
| **S4b** | Custom backends | **Configurable: default document-only, explicit declaration** | Custom backends are complex; some are customer-only; must be declared in config |
| **S4c** | Live lookup | **Yes, with Mermaid resolution tree** | `puppet lookup` on real server; renders hierarchy traversal as Mermaid graph |

### Hiera Resolution Tree Rendering

The resolution tree is the server plugin's flagship feature for Hiera:

```
server/hiera_resolution_tree --key "profile::base::ntp_servers" --node "web01.example.com"

→ Mermaid graph showing:
  1. Global hiera.yaml consulted
  2. Environment hiera.yaml consulted (e.g., production)
  3. Module hiera.yaml consulted (e.g., profile)
  4. Each hierarchy level: nodes/%{certname}.yaml → os/%{os.family}.yaml → common.yaml
  5. Where key was FOUND (highlighted) vs NOT FOUND (dimmed)
  6. Final resolved value + merge strategy (if applicable)
```

## S5: PuppetDB Integration — DECIDED

**Decision**: 2 tools with deny-list PII stripping, configurable caching, server-only validation

### S5 Tools

| Tool | Description |
|------|-------------|
| `server/check_puppetdb` | Connectivity test + PQL syntax validation (submit to PuppetDB, parse HTTP 400) |
| `server/query_puppetdb` | Execute read-only PQL queries with automatic PII stripping via deny-list |

### S5 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S5a** | PII stripping | **Deny-list pattern matching** | Default deny-list of known PII paths; values → `[REDACTED by G3]`; user extends via config; certname preserved |
| **S5b** | Query caching | **Configurable TTL, default no caching** | Consistent with S3b pattern; opt-in with user-defined TTL |
| **S5c** | PQL validation | **Server-only (submit to PuppetDB)** | 100% accurate, ~20 lines, zero maintenance; offline validation not justified for operational plugin |

### PII Deny-List (Default)

| Pattern | Risk | Example |
|---------|------|---------|
| `ipaddress*` | Critical | IPv4/IPv6 addresses |
| `networking.*.ip` | Critical | Per-interface IPs |
| `networking.*.mac` | Critical | MAC addresses |
| `fqdn` | High | Fully qualified domain name |
| `hostname` | High | Short hostname |
| `domain` | High | DNS domain |
| `trusted.*` | High | Certificate identity data |
| `*password*` | Critical | Password values in facts |
| `*secret*` | Critical | Secret values |
| `*token*` | Critical | API tokens |
| `*credential*` | Critical | Credential data |
| `*key*` (in fact values) | High | Private key material |

**Preserved**: `certname` (operator already knows it; needed for query usefulness)
**Extension**: Users add custom patterns in `.openvox-mcp.yml` under `server.puppetdb.pii_deny_list`

### Design Note: No Standalone PQL Parser

Research confirmed no standalone PQL validation parser exists in the ecosystem. All existing tools (puppetdb-ruby, pypuppetdb, Bolt) validate by submitting to the PuppetDB server. Building an offline parser was evaluated:

- **Cost**: ~200-400 lines + ongoing maintenance tracking PQL grammar changes
- **Value**: Marginal — server plugin always has PuppetDB access by definition
- **Decision**: Server-only validation at ~20 lines, zero maintenance, 100% accuracy

## S6: Container Support — DECIDED

**Decision**: Detect and adapt; config-first detection; orchestration deferred to community-voted plugins

### S6 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S6a** | Container config guidance | **Yes, detect and adapt** | Auto-detect container platform; adjust validation paths for mounted volumes, env var configs |
| **S6b** | Detection method | **Config-first with fallback detect** | User declares deployment mode in config; auto-detect via /.dockerenv, cgroup, env vars if not set (P4a) |
| **S6c** | Helm/Kubernetes | **Defer to separate plugin(s)** | Community vote required; Issue #027 created for openvox-mcp-kubernetes and similar |

### Container Detection Signals

When no deployment mode is configured, the plugin auto-detects via:

1. `/.dockerenv` — Docker
2. `/run/.containerenv` — Podman
3. cgroup v1/v2 markers — generic container
4. `CONTAINER=*` env vars — various runtimes
5. `KUBERNETES_SERVICE_HOST` — Kubernetes pod
6. `systemd-detect-virt` — systemd-based detection

### What Detection Changes

| Aspect | Bare-metal | Containerized |
|--------|-----------|---------------|
| Config paths | Standard `/etc/puppetlabs/` | May be mounted volumes |
| Config source | Files on disk | May come from env vars or ConfigMaps |
| Service management | systemd/init | Container lifecycle |
| Cert paths | Standard Puppet SSL dir | May be mounted from secrets |
| Log access | File-based | stdout/stderr or mounted |

### Deferred: Container Orchestration Plugins (Issue #027)

Container orchestration is a distinct domain. Potential future plugins:
- `openvox-mcp-kubernetes` (Helm, values.yaml, deployment status)
- `openvox-mcp-openshift` (OKD operators, routes)
- `openvox-mcp-docker` (Compose, container health)
- `openvox-mcp-podman` (Quadlet, rootless)
- `openvox-mcp-talos` (machine config)

All require community vote before implementation.

## S7: Security Boundaries — DECIDED

**Decision**: Layered deny-list (defaults + extend + override) with active security warnings using severity categorization

### S7 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S7a** | Server deny-list | **Defaults + extend + override** | Ship sensible defaults; user extends (add paths) or overrides (remove defaults) in config; P3 + P4a + P5 aligned |
| **S7b** | API token handling | **Document + warn, never accept in prompts** | Tokens from config file or env vars only; warn + refuse if token appears in prompt; never as tool parameter |
| **S7c** | Insecure config warnings | **Active warnings with severity levels** | CRITICAL/WARNING/INFO categorization; advisory not blocking |

### Server-Specific Deny-List Defaults

| Path Pattern | Category | Rationale |
|-------------|----------|-----------|
| `*/ca/ca_key.pem` | CA private key | Compromises entire PKI chain |
| `*/ca/ca_crl.pem` | CRL signing | Enables forged revocation |
| `*/ssl/private_keys/*` | Node private keys | Identity material |
| `*/puppetdb/ssl/*` | PuppetDB connection secrets | Enables API impersonation |
| `*/bolt/inventory.yaml` | Bolt credentials | SSH keys, WinRM passwords, tokens |
| `*/bolt/analytics.yaml` | Bolt analytics | May contain identifiers |
| `*/.eyaml/keys/*` | eyaml encryption keys | Enables secret decryption |

### Deny-List Layering

```
Core governance deny-list (always loaded, cannot be weakened)
  └─ Server plugin deny-list (defaults above, user can extend/override)
       └─ User deny-list (from .openvox-mcp.yml server.deny_list)
```

Override requires explicit declaration in config:
```yaml
server:
  deny_list:
    remove_defaults:
      - "*/puppetdb/ssl/*"  # Explicit: I know what I'm doing
    add:
      - "*/custom/secret/path/*"
```

### Token Security Model

1. **Config file**: `.openvox-mcp.yml` → `server.puppetdb.token` — OK
2. **Environment variable**: `PUPPETDB_TOKEN` — OK
3. **Tool parameter**: NEVER accepted — tokens stripped if detected
4. **Prompt text**: If token-like string detected in user prompt → warn + refuse to use

### Security Warning Severity Levels

| Severity | Trigger | Example |
|----------|---------|---------|
| **CRITICAL** | Immediate security risk | `autosign = true` (global), SSL verification disabled, plaintext HTTP on non-localhost |
| **WARNING** | Permissive configuration | auth.conf allowing broad unauthenticated access, certificate auto-renewal without approval |
| **INFO** | Non-default security setting | Custom CA, non-standard SSL paths, extended certificate lifetime |

Warnings are **advisory** — they inform the operator but do not block tool execution.

## S8: Documentation — DECIDED

**Decision**: 7 documentation deliverables, Mermaid diagrams, per-area troubleshooting, full PQL schema reference

### S8 Sub-decisions

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **S8a** | Architecture diagrams | **Yes, Mermaid diagrams** | Tool topology, PII pipeline, deny-list layering, container detection, Hiera resolution tree |
| **S8b** | Troubleshooting | **Per-area in domain docs** | Each domain doc has troubleshooting section covering common operational problems |
| **S8c** | PQL schema detail | **Full schema reference** | All 15+ entity types, fields, operators, subqueries, functions, common patterns |

### Documentation Deliverables

| Document | Purpose | P8 Equivalent |
|----------|---------|---------------|
| `README.md` | Plugin overview, installation, quick start | Same |
| `docs/tools.md` | Complete tool reference (~9 tools across 5 areas) | Same |
| `docs/resources.md` | Resource URI reference (6 resources) | Same |
| `docs/puppetdb.md` | PuppetDB integration: PQL reference, PII handling, troubleshooting | `docs/workflows.md` |
| `docs/hiera.md` | Production Hiera: backends, live resolution, resolution tree, troubleshooting | `docs/workflows.md` |
| `docs/security.md` | Deny-list reference, token handling, severity levels, configuration | `docs/error-formats.md` |
| `docs/configuration.md` | All config options: detection, deny-list, caching, PII patterns | Same |

### Executable Documentation (P8a pattern)

Same approach as puppet plugin:
- kramdown extracts `ruby:testable` fenced code blocks from docs
- CI job verifies examples against fixtures
- `spec/fixtures/examples/` as single source of truth

### Mermaid Diagrams to Include

1. **Tool topology** — 5 areas × ~9 tools with input/output flow
2. **PII stripping pipeline** — query → deny-list check → redaction → response
3. **Deny-list layering** — core → server defaults → user config
4. **Container detection flow** — config check → signal detection → platform identification
5. **Hiera resolution tree** — example rendering showing hierarchy traversal

---

# Server Plugin Design Summary

**S1-S8 COMPLETE** — All server plugin decisions recorded.

### Final Tool Count: ~11 tools

| Area | Tools | Count |
|------|-------|-------|
| Server Configuration | `server/check_config`, `server/check_auth` | 2 |
| PuppetDB | `server/check_puppetdb`, `server/query_puppetdb` | 2 |
| Certificates | `server/check_certificates` | 1 |
| r10k | `server/check_r10k`, `server/deploy_status` | 2 |
| Hiera (Production) | `server/check_hiera_backends`, `server/check_hiera_live`, `server/hiera_resolution_tree` | 3 |
| Security | `server/security_audit` | 1 |

### Resources: 6

| URI | Description |
|-----|-------------|
| `openvox://server/config-reference` | OSS puppetserver config keys |
| `openvox://server/pql-reference` | Full PQL schema reference |
| `openvox://server/certificate-guide` | CA/cert management guidance |
| `openvox://server/r10k-reference` | r10k.yaml config and deployment patterns |
| `openvox://server/api-endpoints` | Server REST API docs with auth + security warnings |
| `openvox://server/hiera-schema` | Hiera 5 schema + resolution patterns |

---

# CORE GOVERNANCE: openvox-mcp Scaffolding — PENDING

*(Full questionnaire in design/questionnaires/openvox-mcp-scaffolding.md)*
*(Design issue: #032 — Project Scaffolding Tooling for Policy Compliance)*

**Sequencing rationale** (approved 2026-03-03):
1. Scaffolding before modules — addresses real user pain observed during
   puppet-openproject Tier 2 compliance session (2026-03-02)
2. Core governance scope — scaffolding tools are always-loaded, benefit all
   plugins and users immediately
3. No blocking dependency — modules plugin design doesn't block scaffolding
4. Immediate impact — eliminates the "policy wall" for new project onboarding

---

# PLUGIN 3: openvox-mcp-modules-voxpupuli — PENDING

*(Full questionnaire in design/questionnaires/openvox-mcp-modules-voxpupuli.md)*

---

## Session Resume Point

**Last completed**: S8c (Full PQL schema reference) — Server plugin COMPLETE
**Next**: SC1 (openvox-mcp scaffolding: Tool Granularity)
**Then**: M1 (openvox-mcp-modules-voxpupuli: Tool Scope)
**Questions remaining**: SC1-SC8 (scaffolding), M1-M8 (modules)

To resume: Continue with SC1 (openvox-mcp scaffolding).

---

*Session resumed: 2026-02-28*
*Workstation: secondary (converged from primary workstation session)*
*P4 completed with bidirectional validation design (Issue #017)*
*P5 completed with expanded tool list, unified namespace, mutation testing, Hiera split*
*P6 completed with annotated output, swappable renderers, error graphs (DOT + Mermaid)*
*P7 completed with full scaffolding + mutation gate, 4-metric coverage, fixture validation*
*P8 completed with executable docs (kramdown + rubocop-md), single versioning, runtime reference*
*Consistency review completed: 2026-02-28 (CR-1 through Issue #9, stale content fixed)*
***openvox-mcp-puppet: ALL DECISIONS COMPLETE (P1-P8 + consistency review)***
*Issues #028, #029, #030 resolved: 2026-03-02 (provenance access model, URL validation, tool discoverability)*
