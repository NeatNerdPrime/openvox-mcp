# Install via System Package

**SPDX-License-Identifier**: GPL-3.0-only

**Status**: Planned for v0.5.0 (Deployment & Packaging)

## Overview

System packages (.deb, .rpm) with an embedded Ruby runtime are the ideal
installation method for users who want "install and go" without managing a Ruby
environment. The package would:

- Install to `/opt/openvox-mcp/` with a vendored Ruby and all gems
- Create the `openvox-mcp` system user automatically (via postinst)
- Install and enable the systemd unit file
- Place a default configuration at `/etc/openvox-mcp/config.yml`
- Add `openvox-mcp-server` and `openvox-mcp-stdio` to PATH

## Current Status

This installation method is **not yet available**. It is tracked as a roadmap
item for v0.5.0. See [design issue #041](../design/issues/041-installation-packaging.md)
for the design discussion.

## Why This Doesn't Exist Yet

Building system packages with embedded Ruby requires:

1. **A packaging tool** (Omnibus, fpm, or Nix) to compile Ruby from source
   and vendor all gems into a self-contained directory
2. **Multi-distro CI** to build for Debian, Ubuntu, RHEL, and SUSE
3. **Package signing** and repository hosting
4. **Ongoing maintenance** of the embedded Ruby version

This is a significant infrastructure investment that is deferred until the
core server functionality is stable.

## Alternatives Available Now

| Method | Ruby Required | Setup Effort | Best For |
|--------|--------------|--------------|----------|
| [Docker](install-docker.md) | No | Low | Quick setup, container environments |
| [Gem](install-gem.md) | Yes (user-managed) | Medium | Power users, gem dependencies |
| [From source](install-from-source.md) | Yes (user-managed) | Medium | Developers |
| Package (this page) | No (embedded) | Lowest | Not yet available |

For the lowest-effort setup today, use [Docker](install-docker.md).

## Contributing

If you're interested in packaging openvox-mcp for a specific distribution,
see [CONTRIBUTING.md](../CONTRIBUTING.md) and open an issue on GitHub.
