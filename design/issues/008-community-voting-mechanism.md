# Community Voting Mechanism for Policy Amendments

**Labels**: governance, community-question, process, discussion-needed
**Priority**: Medium
**Area**: H — Community Consent & Opt-out (H3)
**Status**: Open — mechanism to be defined

## Summary

Substantive changes to the AI policy require a community vote. The specific voting mechanism and quorum rules need to be defined.

## Context

The AI policy amendment process is tiered:
- **Minor changes** (typos, clarifications, formatting): maintainer-driven, no vote required
- **Substantive changes** (new policy areas, enforcement level changes, tier modifications, opt-out rules): community vote with defined quorum

This issue covers the specifics of how that community vote works.

## Questions to Resolve

### Voting Platform
1. GitHub Discussions polls?
2. Mailing list vote?
3. Dedicated governance tool (e.g., Loomio, Consul)?
4. GitHub issue with thumbs-up/thumbs-down?
5. Combination of the above?

### Quorum
1. What constitutes a valid vote? (minimum number of participants)
2. Who is eligible to vote? (any contributor? only maintainers? anyone with N merged PRs?)
3. What majority is required? (simple majority, two-thirds, consensus?)
4. Is there a difference between OpenVox core voters and Voxpupuli voters given the peer model?

### Proposal Process
1. How are proposals submitted? (PR to the policy repo? GitHub Discussion? RFC document?)
2. What's the minimum discussion period before a vote? (e.g., 14 days, 30 days)
3. Who can submit proposals? (anyone, or only contributors?)
4. Is there a template for proposals?

### Classification
1. How is "minor" vs "substantive" determined?
2. Who makes that determination? (maintainers? automated based on which files changed?)
3. Is there an appeals process if someone disagrees with the classification?

### Edge Cases
1. What happens if quorum is not met?
2. Can votes be overridden in an emergency? (e.g., security vulnerability in the policy)
3. How are ties resolved?
4. Can votes be revisited? (e.g., "we voted on this 6 months ago, can we vote again?")

## Considerations

- The peer model with Voxpupuli means both communities may need representation in votes
- The voting process should be lightweight enough that it doesn't discourage participation
- Transparency: all votes and their outcomes should be publicly documented
- The voting mechanism itself is a substantive policy decision — bootstrapping problem (first vote defines how future votes work)

## Related

- AI Policy Area H: Community Consent & Opt-out
- FD-5: Voxpupuli Relationship (peer model — affects voting representation)
- Issue #006: Incident Response Escalation (Option C activation requires community vote)
