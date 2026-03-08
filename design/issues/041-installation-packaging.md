# Design Issue #041: Installation & Packaging Strategy

**SPDX-License-Identifier**: GPL-3.0-only
**Status**: Implemented (fpm)
**Priority**: Medium
**Version**: v0.5.0 (Deployment & Packaging)
**Related**: #040 (Deployment & Transport Modes)

## Problem Statement

The OpenVox MCP Server requires a Ruby runtime but does not ship one. This
creates friction for users who are not Ruby developers. Four installation
methods are needed to serve different audiences:

| Method | Target Audience | Ruby Shipped? |
|--------|----------------|---------------|
| From source | Developers | No — user-managed |
| Gem install | Ruby power users | No — user-managed |
| Docker / Podman | Container users | Yes — in image |
| System package | Everyone else | Yes — embedded |

## Current State (v0.5.0)

- **From source**: Works. Documented in `docs/install-from-source.md`.
- **Gem install**: Works. Documented in `docs/install-gem.md`.
- **Docker**: Works. Dockerfile updated for v0.3.0. Documented in `docs/install-docker.md`.
- **System package**: Implemented via fpm. Documented in `docs/install-package.md`.

## Decisions Made

### P1: Packaging Tool — fpm

**Decision**: fpm (Effing Package Management) v1.17.0

**Rationale**: Omnibus is battle-tested but heavyweight — it pulls in Chef,
requires a dedicated build cookbook, and has a steep learning curve. For a
project with a single Ruby app + one plugin gem, fpm provides the right level
of abstraction. The build script compiles Ruby via ruby-build, vendors gems,
and calls fpm to produce a .deb or .rpm.

**Trade-off accepted**: fpm requires us to manage the Ruby compilation step
ourselves (Omnibus automates it). This is a ~30-line bash section that calls
ruby-build. Acceptable given the simplicity gain elsewhere.

### P2: Installation Layout

```
/opt/openvox-mcp/
├── ruby/                         # Embedded Ruby 3.3.10
│   ├── bin/ruby
│   └── lib/ruby/3.3.0/
├── app/                          # Application code
│   ├── lib/openvox_mcp/
│   ├── bin/openvox-mcp-server
│   └── bin/openvox-mcp-stdio
├── vendor/ruby/3.3.0/            # GEM_HOME — all runtime gems
├── bin/                          # Wrapper scripts (set env + exec)
│   ├── openvox-mcp-server
│   └── openvox-mcp-stdio
└── var/
    ├── tmp/                      # PID files
    └── keys/                     # Keyfile directory

/etc/openvox-mcp/
└── openvox-mcp.yml               # Configuration (dpkg conffile)

/etc/systemd/system/
└── openvox-mcp.service           # systemd unit (dpkg conffile)

/usr/local/bin/
├── openvox-mcp-server → /opt/openvox-mcp/bin/
└── openvox-mcp-stdio  → /opt/openvox-mcp/bin/
```

**Difference from initial proposal**: `embedded/` directory renamed to `ruby/`
for clarity. Separate `app/` directory for application code so the wrapper
scripts can set `WorkingDirectory` correctly.

### P3: System User Management

- `preinst`: Creates `openvox-mcp` system user and group
- `postinst`: Sets ownership on `/opt/openvox-mcp/var/`, enables systemd unit
- `prerm`: Stops service
- `postrm` (purge only): Disables service, removes runtime state
- **User is NOT removed on purge** — preserves data ownership

### P4: Target Distributions

Initial targets:
- Debian 12 (bookworm) — primary
- Debian 13 (trixie) — tested

Planned:
- Ubuntu 24.04 LTS (noble)
- RHEL 9 / Rocky 9 / AlmaLinux 9 (via `--type rpm`)

### P5: Plugin Package Architecture

The `openvox-mcp-puppet` plugin is built as a separate package that depends on
the core `openvox-mcp` package. It installs the plugin gem into the core
package's `vendor/ruby/3.3.0/` directory, where the plugin loader
(`Gem::Specification` discovery) finds it.

### P6: Ruby Version Policy

- Embedded Ruby 3.3.10 (latest 3.3.x patch)
- Built from source via `ruby-build`
- Stripped of docs, `.o` files, and debug symbols (~50% size reduction)
- Independent of system Ruby

## Build Configuration

All fpm flags are configurable via environment variables in
`packaging/config.sh`. Users can override any value:

```bash
PKG_VENDOR="Vox Pupuli" bash packaging/build.sh
```

Or create `packaging/config.local.sh` (gitignored) for persistent overrides.

## Verification

Test Kitchen with InSpec tests verifies:
- Package installs cleanly
- Embedded Ruby works
- Wrapper scripts are in PATH
- systemd unit is enabled
- Service starts and returns 401 (no key configured)
- Plugin package installs and is discoverable

## Build Dependencies (not in package)

The build host needs: `gcc`, `make`, `libssl-dev`, `zlib1g-dev`, `libyaml-dev`,
`libffi-dev`, `libreadline-dev`, `ruby-build`, `fpm`.

## Runtime Dependencies (in package metadata)

`libc6`, `libssl3`, `zlib1g`, `libyaml-0-2`.

## Reference

- Build script: `packaging/build.sh`
- Plugin build: `packaging/build-plugin.sh`
- Configuration: `packaging/config.sh`
- Test Kitchen: `packaging/kitchen.yml`
- Install docs: `docs/install-package.md`
