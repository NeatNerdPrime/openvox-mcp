# Module Migration Guidance — Puppet to OpenVox

**Labels**: feature, migration, community-question, discussion-needed, poc
**Priority**: Medium
**Area**: Voxpupuli Integration / Governance
**Status**: Open — minimal PoC in v1, full tooling deferred

## Summary

When Puppet modules migrate to the OpenVox ecosystem, AI tools can assist with the migration. However, migrating code predates the AI policy, creating questions about which rules apply. This issue defines the initial position and includes a minimal proof-of-concept implementation scope.

## Current Position (v1)

### Policy for migrated code

1. **Grandfathered**: Code that existed before the AI policy has no retroactive provenance or disclosure requirements
2. **Modifications only**: When AI tools modify existing code during migration, the standard AI policy applies to the modifications, not the original code
3. **Provenance for migration work**: The `.ai-provenance.yml` entry for a migration commit should note that it was a migration, referencing the source module

### V1 PoC — Minimal Migration Implementation

A proof-of-concept migration guide and tooling demonstrating AI-assisted module migration.

**CRITICAL LEGAL CONSTRAINT**: The PoC must ONLY use modules that are:
- Licensed under open-source licenses compatible with GPL-3.0
- NOT from Perforce "Puppet Enterprise" or any Perforce proprietary codebase
- From Voxpupuli, OpenVoxProject, or other community-maintained sources
- Clearly and unambiguously community-owned

### Eligible module sources for PoC

| Source | Why eligible |
|--------|-------------|
| Voxpupuli modules | Community-maintained, Apache-2.0 licensed (GPL-3.0 compatible) |
| OpenVoxProject modules | Community fork, open-source licensed |
| Community-authored modules on the Forge | If individually licensed under compatible terms |

### NOT eligible (to avoid legal issues)

| Source | Why excluded |
|--------|-------------|
| Perforce Puppet Enterprise modules | Proprietary, potential legal risk |
| Puppet Inc. proprietary tooling | Closed source |
| Any module with unclear licensing | Cannot verify compatibility |

### PoC scope

The MCP server provides:

1. **`migration_guide` resource**: per-project documentation explaining:
   - OpenVox-specific naming conventions (puppet → openvox namespace changes)
   - API differences between Puppet and OpenVox
   - Configuration changes required
   - Testing with voxbox

2. **`validate_migration` tool**: checks a migrated module for:
   - Correct namespace usage (OpenVox vs Puppet references)
   - Updated metadata.json (author, project_page, source URLs)
   - License compatibility verified
   - SPDX headers present on new/modified files
   - AI provenance entries for AI-assisted migration work

3. **Example migration**: one or two Voxpupuli modules migrated as reference examples, fully documented with:
   - Before/after diffs
   - `.ai-provenance.yml` entries showing how migration provenance is recorded
   - Commit history demonstrating proper AI disclosure trailers

### Example provenance entry for migration

```yaml
- commit: "abc123def"
  date: "2026-03-15"
  contributor: "Contributor Name <contributor@example.com>"
  ai_tool: "Claude Opus 4.6 (Anthropic)"
  ai_role: "AI-Assisted-By"
  migration: true
  source_module:
    name: "puppet-nfs"
    source: "https://github.com/voxpupuli/puppet-nfs"
    license: "Apache-2.0"
    original_authors: "Voxpupuli Contributors"
  files:
    - path: "manifests/init.pp"
      changes: "namespace migration, puppet → openvox references"
      sources:
        - type: "project_code"
          reference: "Original puppet-nfs manifests/init.pp"
        - type: "documentation"
          reference: "OpenVox Migration Guide"
```

## Community Discussion Points

1. **Which modules should be migrated first?** The community should prioritize which Voxpupuli modules are most valuable to migrate as reference examples.

2. **Automated vs assisted migration**: Should the MCP server eventually provide automated migration tools (find-and-replace namespace changes, metadata updates), or should migration always be human-directed with AI assistance?

3. **Dual compatibility**: During migration, should modules maintain backward compatibility with Puppet, or is a clean break acceptable? This affects how much the AI tools need to preserve.

4. **Migration at scale**: Voxpupuli has 379+ modules. If migration tooling matures, how do we handle bulk migration without triggering rate limits (I2) or quality concerns (I1)?

5. **Attribution for migrated code**: When code is migrated from a Voxpupuli module (with its own contributors), how should the original authors be credited in the OpenVox version?

6. **Cross-ecosystem provenance**: A module that exists in both Puppet/Voxpupuli and OpenVox — how do we track which changes flow in which direction?

## The philosophy

> *"To quote Ben Ford: The community is what drives the ecosystem, not the platform"*

Module migration should respect the community that built the original modules. Proper attribution, clear provenance, and transparent AI assistance are how we honour that work while moving the ecosystem forward.

## Related

- AI Policy Area A: Attribution & Disclosure (migration disclosure)
- AI Policy Area B: License Compliance (migrated module licensing)
- AI Policy FD-5: Voxpupuli Peer Model
- Issue #012: Forge Publication (migrated modules eventually published)
- Voxbox container (migration testing)
