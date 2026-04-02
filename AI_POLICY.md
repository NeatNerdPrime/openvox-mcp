# AI Policy

**Version**: 1.0.0-draft
**SPDX-License-Identifier**: GPL-3.0-only

This document defines the AI governance policy for the OpenVox MCP Server and all projects that adopt it. It is written in plain language with a direct, practical tone. Engineers for engineers.

Every decision in this document was made through a structured design session. See `design/decisions.md` for the full rationale and decision trees.

---

## Principles

1. **"If you contribute, contribute value"** — no low-effort contributions accepted
2. **"No exceptions"** — when a rule exists, it applies universally
3. **"Configurable with sensible defaults"** — flexibility for different environments
4. **"Tiered enforcement"** — mandatory for core, advisory for self-hosted
5. **"The community decides"** — major decisions go to community vote
6. **"Privacy by design"** — minimize data collection, strip PII by default
7. **"Transparency over enforcement"** — you can't force AI compliance, but you can make everything visible
8. **"The hammer principle"** — the human who uses the tool bears responsibility for the result

---

## Area A: Attribution and Disclosure

### A1: Disclosure Requirement

**Rule**: mandatory disclosure, no exceptions. Any AI involvement in a contribution, however trivial, must be disclosed.

**Rationale**: transparency is non-negotiable. The community has a right to know how contributions were produced. There is no threshold below which AI involvement becomes invisible.

**Enforcement**: commit trailers are validated by CI. Contributions without required trailers are blocked at Tier 1 and 2.

### A2: Attribution Format

**Rule**: standardized AI role trailers on every commit.

Valid trailers:

| Trailer | Meaning |
|---------|---------|
| `AI-Generated-By` | Entirely AI-generated content |
| `AI-Co-Author` | Human and AI collaborated substantially |
| `AI-Assisted-By` | AI provided suggestions, completions, or research |
| `AI-Reviewed-By` | AI reviewed human-written code |

Format: `Trailer: Tool Name Version (Provider) <email>`

Example:

```
AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
```

Self-hosted models use:

```
AI-Co-Author: Llama 3.3 70B (self-hosted) <noreply@localhost>
```

**Commit signing**: GPG, SSH, or X.509 — any Git-supported method. Mandatory at Tier 1 and 2. Method choice is the contributor's.

### A3: Human Review

**Rule**: mandatory human review at Tier 1 and 2. The reviewer must be a different person from the submitter.

Format: `Human-Reviewed-By: Name <email>`

**What constitutes meaningful review**: see `docs/meaningful-review.md` for the five-point definition.

### A4: Disclosure Threshold

**Rule**: no threshold. Any AI involvement requires disclosure. Commit messages can be automated and templated to reduce friction.

---

## Area B: License Compliance

### B1: License Framework

**Rule**: DCO v1.1 + SPDX headers + license allowlist.

- Every commit must include `Signed-off-by` (DCO certification)
- Every source file must include an SPDX license header
- The project uses GPL-3.0-only as its primary license
- Contributors may choose any GPL-3.0-compatible license for their contributions

**Allowlist**: see `LICENSES/` directory for preferred, accepted, and rejected licenses.

### B2: License Enforcement

**Rule**: four-layer enforcement.

1. **SPDX header validation** — CI checks every source file
2. **LicenseFinder** — automated license scanning in CI (see `docs/license-finder-setup.md`)
3. **Dependency license audit** — new dependencies must use allowlisted licenses
4. **Manual review** — license questions flagged for human decision

Hard gate at Tier 1 and 2. Advisory at Tier 3.

### B3: AI Provenance

**Rule**: AI provenance bibliography maintained per project.

File: `.ai-provenance.yml` in the repository root. Tracks AI sources per commit with line-level traceability.

Format:

```yaml
version: "1.0"
entries:
  - commit: "a1b2c3d"
    date: "2026-02-26"
    contributor: "Name <email>"
    ai_tool: "Claude Opus 4.6 (Anthropic)"
    ai_role: "AI-Co-Author"
    files:
      - path: "lib/openvox_mcp/tools/validate.rb"
        sources:
          - type: "library_api"
            reference: "MCP Ruby SDK v0.7.1 — Tool.define pattern"
            url: "https://github.com/modelcontextprotocol/ruby-sdk"
```

### B4: Policy Delivery

**Rule**: policies delivered via all three MCP channels — instructions (on connect), resources (queryable), and prompts (templated).

---

## Area C: Coding Standards

### C1: Development Environment

**Rule**: voxbox container (`ghcr.io/voxpupuli/voxbox:8`) recommended but not mandated. Developers may use any tooling they prefer. The recommendation exists for consistency, not enforcement.

