# systemd Service Packaging

**Labels**: feature, infrastructure, packaging
**Priority**: Medium
**Area**: Deployment / Operations
**Status**: Open — initial recommendation captured, implementation deferred

## Summary

Create systemd service unit files for the OpenVox MCP Server to enable
managed daemon deployment on Linux hosts. Only the HTTP transport is
suitable for systemd; stdio is inherently 1:1 and process-lifecycle is
owned by the MCP client (e.g., Claude Code).

## Context

The server already supports two transports:

| Transport | Entry point | Suitable for systemd? |
|-----------|-------------|----------------------|
| stdio     | `bin/openvox-mcp-stdio` | No — client spawns and owns the process |
| HTTP      | `bin/openvox-mcp-server` | Yes — long-running daemon, multiple clients |

## Proposed Deliverables

### 1. systemd unit file (`openvox-mcp.service`)

```ini
[Unit]
Description=OpenVox MCP Server (HTTP)
Documentation=https://github.com/OpenVoxProject/openvox-mcp
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/openvox-mcp-server --port 9393
Restart=on-failure
RestartSec=5
User=openvox-mcp
Group=openvox-mcp
Environment=OPENVOX_MCP_ENV=production

# Security hardening
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=read-only
PrivateTmp=yes
ReadWritePaths=/var/lib/openvox-mcp

[Install]
WantedBy=multi-user.target
```

### 2. Companion socket activation (optional, Phase 2)

systemd socket activation allows the server to start on-demand when a
client connects, rather than running permanently. Useful for low-traffic
deployments.

### 3. Packaging considerations

- RPM spec file for Fedora/RHEL/OpenSuSE
- Debian packaging (deb) for Debian/Ubuntu
- User/group creation (`openvox-mcp:openvox-mcp`)
- Log integration with journald (stderr → journal automatically)
- Config file in `/etc/openvox-mcp/openvox-mcp.yml`
- State directory in `/var/lib/openvox-mcp/`

## Why Not stdio?

The stdio transport is designed for direct process ownership by the MCP
client. Claude Code spawns the process, communicates via stdin/stdout,
and terminates it when the session ends. A systemd unit would fight
against this design — systemd would restart the process after Claude Code
kills it, and there's no mechanism for systemd to broker the stdio pipes.

## Related

- Issue #023: Network deployment architecture
- Issue #024: Authentication and authorization for HTTP transport
