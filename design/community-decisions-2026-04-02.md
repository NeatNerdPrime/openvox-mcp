# Community Decision History — openvox-mcp Pre-Publication Review

**Date**: 2026-04-02
**Session**: S3-COMMUNITY
**Author**: Hugo Antonio Sepulveda Manriquez <hugo@neatnerds.be>
**AI-Co-Author**: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
**Purpose**: Record all decisions made during the community concerns review before
publishing openvox-mcp to GitHub. Intended as a transparency document that can be
shared with the community alongside the publication.

---

## Context

Before mirroring openvox-mcp to GitHub (WP#897) and posting community drafts
(WP#827-832), a systematic review of all open community concerns was conducted.
Each concern was traced to its source in the GitHub issue threads, evaluated
against the current state of AI_POLICY.md and design/decisions.md, and a decision
was made.

Decisions marked **"pending community vote"** are proposals, not edicts. The
community has the final say on governance matters.

### Source Threads

| Thread | URL | Last activity |
|--------|-----|---------------|
| AI policy discussion | voxpupuli/community-triage#93 | 2026-03-18 |
| DCO adoption | voxpupuli/community-triage#72 | 2026-01-06 |
| DCO implementation PR | OpenVoxProject/.github#10 | 2026-03-27 (merged) |
| PDK replacement / devkit | OpenVoxProject/planning#68 | 2026-03-13 |
| PDK migration guide for voxbox | voxpupuli/container-voxbox#205 | 2026-02-23 |

---

## Decision 1: Project Framing — "What this is / What this is NOT"

### Community Concern

jstraw (planning#68, 2025-06-11, 2 thumbs-up):

> "Please keep AI crap away from me. I don't want or need an LLM anywhere
> near a toolset that modifies things as root."

The project name contains "MCP" (Model Context Protocol), which inherently
signals AI integration. Community members scanning GitHub may dismiss the
project before reading past the name.

### Decision

Add a "What this is / What this is NOT" section to README.md. Be explicitly
honest about what the MCP server does and does not do:

- It **does** write files: provenance records, policy configuration, override
  files
- It **does not** generate or modify Puppet code — that is the domain of
  future depth plugins (openvox-mcp-puppet)
- It **does not** require an LLM — it is a governance/validation server that
  communicates via the MCP protocol
- It **does not** have network write access

### Rationale

Transparency. The community has a legitimate concern about AI tools operating
on infrastructure code. Addressing that concern directly — without defensive
tone, without burying it — is more credible than hoping people read past the
name.

### Status

**Decided.** Will be implemented before GitHub publication.

---

## Decision 2: Trailer Format — Accept Both Styles

### Community Concern

The community-triage#93 wiki draft uses GitHub-native `Co-authored-by`.
Contributors already use it. The openvox-mcp decisions.md previously rejected
this format in favour of dedicated `AI-Co-Author` trailers.

### Decision

Accept both trailer formats. Update the `validate_commit` tool to recognise:

- **Style 1 (dedicated):** `AI-Co-Author`, `AI-Assisted-By`,
  `AI-Generated-By`, `AI-Reviewed-By`
- **Style 2 (GitHub-native):** `Co-authored-by` with AI tool identification

Document the copyright distinction: `Co-authored-by` was designed for human
co-authors and may imply co-authorship in jurisdictions where AI cannot hold
copyright. The dedicated trailers avoid this ambiguity. Both are valid;
contributors choose.

### Rationale

"Ship what we preach." The external-facing drafts (WP#829, WP#832) propose
accepting both formats. The internal decision log and the validation tooling
must match that position. A tool that rejects what we publicly propose to
accept destroys credibility on first contact.

### Implementation

- Update `design/decisions.md` section A2 with a revision entry documenting
  the evolution from "rejected" to "accepted alongside dedicated trailers"
- Update `validate_commit` tool code to accept `Co-authored-by` with AI
  identification
- Add test coverage for both formats
- Preserve the copyright note as documentation, not a blocker

### Status

**Decided.** Code change required before GitHub publication.

---

## Decision 3: Enforcement Ladder — Proposed, Pending Community Vote

### Community Concern

The community-triage#93 wiki draft takes a hard line: permanent ban for
submitting undisclosed AI-generated code. This is the strongest enforcement
position in the discussion.

### Decision

Propose a proportional enforcement ladder as section F1b in decisions.md:

1. **First offence (good faith):** Flag the contribution, require retroactive
   disclosure trailers, re-review with correct context. No penalty beyond
   re-review — honest mistakes happen, especially during the transition
   period after policy adoption.
2. **Repeated offence or deliberate concealment:** Temporary suspension
   (suggested minimum: 3 months). Contributor must acknowledge the policy
   before reinstatement.
3. **Persistent or egregious violation:** Permanent exclusion from
   contributing.

### Rationale

Banning contributors is a governance decision, not a technical one. This is
the first entry in decisions.md explicitly marked as pending community vote.
That tonal shift is deliberate — it signals that enforcement policy belongs
to the community, not to the tool author.

The ladder ensures proportionality: honest mistakes get a path back,
deliberate concealment gets escalating consequences.

### Status

**Proposed — pending community vote.** The community should adopt, modify,
or replace this ladder through their governance process.

---

## Decision 4: Areas J & K — Proposed, Pending Community Adoption

### Community Concern

The community-triage#93 wiki draft raises two concerns not covered in
AI_POLICY.md (Areas A-I):

- **Ecosystem sprawl:** AI makes it easy to create projects but hard to
  maintain them. Mass-generated modules fragment the ecosystem.
- **Environmental cost:** LLMs consume significant energy. Contributors
  should use AI thoughtfully, not reflexively.

### Decision

Add Areas J (Collaboration Over Reinventing) and K (Ethics and Environmental
Awareness) to AI_POLICY.md with explicit status markers:

> `Status: proposed — pending community adoption`

This distinguishes them from the established Areas A-I and credits the
community discussion as the origin of these additions.

### Rationale

Credibility requires practicing what we propose. The WP#832 wiki draft
proposes 11 areas (A-K) to the community. If someone clicks through to our
repo and finds only 9 areas (A-I), we're proposing standards we haven't
adopted ourselves. Adding them with an honest status marker avoids both
the credibility gap and the appearance of claiming credit for community-
sourced ideas.

### Status

**Proposed — pending community adoption.** The community may adopt, modify,
or reject these areas through their governance process.

---

## Decision 5: Repository Location — Decentralized with Accessibility

### Community Concern

All community drafts need working URLs. The mirror location signals the
project's relationship to the community.

### Decision

Dual-location model:

- **Primary source:** GitLab (`gitlab.neatnerds.be/foss/openvox/openvox-mcp`)
  — code, CI, releases
- **Community mirror:** GitHub (`NeatNerdPrime/openvox-mcp`) — read-only
  mirror with Issues enabled for community accessibility
- **Adoption path:** All drafts include an invitation: if the community
  finds the tooling useful, the repo can be transferred to the
  OpenVoxProject organisation. Until then, the personal GitHub account is
  the community-facing mirror.
- **Post-adoption:** Upon community approval, GitHub becomes the canonical
  home under the OpenVoxProject org.

### Rationale

The project shouldn't be GitHub-dependent (self-hosted first, decentralization
principle), but the community lives on GitHub. Enabling GitHub Issues on the
mirror lowers the engagement barrier without surrendering control of the
source. This mirrors the Gitea/Forgejo model: develop on own forge, accept
feedback where the community is.

The NeatNerdPrime personal account is a temporary home. The adoption
invitation makes this explicit — it's not a vendor trying to own community
infrastructure, it's a contributor offering to donate.

### Status

**Decided.** Mirror will be configured before community drafts are posted.

---

## Decision 6: WP#830 — Conversational Response, Not Product Demo

### Community Concern

voxbox#205 has an active discussion about PDK-to-voxbox migration
difficulties, including a concrete gem compatibility issue flagged by
@tuxmea (puppetlabs_spec_helper require-path mismatches). Dropping a
three-tool demo into this thread without acknowledging the ongoing
discussion would read as tone-deaf.

### Decision

Rewrite WP#830 as a conversational response:

- Acknowledge the PDK migration pain and the gem compatibility issue
- Describe what migration_guide covers (structure, metadata, license,
  next steps) without pasting full output
- Honestly state what it doesn't cover yet (gem-level require-path
  mismatches)
- Keep the door open for collaboration without a product pitch

Save the full migration_guide demo (puppet-nginx output from the previous
session) as a standalone document for use after community adoption is
confirmed.

### Rationale

Community respect. The issue thread is a conversation, not a launch venue.
Entering with empathy and honesty about scope limitations is more valuable
than entering with a demo that doesn't address the thread's actual pain
point.

### Status

**Decided.** Draft will be rewritten before posting.

---

## Decision 7: Provenance Granularity — Per-File, Format Open for Input

### Community Concern

No direct community concern — this is an internal consistency requirement.
All AI-co-authored changes must have provenance entries per AI_POLICY.md
Area B3.

### Decision

Create one `.ai-provenance.yml` entry per file changed in this session,
with specific sources linking each change to the community discussion that
drove it.

Add a note (in documentation or comments) that the granularity of provenance
tracking is itself a topic open for community input. The per-file approach
reflects a systems-engineering preference for traceability, but the community
may prefer coarser or finer granularity.

### Rationale

This is the first time the provenance file will reference community
discussions as sources rather than documentation or API patterns. That
demonstrates the provenance system works for governance decisions, not
just code. But the format should serve the community's needs, not just
the author's preferences.

### Status

**Decided.** Format open for community feedback.

---

## Decision 8: DCO Alignment — binford2k's Initiative

### Background

binford2k has been the primary driver of DCO adoption across the OpenVox and
Voxpupuli ecosystem. Timeline:

| Date | Event | Source |
|------|-------|--------|
| 2025-12-09 | binford2k opens community-triage#72: "Time to adopt DCO?" | community-triage#72 |
| 2026-01-06 | Polls: OpenVox DCO (9 thumbs-up), Voxpupuli DCO (8 thumbs-up), GPG signing (8 thumbs-up) | community-triage#72 |
| 2026-02-25 | In #93: *"if we don't have a solid and defensible policy, then bits will just keep getting merged here and there without any coherence"* | community-triage#93 |
| 2026-02-26 | *"I have a PR open to start the DCO implementation and I was intending to add the AI policy right alongside"* — references OpenVoxProject/.github PR #10 | community-triage#93 |
| 2026-03-11 | On AI implementations: *"It's only one example and people may or may not use it"* — pluggable, not prescriptive | community-triage#93 |
| 2026-03-27 | **PR #10 merged** — DCO adopted for all OpenVoxProject repos. CONTRIBUTING.md updated. DCO.md added. | OpenVoxProject/.github#10 |

**Key finding:** binford2k intended to deliver DCO + AI policy together. The
merged PR only delivered DCO. The AI policy piece remains open. Voxpupuli
has not adopted DCO — only OpenVox has.

This concern produced four sub-decisions.

### Decision 8a: Relationship to binford2k's Work — IRC First

#### The Tension

Our AI policy drafts (WP#829, WP#831, WP#832) effectively pick up where
binford2k's PR #10 left off — the AI policy piece he intended to include
but didn't. Posting these without coordinating with him could be perceived
as either stepping on his work or trying to claim the initiative.

#### Decision

Reach out to binford2k via IRC before posting any AI policy drafts. Create
a dedicated branch on the GitLab repo for the DCO + AI policy alignment
work. Private conversation first, then public proposal.

#### Rationale

Respect for the community member who has been driving this work for months.
binford2k may have a specific vision for how the AI policy should integrate
with the DCO framework he built. Collaborating with him produces a stronger
result than presenting a parallel proposal.

#### Impact

**Blocks:** WP#829 (AI policy #93 comment), WP#831 (DCO support comment),
WP#832 (AI policy wiki adaptation). These drafts will not be posted until
the IRC conversation has happened and the approach is aligned.

**Does not block:** WP#827 (PR review), WP#828 (planning #68 devkit
comment), WP#830 (voxbox #205 migration — after rewrite), WP#897 (GitHub
mirror).

#### Status

**Decided.** IRC conversation to be initiated by Hugo.

---

### Decision 8b: Tier 2 DCO Enforcement — Advisory Until Formal Adoption

#### The Tension

The `validate_commit` tool enforces DCO at both Tier 1 (OpenVox) and Tier 2
(Voxpupuli). But the current reality:

- **OpenVox:** DCO adopted (PR #10 merged, probot app active)
- **Voxpupuli:** No DCO policy. No PR. No formal adoption. Only a
  thumbs-up poll (8 votes) on community-triage#72.

A thumbs-up poll on a GitHub issue is not a governance decision. If
binford2k — who drove the DCO initiative — thought Voxpupuli was ready,
he would have delivered DCO for both orgs, not just OpenVox.

#### Decision

Change Tier 2 (Voxpupuli) DCO enforcement from mandatory to **advisory**.
The tool reports:

> "DCO sign-off recommended (not yet required by Voxpupuli policy)"

instead of a hard failure.

Keep the option of per-repo configurability on the table as a future
enhancement — individual Voxpupuli repos could opt in to mandatory
enforcement via `.ai-policy-override.yml` once that mechanism is built.

#### Rationale

A straw poll is not a mandate. Enforcing a requirement the community hasn't
formally adopted is presumptuous, regardless of how much support the poll
showed. The democratic process matters more than moving fast.

#### Status

**Decided.** Code change required before GitHub publication.

---

### Decision 8c: WP#831 — Hold Until After IRC Conversation

#### The Tension

The WP#831 draft (DCO support comment) was written before PR #10 was merged
on 2026-03-27. It contains stale references:

- Offers to "help integrate this into binford2k's PR" — but the PR is
  already merged
- Says "GitHub mirror in preparation" — will be resolved by WP#897

More importantly, the DCO support comment is the draft most directly tied
to binford2k's work. Posting it without coordinating with him contradicts
Decision 8a.

#### Decision

Hold WP#831 entirely until after the IRC conversation with binford2k. The
draft will be rewritten to reflect whatever alignment comes out of that
conversation.

#### Rationale

The DCO enforcement comment should complement binford2k's work, not compete
with it. The content of WP#831 depends on the outcome of the private
discussion.

#### Status

**Decided.** Held pending IRC conversation.

---

### Decision 8d: GPG/SSH Signing — Advisory at Tier 2 with Poll Reference

#### The Tension

The community-triage#72 poll on GPG signing for Voxpupuli received 8
thumbs-up. AI_POLICY.md and decisions.md A2 both state:

> Commit signing: Mandatory at Tier 1 and Tier 2.

Same problem as 8b: a thumbs-up poll is not a formal governance decision.
Treating one poll (DCO) as advisory and another (signing) as mandatory
would be inconsistent.

Additionally, many casual contributors don't have GPG or SSH signing
configured. Mandatory signing creates a barrier to contribution that the
community hasn't consciously chosen to impose.

#### Decision

- **Tier 1 (OpenVox):** Signing remains mandatory.
- **Tier 2 (Voxpupuli):** Signing becomes advisory, with an explicit note:

> "The community poll on community-triage#72 showed strong support for
> signing (8/8 thumbs-up). Formal adoption through the Voxpupuli
> governance process would make this mandatory at Tier 2."

This tells the community where they stand and what the next step is,
without imposing the decision for them.

#### Rationale

Consistency with Decision 8b. If a poll isn't sufficient to mandate DCO,
it isn't sufficient to mandate signing. The same democratic principle
applies to both.

#### Status

**Decided.** Policy and code updates required before GitHub publication.

---

## Open Items for Community Consensus

The following items from these decisions require community input. Each will
be raised in the relevant GitHub issue thread:

| Item | Where to raise | What we're asking |
|------|---------------|-------------------|
| Enforcement ladder (F1b) | community-triage#93 | Adopt, modify, or replace the proposed three-step ladder? |
| Areas J & K | community-triage#93 wiki | Should these become part of the shared policy? |
| Trailer format preference | community-triage#93 | Does the community want to converge on one style, or keep both? |
| Disclosure threshold | community-triage#93 | No threshold (our default) or narrow exemption (community draft)? |
| Provenance granularity | To be determined | Per-file, per-session, per-concern? What serves reviewers best? |
| Repository adoption | community-triage or planning | Should openvox-mcp move to the OpenVoxProject org? |
| Voxpupuli DCO adoption | community-triage#72 | Formal adoption vote? Poll showed 8/8 support but no governance decision. |
| Voxpupuli signing policy | community-triage#72 | Formal adoption vote? Poll showed 8/8 support but no governance decision. |
| AI policy + DCO integration | community-triage#93 | How should the AI policy integrate with the DCO framework? (Pending IRC alignment with binford2k.) |

### Items Requiring Private Coordination First

| Item | Who | Channel | Before posting |
|------|-----|---------|---------------|
| AI policy alignment | binford2k | IRC | WP#829, WP#831, WP#832 |

---

## Decision Summary Table

| # | Concern | Decision | Principle | Status |
|---|---------|----------|-----------|--------|
| 1 | Anti-AI framing | "What this is / NOT" in README | Transparency | Decided |
| 2 | Trailer format | Accept both, update tooling | Credibility | Decided — code change needed |
| 3 | Enforcement ladder | F1b in decisions.md | Democratic process | Proposed — pending vote |
| 4 | Areas J & K | Add with proposed status | Honest about origin | Proposed — pending adoption |
| 5 | Repo location | GitLab primary, GitHub mirror + Issues | Decentralization | Decided |
| 6 | WP#830 rewrite | Conversation, not demo | Community respect | Decided |
| 7 | Provenance format | Per-file, open for input | Transparency with humility | Decided |
| 8a | binford2k alignment | IRC first, dedicated branch | Collaboration | Decided — pending IRC |
| 8b | Tier 2 DCO | Advisory until formal adoption | Democratic process | Decided — code change needed |
| 8c | WP#831 hold | Wait for IRC outcome | Collaboration | Decided — held |
| 8d | Tier 2 signing | Advisory with poll reference | Consistency | Decided — code change needed |

---

## Revision History

| Date | Change | Author |
|------|--------|--------|
| 2026-04-02 | Initial version — 7 decisions from pre-publication review | Hugo A. Sepulveda Manriquez |
| 2026-04-02 | Added decisions 8a-8d (DCO alignment with binford2k) | Hugo A. Sepulveda Manriquez |
