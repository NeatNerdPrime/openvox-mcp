# Design Issue #040: Deployment & Transport Mode Separation

**SPDX-License-Identifier**: GPL-3.0-only
**Status**: Open
**Priority**: High
**Version**: v0.5.0 (Deployment & Packaging)
**Related**: #036 (HTTP Security), #039 (Multi-Key Auth)

## Problem Statement

The OpenVox MCP Server supports two transport modes (stdio and HTTP) with
fundamentally different deployment models, but the documentation, unit files,
and tooling do not clearly separate these concerns. This led to operational
failures when deploying the HTTP transport via systemd:

1. The systemd unit referenced a non-existent `openvox-mcp` system user
2. The `ExecStart` used `/usr/bin/env ruby` which fails under systemd's minimal PATH
3. The `WorkingDirectory` assumed `/opt/openvox-mcp` without installation instructions
4. No documentation existed for the stdio vs HTTP deployment distinction

## Transport Mode Characteristics

| Aspect | stdio | HTTP (systemd) |
|--------|-------|-----------------|
| **Process lifecycle** | Launched per session by MCP client | Long-running daemon |
| **User identity** | Active shell user | Dedicated system user `openvox-mcp` |
| **Authentication** | None needed (local pipe, same user) | Required (API key, mTLS) |
| **Ruby discovery** | Via PATH/shims (rbenv/rvm work) | Must be full binary path |
| **Configuration** | `.mcp.json` in client project | systemd unit + `.openvox-mcp.yml` |
| **Security** | Inherits user's file permissions | systemd hardening, `ProtectHome=yes` |
| **Plugins** | `--plugin` flag in MCP client args | Configured at server level |

## Decisions

### D40-1: System User Requirements (HTTP mode)

When running as a systemd service, the server MUST run as a dedicated system
user with the following properties:

- **Username**: `openvox-mcp`
- **Group**: `openvox-mcp`
- **System user**: Yes (`--system` flag — UID in system range)
- **Home directory**: None (`--no-create-home`)
- **Login shell**: `/usr/sbin/nologin`
- **File ownership**: All server files owned by `openvox-mcp:openvox-mcp`

Creation command:
```bash
sudo useradd --system --no-create-home --shell /usr/sbin/nologin openvox-mcp
```

**Rationale**: Principle of least privilege. A system user without home directory
or login shell limits the attack surface if the server process is compromised.
The `--system` flag ensures the UID falls in the system range (typically <1000)
and does not appear in login screens.

### D40-2: Ruby Binary Path (HTTP mode)

The systemd unit MUST NOT use `/usr/bin/env ruby` because systemd runs with a
minimal PATH that excludes rbenv/rvm shims. The `ExecStart` directive must
specify the full path to the ruby binary.

Users must discover their ruby binary path with:
```bash
ruby -e 'puts RbConfig.ruby'
```

### D40-3: No Embedded Ruby (v0.3.0)

The project does not ship an embedded Ruby runtime. This is a deliberate scope
decision for v0.3.0. Container images (v0.5.0) will bundle Ruby, eliminating
this deployment friction. Until then, a system-wide Ruby installation is a
prerequisite for HTTP mode.

### D40-4: stdio Needs No Special Configuration

stdio mode launches via the MCP client, inherits the user's full shell
environment, and has no authentication requirements. This is by design:
stdio pipes are same-user, same-machine — the OS provides the security boundary.

Documentation must not add unnecessary ceremony to stdio setup.

## Implementation Status

- [x] systemd unit file (`dist/openvox-mcp.service`) — fixed with user creation docs
- [x] Deployment guide (`docs/deployment.md`) — stdio vs HTTP distinction
- [x] Client auth documentation — `.mcp.json` with `headers` field
- [ ] Container image (v0.5.0) — eliminates Ruby path issues
- [ ] Package manager integration (v0.6.0) — auto-creates user via postinst

## Observations for Future Work

1. **Acceptance testing**: This class of deployment failure is not caught by unit
   tests or CI. A test-kitchen or Vagrant-based acceptance test suite would
   verify the full systemd lifecycle (user creation → install → start → key
   management → client connection → reload → stop).

2. **Plugin gems in systemd**: When the server runs as `openvox-mcp` user,
   plugin gems must be installed in a GEM_PATH accessible to that user. This
   interacts with the `bundle install --deployment` workflow.

3. **Config file location**: The server currently looks for `.openvox-mcp.yml`
   in the working directory. For systemd deployments, a fixed path like
   `/etc/openvox-mcp/config.yml` may be more appropriate.
