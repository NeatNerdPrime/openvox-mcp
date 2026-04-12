# Getting Started with OpenVox MCP Server

**SPDX-License-Identifier**: GPL-3.0-only

This guide takes you from zero to a working OpenVox MCP server connected to
your AI coding assistant. Follow the path that matches your setup.

## Choose Your Path

| I want to... | Method | Time | Auth needed? |
|--------------|--------|------|--------------|
| Try it locally with Claude Code | [stdio (quick start)](#path-a-stdio-local-development) | 5 min | No |
| Run a shared server for my team | [HTTP from package](#path-b-http-from-system-package) | 10 min | Yes (API key) |
| Develop/contribute to the MCP | [From source](#path-c-from-source-development) | 15 min | Optional |
| Run in a container | [Docker/Podman](#path-d-docker--podman) | 5 min | Yes (API key) |

---

## Path A: stdio (Local Development)

**Best for**: Individual developers using Claude Code, Cursor, or VS Code.
The MCP client launches the server process directly — no daemon, no auth.

### Prerequisites

- Ruby >= 3.2.0 (3.3.10 recommended)
- Bundler (`gem install bundler`)

### Step 1: Install

```bash
# Option 1: From the system package (no Ruby needed)
sudo apt install ./openvox-mcp_0.3.3_amd64.deb

# Option 2: From RubyGems
gem install openvox-mcp

# Option 3: From source
git clone https://github.com/OpenVoxProject/openvox-mcp.git
cd openvox-mcp && bundle install
```

### Step 2: Configure Your AI Tool

**Claude Code** — add to your project's `.mcp.json`:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

> If installed from source, use the full path:
> `"/path/to/openvox-mcp/bin/openvox-mcp-stdio"`

**Cursor / VS Code** — add to MCP settings:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

### Step 3: Verify

Open your AI tool and ask it to run an MCP tool:

```
Use the get_tier tool to classify the openvox-puppet repository.
```

You should see the tool execute and return a tier classification.

**Done!** The server starts and stops automatically with each session.

---

## Path B: HTTP from System Package

**Best for**: Production servers, shared team environments, CI/CD pipelines.
Runs as a systemd service with API key authentication.

### Step 1: Install the Package

```bash
# Download (replace with actual release URL)
curl -LO https://releases.openvox.org/mcp/openvox-mcp_0.3.3_amd64.deb

# Install
sudo apt install ./openvox-mcp_0.3.3_amd64.deb
```

The package:
- Creates the `openvox-mcp` system user
- Installs embedded Ruby 3.3.10 + all gems to `/opt/openvox-mcp/`
- Places config at `/etc/openvox-mcp/openvox-mcp.yml`
- Installs and enables the systemd service

### Step 2: Generate Your First API Key

```bash
sudo -u openvox-mcp openvox-mcp-server --generate-key --name my-first-client
```

**Save the printed key immediately** — it is shown only once and cannot be
recovered. The keyfile stores only the salted hash.

### Step 3: Start the Service

```bash
sudo systemctl start openvox-mcp
sudo systemctl status openvox-mcp
```

Expected output:
```
● openvox-mcp.service - OpenVox MCP Server
     Active: active (running)
     └─ "puma 6.6.1 (tcp://localhost:9393) [app]"
```

### Step 4: Connect Your AI Tool

**Claude Code** — add to `.mcp.json` in your project:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer YOUR_API_KEY_HERE"
      }
    }
  }
}
```

**Using an environment variable** (recommended for shared configs):

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer ${OPENVOX_MCP_API_KEY}"
      }
    }
  }
}
```

Then set `OPENVOX_MCP_API_KEY` in your shell profile.

### Step 5: Verify

```bash
# Test auth enforcement (should return 401)
curl -s -o /dev/null -w "%{http_code}" http://localhost:9393/mcp

# Test with valid key (should return 200 or 202)
curl -s -o /dev/null -w "%{http_code}" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_API_KEY_HERE" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"test","version":"1.0"}}}' \
  http://localhost:9393/mcp
```

### Step 6: View Logs

```bash
# Follow logs
journalctl -u openvox-mcp -f

# Last 50 lines
journalctl -u openvox-mcp -n 50
```

---

## Path C: From Source (Development)

See [install-from-source.md](install-from-source.md) for the full guide.

