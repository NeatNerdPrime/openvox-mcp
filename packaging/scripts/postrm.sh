#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# Post-remove script for openvox-mcp package
# On purge: disables service, removes runtime state.
# Does NOT remove the openvox-mcp user (data preservation per P3 decision).

set -e

case "$1" in
  purge)
    # Disable service
    if command -v systemctl >/dev/null 2>&1; then
      systemctl disable openvox-mcp.service || true
      systemctl daemon-reload
    fi

    # Remove runtime state (PID files, temp)
    rm -rf /opt/openvox-mcp/var/tmp/

    # Note: we intentionally do NOT remove the openvox-mcp user.
    # This preserves ownership on any user-created data (keys, logs).
    ;;

  remove|upgrade|failed-upgrade|abort-install|abort-upgrade|disappear)
    # Nothing to do on plain remove
    ;;
esac

exit 0
