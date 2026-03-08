# Scaffolding Design Decisions (SC1-SC8)

**SPDX-License-Identifier**: GPL-3.0-only
**Date**: 2026-03-08
**Session**: 12 (Scaffolding Design)
**Questionnaire**: `design/questionnaires/openvox-mcp-scaffolding.md`
**Design Issue**: #032 — Project Scaffolding Tooling for Policy Compliance

---

## SC1: Tool Granularity

**Decision**: Option B — Per-artifact tools (8-10 focused tools)

**Rationale**: Per-artifact tools are the least "patronising" approach. Each
tool does one thing with a clear scope. For AI clients consuming MCP tools,
the number of tools is trivial — more tools with focused scope is better than
fewer tools with complex parameter handling. This aligns with the Unix
philosophy: do one thing well.

**Sub-decisions**:

- **SC1a**: **Separate plugin** — scaffolding is NOT part of core governance.
  Core stays minimal (validation + retrieval). Users opt-in to scaffolding.
- **SC1b**: **Separate** — `audit_compliance` only reports gaps.
  Scaffolding tools act on them independently. Clean separation of concerns.
- **SC1c**: Tools report via structured response: `created`, `existed`,
  `needs_attention` (implied by SC5c=Both and SC1b=Separate).
- **SC1d**: **Yes** — `scaffold_all(tier: N)` generates everything required
  for a given tier in one call. Great for onboarding new projects.

### Proposed Tool List

| Tool | Purpose | Type |
|------|---------|------|
| `scaffold_dco` | Create DCO.md | Deterministic |
| `scaffold_license` | Create LICENSE from SPDX ID | Deterministic |
| `scaffold_provenance` | Create .ai-provenance.yml | Deterministic |
| `scaffold_config` | Create .openvox-mcp.yml | Deterministic (configurable tier) |
| `scaffold_ai_policy` | Create AI_POLICY.md | Cascading (deterministic → template) |
| `scaffold_governance` | Create GOVERNANCE.md | Template |
| `scaffold_security` | Create SECURITY.md | Template |
| `scaffold_contributing` | Create CONTRIBUTING.md | Template (plugin-aware) |
| `scaffold_codeowners` | Create CODEOWNERS | Template |
| `scaffold_spdx` | Insert SPDX headers | Per-file operation |
| `scaffold_all` | Scaffold all for a tier | Orchestrator |
| `audit_compliance` | Report compliance gaps | Read-only audit |

---

## SC2: Deterministic File Generation

- **SC2a**: **Any SPDX ID from the allowlist** — supports GPL-3.0-only,
  Apache-2.0, MIT, BSD-2-Clause, etc. Flexible for community projects.
- **SC2b**: **Default Tier 3, configurable** — `scaffold_config(tier: 2)`
  sets tier at creation time. Safe default for new users.
- **SC2c**: **`DCO.md`** — renders nicely in GitHub/GitLab web UI.
- **SC2d**: **Bundled text file** — ship `templates/DCO.txt` in the gem.
  Reviewable, always available, no network dependency.
- **SC2e**: **Cascading** — try deterministic first (from `get_policy`),
  fall back to template if project-specific values are needed. The tool
  still verifies the result even if the user creates AI_POLICY.md manually.

---

## SC3: Template File Generation

- **SC3a**: **`{{VAR}}`** — Mustache-style placeholders. Widely recognised,
  easy to regex, doesn't conflict with Markdown or YAML.
- **SC3b**: **Yes** — accept parameters at generation time.
  `scaffold_governance(tier: 2, maintainer: "Hugo <hugo@neatnerds.be>")`
  fills known values. Unfilled parameters remain as `{{VAR}}` placeholders.
- **SC3c**: **Link** — templates reference policy by URL. Stays current
  when policy evolves. Smaller generated files.
- **SC3d**: **Yes** — plugin-aware templates. Plugins register template
  fragments (e.g., Puppet plugin adds puppet-lint to CONTRIBUTING.md).
- **SC3e**: **Reference AI_POLICY.md** — GOVERNANCE.md links to
  AI_POLICY.md. Separation of concerns, each file has one job.

---

## SC4: SPDX Header Management

- **SC4a**: **Standalone `scaffold_spdx` tool** — consistent with SC1
  per-artifact decision. Clear single purpose.
- **SC4b**: **Both modes** — default scans all source files, optional
  file list parameter for targeted insertion.
- **SC4c**: **Full file regex scan** — scan entire file for
  `SPDX-License-Identifier` pattern. Most thorough, avoids duplication
  even if header was moved or reformatted.
- **SC4d**: **Configurable** — default `{{YEAR}} {{PROJECT}} Contributors`,
  accept override parameter for custom copyright text.
- **SC4e**: **Yes** — insert SPDX header after shebang line. Preserves
  script executability.
- **SC4f**: **Include for `.rb` files** — auto-add `# frozen_string_literal: true`
  after SPDX headers for Ruby files. Matches project convention.
- **SC4g**: **Common set including YAML** — `.rb`, `.pp`, `.py`, `.go`,
  `.rs`, `.js`, `.ts`, `.sh`, `.yaml`, `.yml`, `.epp`, `.erb`.
- **SC4h**: **Yes** — YAML files get `#` comment SPDX headers.

### Comment Style Map