### C2: Dependency Introduction

**Rule**: hard gate for new dependencies at Tier 1 and 2. Every new dependency must:

- Use an allowlisted license
- Serve a clear purpose (no convenience-only dependencies)
- Be justified in the PR description

Advisory at Tier 3. Principle: "if you contribute, contribute value."

### C3: Testing Standards

**Rule**: Level 3 testing (unit + integration + linting). Coverage must not decrease. Same standard for all tiers.

The CI pipeline defines the objective baseline. Changes must pass all CI checks as documented.

### C4: Linting Tools

**Rule**: all standard linters available as MCP validation tools. Extensible by design — additional linters can be added.

Current set: RuboCop, puppet-lint, metadata-json-lint, yamllint, shellcheck, markdownlint, SPDX header check.

---

## Area D: Security Boundaries

### D1: Deny-List

**Rule**: comprehensive deny-list of sensitive paths and patterns. AI tools are blocked from accessing:

- SSH keys and configuration (`~/.ssh/`)
- GPG/PGP keys (`~/.gnupg/`, `*.gpg`, `*.pgp`)
- Environment files (`.env`, `.env.*`)
- Credential files (`*.pem`, `*.key`, `*.p12`, `credentials.*`)
- Password databases (KeePass: `*.kdbx`)
- Vault endpoints (HashiCorp Vault, AWS Secrets Manager, Azure Key Vault)
- Puppet agent SSL certificates
- Bolt inventory files with credentials
- r10k authentication tokens
- Container registry authentication
- CI/CD secret variables

See `docs/deny-list.md` for the full categorized list.

### D2: Network Access

**Rule**: read-only, allowlisted endpoints only. User-configurable via `.openvox-mcp.yml`.

Default allowlist includes: Puppet Forge, GitHub API, RubyGems, package repositories.

### D3: CI/CD Access

**Rule**: CI/CD modification allowed with mandatory flagging. When a commit alters CI/CD files, the MCP server flags this in the commit metadata.

### D4: Production Data

**Rule**: read-only advisory. Overridable by the end user with a specific waiver file (`.openvox-mcp-waiver.yml`). The waiver must be an explicit, conscious decision — not a default.

---

## Area E: Scope Limitations

### E1: File Modification

**Rule**: everything is modifiable except files on the protected files list. Protected files include governance-critical documents: `AI_POLICY.md`, `GOVERNANCE.md`, `DCO`, `LICENSE.md`.

### E2: Protected Files

**Rule**: no additional protected files beyond governance-critical ones. Plugin gems may define their own protected files list.

### E3: Remote Access

**Rule**: local repositories and user-owned remotes are allowed. Creating repositories on public community organizations (GitHub orgs, GitLab groups) is **FORBIDDEN** for AI tools and **MUST remain a human action**.

### E4: Deletions

**Rule**: all deletions allowed with flagging. Deletions are not blocked but are flagged in commit metadata for review.

---

## Area F: Accountability

### F1: Responsibility Model

**Rule**: asymmetric shared responsibility. Both submitter and reviewer share accountability, but the submitter bears greater responsibility.

> Delegating responsibility to an AI tool is equivalent to saying "my hammer broke the window" — the person who swung the hammer is accountable.

Precedent: banking (maker-checker principle), aviation (pilot-in-command), Linux kernel (DCO sign-off).

### F2: Audit Logging

**Rule**: configurable logging with three levels:

| Level | Description | Default |
|-------|-------------|---------|
| A (Minimal) | Tool invocations and outcomes only | Yes |
| B (Standard) | A + policy checks, validation results, flagged items | No |
| C (Full) | B + request/response payloads, detailed traces | No |

SIEM integration supported. PII stripped from all log levels.

### F3: Incident Response

**Rule**: enhanced process (Option B). See `docs/incident-response.md` for the step-by-step process.

Starting with Option B; upgrade path to Option C documented when usage thresholds are reached.

### F4: Delegation

**Rule**: no delegation, ever. AI tools are tools, not agents with independent authority. The human who uses the tool is always accountable for the result.

---

## Area G: Data Handling and Privacy

### G1: AI Provider Policy

**Rule**: project-maintained vetted provider list. Contributors using vetted providers have reduced compliance burden. Contributors using unvetted providers must complete a self-assessment.

See `docs/ai-providers.md` for the current vetted list (maintained at best effort).

### G2: Unvetted Providers

**Rule**: allowed with self-assessment and explicit declaration that usage does not violate local national laws and/or organizational restrictions.

### G3: Privacy Standard

