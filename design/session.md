# OpenVox Puppet MCP Server — Design Session

**Status**: CORE IMPLEMENTATION COMPLETE — v0.1.0 ready
**Date started**: 2026-02-26
**Working directory**: /home/hugo/git/Community/OpenVoxProject

---

## Implementation Status

### Core MCP Server — COMPLETE

| Component | Status | Notes |
|-----------|--------|-------|
| `lib/openvox_mcp.rb` | ✅ Done | Main entry point, module definition, error classes |
| `lib/openvox_mcp/version.rb` | ✅ Done | v0.1.0 |
| `lib/openvox_mcp/configuration.rb` | ✅ Done | Configuration management, file loading |
| `lib/openvox_mcp/tier.rb` | ✅ Done | Tier 1/2/3 classification |
| `lib/openvox_mcp/trailers.rb` | ✅ Done | AI disclosure trailer parsing/generation |
| `lib/openvox_mcp/policy.rb` | ✅ Done | All 9 areas (A-I), instructions summary |
| `lib/openvox_mcp/deny_list.rb` | ✅ Done | Security deny-list patterns |
| `lib/openvox_mcp/protected_files.rb` | ✅ Done | Protected files list |
| `lib/openvox_mcp/provenance.rb` | ✅ Done | AI provenance tracking |
| `lib/openvox_mcp/governance.rb` | ✅ Done | Tool/resource/prompt registration |
| `lib/openvox_mcp/tools/*.rb` | ✅ Done | 8 governance tools implemented |
| `lib/openvox_mcp/resources.rb` | ✅ Done | 8 policy resources at openvox://policy/* |
| `lib/openvox_mcp/prompts.rb` | ✅ Done | Commit message prompt template |
| `lib/openvox_mcp/server.rb` | ✅ Done | Server builder, both transports |
| `lib/openvox_mcp/plugins.rb` | ✅ Done | Plugin architecture |
| `bin/openvox-mcp-stdio` | ✅ Done | stdio transport entry point |
| `bin/openvox-mcp-server` | ✅ Done | HTTP transport entry point |

### Tools Implemented (8)

| Tool | Description |
|------|-------------|
| `validate_commit` | Validate commit message for AI policy compliance |
| `check_disclosure` | Check AI disclosure trailers |
| `check_file_access` | Check if file can be accessed/modified |
| `get_policy` | Get AI policy information |
| `get_tier` | Determine tier classification |
| `format_trailer` | Generate properly formatted AI disclosure trailer |
| `validate_license` | Check license SPDX identifier |
| `record_provenance` | Record AI provenance information |

### Resources Implemented (8)

| URI | Description |
|-----|-------------|
| `openvox://policy/summary` | AI policy summary (instructions field) |
| `openvox://policy/full` | Complete policy (all 9 areas) |
| `openvox://policy/licenses` | License allowlist |
| `openvox://policy/dco` | DCO v1.1 text |
| `openvox://policy/provenance-format` | Provenance file spec |
| `openvox://policy/trailers` | Trailer reference |
| `openvox://policy/deny-list` | Security deny-list |
| `openvox://policy/protected-files` | Protected files list |

### Test Coverage

- 74 specs, all passing
- Covers: Tier, Trailers, DenyList, ProtectedFiles, Policy, Tools

### Verified MCP Protocol

- `ping` — works
- `tools/list` — returns 8 tools
- `resources/list` — returns 8 resources
- `tools/call` — validated with `validate_license`

---

## Intent

Create an MCP (Model Context Protocol) server for OpenVox Puppet and its ecosystem projects. The server should:

- Assist AI tools in working correctly with OpenVox and Voxpupuli codebases
- Enforce AI governance, transparency, and legal protection
- Be usable by multiple AI tools (Claude, GPT, Gemini, Mistral, etc.)
- Be licensed under GPL-3.0-only

### Core projects in scope

