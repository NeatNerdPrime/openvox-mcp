# End-User Experience Report: First Compliance Session with openvox-mcp

**Labels**: ux, governance, documentation, story
**Priority**: High
**Area**: All (A-I)
**Status**: Open — findings documented for design review
**Date**: 2026-03-03
**Context**: puppet-openproject (Tier 2, Voxpupuli), Claude Opus 4.6

## Preface

This document records the experience of using the openvox-mcp server
for the first time on an existing Puppet module. It covers a full
compliance session — from initial audit through 7 commits — and
documents every friction point, inconsistency, and moment of confusion
encountered along the way.

The perspective is that of an end user (an AI tool operating under
human supervision) attempting to make a project compliant with the
OpenVox AI governance policy. The human (Hugo) reviewed and approved
all actions.

---

## The Story

### Act 1: Discovery — "What do I need to do?"

The session began with `get_tier` and `get_policy`. These tools
responded quickly and clearly. Within seconds I knew:

- This is a Tier 2 project (mandatory enforcement)
- 9 policy areas (A-I) apply
- DCO sign-off, SPDX headers, AI disclosure trailers, and human
  review are all required

**What worked**: The policy text is well-structured. Each area has
numbered rules. The tier classification is unambiguous.

**What didn't work**: The policy told me *what* is required but not
*how* to achieve it. I knew I needed a DCO file, but the MCP couldn't
create one. I knew I needed SPDX headers, but the MCP couldn't insert
them. I knew I needed `.ai-provenance.yml`, but the MCP couldn't
scaffold it (the `Provenance.init()` method exists internally but
isn't exposed as a tool).

**Feeling**: Like reading a building code manual without access to a
hardware store.

### Act 2: Validation — "Am I doing this right?"

After Hugo authored 7 commits, I ran `validate_commit` on each one.
The first batch of 7 parallel calls failed because one commit was
missing a DCO trailer. The `isError: true` response cascaded and
killed all 6 sibling calls. I had to retry them individually.

After Hugo rebased with `--signoff`, I ran the same 7 calls again.
This time, the first commit failed because `Human-Reviewed-By` was
missing. Again, 6 siblings died.

I learned quickly: **never batch validate_commit calls**. Always
call them one at a time. This is slow and wasteful, but reliable.

**What worked**: The validation itself is accurate. Every finding was
correct. The trailer parsing is solid.

**What didn't work**: The tool punishes correct work-in-progress.
During development, commits structurally cannot have a
`Human-Reviewed-By` trailer — that's added at merge time by a
different person. But `validate_commit` treats this as a failure at
every stage. There's no way to say "I'm still in development, skip
the merge-time checks."

**Feeling**: Like a spell-checker that marks every draft as "failed"
because you haven't written the conclusion yet.

### Act 3: File Access Checks — "Can I touch this?"

I ran `check_file_access` on 25 files (13 new, 12 modified). The
tool correctly identified writable files, protected files, and the
append-only `.ai-provenance.yml`.

But when I batched these calls with other tools, the protected file
responses (`isError: true`) cascaded and killed unrelated sibling
calls. A legitimate answer — "LICENSE.md is protected" — destroyed
9 other results that had nothing to do with LICENSE.md.

**What worked**: The access model is clear and correct. The
`.ai-provenance.yml` append-only response (added via issue #028) is
well-designed — it tells me exactly which tool to use instead.

**What didn't work**: "File is protected" is a valid answer to "can
I write this file?". Returning it as an MCP error is like a librarian
setting off the fire alarm when you ask if a book is available in the
reference section. The answer is "no, it's reference-only" — that's
information, not an emergency.

**Inconsistency found**: The response for `.ai-provenance.yml` uses
`allowed: false` but `append_via_tool: true`. From the AI tool's
perspective, the file IS writable — just through a different tool.
The `allowed` field is technically accurate (direct write is denied)
but misleading (the operation will succeed via `record_provenance`).

**Feeling**: Walking through a museum where every "do not touch" sign
triggers the security system.

### Act 4: Provenance Recording — "Document what I did"

After all commits were finalized, I ran `record_provenance` for each
of the 7 commits. This required:

1. Getting each commit SHA (`git log`)
2. Getting the file list per commit (`git diff-tree`)
3. Building the sources array for each file
4. Calling `record_provenance` with the structured data

The first batch of 7 calls mostly succeeded — 5 recorded, 1 had a
JSON syntax error in my `files` parameter (a `>` instead of `:`),
which cascaded and killed the 7th call. After retrying the 2 failed
calls, all provenance was recorded.

**What worked**: The provenance data model is thoughtful. Source types
(library_api, project_code, documentation, pattern, external_source)
cover real-world attribution well. The tool validates entries before
saving.

**What didn't work**: The tool wrote YAML with Ruby's default `to_yaml`
serializer, which produced output that fails yamllint. 42 indentation
errors in a 220-line file. The user (Hugo) had to manually fix the
indentation — on a file he didn't author.

**Also didn't work**: `check_file_access` said `.ai-provenance.yml`
is write-protected, but `record_provenance` wrote to it successfully.
The tools contradict each other. As an end user, if I follow the
access checker's guidance, I'd never call `record_provenance` because
I believe the file is off-limits.

**Feeling**: Like filing taxes with a system that rejects your return
for formatting errors it introduced.

### Act 5: The Missing Pieces — "What files should I create?"

Throughout the session, Hugo had to manually create several files
that the policy requires but the MCP couldn't scaffold:

| File | What happened |
|------|---------------|
| DCO | Hugo had to Google "DCO v1.1", find the text, create the file |
| GOVERNANCE.md | Hugo created it manually (protected — AI can't write) |
| .ai-provenance.yml | MCP's `Provenance.init()` exists but isn't an MCP tool |
| SECURITY.md | Not created — no template available |
| CONTRIBUTING.md | Hugo wrote it from scratch referencing Voxpupuli conventions |
| SPDX headers | Added manually to every source file in an earlier session |

The MCP server knows exactly what each of these files should contain.
The DCO is identical across all projects. SPDX headers are
deterministic. `.ai-provenance.yml` has a skeleton generator that
just isn't exposed. Yet the end user has to do all the research and
creation themselves.

**Feeling**: Like a GPS that knows the destination and every road, but
only tells you "you're not there yet" instead of giving directions.

### Act 6: The Final Audit — "Am I done?"

At the end of the session, I wanted to answer: "Is this project fully
compliant?" There's no tool for this. I had to:

1. Call `validate_commit` on each of 7 commits (7 calls)
2. Call `check_disclosure` on each commit (7 calls)
3. Call `check_file_access` on each of 25 files (25 calls)
4. Call `validate_license` (1 call)
5. Manually check which policy-required files exist (no tool)
6. Manually aggregate all results into a report (no tool)

Total: **40+ individual tool calls** to answer a yes/no question.

**What I wanted**: One call — `audit_compliance(repo_path: ".")` —
returning a structured report with a checklist, a score, and
actionable recommendations.

**Feeling**: Like doing a health checkup by visiting 40 different
specialists, each of whom checks one thing and doesn't talk to the
others.

---

## Findings Summary

### What works well

| Finding | Details |
|---------|---------|
| Policy clarity | `get_policy` returns well-structured, numbered rules |
| Tier classification | `get_tier` is fast, accurate, and unambiguous |
| Trailer formatting | `format_trailer` eliminates guesswork |
| Disclosure parsing | `check_disclosure` accurately parses all trailer types |
| License validation | `validate_license` is simple and correct |
| Provenance data model | Source types cover real attribution needs |
| Append-only model | `.ai-provenance.yml` access response is well-designed (#028) |

### What's frustrating

| Finding | Impact | Severity |
|---------|--------|----------|
| `isError: true` on expected findings | Cascading sibling failures, 40+ wasted calls per session | Critical (see #033) |
| No scaffolding tools | User must manually research and create compliance files | High (see #031) |
| No compliance audit tool | 40+ calls to answer "am I compliant?" | High (see #031) |
| `validate_commit` has no development mode | Every WIP commit "fails" due to missing merge-time trailers | Medium |
| yamllint-incompatible YAML output | MCP-generated files fail the user's linter | Medium (resolved #028) |
| Inconsistent response types | Same question gets `success` or `error` depending on answer | Medium (see #033) |
| No workflow guidance | User must guess which tools to call in which order | Low-Medium |

### Inconsistencies

| Inconsistency | Details |
|---------------|---------|
| `error` vs `finding` semantics | `ResponseHelper.error()` used for both "policy violation found" (expected) and hypothetical runtime errors (unexpected). These are fundamentally different outcomes. |
| `validate_commit` temporal scope | Checks for `Human-Reviewed-By` on development commits. This trailer is structurally impossible before merge. No `--stage` parameter exists. |
| `check_file_access` response shape | Writable files return `isError: false`. Protected files return `isError: true`. The question is the same; the answer type shouldn't depend on the answer content. |
| `.ai-provenance.yml` contradictions | `check_file_access` says "write denied". `record_provenance` writes successfully. Both are MCP tools on the same server. They disagree about the same file. |
| `allowed: false` + `append_via_tool: true` | The file IS writable through the MCP. `allowed: false` is technically accurate (direct write denied) but semantically misleading (the operation will succeed). |
| Tool naming conventions | `validate_commit` vs `check_disclosure` vs `check_file_access`. Mixed verb prefixes (`validate_` vs `check_`). No consistent naming pattern for what are all validation operations. |
| `record_provenance` bypasses access checks | The tool writes to a "protected" file without calling `check_file_access` on itself. The protection system is advisory, not enforced. |

---

## Recommendations

### Immediate (bug fixes)

1. **Fix `isError` semantics** (issue #033)
   - Introduce `ResponseHelper.finding()` for expected policy results
   - Reserve `ResponseHelper.error()` for actual runtime failures
   - This single change eliminates all cascading sibling failures

2. **Normalize `check_file_access` responses**
   - Always return `isError: false` (the tool executed correctly)
   - Use `allowed: true/false` in the payload for the access decision
   - Add `writable_via: "record_provenance"` for append-only files
     (clearer than `allowed: false` + `append_via_tool: true`)

### Short-term (UX improvements)

3. **Add `--stage` parameter to `validate_commit`**
   - `stage: "development"` — skip `Human-Reviewed-By` check
   - `stage: "review"` — skip `Human-Reviewed-By` check (reviewer
     hasn't signed off yet)
   - `stage: "merge"` (default) — full validation including
     `Human-Reviewed-By`
   - This prevents the "every WIP commit fails" frustration

4. **Add workflow documentation to MCP instructions**
   - The server instructions sent on connect should include a
     recommended tool calling sequence:
     ```
     1. get_tier → understand requirements
     2. get_policy → read specific areas
     3. audit_compliance → see gaps (when available)
     4. scaffold → create missing files (when available)
     5. [do work]
     6. validate_commit → check each commit
     7. record_provenance → document AI involvement
     ```

5. **Consistent tool naming**
   - Adopt one verb prefix: `check_` for boolean queries (is this
     allowed?), `validate_` for compliance checks (does this pass?),
     `get_` for retrieval, `record_` for writes, `scaffold_` for
     generation
   - Current mix of `validate_` and `check_` for the same operation
     type is confusing

### Medium-term (feature additions)

6. **`audit_compliance` tool** (see issue #031, questionnaire SC5)
   - One call, one report, actionable recommendations
   - Tier-aware (different requirements per tier)
   - Machine-readable (JSON) and human-readable (Markdown)

7. **Scaffolding tools** (see issue #031, questionnaire SC1-SC8)
   - `scaffold_dco` — copy DCO v1.1 verbatim
   - `scaffold_governance` — template with placeholders
   - `scaffold_spdx` — insert headers on source files
   - `scaffold_provenance` — expose `Provenance.init()` as MCP tool

8. **Remediation hints in validation responses**
   - When `validate_commit` reports "Missing DCO sign-off", the
     response should include:
     ```json
     {
       "remediation": "Add 'Signed-off-by: Name <email>' trailer. Use git commit -s to add automatically."
     }
     ```
   - When `check_file_access` reports a protected file, include:
     ```json
     {
       "remediation": "This file is governance-critical. A human maintainer must create or modify it."
     }
     ```

---

## Session Statistics

| Metric | Value |
|--------|-------|
| Total MCP tool calls (successful) | ~85 |
| Tool calls lost to cascading failures | ~40 |
| Retry calls needed | ~25 |
| Effective tool call efficiency | ~60% |
| Time spent on retries | ~15 minutes |
| Policy-required files manually created | 5 |
| Commits validated | 7 |
| Files checked for access | 25 |
| Provenance entries recorded | 7 |
| Single "am I compliant?" calls available | 0 |

---

## Conclusion

The openvox-mcp server has a solid policy foundation. The governance
model is well-designed, the tier system is clear, and the validation
logic is accurate. The tools do what they claim to do.

But the server is built as a **gatekeeping system**, not an
**enabling system**. It excels at saying "no" and struggles to help
you reach "yes". The end-user experience is one of repeated
rejection without remediation — like a compiler that reports errors
but never suggests fixes.

The three highest-impact changes would be:

1. **Fix `isError` semantics** — eliminates cascading failures,
   immediately improves every session by ~40% fewer wasted calls
2. **Add `audit_compliance`** — replaces 40+ point-checks with one
   comprehensive report
3. **Add scaffolding** — turns "you're missing X" into "here's X,
   customise it"

Together, these would transform the experience from "policy wall"
to "policy ramp" — a guided path to compliance instead of a barrier.

---

## Related

- Design issue #028 — Provenance file access model (resolved)
- Design issue #029 — External source URL validation
- Design issue #030 — Tool discoverability (resolved)
- Design issue #031 — Project scaffolding tooling
- Design issue #033 — isError misuse causing cascading failures
- Questionnaire: `design/questionnaires/openvox-mcp-scaffolding.md`
- Observed in: puppet-openproject Tier 2 compliance session
  (2026-03-02 to 2026-03-03)
