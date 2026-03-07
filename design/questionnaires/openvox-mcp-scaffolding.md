# openvox-mcp Scaffolding — Design Questionnaire

**Status**: PENDING — awaiting design session (priority bumped by audit)
**Feature Type**: Core governance tool additions
**Inherits From**: openvox-mcp (core governance always loaded)
**Design Issue**: #032 — Project Scaffolding Tooling for Policy Compliance
**Triggered By**: puppet-openproject Tier 2 compliance session (2026-03-02)
**Priority Bump**: Comprehensive audit (2026-03-04) confirmed this as P2-High
**Evidence**: Design issue #034 (end-user experience report)

### Audit Evidence (2026-03-04)

The comprehensive audit confirmed the urgency of scaffolding tools:

- **#034 session statistics**: ~85 tool calls, ~40 lost to cascading failures,
  ~60% efficiency. The user manually created 5 compliance files that the MCP
  should have scaffolded: DCO, GOVERNANCE.md, .ai-provenance.yml, SECURITY.md,
  CONTRIBUTING.md.
- **40+ calls needed for "am I compliant?"**: No `audit_compliance` tool exists.
  The user had to call individual validation tools repeatedly to build a
  compliance picture.
- **"Policy wall" UX**: The MCP is a "gatekeeping system, not an enabling
  system" — it excels at saying "no" but doesn't help reach "yes."
- **Sequencing confirmed**: Scaffolding (SC1-SC8) is scheduled before
  Modules (M1-M8) due to immediate user impact.

---

## Overview

This questionnaire guides the design of scaffolding tools for the
openvox-mcp server. Currently, the MCP provides 8 tools focused on
validation and retrieval. None help projects *become* compliant — they
only tell you what's wrong after the fact. This design session addresses
the gap by defining tools that scaffold policy-required artifacts.

### Current state

| Category | Tools | Count |
|----------|-------|-------|
| Validation | validate_commit, check_disclosure, validate_license, check_file_access | 4 |
| Formatting | format_trailer | 1 |
| Retrieval | get_policy, get_tier | 2 |
| Write (append) | record_provenance | 1 |
| **Scaffolding** | **none** | **0** |

### Goal

Add scaffolding tools that:
- Generate deterministic compliance files (DCO, LICENSE, .ai-provenance.yml)
- Scaffold templates for customisable files (GOVERNANCE.md, SECURITY.md, CONTRIBUTING.md)
- Insert SPDX headers on source files
- Audit a project's overall compliance posture
- Respect the existing protection model (scaffold once, then protect)

---

## SC1: Tool Granularity

**Question**: How should scaffolding be exposed — as one tool, many
tools, or a hybrid?

### Options

| Option | Description | Pros | Cons |
|--------|-------------|------|------|
| A: Single `scaffold` tool | One tool with `type` parameter | Simple API, one tool to discover | Complex parameter handling, less focused |
| B: Per-artifact tools | `scaffold_dco`, `scaffold_governance`, etc. | Focused, testable, clear scope | Many tools (8-10), discovery overhead |
| C: Grouped tools | `scaffold_compliance` (deterministic files) + `scaffold_template` (customisable) + `scaffold_spdx` (headers) | Balanced granularity | 3 tools, still need type parameter |

### Sub-questions

- **SC1a**: Should scaffolding tools be part of core governance (always
  loaded) or a separate plugin?
- **SC1b**: Should a single `audit_compliance` tool combine checking +
  scaffolding recommendations, or should they remain separate?
- **SC1c**: How should the tool report what it created vs. what already
  existed vs. what needs human attention?
- **SC1d**: Should there be a tier-specific scaffolding profile (e.g.,
  `scaffold_all(tier: 2)`) that generates everything required for a
  given tier in one call?

---

## SC2: Deterministic File Generation

**Question**: Which files can be generated verbatim (no human input)?

### Proposed deterministic files

| File | Source | Content |
|------|--------|---------|
| DCO | Hardcoded v1.1 text | Standard legal text from developercertificate.org |
| .ai-provenance.yml | Provenance.init() | Empty skeleton `{version: '1.0', entries: []}` |
| LICENSE/LICENSE.md | SPDX database lookup | Full license text for a given SPDX ID |
| .openvox-mcp.yml | Bundled example | Default configuration template |

### Sub-questions

- **SC2a**: Should `LICENSE` generation accept any SPDX ID from the
  allowlist, or only the preferred license (GPL-3.0-only)?
- **SC2b**: Should `.openvox-mcp.yml` generation prompt for tier
  classification, or default to Tier 3 (advisory)?
- **SC2c**: Should the DCO file be named `DCO` (no extension, Linux
  kernel convention) or `DCO.md`?
- **SC2d**: Where should the canonical DCO text live — hardcoded in
  Ruby, bundled as a text file in the gem, or fetched from
  developercertificate.org at build time?
- **SC2e**: Should `AI_POLICY.md` be scaffoldable? It is policy-required
  but contains project-specific configuration (tier, maintainer). Could
  be deterministic (embed from `get_policy`) or template-based.

---

## SC3: Template File Generation

**Question**: Which files should be scaffolded as templates with
placeholders?

