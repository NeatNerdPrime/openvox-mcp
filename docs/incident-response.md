# Incident Response Process

**SPDX-License-Identifier**: GPL-3.0-only

## Current Process: Option B (Enhanced)

### What Triggers an Incident

- Security deny-list bypass
- Governance policy violation discovered post-merge
- Undisclosed AI involvement in a merged contribution
- License compliance failure detected by LicenseFinder
- Credential or PII exposure

### Step-by-Step Process

1. **Detection**: issue identified by any community member, CI, or audit
2. **Report**: file a security report (see `SECURITY.md`) or open an issue
3. **Triage**: maintainer assesses severity within 48 hours
4. **Investigation**: determine scope, affected files/commits, root cause
5. **Remediation**: fix the issue (revert, patch, or update)
6. **Disclosure**: notify affected parties and document in changelog
7. **Post-mortem**: document what happened, why, and what changes are needed

### Severity Classification

| Severity | Response Time | Examples |
|----------|--------------|---------|
| Critical | 72 hours | Credential exposure, active exploitation |
| High | 7 days | License violation, undisclosed AI in security code |
| Medium | 30 days | Missing trailers on merged commits |
| Low | Next release | Documentation gaps, minor policy deviations |

## Upgrade Path to Option C

Option C adds:

- Formal incident commander role
- Structured communication templates
- Mandatory post-mortem for all High+ incidents
- Quarterly incident review meetings

**When to upgrade**: when the project reaches a critical mass of contributors or incidents that justify the additional process overhead. The technical cost is low; the risk is governance fatigue if adopted too early.

See `AI_POLICY.md` Section F3 for the policy decision.