- openvox-puppet (openvox, openvox-agent)
- openvox-server
- openvoxdb, openvoxdb-cli
- openbolt
- container-openbolt, container-openvoxagent, container-openvoxdb, container-openvoxserver
- hiera, hiera-eyaml
- openvox-docs
- openvox-helm-chart
- openvoxserver-ca
- Plus ~80 other repos in OpenVoxProject
- Voxpupuli ecosystem (379 repos locally available)

---

## Decisions Made

### 1. Governance — TIGHT COUPLING (decided)

Governance is embedded directly in the MCP server, not a separate artifact.

**Rationale (user's position)**: Governance must be the same for every AI tool and cannot be optional. The MCP server guarantees delivery.

**Agreed design — three-layer system**:

1. **Declaration layer** — governance resources served to every client on connection (via MCP `instructions` field and resources)
2. **Integration layer** — tools include policy context in every response (structured metadata)
3. **Enforcement layer** — validation tools that check compliance (linting, PR checks, license scanning)

**Important caveat acknowledged**: MCP cannot *force* model compliance. It guarantees delivery and creates audit trails. Real enforcement happens at gate points (PR validation, CI checks). The governance is "baked in" — you can't use the tools without the policy being part of the interaction.

### 2. Implementation Language — RUBY (decided)

- Ruby is the main language of the OpenVox/Puppet ecosystem
- Clojure is being migrated away from (see: https://github.com/voxpupuli/community-triage/issues/83)
- Go is used selectively (e.g., gorge/forge) but is not primary
- MCP Ruby SDK v0.7.1 is production-ready, minimal dependencies (just `json-schema` gem)
- SDK license (Apache 2.0) is compatible with GPL-3.0-only (one-directional)

### 3. Transport — BOTH stdio AND HTTP (decided)

Both transports implemented from day one, sharing the same server logic.

**Priority order**:
1. **HTTP (Streamable HTTP) as primary** — this is what external AI tools (GPT, Gemini, Mistral) will use. Gets authentication, session management, and documentation attention first.
2. **stdio as convenience** — for local development with Claude Code and similar IDE tools.

**Entry points**:
```
bin/openvox-mcp-stdio    # StdioTransport
bin/openvox-mcp-server   # StreamableHTTPTransport (Rack/Puma)
```

No code duplication — same MCP::Server instance, different transport wiring.

### 4. Tool Surface — DEPTH FIRST (decided)

**First release includes 5 of 6 proposed categories**:
1. Project metadata (discovery)
2. Coding conventions (style guides, contribution rules)
3. Governance (AI policy, license requirements)
4. Validation (enforcement — commit checks, license headers)
5. Voxpupuli integration (module standards, migration)

**Deferred**: Cross-project navigation (dependency graphs, related projects) — will come later.

**Approach**: Depth over breadth. Deep knowledge of core projects with security, reliability, and robustness prioritized.

### 5. Voxpupuli Relationship — PEER MODEL (decided)

- Voxpupuli treated as a **peer** ecosystem, not a downstream consumer
- The MCP server does not claim authority over Voxpupuli's governance
- This model is the diplomatically safest starting position
- **Cost to change later**: Low — mostly documentation and resource text changes, not architectural rework. The namespace separation (openvox/ vs voxpupuli/) means tool implementations stay unchanged.
- **User's position**: This model should be "voted upon" by the community. Starting with peer is a respectful default.

### 6. Architecture — PLUGIN PATTERN (decided)

**Single MCP server with internal plugin architecture** (not multiple independent servers).

**Rationale**: Governance cannot be bypassed. With multiple independent servers (Pattern 1), users could connect to depth plugins without the governance core. With a single server and plugins (Pattern 2), the governance layer is always loaded — you can't use any depth tool without it.

**Structure**:
```
openvox-mcp              (core gem — governance + project metadata, always loaded)
openvox-mcp-puppet       (plugin gem — puppet-specific deep tools)
openvox-mcp-server       (plugin gem — server-specific deep tools)
openvox-mcp-modules      (plugin gem — Voxpupuli module development)
...                      (more plugins added incrementally)
```

**Plugin loading mechanism**: Ruby gem discovery. Depth plugins register their tools on the shared MCP::Server instance. Core governance is always present.

```ruby
server = MCP::Server.new(name: "openvox-mcp")
OpenvoxMCP::Governance.register(server)   # always loaded
OpenvoxMCP::Puppet.register(server)       if available?(:puppet)
OpenvoxMCP::Server.register(server)       if available?(:server)
OpenvoxMCP::Modules.register(server)      if available?(:modules)
```

---

## Open Questions (still under discussion)

### 7. AI Policy — NINE AREAS (decided, details in progress)

All nine areas included in first release. Each area has sub-questions to resolve.
Order is final — this is the order they appear in the policy document.

| Area | Topic | Status |
|------|-------|--------|
| A | Attribution & Disclosure | **DONE** |
| B | License Compliance | **DONE** |
| C | Coding Standards | **DONE** |
| D | Security Boundaries | **DONE** |
| E | Scope Limitations | **DONE** |
| F | Accountability | **DONE** |
| G | Data Handling & Privacy | **DONE** |
| H | Community Consent & Opt-out | **DONE** |
| I | Contribution Quality & Anti-Spam | **DONE** |

#### Area A — Attribution & Disclosure (DECIDED)

- **A1: Mandatory disclosure, no exceptions.** Every commit/PR involving any AI assistance must disclose it.
- **A2: Standardized AI role trailers (Option 3).** Well-documented list of valid trailers:
  - `AI-Co-Author:` — AI and human wrote code together
  - `AI-Assisted-By:` — AI provided suggestions, completions, or guidance
  - `AI-Reviewed-By:` — AI reviewed human-written code
  - `AI-Generated-By:` — AI generated the code with human oversight
  - Format: `<Trailer>: <Model Name> <Version> (<Provider>) <email>`
  - Example: `AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>`
- **A2 (signing):** Commit signing mandatory on Tier 1 (core) and Tier 2 (Voxpupuli), optional on Tier 3 (self-hosted). Any Git-supported method (GPG, SSH, X.509). Accepted signers: human developers, organisations. Bot/automation deferred → issue #001.
- **A3: Mandatory human review at Tier 1 & 2.** Requires signed `Human-Reviewed-By` trailer from a different person than the commit author. Tier 3: advisory only. Acknowledged: enforcement proves approval, not that reviewer read every line.
- **A4: No threshold.** Any AI involvement, no matter how trivial, requires disclosure. Tooling (automated/templated commit messages) makes this effortless.

#### Area B — License Compliance (DECIDED)

- **B1: DCO + SPDX + license allowlist.** DCO v1.1 adopted. SPDX headers required on every file. License allowlist maintained in `LICENSES/` directory (preferred: GPL-3.0-only; accepted: MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC, CC0-1.0, MPL-2.0, LGPL-3.0-only). Rejected licenses documented explicitly (BSL-1.1, SSPL-1.0, GPL-2.0-only, proprietary).
- **B2: Four-layer enforcement.** (1) MCP instructions to AI tools, (2) MCP `validate_license_compliance` tool with LicenseFinder, (3) mandatory human review at Tier 1 & 2, (4) mandatory LicenseFinder in CI as merge gate. Full instruction manual in scope. → see issue #002.
- **B3: Cautious + AI provenance bibliography.** Per-project `.ai-provenance.yml` in repo root. Entries linked to specific commits and line numbers. AI tools declare sources (library_api, project_code, documentation, pattern, external_source). Cross-referenced with LicenseFinder at validation. MCP provides `record_provenance` tool. Acknowledged: AI self-reported sources not verifiable for completeness.
- **B4: All three MCP channels.** (1) `instructions` field — policy summary on connect, (2) resources — full allowlist, DCO text, provenance format spec via `openvox://policy/*` URIs, (3) tool response metadata — policy context in every validation result.

#### Area C — Coding Standards (DECIDED)

- **C1: Option C — resources + validation + CI.** MCP provides style guide resources (prevention), `validate_style` tool (pre-submission), CI as final gate. Recommended tooling: voxbox container (`ghcr.io/voxpupuli/voxbox:8`). Not prescriptive — developers may use any tooling that passes quality gates.
- **C2: Hard gate at Tier 1 & 2.** New dependencies flagged by MCP validation and CI. Requires `Dependency-Approved-By` trailer. Tier 3: advisory only. Principle: "if you contribute, contribute value."
- **C3: Level 3 for all tiers.** Existing tests must pass, new code requires new tests, coverage must not decrease. Coverage via `simplecov` (`rake spec:simplecov`). Threshold: "must not decrease" (relative, not absolute).
- **C4: Option C — configs as resources + validation tools for all linters.** Initial set: RuboCop, puppet-lint, yamllint, jq, ERB syntax, Hiera syntax, metadata-json-lint. Extensible — more tools can be added or changed via plugin architecture.

#### Area D — Security Boundaries (DECIDED)

- **D1: Deny-list approach.** Comprehensive deny-list of file patterns AI tools must never access. Covers: cryptographic keys/certs, PGP/GPG keys, SSH keys, credential stores (KeePass, vault), cloud credentials, env files, container registry auth, Puppet/OpenVox-specific (agent SSL, bolt inventory, r10k config), CI/CD secrets, backups of sensitive files. Advisory categories for PII and infrastructure topology. Deny-list maintained as YAML config, extensible via plugins. → see issue #003.
- **D2: Read-only, allowlisted endpoints.** Default allowlist of safe, read-only endpoints (Forge, GitHub API, rubygems.org). No write operations. User-configurable via AI tool configuration to add internal mirrors, private hosts.
- **D3: Allowed, with flagging.** AI tools can modify CI/CD files. Changes automatically flagged by validation tools with review recommendation. Not a merge blocker — advisory.
- **D4: Read-only, advisory, with waiver.** AI tools can read production infrastructure config. MCP flags as sensitive, instructs AI not to include in outputs/external requests. End users can override via a waiver file. Waiver mechanism design deferred. → see issue #004.

#### Area E — Scope Limitations (DECIDED)

- **E1: Everything except protected files.** AI tools can modify any file not on the deny-list (D1) or protected-files list. Protected files (read-only for AI): `LICENSE`, `CODEOWNERS`/`OWNERS`, `GOVERNANCE.md`, `AI_POLICY.md`, `.ai-provenance.yml`, `.ai-waiver.yml`, `DCO`, `SECURITY.md`, `Gemfile.lock`, `LICENSES/**`, `.openvox-mcp.yml`. Plugin repos maintain their own additional protected-files lists. → see issue #005.
- **E2: No additional protected files** beyond the governance-critical list. Regular files covered by human review.
- **E3: Local and user-owned remotes allowed.** AI tools can create repos locally and on user/org-owned remotes (if CLI exists). Creating repos on public community orgs (OpenVoxProject, Voxpupuli, etc.) is **forbidden** — human-only action. MCP maintains a protected-orgs list.
- **E4: All deletions allowed, with flagging.** Files, branches, tags — all can be deleted by AI tools. All deletions automatically flagged with review recommendation. Consistent with D3 pattern.

#### Area F — Accountability (DECIDED)

- **F1: Asymmetric shared responsibility.** Submitter bears primary responsibility (certified via DCO + signing). Reviewer bears duty of reasonable diligence. Review does not transfer primary responsibility. Well-precedented in banking (maker-checker), aviation (pilot in command), Linux kernel.
- **F2: Configurable logging.** Three levels: A (minimal — deny-list violations + validation failures, **default**), B (standard — connections + tool calls + validation), C (comprehensive — full payloads). SIEM integration supported via structured JSON output. Selectable per deployment.
- **F3: Option B (Enhanced process).** Standard incident response + AI-specific artifact review (provenance, LicenseFinder cross-reference, pattern identification). Option C (automated escalation) documented as planned upgrade — activation after 6 months of data + community-defined thresholds + community vote. → see issue #006.
- **F4: No delegation, ever.** "My AI tool generated it" is not a defence. Policy flavour text: *"Delegating responsibility to an AI tool is equivalent to saying 'my hammer broke the window' — the person who swung the hammer is accountable."*

#### Area G — Data Handling & Privacy (DECIDED)

- **G1: Option B — Mandatory disclosure + data policy acknowledgment.** One-time `AI-Data-Policy-Acknowledged` trailer per provider per contributor. Project maintains vetted AI provider list (interim maintainer: Hugo Antonio Sepulveda Manriquez, best-effort). Community to decide long-term ownership. → see issue #007.
- **G2: Vetted preferred, unvetted allowed with self-assessment.** Unvetted providers require contributor-submitted data policy assessment. Explicit declaration required that usage does not violate local/national laws or organisational restrictions.
- **G3: Privacy by design.** MCP server minimises personal data processing. Default minimal logging, PII stripping option, no persistent storage beyond Git. GDPR-compliant deployment documentation in scope. Operator responsible for their compliance obligations.
- **G4: Configurable with sensible defaults.** Retention: 30 days default. Access: operator only default. Both configurable per deployment.

#### Area H — Community Consent & Opt-out (DECIDED)

- **H1: Option B + full opt-out.** Maintainers can tighten policy above tier baseline or fully opt out (`ai_tools: disabled`). Cannot weaken below baseline. Configured via `.ai-policy-override.yml`.
- **H2: Both inline and config markers.** File-level: `# AI-MODIFICATION: disabled` directive. Directory-level: path patterns in `.ai-policy-override.yml`. Files are readable but not writable by AI tools.
- **H3: Tiered amendment process.** Minor changes: maintainer-driven. Substantive changes: community vote with quorum. Voting mechanism to be defined. → see issue #008.
- **H4: Discussion + resolution via MR/PR.** No automatic revert rights. Contribution stands or falls on merit through normal review. Original author can add no-AI markers prospectively. Unresolved disputes escalate to maintainers.

#### Area I — Contribution Quality & Anti-Spam (DECIDED)

- **I1: Same bar minimum, higher preferred.** AI-generated contributions must meet at least the same standards as human contributions. Higher bar encouraged. Lower bar never acceptable. Principle: AI tools have the advantage of speed and consistency — no justification for lower quality.
- **I2: Configurable per repo, Option B default.** Default threshold: 5 AI-assisted PRs per contributor per repo per week. After 5, subsequent PRs require additional maintainer sign-off. Not a hard block — flagged for escalated review. Configurable via `.ai-policy-override.yml`.
- **I3: Explicitly not accepted at Tier 1 & 2.** Policy statement: "AI tools are assistants, not contributors. Every contribution must have meaningful human involvement." Tier 3: discouraged, not blocked. Community discussion invited. → see issue #009.
- **I4: Meaningful human review defined.** Five-point definition: (1) read and understood the diff, (2) verified alignment with project goals, (3) confirmed CI checks pass per project CI documentation — CI is the objective baseline, (4) checked AI trailers, DCO, and provenance entries, (5) applied professional judgement to unmeasurable aspects (design, architecture, naming, fitness). Fulfilling these five points satisfies duty of reasonable diligence (F1).

### 8. Documentation Deliverables (DECIDED)

All 18 documents ship in v1. No deferral. Full picture for community decision-making.

#### Root documents (9):

| Document | Purpose |
|----------|---------|
| `README.md` | What/why/quick start/tools/plugins/config/license/authors. Expanded detail per section explaining impact. |
| `LICENSE` | GPL-3.0-only full text |
| `CONTRIBUTING.md` | 9 sections: welcome, before you start, environment setup, contribution workflow, AI tools section, code standards, PR process, dependencies, governance |
| `AI_POLICY.md` | Full AI governance policy (9 areas A-I). Plain language, formal structure, numbered sections. Each area: rule, rationale, examples, enforcement. Direct tone, engineers for engineers. |
| `GOVERNANCE.md` | Maintainers, decision-making, tiered amendment process, Voxpupuli peer relationship |
| `SECURITY.md` | Security policy, vulnerability reporting |
| `DCO` | Developer Certificate of Origin v1.1 full text |
| `AUTHORS` | Project authors and contributors |
| `LICENSES/` | Allowlist directory: preferred/, accepted/, rejected/ |

#### docs/ directory (9):

| Document | Purpose | Detail level |
|----------|---------|-------------|
| `docs/architecture.md` | Technical architecture: overview for operators + deep dive for contributors (class structure, data flow, plugin dev guide) | High |
| `docs/ai-providers.md` | Human-readable vetted AI provider list | Standard |
| `docs/ai-providers.yml` | Machine-readable vetted AI provider data | Standard |
| `docs/deny-list.md` | Security deny-list explanation, categories, how to extend | Standard |
| `docs/incident-response.md` | Option B enhanced process, step-by-step, Option C upgrade path | Standard |
| `docs/meaningful-review.md` | Five-point definition, CI vs human split, reasonable diligence | Standard |
| `docs/license-finder-setup.md` | **Detailed** step-by-step: install, config, CI examples (GitHub Actions + GitLab CI), troubleshooting, resolving violations, allowlist management | High |
| `docs/voxbox-setup.md` | **Detailed** step-by-step: install, common commands, evb usage, CI examples (GitHub Actions + GitLab CI), MCP validate_style integration | High |
| `docs/commit-trailers.md` | Full trailer reference with copy-paste templates for every common scenario. Frictionless adoption. | High |

#### Style decisions:
- **Tone**: plain language, direct, practical, occasionally human. Engineers for engineers. No corporate-speak.
- **Format**: formal structure (numbered sections) with readable content
- **Templates**: included wherever contributors need to produce formatted output (trailers, provenance entries, SPDX headers)

---

## Technical Research Completed

### MCP Ruby SDK (v0.7.1)

- **Location**: /home/hugo/git/Community/Github/modelcontextprotocol/ruby-sdk/
- **Status**: Production-ready, actively maintained
- **License**: Apache 2.0 (transitioning from MIT)
- **Ruby requirement**: >= 2.7.0
- **Runtime dependency**: only `json-schema` gem (>= 4.1)
- **HTTP dependency**: `faraday` (>= 2.0) for HTTP client only; `puma` + `rackup` for HTTP server
- **Protocol versions supported**: 2025-11-25 (latest), 2025-06-18, 2025-03-26, 2024-11-05
- **Key features**: Tools, Prompts, Resources, Resource Templates, Structured Logging, Instrumentation, Custom Methods, Protocol Version Negotiation

### Tool definition patterns (3 methods):
1. Class inheritance (`class MyTool < MCP::Tool`)
2. Block definition (`MCP::Tool.define(name:, ...) { |args| ... }`)
3. Inline (`server.define_tool(name:, ...) { |args| ... }`)

### MCP Specification (v2025-11-25)

- **Location**: /home/hugo/git/Community/Github/modelcontextprotocol/modelcontextprotocol/
- **145 defined types** in JSON Schema
- **Governance**: Under LF Projects, LLC with formal SEP process
- **Key primitives**: Resources, Tools, Prompts, Sampling, Roots, Elicitation
- **Authorization**: OAuth 2.1 based (HTTP transport)
- **Experimental**: Tasks (durable state machines for expensive computations)

### Available local resources

- **OpenVoxProject repos**: ~80 repositories at ~/git/Community/OpenVoxProject/
- **Voxpupuli repos**: 379 repositories at ~/git/Community/Voxpupuli/
- **MCP repos already cloned**: modelcontextprotocol (spec), ruby-sdk, servers

### Repos allowed to be fetched (not yet all cloned)

- https://github.com/modelcontextprotocol/modelcontextprotocol (cloned)
- https://github.com/modelcontextprotocol/ruby-sdk (cloned)
- https://github.com/modelcontextprotocol/servers (cloned)
- https://github.com/modelcontextprotocol/go-sdk (not cloned, low priority given Ruby choice)
- https://github.com/modelcontextprotocol/access (not cloned)
- https://github.com/modelcontextprotocol/conformance (not cloned)
- https://github.com/modelcontextprotocol/example-remote-server (not cloned)
- https://github.com/modelcontextprotocol/registry (not cloned)
- https://github.com/modelcontextprotocol/dns (not cloned)
- https://github.com/modelcontextprotocol/mcpb (not cloned)
- https://github.com/modelcontextprotocol/docs (not cloned)

---

## Additional Design Items (gap review, 2026-02-26)

Seven additional items identified during final gap review. All resolved.

### Item 1: Local/Self-Hosted AI Models (decided + issue)
- Pre-approved special category, no data policy acknowledgment needed
- Trailer format: `AI-Co-Author: Llama 3.3 70B (self-hosted) <noreply@localhost>`
- All other policy requirements still apply
- Community discussion invited → see issue #010

### Item 2: AI Policy Versioning via Git (decided)
- Policy versioned via Git tags (`policy-vX.Y.Z`)
- Dual delivery: runtime reload for HTTP server, embedded in gem for stdio
- Grandfathering: contributions evaluated against policy version active at submission
- No retroactive enforcement
- Policy change flow: PR → merge → CI → tag → gem rebuild + container rebuild + HTTP reload

### Item 3: Training Data Opt-Out (decided + issue)
- Position B: signal preference via `ai.txt` and README notice
- No legal force beyond GPL-3.0, but clear documented intent
- Community discussion invited → see issue #011

### Item 4: Forge/Registry Publication (decided + issue)
- Publishing to Forge is human-only action
- Published modules carry AI disclosure metadata
- Community discussion on specifics → see issue #012

### Item 5: AAIF Alignment (placeholder + issue)
- Intent: MCP server is an AAIF implementation for Puppet/OpenVox ecosystem
- Reality: no AAIF documentation available to align against
- Placeholder `docs/aaif-alignment.md` in v1
- Community help needed → see issue #013
- Project philosophy: *"To quote Ben Ford: The community is what drives the ecosystem, not the platform"*

### Item 6: Metrics and Reporting (minimal demo + issue)
- Minimal privacy-friendly `get_usage_summary` tool in v1 (PII-stripped, aggregate only)
- Full metrics deferred to later release
- Community discussion on scope → see issue #014

### Item 7: Module Migration Guidance (PoC + issue)
- Grandfathered: pre-policy code has no retroactive requirements
- AI modifications to existing code follow standard policy
- Minimal PoC with legally compatible community modules ONLY (no Perforce/Puppet Enterprise)
- `migration_guide` resource + `validate_migration` tool + reference examples
- Community discussion → see issue #015

---

## Expectations (from original intent)

- MCP created per MCP specification
- Fully documented: README.md, LICENSE (GPL-3.0-only), intention, authors, contribution guide
- Covers both OpenVox and Voxpupuli workflows
- AI policy and legal protection framework included
- Open-source alternative to Perforce Puppet's closed-source MCP
- AAIF implementation for the Puppet/OpenVox ecosystem
- *"To quote Ben Ford: The community is what drives the ecosystem, not the platform"*
