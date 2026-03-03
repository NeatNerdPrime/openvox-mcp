# Project Scaffolding Tooling for Policy Compliance

**Labels**: architecture, governance, tooling, ux
**Priority**: High
**Area**: B — License Compliance, E — Scope Limitations, I — Contribution Quality
**Status**: Open — design questionnaire pending

## Summary

The openvox-mcp server currently provides 8 tools focused on **validation,
classification, and formatting**. None of these tools scaffold or generate
the compliance artifacts that the policy requires projects to have. End
users must manually create DCO files, GOVERNANCE.md, SECURITY.md,
CONTRIBUTING.md, SPDX headers, and configuration files — often without
knowing what's required until a validation tool rejects their contribution.

This creates a "policy wall" experience: the MCP tells you what's wrong
but doesn't help you get right.

## Problem

### The validation-only gap

Current tool coverage:

| Tool | Purpose | Category |
|------|---------|----------|
| validate_commit | Check trailers, DCO, human review | Validation |
| check_disclosure | Parse AI disclosure trailers | Validation |
| validate_license | Check SPDX identifiers | Validation |
| check_file_access | Check deny-list and protected files | Validation |
| format_trailer | Generate trailer text | Formatting |
| get_policy | Retrieve policy text | Retrieval |
| get_tier | Classify repository tier | Classification |
| record_provenance | Append to .ai-provenance.yml | Write (append-only) |

Missing: **no tool helps a project become compliant in the first place.**

### Observed user experience (puppet-openproject, 2026-03-02)

During a Tier 2 compliance session on puppet-openproject:

1. The AI tool validated commits and reported missing DCO sign-off
2. The user had to manually determine that a `DCO` file should exist
3. The `DCO` file contains standard legal text (DCO v1.1) that never
   varies — there is no reason it can't be generated
4. GOVERNANCE.md and .ai-provenance.yml were also manually created
   because the MCP couldn't scaffold them
5. The user correctly observed: "I am expecting that the policy tools
   from our MCP server generate/scaffold these types of files"

### Policy-required artifacts with no scaffolding

| Artifact | Required by | Content type | Scaffoldable? |
|----------|------------|--------------|---------------|
| DCO | B1 | Standard legal text (v1.1) | Yes — verbatim copy |
| GOVERNANCE.md | E1 | Template with placeholders | Partial — template + human input |
| SECURITY.md | E1 | Template with placeholders | Partial — template + human input |
| CONTRIBUTING.md | I1 | Template with repo-specific content | Partial — template + human input |
| .ai-provenance.yml | B3 | Empty skeleton | Yes — Provenance.init() exists but unexposed |
| .openvox-mcp.yml | Config | Template from .example | Yes — copy from example |
| SPDX headers | B1 | Deterministic per-file | Yes — language-aware insertion |
| CODEOWNERS | E1 | Structured format | Partial — template + human input |
| LICENSE/LICENSE.md | B1 | Standard text per SPDX ID | Yes — from SPDX database |

## Requirements

### R1: Scaffold tool for deterministic files

A `scaffold_project` (or `init_compliance`) MCP tool that generates files
with **no ambiguity** — standard legal texts and empty skeletons:

- **DCO**: Copy DCO v1.1 verbatim (identical across all projects)
- **.ai-provenance.yml**: Empty skeleton (already implemented, just expose)
- **LICENSE/LICENSE.md**: Full license text based on SPDX identifier
- **.openvox-mcp.yml**: Copy from bundled example template

These files require **zero human input** and are safe for AI to generate.

### R2: Template tool for customisable files

A `scaffold_template` MCP tool that generates files with **clearly marked
placeholders** that humans must fill in:

- **GOVERNANCE.md**: Tier, maintainer names, decision process
- **SECURITY.md**: Security contact, supported versions, response SLAs
- **CONTRIBUTING.md**: Build commands, test commands, review process
- **CODEOWNERS/OWNERS**: Repository paths and team handles

These files require **human input** at marked positions. The tool should
generate a valid starting point that passes structural validation.

### R3: SPDX header insertion tool

A `scaffold_spdx_headers` tool (or enhancement to existing validation)
that can:

- Scan source files for missing SPDX headers
- Generate correct headers per file type (Ruby `#`, Puppet `#`,
  Python `#`, Go `//`, etc.)
