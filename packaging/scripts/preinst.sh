#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# Pre-install script for openvox-mcp package
# Creates the openvox-mcp system user and group.

set -e

# Create system group if not exists
if ! getent group openvox-mcp >/dev/null 2>&1; then
  groupadd --system openvox-mcp
fi

# Create system user if not exists
if ! getent passwd openvox-mcp >/dev/null 2>&1; then
  useradd --system \
    --gid openvox-mcp \
    --no-create-home \
    --shell /usr/sbin/nologin \
    --comment "OpenVox MCP Server" \
    openvox-mcp
fi

exit 0
