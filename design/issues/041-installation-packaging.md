# Design Issue #041: Installation & Packaging Strategy

**SPDX-License-Identifier**: GPL-3.0-only
**Status**: Open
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

## Current State (v0.3.0)

- **From source**: Works. Documented in `docs/install-from-source.md`.
- **Gem install**: Works (after commit). Documented in `docs/install-gem.md`.
- **Docker**: Works. Dockerfile updated for v0.3.0. Documented in `docs/install-docker.md`.
- **System package**: Not implemented. Placeholder at `docs/install-package.md`.

## Design Decisions Needed (for v0.5.0)

### P1: Packaging Tool Selection

Options:
- **Omnibus** (Chef/Puppet pattern): Mature, handles embedded Ruby + vendored
  gems. Used by Puppet for AIO packages. Heavy but battle-tested.
- **fpm** (Effing Package Management): Simpler, creates .deb/.rpm from
  directories. Would require separate Ruby compilation step.
- **Nix**: Reproducible builds, but requires Nix on the build system.
  Less familiar to most contributors.

### P2: Installation Layout

Proposed (following Puppet AIO convention):

```
/opt/openvox-mcp/
├── embedded/
│   ├── bin/ruby              # Vendored Ruby binary
│   ├── lib/                  # Ruby stdlib + gems
│   └── ssl/                  # CA certificates
├── bin/
│   ├── openvox-mcp-server    # Wrapper script (sets GEM_HOME, invokes embedded Ruby)
│   └── openvox-mcp-stdio
├── lib/                      # Application code
├── conf/                     # Policy configuration
└── var/
    └── tmp/                  # PID file, runtime state
```

### P3: System User Management

The postinst script should:
- Create `openvox-mcp` user if not exists
- Create `openvox-mcp` group if not exists
- Set ownership on `/opt/openvox-mcp/var/`
- Install and enable systemd unit

The postrm script should:
- NOT remove the user (data preservation)
- Remove the systemd unit on purge

### P4: Target Distributions

Initial targets:
- Debian 12 (bookworm)
- Ubuntu 24.04 LTS (noble)
- RHEL 9 / Rocky 9 / AlmaLinux 9

Deferred:
- SUSE
- Arch Linux
- macOS (Homebrew)

### P5: Container Image Distribution

Pre-built images should be published to:
- GHCR (`ghcr.io/openvoxproject/openvox-mcp`)
- Docker Hub (optional, for discoverability)

### P6: Ruby Version Policy

The embedded Ruby version should:
- Match the project's minimum Ruby requirement (currently >= 3.3.10)
- Be updated on a quarterly cadence or on security advisories
- Be independent of the host's system Ruby

## Reference: nncc Packaging Model

The nncc project (`~/git/Neatnerds/NNCO/nncc/`) can serve as a reference for
packaging patterns. Evaluate its approach before implementing.

## Implementation Dependencies

- v0.3.0 features must be stable and committed
- CI pipeline must build cleanly on all target platforms
- Gem specification must correctly include all files
- Dockerfile must produce working images

## Questionnaire

A separate questionnaire (P1-P6) should be created before implementation to
formalize the packaging decisions with the project lead.
