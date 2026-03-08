#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# Pre-remove script for openvox-mcp package
# Stops the service before removal.

set -e

# Stop service if running
if command -v systemctl >/dev/null 2>&1; then
  systemctl stop openvox-mcp.service || true
fi

exit 0
