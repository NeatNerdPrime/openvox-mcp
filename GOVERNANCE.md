# Governance

## Project Governance Model

The OpenVox MCP Server uses a **tightly coupled governance model**. Governance is not a separate document to be read and forgotten — it is embedded directly into the MCP server's behavior.

### Three-Layer System

1. **Declaration**: governance policies are delivered to AI tools on connection (via MCP instructions, resources, and prompts)
2. **Integration**: governance metadata is embedded in every tool response (trailers, provenance entries, policy references)
3. **Enforcement**: validation tools and CI gates verify compliance at submission time

> Being part of the interaction is not the same as being obeyed. The MCP server guarantees delivery and audit trails; enforcement happens at gate points (CI, review, merge).

## Tiered Enforcement

| Tier | Scope | Enforcement |
|------|-------|-------------|
| 1 | OpenVox core projects | Mandatory — CI gates block non-compliant contributions |
| 2 | Voxpupuli modules | Mandatory — same as Tier 1 |
| 3 | Self-hosted / community | Advisory — policies delivered, enforcement is opt-in |

## Maintainers

### Project Lead

- Hugo Antonio Sepulveda Manriquez <hugo@neatnerds.be>

### Decision-Making

- **Minor changes** (documentation fixes, clarifications, non-breaking updates): maintainer-driven
- **Substantive changes** (policy modifications, new enforcement rules, architectural changes): community vote with quorum
- See issue #008 for the community voting mechanism (to be defined)

## Voxpupuli Relationship

The OpenVox MCP Server treats Voxpupuli as a **peer project**, not a downstream consumer. This means:

- Shared governance principles, independently maintained
- Namespace separation (`openvox/*` vs `voxpupuli/*` tools)
- This relationship model is subject to community vote

## Amendment Process

Policy changes follow a tiered amendment process:

- **Minor**: maintainer decision, documented in changelog
- **Substantive**: proposal via MR/PR, community discussion period, vote with quorum
- Changes can only **tighten** policy or add **opt-out** flags — never weaken existing protections

See `AI_POLICY.md` for the full AI governance policy.
