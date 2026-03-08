# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- **System package build** (#041): fpm-based packaging for `.deb` (and `.rpm`) with embedded Ruby 3.3.10.
  - **`packaging/build.sh`**: Orchestrates core package build — compiles Ruby from source, vendors runtime gems, stages app code, wrapper scripts, systemd unit, and configuration. All flags overridable via environment or `packaging/config.local.sh`.
  - **`packaging/build-plugin.sh`**: Builds the `openvox-mcp-puppet` plugin package. Installs plugin gem into the core package's vendor directory. Depends on `openvox-mcp (>= 0.3.0)`.
  - **Wrapper scripts**: `/opt/openvox-mcp/bin/openvox-mcp-{server,stdio}` set `GEM_HOME`, `GEM_PATH`, `PATH` and exec the embedded Ruby. Symlinked from `/usr/local/bin/`.
  - **Package scripts**: `preinst` creates system user/group, `postinst` enables systemd service, `prerm` stops service, `postrm` cleans up on purge.
  - **Default configuration**: `/etc/openvox-mcp/openvox-mcp.yml` (dpkg conffile) with auth, TLS, rate limiting, and origin validation defaults.
  - **Test Kitchen verification**: InSpec tests for package installation, embedded Ruby, systemd service, user creation, and HTTP smoke test. Vagrant/libvirt with Debian 12 and 13 platforms.

### Changed

- **systemd unit** updated to use embedded Ruby wrapper script at `/opt/openvox-mcp/bin/openvox-mcp-server` instead of requiring a system Ruby path. `WorkingDirectory` set to `/opt/openvox-mcp/app`.

## [0.3.0] - 2026-03-08

### Added