- Apply headers in a single operation
- Respect existing headers (don't duplicate)

### R4: Compliance audit tool

A `check_compliance` (or `audit_project`) MCP tool that reports the
**complete compliance posture** of a repository:

- Which required files exist vs. are missing
- Which files pass validation vs. have issues
- Actionable remediation steps for each gap
- Summary score or checklist

This tool ties validation and scaffolding together: it tells you what's
wrong AND offers to fix it.

### R5: Scaffold safety model

Scaffolding must respect the existing protection model:

| File | Scaffold action | AI can scaffold? | Requires human review? |
|------|----------------|-----------------|----------------------|
| DCO | Verbatim copy | Yes | No (standard text) |
| LICENSE.md | SPDX lookup + copy | Yes | Yes (license choice) |
| GOVERNANCE.md | Template + placeholders | Yes | Yes (fill placeholders) |
| SECURITY.md | Template + placeholders | Yes | Yes (fill placeholders) |
| CONTRIBUTING.md | Template + placeholders | Yes | Yes (customise) |
| .ai-provenance.yml | Empty skeleton | Yes | No |
| .openvox-mcp.yml | Example copy | Yes | No |
| SPDX headers | Per-file insertion | Yes | No |
| CODEOWNERS | Template | Yes | Yes (add names) |

After scaffolding, governance-critical files should remain in their
protected category — the scaffold is a one-time creation, not ongoing
write access.

### R6: Idempotent scaffolding

Scaffold tools must be idempotent:
- If a file already exists, do not overwrite it
- Report which files were created, which were skipped (already exist),
  and which need human attention (placeholders)
- Never destroy existing content

## Design considerations

### Bundle templates vs. generate on-the-fly

**Option A**: Bundle template files in the gem (e.g., `templates/DCO`,
`templates/GOVERNANCE.md.erb`). Pros: version-controlled, reviewable.
Cons: gem size, update cycle.

**Option B**: Generate from embedded Ruby strings. Pros: no extra files.
Cons: harder to review, template changes are code changes.

**Option C**: Fetch from a central template repository at runtime.
Pros: always current. Cons: network dependency, cache invalidation.

### Tool granularity

**Option A**: Single `scaffold_project` tool that does everything.
Simpler API but less control.

**Option B**: Multiple tools (`scaffold_dco`, `scaffold_governance`,
`scaffold_spdx`, etc.). More granular but more tools to discover.

**Option C**: Hybrid — one `scaffold` tool with a `type` parameter
(e.g., `scaffold(type: "dco")`, `scaffold(type: "all")`).

### Integration with issue #030 (tool discoverability)

If AI tools don't automatically use MCP tools (issue #030), scaffolding
tools face the same discovery problem. The scaffolding flow should be
surfaced via MCP prompts and instructions, not just as passive tools.

## Impact

- Reduces time-to-compliance from hours (manual research + creation)
  to minutes (scaffold + customise)
- Eliminates the "policy wall" where users hit validation failures
  without knowing how to resolve them
- Provides a clear onboarding path for new projects adopting the policy
- Complements existing validation tools with actionable remediation

## Related

- Design issue #005 — Plugin MCP protected-files lists
- Design issue #015 — Module migration guidance
- Design issue #028 — Provenance file access model (resolved)
- Design issue #029 — Provenance external source URLs
- Design issue #030 — Tool discoverability
- AI Policy Areas B1 (DCO, SPDX), B3 (provenance), E1 (protected files)
- Observed in: puppet-openproject Tier 2 compliance session (2026-03-02)

## DCO v1.1 Reference Text

The DCO file to be scaffolded is the standard text from
https://developercertificate.org/:

```
Developer Certificate of Origin
Version 1.1

Copyright (C) 2004, 2006 The Linux Foundation and its contributors.

Everyone is permitted to copy and distribute verbatim copies of this
license document, but changing it is not allowed.


Developer's Certificate of Origin 1.1

By making a contribution to this project, I certify that:

(a) The contribution was created in whole or in part by me and I
    have the right to submit it under the open source license
    indicated in the file; or

(b) The contribution is based upon previous work that, to the best
    of my knowledge, is covered under an appropriate open source
    license and I have the right under that license to submit that
    work with modifications, whether created in whole or in part
    by me, under the same open source license (unless I am
    permitted to submit under a different license), as indicated
    in the file; or

(c) The contribution was provided directly to me by some other
    person who certified (a), (b) or (c) and I have not modified
    it.

(d) I understand and agree that this project and the contribution
    are public and that a record of the contribution (including all
    personal information I submit with it, including my sign-off) is
    maintained indefinitely and may be redistributed consistent with
    this project or the open source license(s) involved.
```

This text is identical across all projects. It never needs customisation.
