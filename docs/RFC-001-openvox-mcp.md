# RFC-001: OpenVox MCP Server

**Status**: Draft
**Created**: 2026-02-26
**Authors**: Hugo Antonio Sepulveda Manriquez, Claude Opus 4.5 (AI Co-Author)

## Summary

This RFC proposes the OpenVox MCP Server, an open-source Model Context Protocol (MCP) server for the OpenVox Puppet ecosystem. The server provides AI tools with deep knowledge of OpenVox core projects and Voxpupuli modules, with built-in AI governance, transparency, and legal protection.

## Motivation

The Puppet ecosystem needs an open-source MCP server. Perforce Puppet has a closed-source MCP; this project provides the community-owned alternative.

Key motivations:

1. **Community ownership**: The Puppet ecosystem should control its own AI tooling infrastructure
2. **Transparency**: All AI interactions should be auditable and documented
3. **Legal protection**: Contributors need clear guidelines for AI-assisted contributions
4. **Interoperability**: Multiple AI tools (Claude, GPT, Gemini, etc.) should work consistently

> *"The community is what drives the ecosystem, not the platform."* — Ben Ford

## Design Overview

### Architecture

Single MCP server with plugin architecture. Governance is always loaded; depth plugins are optional.

```
┌─────────────────────────────────────────────────────────┐
│                    MCP Server                           │
├─────────────────────────────────────────────────────────┤
│  Governance Layer (always loaded)                       │
│  - 8 validation tools                                   │
│  - 8 policy resources                                   │
│  - Tier classification (core/community/external)        │
├─────────────────────────────────────────────────────────┤
│  Depth Plugins (optional)                               │
│  - Puppet: manifest validation, resource types          │
│  - Server: Puppetfile, Hiera, environments             │
│  - Modules: metadata, structure, migration              │
└─────────────────────────────────────────────────────────┘
```

### AI Governance (9 Areas)

| Area | Topic | Summary |
|------|-------|---------|
| A | Attribution & Disclosure | Mandatory disclosure, standardized trailers |
| B | License Compliance | DCO + SPDX + LicenseFinder CI |
| C | Coding Standards | Linting, testing, dependency gates |
| D | Security Boundaries | Deny-list, network restrictions |
| E | Scope Limitations | Protected files, remote access controls |
| F | Accountability | Asymmetric shared responsibility |
| G | Data Handling | Vetted providers, privacy by design |
| H | Community Consent | Tighten or opt out, never weaken |
| I | Contribution Quality | Same bar minimum, higher preferred |

### Three-Tier Enforcement

| Tier | Scope | Enforcement |
|------|-------|-------------|
| 1 (Core) | OpenVoxProject | Mandatory |
| 2 (Community) | Voxpupuli | Mandatory |
| 3 (External) | Self-hosted | Advisory |

## Detailed Design

### Transport

Both transports supported:

- **HTTP (Streamable HTTP)**: Primary, for external AI tools
- **stdio**: Development convenience, for CLI tools like Claude Code

### Governance Tools

1. `validate_commit` - Check commit message compliance
2. `check_disclosure` - Verify AI trailers present
3. `check_file_access` - Enforce deny-list and protected files
4. `get_policy` - Retrieve policy information
5. `get_tier` - Classify repository tier
6. `format_trailer` - Generate properly formatted trailers
7. `validate_license` - Check SPDX identifier
8. `record_provenance` - Track AI sources

### Depth Plugins

Plugins register additional tools for specific domains:

- **puppet**: Manifest validation, resource types, facts schema
- **server**: Puppetfile, Hiera, environment configuration
- **modules**: Metadata validation, structure checks, migration guidance

### Security Model

- **Deny-list**: Comprehensive list of sensitive file patterns
- **Protected files**: Governance-critical files (LICENSE, AI_POLICY.md, etc.)
- **Network allowlist**: Read-only access to vetted endpoints

## Community Discussion Items

The following items were identified during design and deferred to community discussion:

1. **Bot/automation signing policy** (issue #001)
2. **License compliance CI integration details** (issue #002)
3. **Security deny-list extensions** (issue #003)
4. **Production data waiver mechanism** (issue #004)
5. **Plugin protected files** (issue #005)
6. **Incident response escalation** (issue #006)
7. **AI provider vetting process** (issue #007)
8. **Community voting mechanism** (issue #008)
9. **Fully autonomous AI contributions** (issue #009)
10. **Local/self-hosted AI models** (issue #010)
11. **Training data opt-out preference** (issue #011)
12. **Forge publication AI disclosure** (issue #012)
13. **AAIF alignment** (issue #013)
14. **Metrics and reporting scope** (issue #014)
15. **Module migration guidance** (issue #015)

## Alternatives Considered

### Multiple Independent MCP Servers

Rejected because governance could be bypassed by connecting only to depth servers.

### Governance as Separate Artifact

Rejected because delivery cannot be guaranteed. Tight coupling ensures governance is always part of the interaction.

### Hard Enforcement of AI Compliance

Rejected because MCP cannot force model compliance. The design focuses on transparency, audit trails, and gate-point enforcement (CI/CD).

## Implementation

The implementation is complete and ready for community review:

- 96 RSpec tests, all passing
- Full documentation (18 documents)
- CI/CD configuration (GitHub Actions, GitLab CI)
- Container builds (Dockerfile)

## Adoption Plan

1. **Community review**: RFC open for discussion
2. **Feedback incorporation**: Address community concerns
3. **PMC approval**: Formal approval from OpenVox PMC
4. **Voxpupuli coordination**: Align with Voxpupuli community
5. **v1.0 release**: Production release after review period

## References

- [MCP Specification](https://modelcontextprotocol.io/)
- [MCP Ruby SDK](https://github.com/modelcontextprotocol/ruby-sdk)
- [Design Session](design/session.md)
- [Decision Log](design/decisions.md)
- [Conversation History](design/history.md)

## Feedback

Please provide feedback via:

- GitHub Issues: https://github.com/OpenVoxProject/openvox-mcp/issues
- Discussions: https://github.com/OpenVoxProject/openvox-mcp/discussions