**Rule**: privacy by design. PII is stripped from logs, metrics, and any data leaving the MCP server. Data minimization is the default.

### G4: Data Retention

**Rule**: 30-day retention for operational logs. Operator-only access. Both retention period and access control are configurable.

---

## Area H: Community Consent and Opt-out

### H1: Override Direction

**Rule**: repositories can tighten policy or opt out entirely, but never weaken existing protections. This is enforced at the configuration level.

### H2: Opt-out Markers

**Rule**: both inline and config markers supported.

- File-level: `# AI-MODIFICATION: disabled` directive
- Directory-level: path patterns in `.ai-policy-override.yml`

Marked files are readable but not writable by AI tools.

### H3: Amendment Process

**Rule**: tiered amendment process.

- Minor changes: maintainer-driven
- Substantive changes: community vote with quorum (see issue #008)

### H4: Dispute Resolution

**Rule**: standard MR/PR process. No automatic revert rights. Contributions stand or fall on merit through normal review. Unresolved disputes escalate to maintainers.

---

## Area I: Contribution Quality and Anti-Spam

### I1: Quality Bar

**Rule**: AI-generated contributions must meet at least the same standards as human contributions. Higher bar preferred. Lower bar never acceptable.

AI tools have the advantage of speed and consistency — there is no justification for lower quality.

### I2: Rate Limiting

**Rule**: configurable per repository. Default: 5 AI-assisted PRs per contributor per repo per week. After threshold, subsequent PRs require additional maintainer sign-off. Not a hard block — flagged for escalated review.

Configurable via `.ai-policy-override.yml`.

### I3: Fully Autonomous Contributions

**Rule**: not accepted at Tier 1 and 2. "AI tools are assistants, not contributors. Every contribution must have meaningful human involvement."

Tier 3: discouraged, not blocked. This is a community concern and discussion is invited (see issue #009).

### I4: Meaningful Review Definition

**Rule**: five-point definition.

1. Read and understood the diff
2. Verified alignment with project goals
3. Confirmed CI checks pass per project CI documentation — CI is the objective baseline
4. Checked AI trailers, DCO, and provenance entries
5. Applied professional judgement to unmeasurable aspects (design, architecture, naming, fitness)

Fulfilling these five points satisfies the duty of reasonable diligence under F1.

See `docs/meaningful-review.md` for the expanded guide.

---

## Area J: Collaboration Over Reinventing

> **Status: proposed — pending community adoption.**
> This area was drawn from the Voxpupuli community-triage#93 wiki discussion.
> It is included here to practice what we propose, but it has not been
> formally adopted by the community. See `design/community-decisions-2026-04-02.md`
> Decision 4 for rationale.

### J1: Prefer Existing Projects

AI tools make it easy to create new projects but not easy to maintain them. Before starting a new module, library, or tool, contributors should check whether an existing community project already addresses the need.

The ecosystem benefits more from one well-maintained module with ten contributors than from ten single-author modules with no maintenance plan.

### J2: AI-Driven Ecosystem Sprawl

Mass-generated modules, libraries, or PRs that fragment the ecosystem rather than consolidate it are a form of slop (see I1). Contributors should resist the temptation to use AI productivity to create volume rather than value.

If AI is used to create a new project, that project should come with a maintenance commitment — not just an initial commit.

---

## Area K: Ethics and Environmental Awareness

> **Status: proposed — pending community adoption.**
> This area was drawn from the Voxpupuli community-triage#93 wiki discussion.
> See `design/community-decisions-2026-04-02.md` Decision 4 for rationale.

### K1: Environmental Cost

Contributors are encouraged to be mindful of the environmental cost of AI usage. Large language models consume significant energy. Where a human-authored solution is equally effective, defaulting to human effort is a reasonable choice.

This is not a prohibition — it is an acknowledgement. The policy does not mandate environmental impact assessments, but it encourages contributors to use AI tools thoughtfully rather than reflexively.

### K2: Ethical Sourcing

Contributors should prefer AI tools that offer transparent training data provenance, open-source models where available, and providers with clear data handling policies. Self-hosted models (Area G2) offer the strongest guarantees on both privacy and ethical sourcing.

---

## Policy Versioning

This policy is versioned via Git tags (`policy-vX.Y.Z`). Contributions are evaluated against the policy version active at submission time. No retroactive enforcement.

Policy change flow: PR -> merge -> CI -> tag -> gem rebuild + container rebuild + HTTP reload.

---

## Training Data Opt-Out

This project signals a preference regarding AI training data usage via `ai.txt` in the repository root. This has no legal force beyond GPL-3.0 but documents the project's intent clearly.

See issue #011 for community discussion.