| Extension | Comment syntax |
|-----------|---------------|
| `.rb`, `.py`, `.pp`, `.sh`, `.yaml`, `.yml` | `# SPDX-...` |
| `.go`, `.rs`, `.js`, `.ts` | `// SPDX-...` |
| `.epp`, `.erb` | `<%# SPDX-... %>` |

---

## SC5: Compliance Audit Tool

- **SC5a**: **Yes** — tier-aware. Tier 1 requires everything, Tier 3 only
  basics. Score reflects tier-specific requirements.
- **SC5b**: **Configurable** — default checks files + commit history
  (trailers, DCO sign-off). User can choose files-only mode. The end
  user is responsible for their compliance posture.
- **SC5c**: **Both** — structured JSON with human-readable summary.
  AI tools parse JSON, humans read the Markdown summary.
- **SC5d**: **Yes** — CI integration with exit code 0 (compliant) /
  1 (non-compliant).
- **SC5e**: **Yes** — recommendations reference specific scaffold tool
  calls (e.g., "Run `scaffold_dco` to create DCO.md").
- **SC5f**: **Yes** — dry-run/preview mode shows what scaffolding WOULD
  create without creating anything. Builds user trust.

---

## SC6: Safety and Protection Model

- **SC6a**: **`File.exist?` check** — bypass `check_file_access` for
  creation. Creation ≠ modification. Protection kicks in after the file
  is created. `check_file_access` answers "can I modify?" not "can I
  create?" — semantic mismatch avoided.
- **SC6b**: **Yes, with warning** — detect empty or placeholder-only
  files and offer regeneration. Warn user before proceeding.
- **SC6c**: **No `--force`** — never overwrite existing files.
  Delete-and-re-scaffold is the workflow. Strictest safety.
- **SC6d**: **Yes** — scaffold logs its actions to `.ai-provenance.yml`.
  Self-documenting provenance.
- **SC6e**: **Use `Provenance.init()`** — scaffold creates
  `.ai-provenance.yml` via the established API path. No second write
  mechanism.

### Protection Lifecycle

```
File missing → scaffold creates it → file enters protection model
File exists  → scaffold refuses    → user deletes if needed → re-scaffold
File empty   → scaffold warns      → user confirms → regenerate
```

---

## SC7: Template Storage and Distribution

- **SC7**: **MCP resources** — templates served via `openvox://templates/*`
  URI scheme. AI clients discover available templates through
  `resources/list`. Templates are stored as bundled files in the gem
  but exposed via the MCP resource interface.
- **SC7a**: **Coupled with gem version** — templates ship with the gem.
  Template changes require a gem release. Simpler release process.
- **SC7b**: **Yes** — plugins register template fragments and overrides.
  Consistent with SC3d (plugin-aware CONTRIBUTING.md). Plugin templates
  are discoverable via the same `openvox://templates/*` namespace.
- **SC7c**: **Markdown only** — covers 99% of projects. Single format
  simplifies template maintenance.

### Resource URI Scheme

```
openvox://templates/dco           → DCO.md template
openvox://templates/license       → LICENSE templates (parameterised by SPDX ID)
openvox://templates/governance    → GOVERNANCE.md template
openvox://templates/security      → SECURITY.md template
openvox://templates/contributing  → CONTRIBUTING.md template (plugin-aware)
openvox://templates/ai-policy     → AI_POLICY.md template
openvox://templates/config        → .openvox-mcp.yml template
openvox://templates/codeowners    → CODEOWNERS template
```

---

## SC8: Integration and UX

- **SC8a**: **Mention explicitly** — MCP instructions (sent on connect)
  say "use `scaffold_*` tools to help projects become compliant."
  Guides AI behaviour proactively.
- **SC8b**: **Yes** — `openvox://prompts/init-project` guides the full
  compliance onboarding flow: audit → scaffold gaps → verify.
- **SC8c**: **Yes** — auto-suggest scaffold tools when validation fails.
  When `validate_license` fails, response includes
  "Try `scaffold_license` to fix this." Transforms the MCP from a
  gatekeeping system into an enabling system (#034).
- **SC8d**: **Both** (confirmed SC5c) — JSON + Markdown summary.

### User Journey (Updated)

```
1. User connects AI tool to openvox-mcp
2. MCP instructions mention scaffold tools alongside validation tools
3. AI discovers openvox://prompts/init-project
4. User asks "make my project compliant"
5. AI runs audit_compliance → sees tier-specific gaps
6. AI runs scaffold_* tools for each gap (params filled where possible)
7. AI runs validation tools to confirm compliance
8. User reviews scaffolded files, fills remaining {{VAR}} placeholders
9. User commits with proper trailers (DCO sign-off)
```

---

## Summary Table

| ID | Decision | Key Choice |
|----|----------|------------|
| SC1 | Per-artifact tools | 10-12 focused tools, separate plugin |
| SC2 | Deterministic files | Any SPDX, Tier 3 default, DCO.md, bundled templates |
| SC3 | Template files | {{VAR}} syntax, param filling, plugin-aware, link policy |
| SC4 | SPDX headers | Standalone tool, both modes, full scan, configurable copyright |
| SC5 | Compliance audit | Tier-aware, configurable depth, JSON+Markdown, CI+preview |
| SC6 | Safety model | File.exist? check, warn on empty, no --force, Provenance.init() |
| SC7 | Template storage | MCP resources, gem-coupled, plugin templates, Markdown only |
| SC8 | Integration/UX | Explicit instructions, init-project prompt, auto-suggest |
