# Deployment Guide

**SPDX-License-Identifier**: GPL-3.0-only

## Transport Modes

The OpenVox MCP Server supports two transport modes with different deployment
requirements:

| Aspect | stdio | HTTP (systemd) |
|--------|-------|-----------------|
| Process model | Launched by MCP client per session | Long-running daemon |
| User | Active shell user | Dedicated system user `openvox-mcp` |
| Authentication | None (local pipe) | API key (Bearer token) |
| Configuration | `.mcp.json` in client project | `.openvox-mcp.yml` + systemd unit |
| Ruby | User's rbenv/rvm/system Ruby | System-wide Ruby binary |
| Security | Inherits user permissions | systemd hardening, TLS, keyfile perms |

### stdio Mode (Development)

The MCP client (Claude Code, Cursor, etc.) launches the server process directly.
The server runs as the current shell user and communicates via stdin/stdout.

**No special setup required.** Configure your MCP client to launch the server:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

The server inherits the user's environment, PATH, and Ruby version. rbenv/rvm
shims work normally because the shell environment is preserved.

### HTTP Mode (Production / Shared)

The server runs as a long-running daemon, typically managed by systemd.
Multiple MCP clients connect over HTTP with Bearer token authentication.

**This mode requires a dedicated system user and explicit Ruby path configuration.**

## HTTP Deployment Steps

### Step 1: Create the System User

The server runs as a dedicated system user with no home directory and no login
shell. This follows the principle of least privilege.

```bash
sudo useradd --system --no-create-home --shell /usr/sbin/nologin openvox-mcp
```

Verify:

```bash
id openvox-mcp
# uid=998(openvox-mcp) gid=998(openvox-mcp) groups=998(openvox-mcp)
```

### Step 2: Install the Server

```bash
# Clone to the installation directory
sudo mkdir -p /opt/openvox-mcp
sudo git clone https://github.com/OpenVoxProject/openvox-mcp.git /opt/openvox-mcp

# Create the tmp directory for PID file
sudo mkdir -p /opt/openvox-mcp/tmp

# Set ownership
sudo chown -R openvox-mcp:openvox-mcp /opt/openvox-mcp
```

### Step 3: Install Ruby Dependencies

The server requires Ruby >= 3.3.10 and Bundler. The ruby binary path must be
known — systemd does not use rbenv/rvm shims.

```bash
# Find your ruby binary path
ruby -e 'puts RbConfig.ruby'
# Example output: /usr/bin/ruby
#            or:  /home/user/.rbenv/versions/3.3.10/bin/ruby

# Install gems as the openvox-mcp user
sudo -u openvox-mcp bash -c 'cd /opt/openvox-mcp && bundle install --deployment'
```

> **Note**: If you want to skip manual Ruby setup, install the system package
> instead — it ships an embedded Ruby 3.3.10 with all gems vendored. See
> [install-package.md](install-package.md). The steps below are for
> source-based HTTP deployments where you manage Ruby yourself.

### Step 4: Generate the First API Key

```bash
sudo -u openvox-mcp /opt/openvox-mcp/bin/openvox-mcp-server \
  --generate-key --name first-client
```

Save the printed key immediately — it cannot be recovered from the keyfile.

### Step 5: Install the systemd Unit

```bash
# Copy the unit file
sudo cp /opt/openvox-mcp/dist/openvox-mcp.service /etc/systemd/system/

# Edit the ExecStart line to use your ruby binary path
sudo $EDITOR /etc/systemd/system/openvox-mcp.service

# Reload systemd and start
sudo systemctl daemon-reload
sudo systemctl enable --now openvox-mcp

# Verify
sudo systemctl status openvox-mcp
journalctl -u openvox-mcp -f
```

### Step 6: Configure MCP Clients

Each AI tool needs the server URL and the API key from Step 4.

**Claude Code** (`.mcp.json` in project root):

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer ovmcp_your_key_here"
      }
    }
  }
}
```

Or use an environment variable:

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

## Key Management

All key management commands must run as the `openvox-mcp` user (keyfile is
owned by this user with `0400` permissions):

```bash
# Generate a new key for a client
sudo -u openvox-mcp /opt/openvox-mcp/bin/openvox-mcp-server \
  --generate-key --name claude-code

# List all keys (metadata only, no hashes)
sudo -u openvox-mcp /opt/openvox-mcp/bin/openvox-mcp-server --list-keys

# Revoke a compromised key
sudo -u openvox-mcp /opt/openvox-mcp/bin/openvox-mcp-server \
  --revoke-key --name old-client

# Rotate a key (revokes old, generates new)
sudo -u openvox-mcp /opt/openvox-mcp/bin/openvox-mcp-server \
  --rotate-key --name claude-code
```

Key management commands auto-detect the running server via PID file and send
SIGHUP to reload the keyfile. You can also reload manually:

```bash
sudo systemctl reload openvox-mcp
```

## Ruby Path Considerations

systemd does not use login shells and has a minimal PATH. rbenv and rvm shims
are not available. The `ExecStart` line must use the **full path** to the ruby
binary.

| Ruby Source | Typical Path | Discovery Command |
|-------------|--------------|-------------------|
| System package | `/usr/bin/ruby` | `which ruby` |
| rbenv | `/home/user/.rbenv/versions/X.Y.Z/bin/ruby` | `rbenv which ruby` |
| rvm | `/home/user/.rvm/rubies/ruby-X.Y.Z/bin/ruby` | `rvm env --path` |
| Puppet vendored | `/opt/puppetlabs/puppet/bin/ruby` | `ls /opt/puppetlabs/puppet/bin/ruby` |

If using rbenv/rvm, you may also need to set `GEM_HOME` and `GEM_PATH` in the
systemd unit's `Environment=` directives.

## Troubleshooting

### Error 217/USER: "Failed to determine user credentials"

The `openvox-mcp` system user does not exist. Create it:

```bash
sudo useradd --system --no-create-home --shell /usr/sbin/nologin openvox-mcp
```

### Error 203/EXEC: "ruby: not found"

systemd cannot find the ruby binary. Use the full path in `ExecStart`:

```bash
# Find your ruby
ruby -e 'puts RbConfig.ruby'

# Edit the unit file
sudo $EDITOR /etc/systemd/system/openvox-mcp.service
# Change: ExecStart=/full/path/to/ruby bin/openvox-mcp-server --port 9393
sudo systemctl daemon-reload
sudo systemctl restart openvox-mcp
```

### Gems not found (LoadError)

When using rbenv/rvm Ruby, set `GEM_HOME` and `GEM_PATH` in the unit file:

```ini
Environment=GEM_HOME=/home/user/.rbenv/versions/3.3.10/lib/ruby/gems/3.3.0
Environment=GEM_PATH=/home/user/.rbenv/versions/3.3.10/lib/ruby/gems/3.3.0
```

Or use `bundle install --deployment` to vendor gems into the project directory:

```ini
Environment=GEM_HOME=/opt/openvox-mcp/vendor/bundle
Environment=GEM_PATH=/opt/openvox-mcp/vendor/bundle
```

### Permission denied on keyfile

The keyfile requires `0400` permissions and must be owned by `openvox-mcp`:

```bash
sudo chown openvox-mcp:openvox-mcp /opt/openvox-mcp/openvox-mcp-keys.yml
sudo chmod 0400 /opt/openvox-mcp/openvox-mcp-keys.yml
```
