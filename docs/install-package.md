# Install via System Package

**SPDX-License-Identifier**: GPL-3.0-only

## Overview

System packages (`.deb`, `.rpm`) ship a self-contained Ruby runtime, all
vendored gems, and a systemd service unit. No Ruby installation or gem
management required.

The package installs to `/opt/openvox-mcp/` with:
- Embedded Ruby 3.3.10 (independent of system Ruby)
- All runtime gems pre-compiled with native extensions
- Wrapper scripts in PATH (`openvox-mcp-server`, `openvox-mcp-stdio`)
- systemd service unit (enabled on install)
- Default configuration at `/etc/openvox-mcp/openvox-mcp.yml`

## Install (Debian/Ubuntu)

```bash
# Download the .deb (replace URL with actual release location)
curl -LO https://github.com/OpenVoxProject/openvox-mcp/releases/download/v0.3.0/openvox-mcp_0.3.0_amd64.deb

# Install
sudo apt install ./openvox-mcp_0.3.0_amd64.deb

# Optional: install the Puppet plugin
curl -LO https://github.com/OpenVoxProject/openvox-mcp/releases/download/v0.3.0/openvox-mcp-puppet_0.2.0_amd64.deb
sudo apt install ./openvox-mcp-puppet_0.2.0_amd64.deb
```

## Post-Install Setup

### 1. Generate an API Key

```bash
sudo -u openvox-mcp openvox-mcp-server --generate-key --name first-client
```

Save the displayed key — it will not be shown again.

### 2. Review Configuration

```bash
sudo editor /etc/openvox-mcp/openvox-mcp.yml
```

Key settings:
- `server.port` — default 9393
- `server.host` — default 127.0.0.1 (localhost only)
- `http.authentication.type` — default `api_key`
- `http.tls.enabled` — default `false`

### 3. Start the Service

```bash
sudo systemctl start openvox-mcp
sudo systemctl status openvox-mcp
```

### 4. Verify

```bash
# Should return 401 (no key)
curl -s -o /dev/null -w "%{http_code}" http://localhost:9393

# Should return 200 (with key)
curl -s -o /dev/null -w "%{http_code}" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  http://localhost:9393
```

## Key Management

```bash
# Generate a new key
sudo -u openvox-mcp openvox-mcp-server --generate-key --name new-client

# List keys (metadata only, no hashes)
sudo -u openvox-mcp openvox-mcp-server --list-keys

# Revoke a key
sudo -u openvox-mcp openvox-mcp-server --revoke-key --name old-client

# Rotate a key (revoke old + generate new)
sudo -u openvox-mcp openvox-mcp-server --rotate-key --name existing-client
```

The server auto-reloads keys via SIGHUP. You can also trigger a manual reload:

```bash
sudo systemctl reload openvox-mcp
```

## Package Layout

```
/opt/openvox-mcp/
├── ruby/                         # Embedded Ruby 3.3.10
├── app/                          # Application code
│   ├── lib/openvox_mcp/
│   ├── bin/openvox-mcp-server
│   └── bin/openvox-mcp-stdio
├── vendor/ruby/3.3.0/            # Vendored gems (GEM_HOME)
├── bin/                          # Wrapper scripts
│   ├── openvox-mcp-server
│   └── openvox-mcp-stdio
└── var/
    ├── tmp/                      # PID files
    └── keys/                     # Keyfile directory

/etc/openvox-mcp/
└── openvox-mcp.yml               # Configuration (preserved on upgrade)

/etc/systemd/system/
└── openvox-mcp.service           # systemd unit

/usr/local/bin/
├── openvox-mcp-server → /opt/openvox-mcp/bin/openvox-mcp-server
└── openvox-mcp-stdio  → /opt/openvox-mcp/bin/openvox-mcp-stdio
```

## Upgrading

```bash
# Download new version
sudo apt install ./openvox-mcp_0.4.0_amd64.deb
```

Your `/etc/openvox-mcp/openvox-mcp.yml` is preserved (dpkg conffile).
The service restarts automatically after upgrade.

## Uninstall

```bash
# Remove (keeps config and user)
sudo apt remove openvox-mcp

# Purge (removes config and runtime state, keeps user)
sudo apt purge openvox-mcp
```

## Building from Source

To build the `.deb` package yourself:

```bash
# Install build dependencies
sudo apt install gcc make libssl-dev zlib1g-dev libyaml-dev libffi-dev libreadline-dev

# Install fpm
gem install fpm

# Build the package
cd openvox-mcp
bash packaging/build.sh --version 0.3.0

# Package is in pkg/
ls -lh pkg/openvox-mcp_0.3.0_amd64.deb
```

See `packaging/build.sh --help` for all options, or read the
[Packaging Guide](packaging-guide.md) for the full build, test, and
verification workflow including Test Kitchen integration tests.

## Supported Distributions

| Distribution | Status |
|--------------|--------|
| Debian 12 (bookworm) | Supported |
| Debian 13 (trixie) | Supported |
| Ubuntu 24.04 LTS | Planned |
| RHEL 9 / Rocky 9 | Planned (`.rpm`) |

## Alternatives

| Method | Ruby Required | Best For |
|--------|--------------|----------|
| [Docker](install-docker.md) | No | Quick setup, containers |
| [Gem](install-gem.md) | Yes | Ruby power users |
| [From source](install-from-source.md) | Yes | Developers |
| **Package (this page)** | **No** | **Production servers** |
