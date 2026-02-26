# Forge/Registry Publication — AI Disclosure and Restrictions

**Labels**: governance, ai-policy, community-question, forge, discussion-needed
**Priority**: Medium
**Area**: E — Scope Limitations / A — Attribution & Disclosure (extension)
**Status**: Open — initial position defined, community discussion invited

## Summary

The AI policy covers code contributions to repositories but does not yet address publishing artifacts to the Puppet Forge or other registries. This issue defines the initial position on AI involvement in the release/publication process.

## Current Position (v1)

1. **Publishing to the Forge is a human-only action.** AI tools cannot trigger a module release. Consistent with E3 (creating public artifacts under community org names is forbidden for AI tools).

2. **Published modules should carry AI disclosure metadata.** If AI tools were used in the module's development, this should be visible to consumers. Proposed mechanism: a section in the module's README and/or `metadata.json` noting AI involvement, with a link to the `.ai-provenance.yml`.

## Context

### Why this matters

- The Forge is the primary distribution channel for Puppet/OpenVox modules
- Consumers install modules from the Forge trusting they meet quality standards
- If AI tools were heavily involved in a module's development, consumers may want to know
- An AI tool accidentally triggering a release could publish broken or incomplete code

### The Perforce/Puppet precedent

Perforce Puppet has a closed-source MCP. The OpenVox ecosystem's open-source MCP should set a higher transparency standard for how AI-assisted modules are published and disclosed.

### Current release tooling

The voxbox container includes release tooling (`rake release`, `module:push`). These are currently human-initiated. The policy formalises this as a requirement, not just a convention.

## Community Discussion Points

1. **Metadata format**: Where exactly should AI disclosure live in a published module?
   - `metadata.json` — new field (e.g., `"ai_assisted": true`)
   - Module README — human-readable section
   - Separate file (`.ai-provenance.yml` included in the published module)
   - All of the above?

2. **Granularity**: Should the disclosure say "AI was used somewhere in this module" (binary) or provide detail ("these classes were AI-generated, these were human-written")?

3. **Forge UI**: Should the Forge display AI disclosure metadata? This would require Forge changes — is it worth proposing upstream?

4. **Automated release pipelines**: Many projects use CI to automate releases (tag → build → publish). These are human-initiated (the human creates the tag) but machine-executed. How does this interact with the "human-only" publication rule? (Related to issue #001 — bot/automation signing)

5. **Version bumping**: Can AI tools propose version bumps, or is version management also human-only?

6. **Changelog generation**: Can AI tools generate changelogs for releases, or should changelogs be human-written?

7. **Consumer trust**: Does knowing a module was AI-assisted affect consumer trust? Should there be a "quality seal" for modules that pass all AI policy checks?

## Implementation Notes

### For the MCP server
- The `validate_release` tool (if implemented) should verify AI disclosure is present in module metadata before release
- Release-related tools should be advisory only — the actual publication remains human-triggered

### For module authors
- Include `.ai-provenance.yml` in the module package
- Add AI disclosure section to README
- Consider adding `ai_assisted` field to `metadata.json`

## Related

- AI Policy Area A: Attribution & Disclosure
- AI Policy Area E: Scope Limitations (E3 — public artifact creation)
- Issue #001: Bot/Automation Signing Policy
- Issue #009: Fully Autonomous AI Contributions
- Voxbox release tooling (`rake release`, `module:push`)
