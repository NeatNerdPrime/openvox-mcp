# OpenVox MCP Server Roadmap

This document outlines the planned development roadmap for the OpenVox MCP Server.

## Current Status: v0.1.0 (Community Review)

The initial implementation is complete and ready for community review.

## Version Timeline

### v0.1.0 — Community Review (Current)

**Status**: Complete, pending community feedback

- Core MCP server implementation
- 8 governance tools, 8 policy resources
- 3 depth plugins (puppet, server, modules)
- Full documentation (18 documents)
- CI/CD configuration
- RFC for community discussion

### v0.2.0 — Community Feedback

**Target**: After community review period

- Address feedback from RFC-001
- Resolve community issues (#001-#015)
- Implement community-voted changes
- Additional plugin tools based on feedback

### v0.3.0 — Integration Hardening

**Target**: TBD

- MCP protocol conformance testing
- Performance optimization
- Error handling improvements
- Logging and observability enhancements
- OAuth 2.1 integration for HTTP transport

### v1.0.0 — Production Release

**Target**: After PMC approval

- Stable API
- Complete documentation
- Community-approved governance policy
- Production-ready CI/CD
- Published to RubyGems and GHCR

## Planned Features

### Short Term (v0.x)

- [ ] MCP conformance test suite integration
- [ ] Additional Puppet resource type information
- [ ] Voxbox container integration examples
- [ ] Policy version management tools
- [ ] AI provider vetting workflow

### Medium Term (v1.x)

- [ ] Cross-project navigation tools
- [ ] Dependency graph visualization
- [ ] Module quality scoring
- [ ] Automated migration assistance
- [ ] Metrics dashboard

### Long Term (v2.x)

- [ ] Multi-language support (Go, Python SDKs)
- [ ] Federation between MCP servers
- [ ] Advanced provenance tracking
- [ ] Machine-readable policy format
- [ ] AAIF formal alignment

## Plugin Roadmap

### openvox-mcp-puppet

- [ ] Full resource type documentation
- [ ] Custom type discovery
- [ ] Catalog compilation validation
- [ ] r10k integration

### openvox-mcp-server

- [ ] PuppetDB integration
- [ ] Code manager integration
- [ ] Certificate management tools
- [ ] Environment caching

### openvox-mcp-modules

- [ ] Forge API integration
- [ ] Dependency resolution
- [ ] Acceptance test scaffolding
- [ ] Module release automation

## Community Participation

We welcome community contributions to shape this roadmap. Please:

1. Comment on the RFC (docs/RFC-001-openvox-mcp.md)
2. Open issues for feature requests
3. Participate in policy discussions
4. Submit PRs for implementation

## Governance

Major roadmap changes require community discussion per AI_POLICY.md Section H3.

---

*Last updated: 2026-02-26*