Quick version:

```bash
git clone https://github.com/OpenVoxProject/openvox-mcp.git
cd openvox-mcp
bundle install

# stdio mode (development)
bin/openvox-mcp-stdio

# HTTP mode (needs a key)
bin/openvox-mcp-server --generate-key --name dev-client
bin/openvox-mcp-server
```

---

## Path D: Docker / Podman

See [install-docker.md](install-docker.md) for the full guide.

Quick version:

```bash
docker run -d --name openvox-mcp \
  -p 9393:9393 \
  -e OPENVOX_MCP_API_KEY=ovmcp_your_key_here \
  ghcr.io/openvoxproject/openvox-mcp:0.3.3
```

---

## What's Next?

| Topic | Guide |
|-------|-------|
| Managing API keys | [Key Management](#key-management) below |
| Service operations | [Operations Guide](operations.md) |
| Enabling TLS | [Deployment Guide](deployment.md) |
| Installing plugins | [Plugin Guide](plugins.md) |
| Configuration reference | [Architecture](architecture.md) |
| Building packages | [Packaging Guide](packaging-guide.md) |

---

## Key Management

### Generate a Key for Each Client

Each AI tool or CI pipeline should have its own key for audit trails:

```bash
# From package install
sudo -u openvox-mcp openvox-mcp-server --generate-key --name claude-code
sudo -u openvox-mcp openvox-mcp-server --generate-key --name cursor-ide
sudo -u openvox-mcp openvox-mcp-server --generate-key --name ci-pipeline

# From source install
bin/openvox-mcp-server --generate-key --name claude-code
```

### List Keys

```bash
sudo -u openvox-mcp openvox-mcp-server --list-keys
```

Output shows metadata only (no hashes):

```
NAME                 CREATED      EXPIRES      STATUS
--------------------------------------------------------
claude-code          2026-03-18   never        active
cursor-ide           2026-03-18   never        active
ci-pipeline          2026-03-18   2026-06-18   active
```

### Revoke a Compromised Key

```bash
sudo -u openvox-mcp openvox-mcp-server --revoke-key --name compromised-client
```

The server auto-reloads the keyfile. The revoked key is rejected immediately.

### Rotate a Key

```bash
sudo -u openvox-mcp openvox-mcp-server --rotate-key --name claude-code
```

This revokes the old key and generates a new one. Update the client config
with the new key.

---

## Available Tools

After connecting, your AI tool has access to these governance tools:

| Tool | What it does |
|------|-------------|
| `validate_commit` | Checks commit messages for AI policy compliance |
| `check_disclosure` | Verifies AI disclosure trailers are present |
| `check_file_access` | Checks if a file can be accessed/modified |
| `get_policy` | Retrieves AI governance policy for a specific area |
| `get_tier` | Classifies a repository's governance tier |
| `format_trailer` | Generates properly formatted AI disclosure trailers |
| `validate_license` | Checks SPDX license identifiers |
| `record_provenance` | Records AI provenance information |
| `generate_api_key` | Generates API keys (HTTP mode only) |

### With Plugins

Install `openvox-mcp-puppet` for 15 additional Puppet-specific tools:

```bash
# From package
sudo apt install ./openvox-mcp-puppet_0.2.0_amd64.deb

# From gem
gem install openvox-mcp-puppet
```

---

## Troubleshooting

### "Connection refused" from AI tool

1. Check the service is running: `sudo systemctl status openvox-mcp`
2. Check the port: `ss -tlnp | grep 9393`
3. Check logs: `journalctl -u openvox-mcp -n 20`

### "Unauthorized" (401) responses

1. Verify your API key is correct and active: `sudo -u openvox-mcp openvox-mcp-server --list-keys`
2. Check the Authorization header format: `Bearer ovmcp_...`
3. Ensure the key hasn't expired

### stdio mode: "command not found"

Use the full path to the binary:
- Package install: `/opt/openvox-mcp/bin/openvox-mcp-stdio`
- Symlink: `/usr/local/bin/openvox-mcp-stdio`
- Source: `/path/to/openvox-mcp/bin/openvox-mcp-stdio`

### Service won't start after package upgrade

```bash
sudo systemctl daemon-reload
sudo systemctl restart openvox-mcp
```

This is needed if the systemd unit file changed between versions.
