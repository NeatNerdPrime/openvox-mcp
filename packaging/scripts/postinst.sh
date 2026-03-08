#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# Post-install script for openvox-mcp package
# Sets ownership, reloads systemd, enables the service.

set -e

# Set ownership on writable directories
chown -R openvox-mcp:openvox-mcp /opt/openvox-mcp/var

# Reload systemd to pick up the new unit file
if command -v systemctl >/dev/null 2>&1; then
  systemctl daemon-reload
  systemctl enable openvox-mcp.service
fi

echo ""
echo "========================================"
echo "  OpenVox MCP Server installed"
echo "========================================"
echo ""
echo "Next steps:"
echo ""
echo "  1. Generate an API key:"
echo "     sudo -u openvox-mcp openvox-mcp-server --generate-key --name first-client"
echo ""
echo "  2. Review the configuration:"
echo "     sudo editor /etc/openvox-mcp/openvox-mcp.yml"
echo ""
echo "  3. Start the service:"
echo "     sudo systemctl start openvox-mcp"
echo ""
echo "  4. Check status:"
echo "     sudo systemctl status openvox-mcp"
echo "     journalctl -u openvox-mcp -f"
echo ""

exit 0
