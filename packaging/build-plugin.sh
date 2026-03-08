#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# OpenVox MCP Server — plugin package build script
#
# Builds the openvox-mcp-puppet plugin as a .deb (or .rpm) that depends
# on the core openvox-mcp package. Installs the plugin gem into the
# core package's vendor directory.
#
# Prerequisites:
#   - Core openvox-mcp package must be installed (or use --core-prefix for staging)
#   - fpm >= 1.17.0
#
# Usage:
#   bash packaging/build-plugin.sh
#   bash packaging/build-plugin.sh --version 0.3.0 --core-version 0.3.0

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# --- Load configuration ---
# shellcheck source=config.sh
source "$SCRIPT_DIR/config.sh"
if [[ -f "$SCRIPT_DIR/config.local.sh" ]]; then
  # shellcheck source=/dev/null
  source "$SCRIPT_DIR/config.local.sh"
fi

# Core version for dependency constraint
CORE_VERSION="${PKG_VERSION}"

# --- Parse CLI overrides ---
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version)      PLUGIN_VERSION="$2"; shift 2 ;;
    --core-version) CORE_VERSION="$2"; shift 2 ;;
    --output-dir)   OUTPUT_DIR="$2"; shift 2 ;;
    --type)         OUTPUT_TYPE="$2"; shift 2 ;;
    --source-dir)   PLUGIN_SOURCE_DIR="$2"; shift 2 ;;
    --help|-h)
      echo "Usage: $0 [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --version VERSION       Plugin version (default: $PLUGIN_VERSION)"
      echo "  --core-version VERSION  Core package version dependency (default: $CORE_VERSION)"
      echo "  --output-dir DIR        Output directory (default: $OUTPUT_DIR)"
      echo "  --type TYPE             Package type: deb, rpm (default: $OUTPUT_TYPE)"
      echo "  --source-dir DIR        Plugin source directory (default: $PLUGIN_SOURCE_DIR)"
      echo "  -h, --help              Show this help"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

# Resolve plugin source directory relative to project
if [[ "$PLUGIN_SOURCE_DIR" != /* ]]; then
  PLUGIN_SOURCE_DIR="$PROJECT_DIR/$PLUGIN_SOURCE_DIR"
fi

# Derive Ruby minor version for gem paths
RUBY_MINOR="${RUBY_VERSION%.*}.0"

echo "=== OpenVox MCP Plugin Package Build ==="
echo "  Plugin:       ${PLUGIN_PKG_NAME} ${PLUGIN_VERSION}"
echo "  Core dep:     ${PKG_NAME} (>= ${CORE_VERSION})"
echo "  Type:         ${OUTPUT_TYPE}"
echo "  Source:       ${PLUGIN_SOURCE_DIR}"
echo "  Output:       ${OUTPUT_DIR}/"
echo ""

# --- Verify source directory ---
if [[ ! -d "$PLUGIN_SOURCE_DIR" ]]; then
  echo "ERROR: Plugin source directory not found: $PLUGIN_SOURCE_DIR" >&2
  exit 1
fi

# --- Verify fpm ---
if ! command -v fpm &>/dev/null; then
  echo "ERROR: fpm not found. Install it: gem install fpm" >&2
  exit 1
fi

# --- Verify core package Ruby is available ---
EMBEDDED_RUBY="$INSTALL_PREFIX/ruby/bin/ruby"
EMBEDDED_GEM="$INSTALL_PREFIX/ruby/bin/gem"
if [[ ! -x "$EMBEDDED_RUBY" ]]; then
  echo "ERROR: Embedded Ruby not found at $EMBEDDED_RUBY" >&2
  echo "       Install the core $PKG_NAME package first." >&2
  exit 1
fi

# --- Create staging directory ---
STAGING=$(mktemp -d)
trap 'rm -rf "$STAGING"' EXIT
echo "Staging directory: $STAGING"

# --- Step 1: Build the plugin gem ---
echo ""
echo ">>> Building plugin gem..."
cd "$PLUGIN_SOURCE_DIR"

GEMSPEC=$(ls -1 ./*.gemspec 2>/dev/null | head -1)
if [[ -z "$GEMSPEC" ]]; then
  echo "ERROR: No .gemspec found in $PLUGIN_SOURCE_DIR" >&2
  exit 1
fi

"$EMBEDDED_GEM" build "$GEMSPEC"
GEM_FILE=$(ls -1 "${PLUGIN_PKG_NAME//-/_}"-*.gem 2>/dev/null | tail -1)
if [[ -z "$GEM_FILE" ]]; then
  # Try with hyphens too
  GEM_FILE=$(ls -1 "${PLUGIN_PKG_NAME}"-*.gem 2>/dev/null | tail -1)
fi

if [[ -z "$GEM_FILE" ]]; then
  echo "ERROR: gem build produced no .gem file" >&2
  exit 1
fi

echo "    Built: $GEM_FILE"

# --- Step 2: Install plugin gem into staging vendor ---
echo ""
echo ">>> Installing plugin gem into staging area..."
VENDOR_DIR="$STAGING$INSTALL_PREFIX/vendor/ruby/$RUBY_MINOR"
mkdir -p "$VENDOR_DIR"

"$EMBEDDED_GEM" install "$GEM_FILE" \
  --install-dir "$VENDOR_DIR" \
  --no-document \
  --no-user-install

# Clean up built gem
rm -f "$GEM_FILE"

cd "$PROJECT_DIR"
echo "    Plugin gem installed"

# --- Step 3: Build package ---
echo ""
echo ">>> Building ${OUTPUT_TYPE} package..."
mkdir -p "$PROJECT_DIR/$OUTPUT_DIR"

# Package-type-specific flags for dependency syntax
DEP_FLAG=""
if [[ "$OUTPUT_TYPE" == "deb" ]]; then
  DEP_FLAG="$PKG_NAME (>= $CORE_VERSION)"
elif [[ "$OUTPUT_TYPE" == "rpm" ]]; then
  DEP_FLAG="$PKG_NAME >= $CORE_VERSION"
fi

fpm -s dir -t "$OUTPUT_TYPE" \
  --name "$PLUGIN_PKG_NAME" \
  --version "$PLUGIN_VERSION" \
  --depends "$DEP_FLAG" \
  --architecture "$PKG_ARCH" \
  --vendor "$PKG_VENDOR" \
  --maintainer "$PKG_MAINTAINER" \
  --license "$PKG_LICENSE" \
  --url "$PKG_URL" \
  --description "$PLUGIN_DESCRIPTION" \
  --category "$PKG_CATEGORY" \
  --package "$PROJECT_DIR/$OUTPUT_DIR/" \
  -C "$STAGING" \
  .

echo ""
echo "=== Plugin build complete ==="
ls -lh "$PROJECT_DIR/$OUTPUT_DIR/${PLUGIN_PKG_NAME}"*."${OUTPUT_TYPE}" 2>/dev/null || echo "Package file not found"
