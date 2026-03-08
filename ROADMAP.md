# OpenVox MCP Server Roadmap

This document outlines the planned development roadmap for the OpenVox MCP Server.

## Current Status: v0.3.0 (HTTP Security + Multi-Key Auth — Implementation Complete)

All v0.3.0 features are implemented on the `multi-key-authentication` branch
(not yet merged to main). The comprehensive audit (2026-03-04) identified
critical security gaps that are now resolved. Remaining work focuses on
packaging, deployment tooling, and plugin depth.

## Version Timeline

### v0.1.0 — Community Review :white_check_mark: RELEASED

- Core MCP server implementation
- 8 governance tools, 8 policy resources
- 3 depth plugins (puppet, server, modules)
- Full documentation (18 documents)
- CI/CD configuration (GitLab, GitHub Actions)
- RFC for community discussion

### v0.2.0 — UX & Governance Reform :white_check_mark: COMPLETE

- **ResponseHelper reform** (#035): three-level semantics (success/finding/error)
- Cascading sibling failure fix (#033)
- `validate_commit` stage parameter (development/review/merge)
- Remediation hints in validation responses
- Puppet plugin extracted to separate gem (`openvox-mcp-puppet` v0.2.0)

### v0.3.0 — HTTP Security Hardening :white_check_mark: IMPLEMENTATION COMPLETE

- **Authentication middleware** (#036, H1): API key (Bearer), mTLS, OAuth 2.1 (stub)
- **Multi-key authentication** (#039, K1-K6): per-client keyfile, SHA-256+salt hashing
- **CLI key management**: --generate-key, --list-keys, --revoke-key, --rotate-key
- **Origin header validation** (H3): allowlist-based, localhost default
- **TLS/HTTPS** (H2): built-in Puma TLS via `--tls-cert` / `--tls-key`
- **Rate limiting** (H4): token bucket (builtin), tiered 60/300 rpm
- **Request size limits** (H5): 1 MB default, 413 Payload Too Large
- **CORS** (H6): disabled by default, configurable
- **Security event logging** (H7): SemanticLogger, structured output
- **Host binding safety** (H8): `--allow-remote` required for non-localhost
- **Auto key source detection**: keyfile auto-discovered if present
- **PID file + auto-SIGHUP**: key management commands notify running server
- **systemd unit file**: `dist/openvox-mcp.service` with ExecReload
- **Installation documentation**: from source, gem, Docker, package (placeholder)

### v0.4.0 — Integration & Deployment

**Target**: After CI generation questionnaire (CI1-CI4) resolution

- Generated CI pipelines (#037, CI1-CI4): CCCR pattern for all projects
- MCP protocol conformance testing
- Project scaffolding tools (#032, SC1-SC8)
- Performance optimization
- Transport selection documentation (#022)

### v0.5.0 — Deployment & Packaging :arrow_left: CRITICAL PATH

**Target**: TBD — **now higher priority due to HTTP transport friction**

Without embedded Ruby packaging, the HTTP transport requires too much end-user
configuration (Ruby version management, gem paths, systemd unit customization).
This version eliminates that friction.

- **System packages** (.deb, .rpm) with embedded Ruby (#041)
  - Packaging tool selection (Omnibus, fpm, or Nix)
  - Auto-create `openvox-mcp` system user via postinst
  - Install to `/opt/openvox-mcp/` with vendored Ruby + gems
  - Bundled systemd unit file, auto-enabled on install
- **Container images** published to GHCR (`ghcr.io/openvoxproject/openvox-mcp`)
- CI-specific renderers: JUnit XML, SARIF, GitLab Code Quality (#025)
- CLI wrapper `openvox-mcp-check` for pipeline use (#025)

### v0.6.0 — Release Preparation

**Target**: Before v1.0.0

- Plugin gem packaging: RubyGems dependencies instead of local paths (#031)
- Version compatibility matrix (core + plugin gems)
- Plugin publishing workflow
- Bundler local override docs for cross-repo development
- Meta-gem vs. standalone plugin evaluation

### v1.0.0 — Production Release

**Target**: After PMC approval

- Stable API
- **YARD documentation** (#038): 80%+ coverage across public APIs
- Complete operational documentation
- Community-approved governance policy
- Published to RubyGems and GHCR
- OAuth 2.1 authentication (#024, Phase 2)
- Per-user audit logging

## Planned Features

### Short Term (v0.x)

- [x] ResponseHelper three-level semantics (#035)
- [x] HTTP security hardening (#036)
- [x] Multi-key authentication (#039)
- [x] systemd unit file (#040)
- [x] Installation documentation (4 methods)
- [ ] Project scaffolding tools (#032)
- [ ] Generated CI pipelines (#037)
- [ ] MCP conformance test suite integration
- [ ] Transport selection documentation (#022)
- [ ] System packages with embedded Ruby (#041)

### Medium Term (v1.x)

- [ ] Cross-project navigation tools
- [ ] Dependency graph visualization
- [ ] Module quality scoring
- [ ] Automated migration assistance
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

### openvox-mcp-puppet (v0.2.0 — available)

- [x] 15 tools, 6 resources, 4 renderers
- [ ] Full resource type documentation
- [ ] Custom type discovery
- [ ] Catalog compilation validation
- [ ] r10k integration

### openvox-mcp-server (design complete)

- [ ] PuppetDB integration
- [ ] Code manager integration
- [ ] Certificate management tools
- [ ] Environment caching

### openvox-mcp-modules (design pending — M1-M8)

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

*Last updated: 2026-03-08*
