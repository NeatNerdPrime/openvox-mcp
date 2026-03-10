#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# Test Kitchen provisioner — installs .deb packages in the VM
#
# Test Kitchen shell provisioner copies data_path contents to /tmp/kitchen/data/.
# This script installs the built packages.

set -e

DATA_DIR="/tmp/kitchen/data"

echo ">>> Contents of $DATA_DIR:"
ls -la "$DATA_DIR/" 2>/dev/null || echo "    (directory not found)"

echo ">>> Updating package index..."
sudo apt-get update -qq

echo ">>> Installing test prerequisites..."
sudo apt-get install -y -qq curl >/dev/null 2>&1

echo ">>> Installing core package..."
sudo apt-get install -y "$DATA_DIR"/openvox-mcp_*.deb

echo ">>> Installing plugin package (if present)..."
sudo apt-get install -y "$DATA_DIR"/openvox-mcp-puppet_*.deb 2>/dev/null || \
  echo "    Plugin package not found — skipping"

echo ">>> Provisioning complete"
