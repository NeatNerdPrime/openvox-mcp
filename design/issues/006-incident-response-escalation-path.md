# Incident Response — Escalation from Option B to Option C

**Labels**: governance, ai-policy, incident-response, future-enhancement
**Priority**: Low (planned, not immediate)
**Area**: F — Accountability (F3)
**Status**: Documented — to be activated when thresholds are defined

## Summary

The AI policy's incident response process starts at **Option B (Enhanced process)**. An upgrade path to **Option C (Escalation path with automated governance review)** is planned once sufficient incident data exists to define meaningful thresholds.

## Current State — Option B

When AI-generated code causes a bug, vulnerability, or outage:
1. Standard incident response process applies
2. **Additional AI-specific steps**:
   - Review the `.ai-provenance.yml` entry for the problematic code
   - Check whether the AI tool's declared sources match the problematic code
   - Cross-reference with LicenseFinder results
   - Document whether the issue was AI-specific or would have occurred with human-written code
   - Update MCP governance if a systemic pattern is identified (manual decision)

## Planned Upgrade — Option C

When the project has accumulated enough incident data, the following will be added:

### Automated Tracking
- AI-related incidents are counted and categorised
- Categories: security vulnerability, functional bug, license violation, policy breach
- Per-AI-tool tracking (incidents by Claude, GPT, Gemini, etc.)
- Per-project tracking (which repos see the most AI-related incidents)

### Threshold-Based Escalation
- When a defined threshold is crossed, a governance review is automatically triggered
- Example thresholds (to be defined by community):
  - N AI-related security incidents within M days
  - N incidents involving the same AI tool
  - N incidents in the same project/area
  - Any single critical/high-severity AI-related incident

### Governance Review Process
- Triggered review examines the pattern of incidents
- Can result in:
  - Policy amendment (stricter validation for a category)
  - Tool-specific guidance (additional instructions for a specific AI tool)
  - No action (incidents were unrelated/random)
- All reviews and outcomes are public (transparency)

### Implementation Cost (assessed)
- **Low**: Option B already provides the artifacts and processes
- **New code needed**: incident counter/tracker + threshold mechanism + governance review trigger
- **Estimated effort**: days, not weeks
- **Downstream effect**: additive, not breaking. No user workflows change. Users may see more proactive governance reviews.

## Why Not Start with C

Starting with C risks **governance fatigue** — triggering formal reviews before sufficient data exists to define "normal." This exhausts community patience for governance processes. Starting with B accumulates data; upgrading to C becomes a data-driven decision.

## Activation Criteria

Option C should be activated when:
1. The project has at least 6 months of incident data under Option B
2. The community has enough data to define meaningful thresholds
3. A community vote approves the escalation thresholds
4. The implementation is reviewed and tested

## Related

- AI Policy Area F: Accountability
- AI Policy Area H: Community Consent & Opt-out (voting on policy changes)
- AI Policy Area I: Contribution Quality & Anti-Spam
