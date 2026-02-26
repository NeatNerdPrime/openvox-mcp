# Bot/Automation Signing Policy

**Labels**: governance, ai-policy, discussion-needed
**Priority**: Medium
**Area**: A — Attribution & Disclosure
**Status**: Open

## Summary

The AI policy currently defines two valid signer types for commit signing:

1. **Human developer signatures** (personal key)
2. **Organisational signatures** (team/company key, e.g., for automated releases)

A third category — **bot/automation signatures** (CI/CD pipelines, dependabot-style PRs, release automation) — remains undecided and requires community discussion before a position is taken.

## Context

The commit signing requirement exists to ensure that a responsible party (human or entity) can be held accountable for code entering the project. Bots and automation present an ambiguity:

- A CI bot signing a release commit is acting on behalf of an organisation — arguably covered by organisational signatures.
- A dependency update bot (e.g., Dependabot, Renovate) submitting PRs autonomously is harder to classify — who takes responsibility?
- An AI agent running unattended and signing its own commits blurs the line between "tool" and "contributor."

## Questions for community discussion

1. Should bot/automation signatures be accepted as a valid third signer type?
2. If yes, under what conditions? (e.g., must be traceable to a responsible human or organisation)
3. Should there be a distinction between "bot acting on behalf of a human" (e.g., CI release) and "bot acting autonomously" (e.g., dependency updates)?
4. How does this interact with the AI policy's accountability requirements (Area F) — if a bot signs a commit that introduces a bug, who is accountable?
5. Does this differ across tiers? (mandatory-signing core projects vs optional-signing self-hosted modules)

## Current decision

For the first release, only human developer and organisational signatures are accepted. Bot/automation signatures are **neither accepted nor rejected** — the policy is silent on them, pending community input.

## Related

- AI Policy Area A: Attribution & Disclosure
- AI Policy Area F: Accountability
- AI Policy Area I: Contribution Quality & Anti-Spam
- Commit signing tier system (Tier 1: core mandatory, Tier 2: voxpupuli mandatory, Tier 3: self-hosted optional)
