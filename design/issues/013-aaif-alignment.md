# AAIF Alignment — Positioning and Implementation

**Labels**: governance, aaif, community-question, discussion-needed, help-wanted
**Priority**: Medium
**Area**: Governance / Architecture
**Status**: Open — placeholder, blocked on AAIF documentation availability

## Summary

The OpenVox MCP server is intended to be an implementation of AAIF (AI Alignment and Interoperability Framework) principles for the OpenVox Puppet ecosystem. However, as of 2026-02-26, there is no comprehensive AAIF documentation available to align against.

**We are being honest here: we don't yet know how to make this alignment happen.** We know the intent, we believe in the direction, but the specifics of AAIF are not yet documented enough for us to create a formal mapping.

## What we know

1. **Intent**: This MCP server should be broadly positioned as an AAIF implementation for the Puppet/OpenVox ecosystem
2. **Motivation**: Perforce Puppet has a closed-source MCP. This project follows the OpenVox philosophy — open, community-driven, transparent
3. **Philosophy**: *"To quote Ben Ford: The community is what drives the ecosystem, not the platform"*
4. **The 9 policy areas (A-I)** we've defined may already align with AAIF principles — but without AAIF documentation, we can't verify this

## What we don't know

1. What specific principles AAIF defines
2. How AAIF expects implementations to demonstrate compliance
3. Whether AAIF has a certification or self-assessment process
4. How other projects are implementing AAIF alignment
5. Whether our 9 policy areas map cleanly to AAIF, overlap partially, or miss areas entirely

## What we've found

- https://github.com/modelcontextprotocol/docs — MCP documentation, but this is about the protocol itself, not AAIF alignment. This repository is also archived.
- No other comprehensive AAIF documentation has been identified

## Current Plan

1. **Placeholder document**: `docs/aaif-alignment.md` will be created with:
   - The project's intent to align with AAIF
   - A summary of our 9 policy areas as our current best understanding of responsible AI governance
   - An honest statement that full alignment mapping is pending AAIF documentation
   - An invitation for community members with AAIF knowledge to contribute

2. **GOVERNANCE.md section**: "Relationship to AAIF" — positions the MCP as an intended AAIF implementation, acknowledges the gap

3. **Watch and update**: As AAIF documentation becomes available, update the alignment document

## Community Discussion Points

1. **Does anyone in the community have AAIF documentation or contacts?** We need help finding the source material.

2. **Should we define our own alignment principles?** If AAIF documentation remains unavailable, should the 9 policy areas (A-I) become our de facto alignment framework? Other projects could then align to our documented approach.

3. **Cross-ecosystem collaboration**: Are other open-source ecosystems working on AAIF alignment? Should we coordinate?

4. **Interim approach**: Should we map our policy areas against other known AI governance frameworks (e.g., EU AI Act, NIST AI RMF, IEEE 7000 series) as a bridge until AAIF is documented?

5. **The irony**: We're building an AI governance framework to align with a framework that isn't yet documented. Should we flip the script and contribute our work *to* AAIF rather than aligning *from* it?

## What the Community Can Do

- Share any AAIF documentation, drafts, or discussions
- Suggest alternative AI governance frameworks to map against
- Volunteer to maintain the alignment document once AAIF documentation exists
- Propose how the 9 policy areas relate to broader AI governance principles

## Related

- All AI Policy Areas (A-I) — potential AAIF alignment points
- GOVERNANCE.md — will include AAIF relationship section
- README.md — will position the project as AAIF-intended
- The OpenVox Project philosophy and community-driven approach
