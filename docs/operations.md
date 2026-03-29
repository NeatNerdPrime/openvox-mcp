# Operations Guide

**SPDX-License-Identifier**: GPL-3.0-only

Day-to-day management of a running OpenVox MCP Server.

## Service Management

### Start / Stop / Restart

```bash
sudo systemctl start openvox-mcp
sudo systemctl stop openvox-mcp
sudo systemctl restart openvox-mcp
```

### Check Status

```bash
sudo systemctl status openvox-mcp
```

### Enable at Boot

```bash
sudo systemctl enable openvox-mcp    # auto-start on boot
sudo systemctl disable openvox-mcp   # manual start only
```

### View Logs

```bash
# Follow live
journalctl -u openvox-mcp -f

# Last N lines
journalctl -u openvox-mcp -n 100

# Since last boot
journalctl -u openvox-mcp -b

# Time range
journalctl -u openvox-mcp --since "2026-03-28 10:00" --until "2026-03-28 12:00"

# JSON output (for log aggregation)
journalctl -u openvox-mcp -o json
```

## Configuration

### Configuration File

```bash
sudo editor /etc/openvox-mcp/openvox-mcp.yml
```

After editing, restart the service:

```bash
sudo systemctl restart openvox-mcp
```

### Key Configuration Options

```yaml
server:
  port: 9393              # HTTP port
  host: 127.0.0.1         # Bind address (localhost only by default)

http:
  authentication:
    type: api_key          # api_key | mtls | none
    key_source: auto       # auto | keyfile | env
    keyfile_path: /opt/openvox-mcp/var/keys/openvox-mcp-keys.yml

  tls:
    enabled: false
    cert_path: /etc/openvox-mcp/tls/cert.pem
    key_path: /etc/openvox-mcp/tls/key.pem

  origin:
    allowed:
      - "http://localhost:*"
      - "http://127.0.0.1:*"
      # Add your domains:
      # - "https://myapp.example.com"

  rate_limiting:
    enabled: true
    unauthenticated_rpm: 60   # requests per minute
    authenticated_rpm: 300

  security_logging:
    level: failures        # failures | all | audit
    output: color          # color | json | text
```

## API Key Management

All key operations must run as the `openvox-mcp` user:

```bash
# Generate a new key
sudo -u openvox-mcp openvox-mcp-server --generate-key --name CLIENT_NAME

# List all keys (metadata only)
sudo -u openvox-mcp openvox-mcp-server --list-keys

# Revoke a key (immediate effect via SIGHUP)
sudo -u openvox-mcp openvox-mcp-server --revoke-key --name CLIENT_NAME

# Rotate a key (revoke + generate new)
sudo -u openvox-mcp openvox-mcp-server --rotate-key --name CLIENT_NAME

# Manual keyfile reload
sudo systemctl reload openvox-mcp
```

### Key Best Practices

1. **One key per client** — enables per-client audit trails
2. **Name keys descriptively** — `claude-code-hugo`, `ci-pipeline-main`, `cursor-team`
3. **Set expiration for CI keys** — edit the keyfile to add `expires_at: "2026-06-01"`
4. **Rotate immediately** if a key is exposed in logs, commits, or shared channels
5. **Audit regularly** — `--list-keys` shows creation dates and status

## Enabling TLS

### Self-Signed (Development/Internal)

```bash
# Generate a self-signed certificate
openssl req -x509 -newkey rsa:4096 -keyout /etc/openvox-mcp/tls/key.pem \
  -out /etc/openvox-mcp/tls/cert.pem -days 365 -nodes \
  -subj "/CN=openvox-mcp.local"

# Set permissions
sudo chown openvox-mcp:openvox-mcp /etc/openvox-mcp/tls/*.pem
sudo chmod 0400 /etc/openvox-mcp/tls/key.pem
sudo chmod 0444 /etc/openvox-mcp/tls/cert.pem
```

Update `/etc/openvox-mcp/openvox-mcp.yml`:

```yaml
http:
  tls:
    enabled: true
    cert_path: /etc/openvox-mcp/tls/cert.pem
    key_path: /etc/openvox-mcp/tls/key.pem
```

Restart and update client URLs to `https://`:

```bash
sudo systemctl restart openvox-mcp
```

### Let's Encrypt (Public)

Use certbot or similar ACME client to obtain certificates, then point
`cert_path` and `key_path` to the live certificate files. Set up a cron
job or systemd timer for renewal with a post-hook:

```bash
certbot renew --post-hook "systemctl restart openvox-mcp"
```

## Exposing to the Network

By default, the server binds to `127.0.0.1` (localhost only). To accept
connections from other machines:

1. Edit config: set `server.host: 0.0.0.0`
2. The server requires `--allow-remote` flag — update the systemd unit:

```bash
sudo systemctl edit openvox-mcp
```

Add:

```ini
[Service]
ExecStart=
ExecStart=/opt/openvox-mcp/bin/openvox-mcp-server --port 9393 --allow-remote
```

3. **Enable TLS** — never expose the HTTP transport without encryption
4. **Configure origin allowlist** — add your client domains
5. Restart: `sudo systemctl restart openvox-mcp`

## Health Checks

### Basic HTTP Check

```bash
# Should return 401 (auth enforced) or 200 (auth disabled)
curl -s -o /dev/null -w "%{http_code}" http://localhost:9393/mcp
```

### MCP Protocol Check

```bash
curl -s -X POST http://localhost:9393/mcp \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_KEY" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"healthcheck","version":"1.0"}}}' \
  | ruby -rjson -e 'puts JSON.parse(STDIN.read).dig("result","serverInfo","version")'
```

Expected output: `0.3.2`

### Monitoring Integration

For Prometheus, Nagios, or similar, use the HTTP health check above.
Exit code 0 + HTTP 200/202 = healthy.

## Upgrading

### From Package

```bash
# Download new version
sudo apt install ./openvox-mcp_NEW_VERSION_amd64.deb

# The service restarts automatically
# Config is preserved (dpkg conffile)

# If the service doesn't start after upgrade:
sudo systemctl daemon-reload
sudo systemctl restart openvox-mcp
```

### From Source

```bash
cd /path/to/openvox-mcp
git pull
bundle install
sudo systemctl restart openvox-mcp
```

## Backup

### What to Back Up

| Path | Contents | Importance |
|------|----------|------------|
| `/etc/openvox-mcp/openvox-mcp.yml` | Configuration | High |
| `/opt/openvox-mcp/var/keys/` | API key hashes | Critical |
| `/etc/openvox-mcp/tls/` | TLS certificates | High (if TLS enabled) |

### Backup Command

```bash
tar czf openvox-mcp-backup-$(date +%Y%m%d).tar.gz \
  /etc/openvox-mcp/ \
  /opt/openvox-mcp/var/keys/
```

## Security Hardening Checklist

- [ ] TLS enabled for any non-localhost access
- [ ] API key authentication enabled (never `type: none` in production)
- [ ] Origin allowlist configured (not using defaults)
- [ ] Rate limiting enabled
- [ ] Security logging set to `all` or `audit`
- [ ] Keyfile permissions are `0400`
- [ ] Service running as `openvox-mcp` user (not root)
- [ ] `--allow-remote` only if network access is required
- [ ] Firewall rules restrict port 9393 to known clients
