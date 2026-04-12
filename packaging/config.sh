#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# OpenVox MCP Server — packaging configuration
#
# All variables are overridable via environment or packaging/config.local.sh.
# Usage:
#   PKG_VENDOR="Vox Pupuli" bash packaging/build.sh
#   PKG_VERSION=0.4.0 bash packaging/build.sh --type rpm

# Package metadata
PKG_NAME="${PKG_NAME:-openvox-mcp}"
PKG_VERSION="${PKG_VERSION:-0.3.3}"
PKG_VENDOR="${PKG_VENDOR:-Hugo Antonio Sepulveda Manriquez <hugo@neatnerds.be>}"
PKG_MAINTAINER="${PKG_MAINTAINER:-Hugo Antonio Sepulveda Manriquez <hugo@neatnerds.be>}"
PKG_LICENSE="${PKG_LICENSE:-GPL-3.0-only}"
PKG_URL="${PKG_URL:-https://github.com/OpenVoxProject/openvox-mcp}"
PKG_DESCRIPTION="${PKG_DESCRIPTION:-OpenVox MCP Server — governance tools for the OpenVox ecosystem}"
PKG_CATEGORY="${PKG_CATEGORY:-utils}"
PKG_PRIORITY="${PKG_PRIORITY:-optional}"
PKG_ARCH="${PKG_ARCH:-amd64}"

# Ruby build
RUBY_VERSION="${RUBY_VERSION:-3.3.10}"
# Configure flags passed to Ruby's ./configure (after -- separator)
RUBY_CONFIGURE_OPTS="${RUBY_CONFIGURE_OPTS:---disable-install-doc}"

# Install paths
INSTALL_PREFIX="${INSTALL_PREFIX:-/opt/openvox-mcp}"
CONFIG_DIR="${CONFIG_DIR:-/etc/openvox-mcp}"
SYSTEMD_DIR="${SYSTEMD_DIR:-/etc/systemd/system}"

# System dependencies (space-separated)
PKG_DEPENDS="${PKG_DEPENDS:-libc6 libssl3 zlib1g libyaml-0-2}"

# Output
OUTPUT_DIR="${OUTPUT_DIR:-pkg}"
OUTPUT_TYPE="${OUTPUT_TYPE:-deb}"

# Plugin defaults
PLUGIN_PKG_NAME="${PLUGIN_PKG_NAME:-openvox-mcp-puppet}"
PLUGIN_VERSION="${PLUGIN_VERSION:-0.2.0}"
PLUGIN_DESCRIPTION="${PLUGIN_DESCRIPTION:-OpenVox MCP Puppet Plugin — governance tools for Puppet modules}"
PLUGIN_SOURCE_DIR="${PLUGIN_SOURCE_DIR:-../openvox-mcp-puppet}"
