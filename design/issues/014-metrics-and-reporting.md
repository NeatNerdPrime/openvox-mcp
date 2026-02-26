# Metrics and Reporting — AI Usage Patterns

**Labels**: feature, governance, privacy, discussion-needed
**Priority**: Low
**Area**: F — Accountability / G — Data Handling & Privacy
**Status**: Open — minimal demo in v1, full implementation deferred

## Summary

The MCP server's logging infrastructure (F2) captures data about AI tool usage. A reporting layer built on top of this data could inform governance decisions, demonstrate value, and provide transparency about how AI tools are used across the ecosystem.

Full metrics and reporting is deferred to a later release. However, v1 includes a **minimal, privacy-friendly demonstration** to show the value of aggregate metrics.

## V1 — Minimal Demo Implementation

### What's included

A basic `get_usage_summary` tool that returns aggregate, PII-stripped metrics:

```yaml
# Example output — no names, emails, IPs, or identifying information
usage_summary:
  period: "2026-02-01 to 2026-02-28"
  total_tool_calls: 342
  unique_sessions: 47
  ai_tools_seen:
    - name: "Claude (Anthropic)"
      calls: 189
    - name: "GPT-4o (OpenAI)"
      calls: 98
    - name: "Self-hosted models"
      calls: 55
  most_used_tools:
    - tool: "validate_style"
      count: 156
    - tool: "validate_license_compliance"
      count: 87
    - tool: "get_ai_policy"
      count: 52
  validation_results:
    passed: 298
    failed: 44
    deny_list_hits: 7
  policy_version: "policy-v1.0.0"
```

### Privacy guarantees for v1 demo

1. **No PII in metrics output** — no contributor names, emails, IP addresses, session IDs
2. **Aggregate only** — no per-contributor or per-session breakdowns
3. **PII stripped at collection** — logging level A (default) doesn't capture PII. Metrics derived from this level inherit the guarantee.
4. **No persistence** — v1 demo computes metrics on-the-fly from current logs. No separate metrics database.
5. **Consistent with G3** (privacy by design) and **G4** (30-day retention default)

### Purpose of the demo

- Show maintainers what kind of insights are possible
- Validate that the logging infrastructure supports reporting
- Inform the community discussion about what full metrics should look like
- Demonstrate that useful metrics can be privacy-friendly

## Future Release — Full Implementation

### Proposed capabilities (for community discussion)

| Metric | Value | Privacy impact |
|--------|-------|---------------|
| AI tool usage over time | Trend: is AI assistance increasing/decreasing? | None — aggregate |
| Tool popularity | Which MCP tools are most/least used? | None — aggregate |
| Validation pass/fail rates | Are contributions getting better over time? | None — aggregate |
| Policy version adoption | How quickly do connected tools pick up new policy? | None — aggregate |
| Deny-list hit frequency | Are there common security boundary violations? | Low — patterns only |
| Per-project breakdown | Which repos see most AI assistance? | Low — repo names only |
| Per-AI-tool quality | Do contributions from tool X have more failures than tool Y? | Medium — could imply provider judgement |
| Contributor-level metrics | Individual contribution patterns | **High — requires consent** |

### Reporting formats

- JSON API endpoint (for dashboards)
- Markdown summary (for GOVERNANCE.md updates)
- Structured logs (for SIEM integration, already supported via F2)

## Community Discussion Points

1. **What metrics are valuable?** Which of the proposed metrics would actually inform governance decisions?

2. **Privacy boundary**: Where is the line between useful aggregate metrics and surveillance? Per-project is probably fine. Per-contributor is probably not (without consent).

3. **Public or private?** Should aggregate metrics be publicly visible (transparency) or only available to maintainers?

4. **Opt-in contributor metrics**: If individual contributors want to see their own AI usage stats, should the server support this? (Self-service, no one else sees the data)

5. **Comparison risk**: Per-AI-tool quality metrics could be used to rank or disparage specific AI providers. Is this appropriate, or should quality metrics only be aggregate?

6. **Data-driven governance**: How should metrics feed into governance decisions? (e.g., F3/issue #006 — incident escalation thresholds could be derived from metrics)

## Related

- AI Policy Area F: Accountability (F2 — configurable logging)
- AI Policy Area G: Data Handling & Privacy (G3 — privacy by design, G4 — retention)
- Issue #006: Incident Response Escalation (metrics could define thresholds)
- Issue #008: Community Voting Mechanism (metrics could inform policy debates)
