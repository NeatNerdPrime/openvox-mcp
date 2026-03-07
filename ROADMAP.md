# OpenVox MCP Server Roadmap

This document outlines the planned development roadmap for the OpenVox MCP Server.

## Current Status: v0.1.0 (Community Review + Audit Remediation)

The initial implementation is complete. A comprehensive audit (2026-03-04)
identified critical security gaps, UX issues, and cross-project drift.
Remediation is tracked via design issues #035-#038 with structured
questionnaires for each work area.

## Version Timeline

### v0.1.0 — Community Review (Current)

**Status**: Complete, pending community feedback

- Core MCP server implementation
- 8 governance tools, 8 policy resources
- 3 depth plugins (puppet, server, modules)
- Full documentation (18 documents)
- CI/CD configuration
- RFC for community discussion

### v0.2.0 — UX & Governance Reform

**Target**: After ResponseHelper questionnaire (R1a-R1d) resolution

- **ResponseHelper reform** (#035): three-level semantics (success/finding/error)
- Fix cascading sibling failures in parallel tool batches (#033)
- validate_commit stage parameter (development/review/merge)
- Remediation hints in validation responses
- Puppet plugin BaseCheck response alignment
- Address feedback from RFC-001
- Resolve community issues (#001-#015)
- Project scaffolding tools (#032, SC1-SC8)

### v0.3.0 — HTTP Security Hardening

**Target**: After HTTP security questionnaire (H1-H8) resolution

- **Authentication** for HTTP transport (#036, H1): API keys / Bearer tokens
- **Origin header validation** (MCP spec MUST requirement) (#036, H3)
- **TLS/HTTPS** configuration (#036, H2): built-in Puma TLS + reverse proxy
- **Rate limiting** enforcement (#036, H4): Rack::Attack or custom middleware
- **Request size limits** (#036, H5): prevent memory exhaustion
- **CORS headers** for browser-based MCP clients (#036, H6)
- **Security event logging** (#036, H7): structured JSON, SIEM-compatible
- **Host binding safety** (#036, H8): --allow-remote flag for non-localhost
- Transport selection documentation (#022)

### v0.4.0 — Integration & Deployment

**Target**: TBD

- MCP protocol conformance testing
- Performance optimization
- Generated CI pipelines (#037, CI1-CI4): CCCR pattern for all projects

### v0.5.0 — Deployment & Packaging

**Target**: TBD

- systemd service unit for HTTP transport (#021)
- Container image for CI/CD use (`ghcr.io/openvoxproject/openvox-mcp`)
- CI-specific renderers: JUnit XML, SARIF, GitLab Code Quality (#025)
- CLI wrapper `openvox-mcp-check` for pipeline use (#025)
- RPM and Debian packaging (#021)
- Read-only resource server deployment pattern (#023, Phase 1)

### v0.6.0 — Release Preparation

**Target**: Before v1.0.0

- Plugin gem packaging: convert local path references to RubyGems dependencies (#031)
- Version compatibility matrix between core and plugin gems
- Plugin publishing workflow (publish plugins before core)
- Bundler local override documentation for cross-repo development
- CI integration testing with published gem dependencies
- Meta-gem vs. standalone plugin evaluation

### v1.0.0 — Production Release

**Target**: After PMC approval

- Stable API
- **YARD documentation** (#038): 80%+ coverage across all public APIs
- Complete operational documentation (HTTP, deployment, troubleshooting)
- Community-approved governance policy
- Production-ready CI/CD (generated pipelines)
- Published to RubyGems and GHCR
- OAuth 2.1 or mTLS authentication (#024, Phase 2)
- Per-user audit logging

## Planned Features

### Short Term (v0.x)

- [ ] ResponseHelper three-level semantics (#035)
- [ ] Project scaffolding tools (#032)
- [ ] HTTP security hardening (#036)
- [ ] Generated CI pipelines (#037)
- [ ] MCP conformance test suite integration
- [ ] Additional Puppet resource type information
- [ ] Voxbox container integration examples
- [ ] Policy version management tools
- [ ] AI provider vetting workflow
- [ ] Transport selection documentation (#022)
- [ ] systemd service packaging (#021)
- [ ] CI/CD pipeline templates (#025)

### Medium Term (v1.x)

- [ ] Cross-project navigation tools
- [ ] Dependency graph visualization
- [ ] Module quality scoring
- [ ] Automated migration assistance
- [ ] Metrics dashboard
- [ ] Central resource server deployment (#023, Phase 1-2)
- [ ] CI-specific output renderers (JUnit, SARIF) (#025)
- [ ] OAuth 2.1 / mTLS for HTTP transport (#024)
- [ ] Container image for CI services (#025)

### Long Term (v2.x)

- [ ] Multi-language support (Go, Python SDKs)
- [ ] Federation between MCP servers (#023, Topology C)
- [ ] Advanced provenance tracking
- [ ] Machine-readable policy format
- [ ] AAIF formal alignment
- [ ] Full multi-tenant centralized deployment (#023, Phase 4)
- [ ] Role-based access control (#024, Phase 3)
- [ ] Sandboxed execution for network-exposed tools (#023)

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

*Last updated: 2026-03-04*
