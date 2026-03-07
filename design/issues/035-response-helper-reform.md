# ResponseHelper Reform — Three-Level Response Semantics

**Labels**: bug-fix, architecture, mcp-protocol, ux
**Priority**: Critical
**Area**: All governance tools (A-I), puppet plugin tools
**Status**: Open — questionnaire pending (R1a-R1d)
**Reported By**: Comprehensive audit session (2026-03-04)
**Date**: 2026-03-04
**Questionnaire**: `design/questionnaires/openvox-mcp-response-helper.yml`
**Supersedes**: Extends #033 (isError misuse) with structured reform plan

## Summary

This design issue formalizes the ResponseHelper reform needed to fix the
`isError` misuse documented in #033. The fix is not a one-line change —
it requires establishing three-level response semantics (`success`,
`finding`, `error`) across all tools in both the core server and the
puppet plugin, plus additional UX improvements identified in #034.

## Scope

### Core changes (openvox-mcp)

1. **ResponseHelper module** (`lib/openvox_mcp/tools.rb`):
   - Add `ResponseHelper.finding()` method (isError: false, success: false)
   - Reserve `ResponseHelper.error()` for genuine tool failures (isError: true)
   - `ResponseHelper.success()` unchanged

2. **Tool updates** (14 call sites across 8 tools):
   - `validate_commit` — all policy findings → `finding()`
   - `check_file_access` — protected/denied → `finding()`
   - `check_disclosure` — format issues → `finding()`
   - `validate_license` — rejected licenses → `finding()`
   - `record_provenance` — validation errors → `finding()`, I/O errors → `error()`
   - `format_trailer` — invalid type → `finding()`
   - `get_policy` — invalid area → `finding()`
   - `get_tier` — keep as-is (always succeeds or errors)

3. **validate_commit stage parameter** (R1c):
   - Add `stage` parameter: `development`, `review`, `merge`
   - `development`: skip Human-Reviewed-By check
   - `review`: skip Human-Reviewed-By (not yet merged)
   - `merge`: enforce all trailers

4. **Remediation hints** (R1d):
   - Add `remediation` field to finding responses
   - Example: "Missing DCO sign-off" → "Add 'Signed-off-by: Name <email>'"

### Plugin changes (openvox-mcp-puppet)

5. **BaseCheck response alignment** (`lib/openvox_mcp/plugins/puppet/tools/base_check.rb`):
   - Align `format_result` with core ResponseHelper semantics
   - Use `finding()` for validation failures, `error()` for execution failures
   - Consider extracting shared ResponseHelper (Y4, deferred to Phase D)

### Test changes

6. **New test assertions**:
   - Every tool test verifies `is_error` value explicitly
   - Parallel batch test: 7 calls, first finds violation, all 7 complete
   - Stage parameter tests for validate_commit

## Dependencies

- **Blocks**: #032 (scaffolding tools need correct response semantics)
- **Blocked by**: Nothing — can proceed immediately
- **Related**: #033 (root cause analysis), #034 (end-user experience)

## Evidence

See #033 for detailed evidence from puppet-openproject session:
- 40 tool calls wasted per session due to cascading failures
- 30-50% call waste rate across every session
- 5 documented instances of batch cascading

## Implementation Estimate

| Component | Files | Effort |
|-----------|-------|--------|
| ResponseHelper module | 1 | Small |
| Tool updates (14 call sites) | 8 | Medium |
| Stage parameter | 1 | Small |
| Remediation hints | 8 | Medium |
| Plugin alignment | 1-2 | Small |
| Tests | 3-5 | Medium |
| **Total** | **~20 files** | **1-2 days** |

## Verification

```bash
# All tests pass with updated isError assertions
bundle exec rspec

# Verify no ResponseHelper.error() calls for policy findings
grep -r 'ResponseHelper.error' lib/ | grep -v 'rescue\|rescue_from\|I/O\|file.*not.*found'

# Verify parallel batch behavior (manual test)
# Send 7 validate_commit calls via MCP, verify all 7 complete
```

## Related

- #033 — BUG: ResponseHelper.error() sets isError on expected findings (root cause)
- #034 — End-user experience report (impact evidence)
- #028 — Provenance file access model (resolved, context for check_file_access)
- #030 — Tool discoverability (tool descriptions need update after reform)
- #032 — Project scaffolding tooling (blocked by correct response semantics)
