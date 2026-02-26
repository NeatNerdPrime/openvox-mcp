# AI Provider Data Policy Vetting — Maintainer Needed

**Labels**: governance, ai-policy, community-question, help-wanted
**Priority**: High
**Area**: G — Data Handling & Privacy (G1)
**Status**: Open — interim maintainer assigned, community ownership sought

## Summary

The AI policy requires contributors to acknowledge the data handling policy of any AI service they use when contributing to the project (one-time per provider). To support this, the project maintains a list of vetted AI providers with summaries of their data policies.

**This list needs a long-term maintainer or maintainer group.**

## Current State

**Interim maintainer**: Hugo Antonio Sepulveda Manriquez (best-effort basis)

This is explicitly a temporary arrangement. The community should decide who owns this responsibility long-term.

## What the Vetted Provider List Contains

For each AI provider, the list documents:

| Field | Description |
|-------|-------------|
| Provider name | e.g., Anthropic, OpenAI, Google, Mistral |
| Service name | e.g., Claude, ChatGPT, Gemini, Mistral Large |
| Data retention policy | Does the provider retain input data? For how long? |
| Training on input | Does the provider use input data for model training? Can this be opted out? |
| Data residency | Where is data processed and stored? (EU, US, etc.) |
| API vs consumer tier | Different policies for API vs consumer products |
| GPL compatibility notes | Any known conflicts with GPL-3.0 code being sent to this service |
| GDPR compliance | Is the provider GDPR-compliant? DPA available? |
| Last reviewed | Date the policy was last checked |
| Status | Vetted / Under Review / Flagged / Not Reviewed |

## What Contributors Must Do

1. **First time using a new AI provider**: check if the provider is on the vetted list
2. **If vetted**: add a one-time acknowledgment trailer to their first commit using that provider:
   ```
   AI-Data-Policy-Acknowledged: Anthropic (2026-02-26)
   ```
3. **If not vetted**: either request a review (open an issue) or submit their own assessment via PR to the vetted list
4. **Ongoing**: nothing beyond the standard A2 AI role trailers

## What the Maintainer Must Do

1. Perform initial vetting of major AI providers (Anthropic, OpenAI, Google, Mistral, Meta, Cohere)
2. Review provider policy changes when notified or on a periodic basis
3. Review community-submitted assessments
4. Update the list when provider policies change
5. Flag providers whose policies become incompatible

**Estimated effort**: initial setup ~2-4 hours for major providers. Ongoing: ~1-2 hours per quarter for reviews, plus ad-hoc when new providers appear or policies change.

## Community Discussion Points

1. Should this be maintained by a single person, a rotating role, or a working group?
2. Should there be a formal review cadence (quarterly, annually)?
3. Should the project take a position on specific providers (e.g., "Provider X trains on input — use with caution")?
4. What happens when a previously vetted provider changes their policy to something incompatible?
5. Should there be a "preferred providers" list alongside the vetted list?

## File Location

The vetted provider list will live in the MCP server repository:
```
docs/ai-providers.yml    # Machine-readable provider data
docs/ai-providers.md     # Human-readable summary
```

Both are exposed as MCP resources:
- `openvox://policy/ai-providers` — full vetted list
- `openvox://policy/ai-providers/{name}` — specific provider details

## Related

- AI Policy Area A: Attribution & Disclosure (A2 — AI role trailers)
- AI Policy Area G: Data Handling & Privacy
- AI Policy Area H: Community Consent & Opt-out