### Proposed template files

| File | Placeholders | Example |
|------|-------------|---------|
| GOVERNANCE.md | `{{TIER}}`, `{{MAINTAINER_NAME}}`, `{{MAINTAINER_EMAIL}}`, `{{DECISION_PROCESS}}` | "Tier 2 (Voxpupuli Community)" |
| SECURITY.md | `{{SECURITY_EMAIL}}`, `{{SUPPORTED_VERSIONS}}`, `{{RESPONSE_SLA}}` | "security@example.com" |
| CONTRIBUTING.md | `{{PROJECT_NAME}}`, `{{BUILD_CMD}}`, `{{TEST_CMD}}`, `{{LINT_CMD}}` | "bundle exec rake spec" |
| CODEOWNERS | `{{PATHS_AND_OWNERS}}` | "* @org/team" |

### Sub-questions

- **SC3a**: Should templates use a placeholder syntax (e.g., `{{VAR}}`,
  `<VAR>`, `TODO: fill in`) or actual YAML/comment markers?
- **SC3b**: Should the tool accept parameters to fill placeholders
  at generation time (e.g., `scaffold_governance(tier: 2,
  maintainer: "Hugo <hugo@neatnerds.be>")`)?
- **SC3c**: Should templates include the full MCP policy text inline
  or link to the openvox-mcp repository?
- **SC3d**: Should CONTRIBUTING.md templates be plugin-aware (e.g.,
  Puppet plugin adds puppet-lint, Ruby plugin adds rubocop)?
- **SC3e**: For GOVERNANCE.md — should the template include a reference
  to AI_POLICY.md, or embed the policy summary?

---

## SC4: SPDX Header Management

**Question**: How should the MCP handle SPDX header insertion?

### Scope

SPDX headers are required by B1 on all source files. The header format
varies by language:

```ruby
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 Project Contributors
```

```puppet
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 Project Contributors
```

```go
// SPDX-License-Identifier: GPL-3.0-only
// SPDX-FileCopyrightText: 2026 Project Contributors
```

### Sub-questions

- **SC4a**: Should SPDX insertion be a standalone tool or part of
  `scaffold_compliance`?
- **SC4b**: Should the tool insert headers on all files in one call,
  or accept a file list?
- **SC4c**: How should the tool detect existing headers (exact match,
  regex, first N lines)?
- **SC4d**: Should the copyright text use the project name, a generic
  "Contributors" string, or be configurable?
- **SC4e**: Should the tool handle shebangs (`#!/usr/bin/env ruby`)
  by inserting the header *after* the shebang line?
- **SC4f**: Should `frozen_string_literal: true` (Ruby convention)
  be included in the SPDX header block, or left to the user?
- **SC4g**: Which file extensions should be supported? Proposed:
  `.rb`, `.pp`, `.py`, `.go`, `.rs`, `.js`, `.ts`, `.sh`, `.yaml`,
  `.yml`, `.epp`, `.erb`
- **SC4h**: Should `.yaml`/`.yml` files get SPDX headers? yamllint
  may object to comments before `---`.

---

## SC5: Compliance Audit Tool

**Question**: Should the MCP provide a project-wide compliance audit?

### Proposed `audit_compliance` tool

Input: `repo_path`
Output: structured report

```json
{
  "tier": "community",
  "score": "7/10",
  "files": {
    "present": ["LICENSE.md", "CONTRIBUTING.md", ".ai-provenance.yml"],
    "missing": ["DCO", "SECURITY.md", "GOVERNANCE.md"],
    "needs_attention": [".ai-provenance.yml (0 entries)"]
  },
  "spdx": {
    "compliant": 42,
    "missing_header": 3,
    "files_missing": ["lib/new_file.rb", "tasks/new_task.rb"]
  },
  "recommendations": [
    "Run scaffold(type: 'dco') to create DCO file",
    "Run scaffold(type: 'security') to create SECURITY.md template",
    "Run scaffold_spdx(files: ['lib/new_file.rb']) to add headers"
  ]
}
```

### Sub-questions

- **SC5a**: Should the audit be tier-aware (different requirements for
  Tier 1 vs. Tier 2 vs. Tier 3)?
- **SC5b**: Should the audit check commit history (trailers, DCO
  sign-off) or only file presence?
- **SC5c**: Should the audit produce a machine-readable report (JSON)
  or human-readable summary, or both?
- **SC5d**: Should the audit integrate with CI (exit code 0/1) or
  remain advisory?
- **SC5e**: Should recommendations reference specific scaffold tool
  calls, or just describe what's needed?
- **SC5f**: Should the audit tool support a dry-run / preview mode that
  shows what scaffolding WOULD create without creating anything? This
  builds user trust and enables review-before-action workflows.

---

## SC6: Safety and Protection Model

**Question**: How should scaffolded files interact with the protection
system?

### Lifecycle

```
File doesn't exist → scaffold creates it → file becomes protected
```

The scaffold tool creates files that, once created, should be protected
from further AI modification. This is the existing model for
.ai-provenance.yml (append-only) and would extend to:

- DCO: fully protected after creation (never needs modification)
- GOVERNANCE.md: fully protected after creation
- SECURITY.md: fully protected after creation
- LICENSE.md: fully protected after creation

### Sub-questions

- **SC6a**: Should the scaffold tool check `check_file_access` before
  creating, or bypass it (since creation is not modification)?
- **SC6b**: If a protected file exists but is empty or contains only
  placeholders, should the scaffold tool offer to regenerate it?
- **SC6c**: Should there be a `--force` parameter to overwrite
  existing files (with explicit user consent)?
- **SC6d**: Should the scaffold tool log its actions to
  .ai-provenance.yml (self-documenting provenance)?
- **SC6e**: How should scaffolding interact with the resolved #028
  append-only access model? The scaffold tool creates
  `.ai-provenance.yml` (via `Provenance.init()`), but once created,
  it is append-only via `record_provenance`. Should the scaffold tool
  use the same `Provenance.init()` path, or have its own bypass?

---

## SC7: Template Storage and Distribution

**Question**: Where should templates live?

### Options

| Option | Location | Pros | Cons |
|--------|----------|------|------|
| A: Embedded in Ruby | Hardcoded strings in tool code | No extra files, always available | Hard to review, clutters code |
| B: Bundled text files | `templates/` directory in gem | Reviewable, easy to update | Gem size, version coupling |
| C: MCP resources | Served via `openvox://templates/*` | Discoverable via MCP protocol | Requires resource reads before scaffold |
| D: External repo | Fetched from GitHub at runtime | Always current | Network dependency, versioning |

### Sub-questions

- **SC7a**: Should templates be versioned independently from the gem?
- **SC7b**: Should plugins be able to register their own templates
  (e.g., puppet plugin adds puppet-specific CONTRIBUTING.md)?
- **SC7c**: Should templates support multiple output formats (e.g.,
  Markdown for GitHub, AsciiDoc for some projects)?

---

## SC8: Integration and UX

**Question**: How should scaffolding integrate with the overall MCP
experience?

### User journey

```
1. User connects AI tool to openvox-mcp
2. MCP instructions mention scaffold tools alongside validation tools
3. User asks "make my project compliant"
4. AI runs audit_compliance → sees gaps
5. AI runs scaffold tools for each gap
6. AI runs validation tools to confirm compliance
7. User reviews scaffolded files, fills placeholders
8. User commits with proper trailers
```

### Sub-questions

- **SC8a**: Should the MCP instructions (sent on connect) mention
  scaffolding tools explicitly, or let the AI discover them?
- **SC8b**: Should there be an MCP prompt (e.g., `openvox://prompts/
  init-project`) that guides the full compliance onboarding flow?
- **SC8c**: How should the scaffold tools interact with issue #030
  (tool discoverability) — should scaffolding be auto-suggested when
  validation fails?
- **SC8d**: Should the audit tool output be formatted for the AI
  tool's consumption (structured JSON) or for human display (Markdown)?

---

## Summary of questions

| ID | Topic | Key decision |
|----|-------|-------------|
| SC1 | Tool granularity | One tool, many tools, or hybrid? |
| SC1a | Core vs. plugin | Part of governance or separate? |
| SC1b | Audit + scaffold | Combined or separate tools? |
| SC1c | Reporting | Created vs. existed vs. needs attention? |
| SC1d | Tier profiles | Scaffold all for a given tier in one call? |
| SC2 | Deterministic files | DCO, LICENSE, .ai-provenance.yml, .openvox-mcp.yml |
| SC2a | License scope | Any SPDX ID or preferred only? |
| SC2b | Config defaults | Prompt for tier or default Tier 3? |
| SC2c | DCO naming | `DCO` or `DCO.md`? |
| SC2d | DCO source | Hardcoded, bundled, or fetched? |
| SC2e | AI_POLICY.md | Scaffoldable or manual-only? |
| SC3 | Template files | GOVERNANCE, SECURITY, CONTRIBUTING, CODEOWNERS |
| SC3a | Placeholder syntax | `{{VAR}}`, `<VAR>`, or `TODO:`? |
| SC3b | Parameter filling | Accept params at generation time? |
| SC3c | Policy reference | Inline or link? |
| SC3d | Plugin-aware | Templates vary by plugin? |
| SC3e | GOVERNANCE ref | Reference AI_POLICY.md or embed summary? |
| SC4 | SPDX headers | Standalone tool or part of scaffold? |
| SC4a-h | SPDX details | Language support, shebangs, YAML headers |
| SC5 | Compliance audit | Project-wide compliance report tool |
| SC5a-e | Audit details | Tier-aware, CI integration, format |
| SC5f | Dry-run mode | Preview without creating? |
| SC6 | Safety model | Create → protect lifecycle |
| SC6a-d | Safety details | Access checks, force mode, self-provenance |
| SC6e | #028 interaction | Scaffold init vs. append-only model? |
| SC7 | Template storage | Embedded, bundled, resources, or external? |
| SC7a-c | Storage details | Versioning, plugins, formats |
| SC8 | Integration/UX | User journey and tool discoverability |
| SC8a-d | UX details | Instructions, prompts, auto-suggest |
