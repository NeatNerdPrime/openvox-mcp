#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# Test Kitchen provisioner — installs .deb packages in the VM
#
# Test Kitchen copies files from the project directory to /tmp/kitchen/.
# This script installs the built packages.

set -e

echo ">>> Updating package index..."
sudo apt-get update -qq

echo ">>> Installing core package..."
sudo apt-get install -y /tmp/kitchen/pkg/openvox-mcp_*.deb

echo ">>> Installing plugin package (if present)..."
sudo apt-get install -y /tmp/kitchen/pkg/openvox-mcp-puppet_*.deb 2>/dev/null || \
  echo "    Plugin package not found — skipping"

echo ">>> Provisioning complete"
