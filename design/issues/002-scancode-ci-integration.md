# ScanCode CI Integration

**Labels**: ci, licensing, enforcement, scope-of-work
**Priority**: High
**Area**: B — License Compliance
**Status**: Superseded — ScanCode replaced with LicenseFinder (2026-03-02)

## Summary

Mandatory ScanCode integration in CI pipelines for all Tier 1 and Tier 2 projects. This is part of the three-layer license enforcement strategy.

## Requirements

### CI Pipeline Integration

1. **ScanCode Toolkit** (https://github.com/nexB/scancode-toolkit) must be integrated into CI for:
   - Tier 1: All OpenVox core projects (mandatory, merge-blocking)
   - Tier 2: All Voxpupuli community projects (mandatory, merge-blocking)
   - Tier 3: Self-hosted modules (optional, documentation provided)

2. **What ScanCode checks**:
   - SPDX license headers present on every file
   - License identifiers match the project's allowlist
   - No verbatim code from incompatibly-licensed sources detected
   - No license headers from rejected licenses (BSL-1.1, SSPL, proprietary, etc.)
   - Copyright holder information present

3. **CI behaviour**:
   - Runs on every PR and push to protected branches
   - Fails the pipeline if any license violation is detected
   - Produces a machine-readable report (JSON) consumable by the MCP validation tools
   - Human-readable summary in PR comments

### MCP Server Integration

4. The MCP server provides a `validate_license_compliance` tool that:
   - Runs ScanCode against specified files or directories
   - Returns structured results (pass/fail per file, violation details)
   - References the project's license allowlist
   - Can be invoked by AI tools before submitting code

### Documentation Deliverables

5. **Instruction manual** covering:
   - How to install ScanCode Toolkit
   - How to configure ScanCode for OpenVox/Voxpupuli projects
   - CI pipeline configuration examples (GitHub Actions, GitLab CI)
   - How to resolve common license violations
   - How to add a new license to the allowlist (governance process)
   - How self-hosted module maintainers can opt in

## Resolution (2026-03-02)

ScanCode Toolkit (Python) was replaced with **LicenseFinder** (Ruby) in commit
`e2089d8`. Rationale: using a Python tool within a Ruby project is an
antipattern — it requires Python runtime, pip, and additional dependencies in CI.

### What changed

| Aspect | ScanCode (removed) | LicenseFinder (replacement) |
|--------|--------------------|-----------------------------|
| Language | Python | Ruby (native gem) |
| CI job | `security:scancode` | `security:license_compliance` |
| Config | n/a | `config/license_finder.yml` |
| Decisions | n/a | `doc/dependency_decisions.yml` |
| Status | 82 deps approved, all passing |

### What still applies

The original requirements around MCP integration remain valid:
- A `validate_license_compliance` MCP tool concept is still applicable
- License allowlist enforcement through governance layer unchanged
- SPDX header checking handled separately (`validate:spdx` CI job)

### Files

- Deleted: `.gitlab-ci-files/security_scan/scancode.yml`
- Created: `.gitlab-ci-files/security_scan/license-finder.yml`
- Updated: `.gitlab-ci.yml` (include reference)

## Related

- AI Policy Area B: License Compliance (B2 specifically)
- License allowlist: `LICENSES/` directory structure
- DCO enforcement (separate CI check)
- MCP validation tool surface
