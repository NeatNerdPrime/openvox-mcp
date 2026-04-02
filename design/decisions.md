# OpenVox MCP Server — Decision Log

**Document status**: Living document — updated as decisions are made
**Started**: 2026-02-26
**Purpose**: Full transparency record of all design decisions, rationale, and discussion for the OpenVox Ecosystem MCP server.

---

## Table of Contents

1. [Foundational Decisions](#foundational-decisions)
2. [AI Policy Decisions](#ai-policy-decisions)
   - [Area A: Attribution & Disclosure](#area-a--attribution--disclosure)
   - [Area B: License Compliance](#area-b--license-compliance)
   - [Area C: Coding Standards](#area-c--coding-standards)
   - [Area D: Security Boundaries](#area-d--security-boundaries)
   - [Area E: Scope Limitations](#area-e--scope-limitations)
   - [Area F: Accountability](#area-f--accountability)
   - [Area G: Data Handling & Privacy](#area-g--data-handling--privacy)
   - [Area H: Community Consent & Opt-out](#area-h--community-consent--opt-out)
   - [Area I: Contribution Quality & Anti-Spam](#area-i--contribution-quality--anti-spam)
3. [Decision Trees](#decision-trees)
4. [Open Issues](#open-issues)

---

## Foundational Decisions

### FD-1: Governance Model — Tight Coupling

**Decision**: Governance is embedded directly in the MCP server, not a separate artifact.

**Rationale**: The MCP server is used by multiple AI tools (Claude, GPT, Gemini, Mistral, etc.). Governance must be the same for every tool and cannot be optional. By embedding governance into the server, every connected AI tool receives the policy. You cannot use the tools without the policy being part of the interaction.

**Design**: Three-layer governance system:
1. **Declaration layer** — governance resources served to every client on connection (via MCP `instructions` field and resources)
2. **Integration layer** — tools include policy context in every response (structured metadata)
3. **Enforcement layer** — validation tools that check compliance (linting, PR checks, license scanning)

**Caveat acknowledged**: MCP cannot *force* model compliance. It guarantees delivery and creates audit trails. Real enforcement happens at gate points (PR validation, CI checks).

**Alternatives considered**:
- Separate governance artifact (e.g., `.ai-policy.yml` or `AI_POLICY.md`) that the MCP server references but doesn't own. **Rejected** because policy changes would be decoupled from the tool, and AI tools could connect without receiving governance.

---

### FD-2: Implementation Language — Ruby

**Decision**: Ruby, using the MCP Ruby SDK v0.7.1.

**Rationale**:
- Ruby is the main language of the OpenVox/Puppet ecosystem
- Clojure is being migrated away from (ref: https://github.com/voxpupuli/community-triage/issues/83)
- Go is used selectively (e.g., gorge/forge) but is not the primary language
- MCP Ruby SDK v0.7.1 is production-ready with minimal dependencies (just `json-schema` gem)
- SDK license (Apache 2.0) is compatible with GPL-3.0-only (one-directional — Apache code can be used in GPL projects)

**Alternatives considered**:
- Go: advantages for distribution (single binary), but not the ecosystem's primary language
- Clojure: being migrated away from, not a future-facing choice

---

### FD-3: Transport — Both stdio and HTTP

**Decision**: Both transports implemented from day one, sharing the same server logic. HTTP is the primary transport.

**Rationale**:
- HTTP (Streamable HTTP) is what external AI tools (GPT, Gemini, Mistral) will use. It gets authentication, session management, and documentation attention first.
- stdio is a convenience for local development with Claude Code and similar IDE tools.
- The MCP Ruby SDK abstracts the transport cleanly — the same `MCP::Server` instance is wired to both. No code duplication.

**Entry points**:
```
bin/openvox-mcp-stdio    # StdioTransport
bin/openvox-mcp-server   # StreamableHTTPTransport (Rack/Puma)
```

**Alternatives considered**:
- stdio only (simpler to start). **Rejected** because the governance goal requires serving multiple AI tools, most of which connect via HTTP.
- HTTP only. **Rejected** because stdio is trivial to add and valuable for local development.

---

### FD-4: Tool Surface — Depth First

**Decision**: First release includes 5 of 6 proposed tool categories, with a depth-first approach.

**Included in v1**:
1. Project metadata (discovery)
2. Coding conventions (style guides, contribution rules)
3. Governance (AI policy, license requirements)
4. Validation (enforcement — commit checks, license headers)
5. Voxpupuli integration (module standards, migration)

**Deferred**: Cross-project navigation (dependency graphs, related projects) — will come in a later release.

**Rationale**: Security, reliability, and robustness first. Deep knowledge of core projects is more valuable than shallow knowledge of all projects.

---

### FD-5: Voxpupuli Relationship — Peer Model

**Decision**: Voxpupuli treated as a peer ecosystem, not a downstream consumer.

**Rationale**:
- The MCP server does not claim authority over Voxpupuli's governance
- This is the diplomatically safest starting position
- The user's position: this model should be "voted upon" by the community

**Cost to change later**: Low — mostly documentation and resource text changes, not architectural rework. The namespace separation (`openvox/` vs `voxpupuli/`) means tool implementations stay unchanged.

**Alternatives considered**:
- Downstream: OpenVox as platform, Voxpupuli as consumer. **Not chosen** — would impose a hierarchy.
- Hybrid: OpenVox-centric core with Voxpupuli namespace. **Not chosen** — still implies a hierarchy.

---

### FD-6: Architecture — Plugin Pattern

**Decision**: Single MCP server with internal plugin architecture (not multiple independent servers).

**Structure**:
```
openvox-mcp              (core gem — governance + project metadata, always loaded)
openvox-mcp-puppet       (plugin gem — puppet-specific deep tools)
openvox-mcp-server       (plugin gem — server-specific deep tools)
openvox-mcp-modules      (plugin gem — Voxpupuli module development)
...                      (more plugins added incrementally)
```

**Plugin loading**:
```ruby
server = MCP::Server.new(name: "openvox-mcp")
OpenvoxMCP::Governance.register(server)   # always loaded
OpenvoxMCP::Puppet.register(server)       if available?(:puppet)
OpenvoxMCP::Server.register(server)       if available?(:server)
OpenvoxMCP::Modules.register(server)      if available?(:modules)
```

**Rationale**: Governance cannot be bypassed. With multiple independent servers (the MCP-native Pattern 1), users could connect to depth plugins without the governance core. With a single server and plugins (Pattern 2), the governance layer is always loaded.

**Alternatives considered**:
- Multiple independent MCP servers (Pattern 1): each a separate process, spec's intended composition model. **Rejected** because governance could be bypassed — nothing prevents connecting to a depth server without the governance server.

**MCP spec context**: MCP has no built-in server inheritance or delegation. The spec's composition model is multiple independent servers orchestrated by the host. The plugin pattern is an application-level design within a single server, fully valid but not a protocol feature.

---

## AI Policy Decisions

### Tier System

A three-tier system applies across all AI policy areas:

| Tier | Scope | Enforcement |
|------|-------|-------------|
| **Tier 1** | OpenVox core projects (openvox-puppet, openvox-server, openvoxdb, openbolt, containers, hiera, etc.) | Mandatory, merge-blocking |
| **Tier 2** | Voxpupuli community modules | Mandatory, merge-blocking (as peer recommendation, enforceable if Voxpupuli adopts the MCP) |
| **Tier 3** | Self-hosted modules, personal forks, third-party projects | Advisory/optional, documentation provided |

---

### Area A — Attribution & Disclosure

#### A1: Mandatory Disclosure

**Decision**: Mandatory disclosure, no exceptions. Every commit/PR involving any AI assistance must disclose it.

**Rationale**: For a project building an AI governance framework, optional disclosure undermines credibility. The cost is a line in a commit message. The benefit is a complete audit trail.

**Alternatives considered**:
- Threshold-based (only substantial contributions). **Rejected** — creates grey areas about what counts as "substantial."
- Voluntary. **Rejected** — undermines the governance framework's credibility.

#### A2: Attribution Format

**Decision**: Standardized AI role trailers (Option 3) with a well-documented list of valid roles.

**Valid trailers**:
- `AI-Co-Author:` — AI and human wrote code together
- `AI-Assisted-By:` — AI provided suggestions, completions, or guidance
- `AI-Reviewed-By:` — AI reviewed human-written code
- `AI-Generated-By:` — AI generated the code with human oversight

**Format**: `<Trailer>: <Model Name> <Version> (<Provider>) <email>`
**Example**: `AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>`

**Style 2 (GitHub-native, accepted from 2026-04-02):**

The standard `Co-authored-by` trailer is also accepted as AI disclosure when
its value identifies an AI tool (e.g., `Co-authored-by: Claude Opus 4.6 (1M context) <noreply@anthropic.com>`).
Human `Co-authored-by` trailers are not affected.

**Copyright note**: `Co-authored-by` was designed for human co-authors and is
recognised by GitHub's UI as attributing authorship. In most jurisdictions, AI-
generated output cannot hold copyright. Using `Co-authored-by` for AI may
unintentionally imply co-authorship in a legal sense that does not apply. The
dedicated `AI-Co-Author` trailer avoids this ambiguity. Both are valid;
contributors choose. The copyright distinction is documented, not enforced.

**Commit signing**: Mandatory on Tier 1. Advisory on Tier 2 — the community
poll on community-triage#72 showed strong support (8/8 thumbs-up) but no
formal governance decision has been made. Formal adoption through the
Voxpupuli governance process would make this mandatory at Tier 2. Optional
on Tier 3. Any Git-supported method (GPG, SSH, X.509). Accepted signers:
human developers, organisations. Bot/automation deferred → issue #001.

**Alternatives considered**:
- Standard `Co-Authored-By` only (Option 1). **Initially rejected** (2026-02-26) — conflates AI with human co-authors. **Evolved** (2026-04-02) — accepted alongside dedicated trailers after community discussion in community-triage#93 showed dual-format preference. The copyright distinction is documented as a note, not a blocker. See `design/community-decisions-2026-04-02.md` Decision 2.
- Tool-specific `AI-Assisted-By` without roles (Option 2). **Rejected** — doesn't distinguish the AI's role.

#### A3: Human Review Requirement

**Decision**: Mandatory human review at Tier 1 and Tier 2. Requires a signed `Human-Reviewed-By` trailer from a different person than the commit author. Tier 3: advisory only.

**Enforcement**: Branch protection rules + CI check for the trailer. Enforceable at the same tiers as signing, using the same infrastructure.

**Acknowledged limitation**: Enforcement proves a different human approved the change, not that they read every line. This is a social contract, the same as all code review.

#### A4: Disclosure Threshold

**Decision**: No threshold. Any AI involvement, no matter how trivial, requires disclosure.

**Rationale**: Commit message trailers can be automated and templated, so the cost to the developer is negligible. Eliminating grey areas is worth more than saving a line in a commit message.

---

### Area B — License Compliance

#### B1: DCO + SPDX + License Allowlist

**Decision**: Adopt DCO v1.1 for all contributions. Require SPDX headers on every file. Maintain a license allowlist in a `LICENSES/` directory.

**Preferred license**: GPL-3.0-only

**Accepted licenses** (GPL-3.0-compatible):
- GPL-3.0-only, GPL-3.0-or-later
- MIT, Apache-2.0
- BSD-2-Clause, BSD-3-Clause, ISC
- CC0-1.0, MPL-2.0, LGPL-3.0-only

**Rejected licenses** (documented explicitly):
- BSL-1.1, SSPL-1.0, GPL-2.0-only, any proprietary/paywall license

**Rationale**: DCO is lightweight (just a `Signed-off-by` trailer via `git commit -s`), battle-tested (Linux kernel since 2004), and well-understood. SPDX headers provide per-file license clarity. The allowlist ensures only GPL-3.0-compatible code enters the project. Contributors retain copyright and can license their files under any accepted license.

**Key principle**: Contributors are free to license their work under any accepted license. The combined project is GPL-3.0-only. Individual files retain their declared license and can be extracted under those terms.

#### B2: Four-Layer License Enforcement

**Decision**: Four enforcement layers:
1. MCP `instructions` tell AI tools about license requirements (advisory)
2. MCP `validate_license_compliance` tool runs LicenseFinder against code (pre-submission)
3. Mandatory human review at Tier 1 & 2 (review time)
4. **Mandatory LicenseFinder in CI as merge gate** (Tier 1 & 2 mandatory, Tier 3 documented for opt-in)

**LicenseFinder integration** is a scope-of-work item with full documentation/instruction manual. → see issue #002.

#### B3: Training Data Provenance — Cautious + Bibliography

**Decision**: Option 2 (Cautious) with a structured AI provenance system.

**Per-project `.ai-provenance.yml`** in repo root, with entries linking to specific commits, files, and line numbers. AI tools declare sources they drew from (library APIs, project code, documentation, patterns, external sources). Cross-referenced with LicenseFinder at validation time.

**MCP provides a `record_provenance` tool** that AI tools call to register their sources.

**What AI tools CAN credibly declare**: known patterns/algorithms, library/API references, documentation consulted, existing project code adapted, general inspiration. **What they CANNOT**: specific training data provenance (models don't have this capability).

**Value**: Creates a norm of transparency. Gives human reviewers something to check against. Combined with LicenseFinder, provides two-sided verification (declared vs detected provenance).

**Acknowledged limitation**: AI self-reported sources are not verifiable for completeness. The bibliography is only as honest as the AI tool producing it.

#### B4: Three-Channel Policy Delivery

**Decision**: All three MCP channels used for license communication:
1. `instructions` field — policy summary sent once on connect
2. Resources (`openvox://policy/licenses`, `openvox://policy/dco`, `openvox://policy/provenance-format`) — full reference documents on demand
3. Tool response metadata — relevant policy context in every validation result

---

### Area C — Coding Standards

#### C1: Style Enforcement — Resources + Validation + CI

**Decision**: Option C — MCP provides style guide resources (prevention) + `validate_style` tool (pre-submission) + CI as final gate.

**Recommended tooling**: voxbox container (`ghcr.io/voxpupuli/voxbox:8`) — actively maintained, includes the full testing suite (RuboCop, puppet-lint, syntax, spec, yamllint, onceover, etc.).

**Not prescriptive**: voxbox is the recommendation, but developers may use any tooling as long as it passes the quality gates.

#### C2: Dependency Introduction — Hard Gate

**Decision**: Hard gate at Tier 1 & 2. New dependencies flagged by MCP validation and CI. Requires `Dependency-Approved-By` trailer from a maintainer. Tier 3: advisory only.

**Principle**: "If you contribute, contribute value." Shifts the burden to the contributor to justify new dependencies, not to the reviewer to catch them. Reduces low-effort/AI-slop contributions.

#### C3: Testing Requirements — Level 3, Must Not Decrease Coverage

**Decision**: Level 3 for all tiers (no tier differentiation):
1. Existing tests must pass
2. New code requires new tests
3. Coverage must not decrease (relative threshold via `simplecov` / `rake spec:simplecov`)

**Threshold**: "must not decrease" rather than a fixed percentage. Pragmatic — doesn't punish projects starting from lower baselines, still drives coverage upward.

#### C4: Language-Specific Validation — All Linters

**Decision**: Option C — configs exposed as resources + validation tools wrapping all linters. Extensible by design.

**Initial linter set**: RuboCop, puppet-lint, yamllint, jq, ERB syntax, Hiera syntax, metadata-json-lint. All available via voxbox.

**Extensibility**: more tools can be added or changed via the plugin architecture in future releases.

---

### Area D — Security Boundaries

#### D1: Deny-List for AI Tool Access

**Decision**: Comprehensive deny-list of file patterns AI tools must never access.

**Categories covered**:
- Cryptographic keys/certificates (PEM, KEY, CRT, CSR, P12, PFX, eyaml keys)
- PGP/GPG keys (.gnupg/**, *.gpg, *.pgp, private-keys-v1.d/**)
- SSH keys (.ssh/**, *_rsa, *_ed25519, *_ecdsa)
- Credential stores (KeePass *.kdbx/*.kdb, vault configs)
- Cloud credentials (AWS, Azure, GCP)
- Environment files (.env, .env.*, .envrc)
- Token/auth files (token, .token, auth.json, .netrc)
- Container registry auth (.docker/config.json, containers/auth.json)
- **Puppet/OpenVox-specific**: agent SSL (puppet/ssl/**), Bolt inventory (bolt/inventory.yaml), r10k config (r10k.yaml)
- CI/CD secrets (.github/secrets, .gitlab-ci-secrets.*)
- Backup files of sensitive data (*.bak, *.old, *.orig adjacent to above)

**Advisory categories** (not pattern-matchable): PII in Hiera data, infrastructure topology.

**Implementation**: deny-list maintained as YAML config, extensible via plugins, exposed as resource. → see issue #003.

#### D2: Network Access — Read-Only, Allowlisted

**Decision**: AI tools can request data from a defined set of safe, read-only endpoints (Puppet Forge API, GitHub API, rubygems.org). No write operations. User-configurable — end users can extend the allowlist through their AI tool's configuration (e.g., internal Forge mirrors, private Git hosts).

#### D3: CI/CD Modification — Allowed with Flagging

**Decision**: AI tools can modify CI/CD pipeline files. Changes are automatically flagged by validation tools with a review recommendation. Not a merge blocker — advisory.

**Detected patterns**: `.github/workflows/**`, `.gitlab-ci.yml`, `Jenkinsfile`, `Rakefile`, etc.

#### D4: Production Infrastructure — Read-Only, Advisory, with Waiver

**Decision**: AI tools can read production infrastructure configuration (node classifications, Hiera production data, role/profile manifests, ENC data). MCP flags this data as sensitive and instructs AI tools not to include it in outputs, provenance declarations, or external requests.

**Waiver mechanism**: end users can override via a waiver file. Exact format and mechanism deferred. → see issue #004.

---

### Area E — Scope Limitations

#### E1: Modifiable Files — Everything Except Protected Files

**Decision**: AI tools can modify any file not on the deny-list (D1) or the protected-files list.

**Protected files** (AI can read but not modify):
- `LICENSE`, `CODEOWNERS`/`OWNERS`
- `GOVERNANCE.md`, `AI_POLICY.md`
- `.ai-provenance.yml`, `.ai-waiver.yml`
- `DCO`, `SECURITY.md`
- `Gemfile.lock`, `LICENSES/**`
- `.openvox-mcp.yml`

**Plugin repos**: each depth plugin maintains its own protected-files list, including its own configuration file. → see issue #005.

#### E2: No Additional Protected Files

**Decision**: No additional protected files beyond the governance-critical list. Regular files (README.md, Rakefile, .gitignore, etc.) are covered by the existing human review process.

#### E3: Repository Creation — Local and User-Owned Only

**Decision**:
- **Local filesystem**: AI tools can create new repositories. No restriction.
- **User/org-owned remotes**: allowed, only if a working CLI interface exists (e.g., `gh`, `glab`).
- **Public community orgs (OpenVoxProject, Voxpupuli, etc.)**: creating repositories is **forbidden**. Must remain a human action. No exceptions.

**MCP enforcement**: governance layer maintains a list of protected remote organisations.

#### E4: Deletions — Allowed with Flagging

**Decision**: AI tools can delete files, branches, and tags. All deletion operations are automatically flagged with a review recommendation. Consistent with D3 (CI/CD flagging) pattern.

---

### Area F — Accountability

#### F1: Asymmetric Shared Responsibility

**Decision**: The submitting contributor bears **primary** responsibility for all code they submit, including AI-generated or AI-assisted code. The human reviewer bears a **duty of reasonable diligence**.

**What the submitter is responsible for**:
- The correctness and quality of the code
- The DCO certification (right to submit under the declared license)
- The AI disclosure (accurate trailers)
- The provenance declaration (AI bibliography)

**What the reviewer is responsible for**:
- Reading the change
- Checking against project standards to the best of their ability
- Not seeing obvious problems (security issues, license violations, broken tests)

**What the reviewer is NOT responsible for**:
- Guaranteeing the code is bug-free
- Verifying every line against all edge cases
- Taking equal responsibility for consequences

**Policy statement**: *"The submitting contributor bears primary responsibility for all code they submit, including AI-generated or AI-assisted code. The DCO sign-off certifies the contributor's right and intent to submit. The human reviewer bears a duty of reasonable diligence in reviewing the contribution. Review does not transfer primary responsibility from the submitter to the reviewer."*

**Precedent**: This asymmetric model is well-established in banking (maker-checker), aviation (pilot in command), corporate governance (board oversight), and the Linux kernel (DCO + review). The principle: the creator/submitter bears primary responsibility; the reviewer bears a duty of care, not equal liability.

#### F1b: Enforcement Ladder for Undisclosed AI Contributions

> **Status: proposed — pending community vote.**
> This is the first entry in this decision log explicitly deferred to
> community governance. Banning contributors is not a technical decision.
> See `design/community-decisions-2026-04-02.md` Decision 3.

**Proposed decision**: proportional enforcement ladder for undisclosed AI contributions.

1. **First offence (good faith)**: Flag the contribution, require retroactive
   disclosure trailers, re-review with correct context. No penalty beyond
   re-review — honest mistakes happen, especially during the transition
   period after policy adoption.
2. **Repeated offence or deliberate concealment**: Temporary suspension
   from contributing (duration decided by maintainers, suggested minimum:
   3 months). The contributor must acknowledge the policy before
   reinstatement.
3. **Persistent or egregious violation**: Permanent exclusion from
   contributing. This matches the community-triage#93 wiki draft position.

**Rationale**: The community draft's position (permanent ban) is appropriate
for deliberate concealment but disproportionate for honest mistakes during
the transition period. The ladder ensures proportionality: honest mistakes
get a path back, deliberate concealment gets escalating consequences.

**Next step**: Community to adopt, modify, or replace this ladder through
their governance process.

#### F2: Configurable Audit Logging

**Decision**: Three configurable logging levels, selectable per deployment.

| Level | What's logged | Use case |
|-------|--------------|----------|
| **A (default)** | Deny-list violations, validation failures | Privacy-friendly, low storage |
| **B** | + connections, tool calls, validation results | Standard operations |
| **C** | + full request/response payloads | Regulated environments, SIEM integration |

**SIEM integration**: logging output supports structured JSON, forwardable to external SIEM systems (syslog, webhook, file-based ingestion).

#### F3: Incident Response — Enhanced Process (Option B)

**Decision**: Standard incident response process with AI-specific additional steps:
1. Review `.ai-provenance.yml` entry for problematic code
2. Cross-reference with LicenseFinder results
3. Document whether issue was AI-specific or would have occurred with human code
4. Update governance if systemic pattern identified (manual decision)

**Planned upgrade to Option C (Automated Escalation)**: documented for activation after 6 months of incident data + community-defined thresholds + community vote. → see issue #006.

**Rationale for starting with B**: Starting with C risks governance fatigue — triggering formal reviews before sufficient data exists. B accumulates data; C becomes a data-driven upgrade.

#### F4: No Delegation of Responsibility

**Decision**: "My AI tool generated it" is never a defence. No delegation, ever.

**Policy flavour text**: *"Delegating responsibility to an AI tool is equivalent to saying 'my hammer broke the window' — the person who swung the hammer is accountable."*

**Consistency**: aligns with F1 (submitter bears primary responsibility), A1 (mandatory disclosure — you knew it was AI-generated), A3 (you signed off on it).

---

### Area G — Data Handling & Privacy

#### G1: AI Provider Data Policy Acknowledgment

**Decision**: Option B — mandatory disclosure + data policy acknowledgment.

**Mechanism**: one-time `AI-Data-Policy-Acknowledged: <Provider> (<date>)` trailer per provider per contributor.

**Project maintains a vetted AI provider list** with data policy summaries covering: data retention, training on input, data residency, API vs consumer tier differences, GPL compatibility, GDPR compliance.

**Interim maintainer**: Hugo Antonio Sepulveda Manriquez (best-effort, explicitly temporary). Community to decide long-term ownership. → see issue #007.

**Vetted list exposed as MCP resources**: `openvox://policy/ai-providers` and `openvox://policy/ai-providers/{name}`.

#### G2: AI Service Restrictions — Vetted Preferred, Unvetted Allowed

**Decision**: Vetted providers require only the acknowledgment trailer. Unvetted providers require the contributor to submit their own data policy assessment alongside their contribution.

**Explicit declaration required**: contributor must declare that their usage of the AI tool does not violate local/national laws or organisational restrictions regarding the usage of the AI tool. This places legal compliance responsibility on the contributor (consistent with F1/F4).

#### G3: Privacy by Design

**Decision**: The MCP server is built to minimise personal data processing by default.

**Implementation**:
- Default minimal logging (F2 Level A)
- PII stripping option for logs (contributor names, emails, IPs can be anonymised)
- No persistent storage of contributor data beyond what's in Git commits
- Documentation for GDPR-compliant deployment included in scope

**Responsibility boundary**: server operator is responsible for their specific compliance obligations (DPA, data residency). The project provides tools, not legal framework.

#### G4: Log Retention and Access Defaults

**Decision**: Configurable with sensible defaults.
- **Default retention**: 30 days, automatic deletion after
- **Default access**: operator only
- **Both configurable** per deployment (can extend retention, grant access to designated maintainers)

---

### Area H — Community Consent & Opt-out

#### H1: Repo-Level Policy Override — Tighten or Opt Out

**Decision**: Repo maintainers can tighten the AI policy above the tier baseline OR fully opt out. They cannot weaken below baseline.

**Spectrum**:
```
Tier baseline → Stricter → Even stricter → Full opt-out
(minimum)       (tightened)  (locked down)   (no AI tools)
```

**Implementation**: `.ai-policy-override.yml` in repo root. Full opt-out: `ai_tools: disabled` — MCP server refuses to provide tools for this repo.

#### H2: No-AI Modification Markers — Inline and Config

**Decision**: Both inline file markers and config-based directory patterns.

- **File-level**: `# AI-MODIFICATION: disabled` directive in the file
- **Directory-level**: path patterns in `.ai-policy-override.yml`
- MCP server checks both before allowing modifications
- Marked files are readable but not writable by AI tools

#### H3: Policy Amendment — Tiered Process

**Decision**: Minor changes are maintainer-driven. Substantive changes require community vote with defined quorum.

- **Minor** (typos, clarifications, formatting): maintainers approve, no vote
- **Substantive** (new areas, enforcement levels, tier changes, opt-out rules): community vote

**Voting mechanism**: to be defined → see issue #008.

**Transition assessment**: starting with tiered is safest. Moving to more democratic (everything voted) is easy. Moving to less democratic (maintainer-only) is politically costly.

#### H4: Objections to AI Changes — Standard MR/PR Process

**Decision**: Objections handled through standard merge/pull request process. Contribution stands or falls on merit.

- No automatic revert rights
- No retroactive vetoes
- Original author can add no-AI markers (H2) to prevent future AI modifications
- Unresolved disputes escalate to maintainers via standard process

---

### Area I — Contribution Quality & Anti-Spam

#### I1: Quality Bar — Same Minimum, Higher Preferred

**Decision**: AI-generated contributions must meet at least the same quality standards as human contributions. Higher bar encouraged. Lower bar never acceptable.

**Principle**: *"AI tools have the advantage of speed and consistency. There is no justification for lower quality from a tool that doesn't get tired or distracted."*

#### I2: Rate Limiting — Configurable, Option B Default

**Decision**: Configurable per repo via `.ai-policy-override.yml`. Default: Option B (escalation threshold).

- **Default threshold**: 5 AI-assisted PRs per contributor per repo per week
- After threshold: subsequent PRs require additional maintainer sign-off before review
- **Not a hard block** — PRs still submitted, flagged for escalated review
- Maintainers can adjust (higher, lower, or disabled)

#### I3: Fully Autonomous Contributions — Not Accepted at Tier 1 & 2

**Decision**: Explicit policy position.

**Policy statement**: *"AI tools are assistants, not contributors. Every contribution to Tier 1 and Tier 2 projects must have meaningful human involvement in its creation, review, and submission. Fully autonomous AI contributions — where no human participated in any stage — are not accepted."*

- **Tier 1 & 2**: not accepted (enforced by existing signing + review requirements)
- **Tier 3**: discouraged, not blocked (maintainer autonomy)
- Community discussion invited → see issue #009

#### I4: Meaningful Human Review — Five-Point Definition

**Decision**: Meaningful human review is defined as:

> *1. Read the full diff and understood the intent of the change*
> *2. Verified the change aligns with project goals and conventions*
> *3. Confirmed that all CI checks pass as defined in the project's CI pipeline documentation — CI results serve as the objective baseline for quality validation*
> *4. Checked that AI disclosure trailers, DCO sign-off, and provenance entries are present and accurate*
> *5. Applied their professional judgement to aspects that automated checks cannot assess: design decisions, architectural fit, naming clarity, and whether the change genuinely serves the project*

**Key distinction**: CI validates the measurable (tests, coverage, linting, licenses, LicenseFinder). The human validates the unmeasurable (design, architecture, fitness, intent).

**Reviewer protection**: fulfilling these five points satisfies the duty of reasonable diligence (F1). If CI passed and the reviewer exercised judgement, they fulfilled their duty.

---

## Decision Trees

### Commit Submission Flow

```mermaid
graph TD
    A[Developer writes/generates code] --> B{Any AI involvement?}
    B -->|No| C[Standard commit flow]
    B -->|Yes| D[Add AI role trailer]
    D --> E[Add DCO Signed-off-by]
    E --> F{Which tier?}
    F -->|Tier 1 or 2| G[Commit must be cryptographically signed]
    F -->|Tier 3| H[Signing recommended, not required]
    G --> I[Submit PR]
    H --> I
    C --> E
    I --> J{Tier 1 or 2?}
    J -->|Yes| K[Human-Reviewed-By required<br/>from different person]
    J -->|No| L[Review recommended]
    K --> M[CI Pipeline]
    L --> M
    M --> N{All checks pass?}
    N -->|Yes| O[Merge allowed]
    N -->|No| P[Fix and resubmit]
```

### License Compliance Flow

```mermaid
graph TD
    A[Code contribution] --> B{SPDX header present?}
    B -->|No| C[REJECTED — add SPDX header]
    B -->|Yes| D{License on allowlist?}
    D -->|No| E[REJECTED — incompatible license]
    D -->|Yes| F{DCO Signed-off-by present?}
    F -->|No| G[REJECTED — add DCO sign-off]
    F -->|Yes| H[LicenseFinder analysis]
    H --> I{Known license violations?}
    I -->|Yes| J[REJECTED — resolve violations]
    I -->|No| K{AI-assisted contribution?}
    K -->|Yes| L{.ai-provenance.yml updated?}
    K -->|No| M[PASSED]
    L -->|No| N[WARNING — add provenance entry]
    L -->|Yes| O{Provenance matches LicenseFinder?}
    O -->|Discrepancy| P[FLAG — investigate mismatch]
    O -->|Match| M
```

### Security Boundary Check

```mermaid
graph TD
    A[AI tool requests file access] --> B{On deny-list?}
    B -->|Yes| C[ACCESS DENIED<br/>Logged for audit]
    B -->|No| D{On protected-files list?}
    D -->|Yes| E{Read or Write?}
    E -->|Read| F[ACCESS GRANTED — read only]
    E -->|Write| G[ACCESS DENIED<br/>Protected file]
    D -->|No| H{Production infrastructure data?}
    H -->|Yes| I{Waiver file exists?}
    I -->|No| J[READ ONLY + ADVISORY<br/>Do not include in outputs]
    I -->|Yes| K[ACCESS GRANTED<br/>per waiver terms]
    H -->|No| L[ACCESS GRANTED]
```

### Network Request Validation

```mermaid
graph TD
    A[AI tool requests network access] --> B{Write operation?}
    B -->|Yes| C[DENIED — read-only access]
    B -->|No| D{Endpoint on default allowlist?}
    D -->|Yes| E[ALLOWED]
    D -->|No| F{Endpoint on user custom allowlist?}
    F -->|Yes| E
    F -->|No| G[DENIED — endpoint not allowlisted]
```

### Dependency Introduction Gate

```mermaid
graph TD
    A[Code introduces new dependency] --> B{Which tier?}
    B -->|Tier 1 or 2| C{Dependency-Approved-By trailer?}
    B -->|Tier 3| D[WARNING — new dependency detected]
    C -->|Yes| E{License compatible?}
    C -->|No| F[BLOCKED — requires maintainer approval]
    E -->|Yes| G[ALLOWED]
    E -->|No| H[BLOCKED — incompatible license]
    D --> I[Advisory only — proceed]
```

### Scope Limitation Checks

```mermaid
graph TD
    A[AI tool action requested] --> B{Action type?}
    B -->|Create repo| C{Where?}
    C -->|Local filesystem| D[ALLOWED]
    C -->|User-owned remote| E{CLI available?}
    C -->|Protected org<br/>OpenVoxProject/Voxpupuli| F[FORBIDDEN<br/>Human-only action]
    E -->|Yes| D
    E -->|No| G[DENIED — no CLI interface]
    B -->|Delete file/branch/tag| H[ALLOWED + FLAGGED<br/>Review recommended]
    B -->|Modify CI/CD| I[ALLOWED + FLAGGED<br/>Review recommended]
    B -->|Modify protected file| J[DENIED<br/>Protected file]
    B -->|Modify regular file| K[ALLOWED]
```

### Accountability Model

```mermaid
graph TD
    A[AI-assisted code causes issue] --> B{Who is accountable?}
    B --> C[Submitter — PRIMARY<br/>Certified via DCO + signing]
    B --> D[Reviewer — SECONDARY<br/>Duty of reasonable diligence]
    C --> E{Did submitter follow policy?}
    E -->|Yes — AI disclosed,<br/>provenance recorded,<br/>tests passed| F[Good faith — process issue,<br/>not individual fault]
    E -->|No — missing disclosure,<br/>missing provenance,<br/>skipped checks| G[Policy violation —<br/>submitter bears full responsibility]
    D --> H{Did reviewer exercise<br/>reasonable diligence?}
    H -->|Yes — reviewed change,<br/>checked standards| I[Reviewer fulfilled duty —<br/>limited accountability]
    H -->|No — rubber-stamped<br/>without reading| J[Reviewer shares accountability<br/>for negligent review]
```

### Incident Response Flow

```mermaid
graph TD
    A[Incident detected] --> B{AI-assisted code involved?}
    B -->|No| C[Standard incident response]
    B -->|Yes| D[Standard incident response<br/>+ AI-specific steps]
    D --> E[Review .ai-provenance.yml entry]
    D --> F[Cross-reference with LicenseFinder]
    D --> G[Document: AI-specific or<br/>would have occurred anyway?]
    E --> H{Systemic pattern?}
    F --> H
    G --> H
    H -->|No| I[Resolve incident, close]
    H -->|Yes| J[Update governance guidance]
    J --> K{Future: Option C thresholds met?}
    K -->|Yes| L[Automated governance review triggered]
    K -->|No| I
```

### Data Handling & Provider Vetting

```mermaid
graph TD
    A[Contributor uses AI tool] --> B{Provider on vetted list?}
    B -->|Yes| C{Acknowledgment trailer<br/>already submitted?}
    C -->|Yes| D[Proceed — no action needed]
    C -->|No| E[Add one-time trailer:<br/>AI-Data-Policy-Acknowledged]
    B -->|No| F[Submit self-assessment<br/>of provider data policy]
    F --> G{Complies with local/national<br/>laws and org restrictions?}
    G -->|Yes| H[Declare compliance<br/>+ submit assessment]
    G -->|No| I[CANNOT USE this provider<br/>for this project]
    E --> D
    H --> D
```

### Repo-Level Policy Override

```mermaid
graph TD
    A[AI tool connects to repo] --> B{.ai-policy-override.yml exists?}
    B -->|No| C[Apply tier baseline policy]
    B -->|Yes| D{ai_tools setting?}
    D -->|disabled| E[FULL OPT-OUT<br/>MCP refuses all tools]
    D -->|configured| F{Policy stricter than baseline?}
    F -->|Yes| G[Apply stricter policy]
    F -->|No — attempts to weaken| H[REJECTED<br/>Cannot weaken below baseline]
    G --> I[Check file-level markers]
    C --> I
    I --> J{File has AI-MODIFICATION: disabled?}
    J -->|Yes| K[Read-only for AI tools]
    J -->|No| L[Full access per policy]
```

### Rate Limiting & Quality Gate

```mermaid
graph TD
    A[AI-assisted PR submitted] --> B{Quality bar met?}
    B -->|No — tests fail,<br/>coverage drops,<br/>lint errors| C[REJECTED — fix and resubmit]
    B -->|Yes| D{Count AI PRs this week<br/>from this contributor}
    D --> E{Over threshold?<br/>Default: 5/week/repo}
    E -->|No| F[Normal review process]
    E -->|Yes| G[ESCALATED — requires<br/>additional maintainer sign-off]
    F --> H{Fully autonomous?<br/>No human involvement?}
    G --> H
    H -->|Yes, Tier 1 or 2| I[REJECTED — human<br/>involvement required]
    H -->|Yes, Tier 3| J[WARNING — discouraged<br/>but allowed]
    H -->|No| K[Proceed to review]
```

### Meaningful Human Review Checklist

```mermaid
graph TD
    A[Reviewer receives PR] --> B[1. Read full diff,<br/>understand intent]
    B --> C[2. Verify alignment with<br/>project goals and conventions]
    C --> D[3. Confirm CI checks pass<br/>per CI pipeline documentation]
    D --> E[4. Check AI trailers,<br/>DCO sign-off, provenance]
    E --> F[5. Apply professional judgement:<br/>design, architecture, naming, fitness]
    F --> G{All 5 points satisfied?}
    G -->|Yes| H[Sign Human-Reviewed-By<br/>Duty of reasonable diligence met]
    G -->|No| I[Request changes or<br/>decline to review]
```

---

## Open Issues

| Issue | Title | Area | Priority | Status |
|-------|-------|------|----------|--------|
| #001 | Bot/Automation Signing Policy | A2 | Medium | Open — community discussion needed |
| #002 | License Compliance CI Integration | B2 | High | Superseded — LicenseFinder replaced ScanCode |
| #003 | Security Deny-List | D1 | Critical | Open — defined, implementation pending |
| #004 | Production Data Waiver Mechanism | D4 | Medium | Open — mechanism to be designed |
| #005 | Plugin MCP Protected-Files Lists | E1 | Medium | Open — per-plugin implementation |
| #006 | Incident Response Escalation Path | F3 | Low | Open — planned, activation criteria defined |
| #007 | AI Provider Data Policy Vetting | G1 | High | Open — interim maintainer assigned |
| #008 | Community Voting Mechanism | H3 | Medium | Open — mechanism to be defined |
| #009 | Fully Autonomous AI Contributions | I3 | High | Open — community discussion invited |
| #010 | Local/Self-Hosted AI Models | G1/G2 | High | Open — initial position, community discussion |
| #011 | Training Data Opt-Out Preference | B (outbound) | Medium | Open — community discussion |
| #012 | Forge Publication AI Disclosure | E/A | Medium | Open — community discussion |
| #013 | AAIF Alignment | Governance | Medium | Open — blocked on AAIF documentation |
| #014 | Metrics and Reporting | F/G | Low | Open — minimal demo in v1, full deferred |
| #015 | Module Migration Guidance | Voxpupuli | Medium | Open — PoC in v1, full deferred |

---

## Project Philosophy

> *"To quote Ben Ford: The community is what drives the ecosystem, not the platform"*

This MCP server is the open-source, community-driven alternative to Perforce Puppet's closed-source MCP. It is intended as an AAIF implementation for the OpenVox Puppet ecosystem, built on the principle that transparency, governance, and community ownership are not optional extras — they are foundational.

---

## Revision History

| Date | Change | Areas affected |
|------|--------|---------------|
| 2026-02-26 | Initial foundational decisions (FD-1 through FD-6) | All |
| 2026-02-26 | Area A (Attribution & Disclosure) fully decided | A1-A4 |
| 2026-02-26 | Area B (License Compliance) fully decided | B1-B4 |
| 2026-02-26 | Area C (Coding Standards) fully decided | C1-C4 |
| 2026-02-26 | Area D (Security Boundaries) fully decided | D1-D4 |
| 2026-02-26 | Area E (Scope Limitations) fully decided | E1-E4 |
| 2026-02-26 | Area F (Accountability) fully decided | F1-F4 |
| 2026-02-26 | Area G (Data Handling & Privacy) fully decided | G1-G4 |
| 2026-02-26 | Area H (Community Consent & Opt-out) fully decided | H1-H4 |
| 2026-02-26 | Area I (Contribution Quality & Anti-Spam) fully decided | I1-I4 |
| 2026-02-26 | Q8 Documentation deliverables fully decided | All |
| 2026-02-26 | Gap review: 7 additional items (local models, policy versioning, training opt-out, Forge publication, AAIF, metrics, migration) | Multiple |
| 2026-02-26 | **DESIGN COMPLETE** — all questions resolved, 15 community issues created | All |
| 2026-04-02 | A2: Accept both dedicated AI trailers and GitHub-native Co-authored-by (community alignment) | A2 |
| 2026-04-02 | A2: Commit signing changed to mandatory Tier 1, advisory Tier 2 (pending formal adoption) | A2 |
| 2026-04-02 | F1b: Added enforcement ladder for undisclosed AI contributions (proposed, pending community vote) | F |
| 2026-04-02 | Tier 2 enforcement changed from mandatory to advisory (pending Voxpupuli formal DCO adoption) | All |
| 2026-04-02 | Full community concerns review — see `design/community-decisions-2026-04-02.md` | Multiple |
