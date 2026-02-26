# Position on Fully Autonomous AI Contributions

**Labels**: governance, ai-policy, community-question, discussion-needed
**Priority**: High
**Area**: I — Contribution Quality & Anti-Spam (I3)
**Status**: Open — initial position defined, community discussion invited

## Summary

The AI policy takes an explicit position on fully autonomous AI contributions (where no human is involved at any stage of creation, review, or submission). This is a topic of active concern in the open-source community and warrants transparent discussion.

## Current Position

**Tier 1 & 2 (core + Voxpupuli): Not accepted.**

> *"AI tools are assistants, not contributors. Every contribution to Tier 1 and Tier 2 projects must have meaningful human involvement in its creation, review, and submission. Fully autonomous AI contributions — where no human participated in any stage — are not accepted."*

**Tier 3 (self-hosted): Discouraged but not blocked.** Advisory only — maintainers decide for their own projects.

## Why This Position Exists

### The concern

Fully autonomous AI contributions present several risks:

1. **Accountability gap**: If no human was involved, who is responsible when something goes wrong? The AI policy's accountability model (Area F) requires a human submitter who bears primary responsibility and a human reviewer who exercises reasonable diligence. Fully autonomous contributions have neither.

2. **Quality control**: Without human oversight, there's no guarantee that the contribution serves a real need, follows project conventions in spirit (not just letter), or integrates well with ongoing work that isn't visible to the AI.

3. **Review burden**: Autonomous AI agents can generate contributions at a rate that overwhelms human review capacity. Even with rate limiting (I2), a high volume of unsolicited contributions consumes reviewer time.

4. **Community dynamics**: Open-source projects are human communities. Contributions carry social weight — they represent someone's investment in the project. Fully autonomous contributions bypass this social contract.

5. **Legal uncertainty**: The legal status of AI-generated works (copyright, liability) remains unsettled as of 2026. Accepting fully autonomous contributions without human involvement creates legal ambiguity for the project.

### The existing framework already enforces this

At Tier 1 & 2, the following requirements make fully autonomous contributions impossible:
- **Commit signing** (A2): commits must be signed by a human or organisation
- **Human review** (A3): a `Human-Reviewed-By` trailer from a different person than the author is required
- **DCO** (B1): the `Signed-off-by` trailer certifies human involvement
- **No delegation** (F4): "my AI did it" is not a defence

The explicit policy statement exists for clarity and transparency, not because additional enforcement is needed.

### Why Tier 3 is different

Tier 3 projects are self-hosted modules under their maintainer's full control. The project respects maintainer autonomy — if a maintainer wants to accept fully autonomous contributions to their own module, that's their decision. The policy recommends against it but doesn't impose.

## Community Discussion Points

1. **Is this position too restrictive?** Are there legitimate use cases for fully autonomous contributions? (e.g., automated security patches, dependency updates beyond what Dependabot covers)

2. **Is this position not restrictive enough?** Should Tier 3 also prohibit fully autonomous contributions to maintain ecosystem-wide consistency?

3. **What constitutes "meaningful human involvement"?** Is reviewing an AI-generated PR sufficient, or must the human have been involved in directing the AI? Where is the line between "human used an AI tool" and "AI acted autonomously"?

4. **Should there be exceptions?** For example:
   - Automated security patches for critical vulnerabilities
   - Automated formatting/linting fixes
   - Bot-generated dependency updates (Dependabot, Renovate)
   - Note: these overlap with issue #001 (Bot/Automation Signing Policy)

5. **How does this evolve?** As AI capabilities improve, should the project revisit this position? What would need to change for fully autonomous contributions to become acceptable?

6. **Cross-project consistency**: If Voxpupuli (as a peer) takes a different position, how do we handle contributions that flow between ecosystems?

## Relationship to Other Decisions

- **Issue #001**: Bot/Automation Signing Policy — overlaps with the question of whether automated systems can submit contributions
- **Area A**: Attribution & Disclosure — the disclosure framework assumes human involvement
- **Area F**: Accountability — the accountability model requires human responsibility
- **Area I2**: Rate limiting — addresses the volume concern but not the autonomy concern

## References

Projects that have addressed this topic:
- Linux kernel: requires DCO sign-off, implying human involvement
- NetBSD: explicitly requires human authorship for contributions
- Various projects have experienced bulk AI-generated PRs of questionable value

## How to Participate

Community members are invited to comment on this issue with:
- Their position (agree/disagree/modify)
- Use cases they've encountered
- Concerns not addressed above

This is a substantive policy question. Per the amendment process (H3), changes to this position require a community vote.

## Related

- Issue #001: Bot/Automation Signing Policy
- Issue #008: Community Voting Mechanism
- AI Policy Area A: Attribution & Disclosure
- AI Policy Area F: Accountability
- AI Policy Area I: Contribution Quality & Anti-Spam