- **HTTP Security Hardening** (#036): Complete middleware stack for HTTP transport security.
  - **Authentication middleware**: Configurable API key (default), mTLS, OAuth 2.1 (stub), and none modes. Bearer token with constant-time comparison (`Rack::Utils.secure_compare`). Per-client keys, custom env var support.
  - **Origin validation middleware**: Allowlist-based Origin header validation. Default localhost-only, wildcard port matching, strict mode option. One-time warning for default allowlist.
  - **Rate limiting middleware**: Token bucket algorithm (in-memory, thread-safe). Tiered thresholds: 60 rpm unauthenticated, 300 rpm authenticated (configurable). Implementation selector: builtin, rack_attack (stub), proxy (bypass).
  - **Request size middleware**: Enforces 1 MB default body size limit. Returns 413 Payload Too Large with JSON-RPC error.
  - **Content-Type middleware**: Requires `application/json` on POST requests. Returns 415 Unsupported Media Type for non-JSON.
  - **CORS middleware**: Disabled by default. Handles preflight OPTIONS, configurable origins/methods/headers/max-age.
  - **`generate_api_key` MCP tool**: Generates `ovmcp_`-prefixed cryptographically secure API keys. Optionally writes hashed keys to keyfile.
  - **Host binding safety**: `--allow-remote` flag required for non-localhost binding. Prevents accidental exposure.
  - **TLS support**: `--tls-cert` and `--tls-key` CLI flags. Built-in Puma TLS via `Puma::Launcher`.
  - **Security logger**: `SemanticLogger`-based event logging. Three output modes (color, json, text), three levels (failures, all, audit), optional syslog appender.
  - **HTTP security configuration**: Full `http:` YAML config section with typed sub-configs for all security features.
  - **Server banner**: Security status display (TLS, auth, origin, rate limiting).
- **Multi-Key Authentication** (#039): Per-client API key support for production deployments.
  - **KeyHasher module**: SHA-256 + per-key random salt (default). Configurable `algo:` field per key entry supports sha256_salt, hmac_sha256, and sha3_256. Strategy pattern via HASHERS map. Constant-time comparison for all algorithms.
  - **Keyfile parser**: YAML keyfile (`openvox-mcp-keys.yml`) with hashed keys, per-client metadata, optional expiration. 0400 permission enforcement (stricter than SSH's 0600). SIGHUP-based reload with error recovery (keeps previous keys on failure). Near-expiry warnings (7 days). Soft limit at 50 keys.
  - **CLI key management**: `--generate-key --name NAME` (generate + append to keyfile), `--list-keys` (metadata only, no hashes), `--revoke-key --name NAME` (set enabled: false), `--rotate-key --name NAME` (revoke old + generate new). Creates keyfile with 0400 permissions if missing.
  - **Per-client identity**: Each authenticated request sets `env['openvox.client_id']` to the matched key name. Security logs include client identity for audit trails. Backward-compatible with single-key env var mode (`key_source: env`).
  - **Auto key source detection**: `key_source` defaults to `auto` — server detects keyfile at configured path and uses it automatically. Eliminates the need to explicitly set `key_source: keyfile` after `--generate-key`.
  - **PID file + auto-SIGHUP**: Server writes PID file (`tmp/openvox-mcp.pid`) on startup, cleans up on exit. Key management commands (`--generate-key`, `--revoke-key`, `--rotate-key`) automatically send SIGHUP to running server if PID file exists.
  - **systemd unit file**: `dist/openvox-mcp.service` with `ExecReload` for graceful key reload, security hardening options, and installation instructions.
  - **Client auth documentation**: HTTP transport examples in README and docs/plugins.md now include `headers` configuration with `Authorization: Bearer` for Claude Code, VS Code, and Cursor. Supports environment variable expansion (`${OPENVOX_MCP_API_KEY}`).

### Changed

- **Schemas extracted** from `Governance` to `Schemas` module for better separation of concerns and to stay within module size limits.
- **Server module** refactored for middleware integration and TLS support. Uses `Puma::Launcher` for TLS instead of `Rackup::Handler`.

### Dependencies

- Added `semantic_logger` (~> 4.17) runtime dependency for structured security logging.
- Added `rack-test` (~> 2.1) development dependency for middleware specs.

### Added

- **`ResponseHelper.finding()` method** (#035): New three-level response semantics — `success()` for compliant results, `finding()` for policy findings (isError: false), `error()` for genuine execution failures (isError: true). Prevents MCP clients from aborting sibling tool calls when a policy finding is returned.
- **`validate_commit` stage parameter** (#034): New `stage` parameter (`development`, `review`, `merge`) skips merge-time checks like Human-Reviewed-By during development, eliminating false failures on WIP commits.
- **Remediation hints** (#034): All finding responses now include actionable `remediation` text guiding users to fix issues (e.g., "Add 'Signed-off-by: Name <email>' trailer, or use 'git commit -s'"). Implemented in `validate_commit`, `validate_license`, and `check_file_access`.

### Changed

- **Puppet plugin extracted** to separate gem [`openvox-mcp-puppet`](https://github.com/OpenVoxProject/openvox-mcp-puppet) v0.2.0 per FD-6 (plugin architecture). The puppet plugin is now loaded via gem discovery rather than built-in registration.
- **Code quality**: All rubocop offenses resolved (48 files, 0 offenses). Configured `.rubocop.yml` with `rubocop-rspec` plugin, `NewCops: enable`, `TargetRubyVersion: 2.7`. Refactored long methods across governance, resources, configuration, server, and all tool/plugin modules. Deleted `.rubocop_todo.yml`.
- **Plugin gem dependency** made conditional: `openvox-mcp-puppet` moved to dev-only group with `File.directory?` guard so CI environments skip it when the sibling checkout is absent. Release-time gem packaging deferred to roadmap (#031).

### Removed

- Puppet plugin source and specs (moved to openvox-mcp-puppet gem)
- Built-in puppet plugin registration in `plugins.rb`
- `.rubocop_todo.yml` (all offenses resolved)

### Added

- Plugin usage and MCP client configuration guide (`docs/plugins.md`)
- MCP client configuration examples in README
- **Server plugin design complete** (S1-S8): 11 tools, 6 resources, deny-list PII stripping, container detection, Hiera resolution tree, security audit with severity levels
- Design issue #027: Container orchestration plugins brainstorm (community vote required)
- Design issue #028: Provenance file access model and YAML linting
- Design issue #029: External source URL validation and author accreditation
- Design issue #030: Tool discoverability for AI clients
- Design issue #031: Release preparation — plugin gem packaging

### Fixed

- **Provenance access model** (#028): `.ai-provenance.yml` moved from fully-protected `AI_FILES` to new `APPEND_ONLY_FILES` category. `check_file_access` now returns `append_via_tool: true` with `tool: record_provenance` instead of a hard deny, resolving the contradiction where `check_file_access` denied writes but `record_provenance` succeeded. Append-only integrity checks verify version preservation and entry count after each save.
- **YAML output** (#028): `Provenance.save()` now produces yamllint-compliant YAML with properly indented sequences and quoted special characters, replacing Ruby's `to_yaml` which caused 42+ yamllint errors in real-world provenance files.
- **External source validation** (#029): `validate_entry` now warns when `external_source` entries use bare domain URLs (too vague) or omit the `url` field entirely. Added `author` field to `Source` class for blog/forum post accreditation.
- **Tool discoverability** (#030): All 8 governance tool descriptions rewritten to be action-oriented with explicit usage triggers (e.g., `"ALWAYS call this before creating any git commit"`). This is the standard MCP mechanism for guiding AI tool usage — the description IS the instruction.
- **Reek configuration**: Fixed `.reek.yml` namespace (`OpenvoxMcp` → `OpenvoxMCP`) so exclusions actually match. Adjusted thresholds, added directory-level configs for plugins/tools. Renamed single-character block variables (`p` → `pat`/`path`/`part`, `o` → `org`). Added overcommit pre-commit hook for reek.

## [0.1.0] - 2026-02-26

### Added

#### Core MCP Server

- Initial implementation of OpenVox MCP Server
- MCP Ruby SDK v0.7.1 integration
- Both stdio and HTTP (Streamable HTTP) transports
- Plugin architecture with governance always loaded

#### Governance Tools (8)

- `validate_commit` - Validate commit message for AI policy compliance
- `check_disclosure` - Check AI disclosure trailers
- `check_file_access` - Check if file can be accessed/modified
- `get_policy` - Get AI policy information
- `get_tier` - Determine tier classification
- `format_trailer` - Generate AI disclosure trailers
- `validate_license` - Check license SPDX identifier
- `record_provenance` - Record AI provenance information

#### Policy Resources (8)

- `openvox://policy/summary` - AI policy summary
- `openvox://policy/full` - Complete policy (all 9 areas)
- `openvox://policy/licenses` - License allowlist
- `openvox://policy/dco` - DCO v1.1 text
- `openvox://policy/provenance-format` - Provenance file spec
- `openvox://policy/trailers` - Trailer reference
- `openvox://policy/deny-list` - Security deny-list
- `openvox://policy/protected-files` - Protected files list

#### Depth Plugins

**Puppet Plugin (4 tools, 2 resources)**

- `puppet/validate_manifest` - Validate manifest syntax and style
- `puppet/get_resource_types` - Resource type information
- `puppet/check_syntax` - Parser validation
- `puppet/get_facts_schema` - Facter facts schema

**Server Plugin (4 tools, 2 resources)**

- `server/validate_puppetfile` - Puppetfile validation
- `server/check_environment` - Environment structure checks
- `server/get_config` - Safe configuration retrieval
- `server/validate_hiera` - Hiera configuration validation

**Modules Plugin (4 tools, 3 resources)**

- `modules/validate_metadata` - metadata.json validation
- `modules/check_structure` - Directory structure checks
- `modules/get_info` - Module information retrieval
- `modules/migration_guide` - Migration guidance

#### Documentation

- Complete AI governance policy (9 areas, 36 sub-decisions)
- 18 documentation files per design specification
- Design conversation history with full decision provenance
- 15 community issues for ongoing discussion

#### CI/CD

- GitHub Actions workflows (CI, release)
- GitLab CI configuration
- Pre-commit hooks
- Dockerfile for container builds
- LicenseFinder license compliance integration (replaced ScanCode)

### Security

- Comprehensive deny-list for sensitive files
- Protected files list for governance-critical files
- Tier-based enforcement (mandatory for Tier 1/2, advisory for Tier 3)
- Network allowlist for safe endpoints

### Notes

This is the initial release for community review. The design was conducted as a structured dialog session with every decision documented for transparency.

The project implements AI governance following the AAIF (AI Assistance Implementation Framework) principles for the Puppet/OpenVox ecosystem.

---

[Unreleased]: https://github.com/OpenVoxProject/openvox-mcp/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/OpenVoxProject/openvox-mcp/compare/v0.1.0...v0.3.0
[0.1.0]: https://github.com/OpenVoxProject/openvox-mcp/releases/tag/v0.1.0
