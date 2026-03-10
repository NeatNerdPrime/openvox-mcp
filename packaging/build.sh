#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
#
# OpenVox MCP Server — core package build script
#
# Builds a self-contained .deb (or .rpm) with embedded Ruby 3.3.10,
# vendored gems, application code, systemd unit, and wrapper scripts.
#
# Prerequisites (build host):
#   gcc, make, libssl-dev, zlib1g-dev, libyaml-dev, libffi-dev, libreadline-dev
#   ruby-build (for compiling Ruby)
#   fpm >= 1.17.0 (gem install fpm)
#
# Usage:
#   bash packaging/build.sh
#   bash packaging/build.sh --version 0.4.0 --type rpm
#   PKG_VENDOR="Vox Pupuli" bash packaging/build.sh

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

# --- Parse CLI overrides ---
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version)    PKG_VERSION="$2"; shift 2 ;;
    --output-dir) OUTPUT_DIR="$2"; shift 2 ;;
    --ruby-version) RUBY_VERSION="$2"; shift 2 ;;
    --type)       OUTPUT_TYPE="$2"; shift 2 ;;
    --help|-h)
      echo "Usage: $0 [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --version VERSION       Package version (default: $PKG_VERSION)"
      echo "  --output-dir DIR        Output directory (default: $OUTPUT_DIR)"
      echo "  --ruby-version VERSION  Ruby version to embed (default: $RUBY_VERSION)"
      echo "  --type TYPE             Package type: deb, rpm (default: $OUTPUT_TYPE)"
      echo "  -h, --help              Show this help"
      echo ""
      echo "Environment overrides:"
      echo "  PKG_NAME, PKG_VENDOR, PKG_MAINTAINER, PKG_LICENSE, PKG_URL,"
      echo "  PKG_DESCRIPTION, PKG_CATEGORY, PKG_PRIORITY, PKG_ARCH,"
      echo "  PKG_DEPENDS, INSTALL_PREFIX, CONFIG_DIR, SYSTEMD_DIR,"
      echo "  RUBY_CONFIGURE_OPTS"
      echo ""
      echo "Or create packaging/config.local.sh for persistent overrides."
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

# Derive Ruby minor version for gem paths (3.3.10 -> 3.3.0)
RUBY_MINOR="${RUBY_VERSION%.*}.0"

echo "=== OpenVox MCP Package Build ==="
echo "  Package:  ${PKG_NAME} ${PKG_VERSION}"
echo "  Ruby:     ${RUBY_VERSION}"
echo "  Type:     ${OUTPUT_TYPE}"
echo "  Arch:     ${PKG_ARCH}"
echo "  Output:   ${OUTPUT_DIR}/"
echo ""

# --- Verify build dependencies ---
if ! command -v fpm &>/dev/null; then
  echo "ERROR: fpm not found. Install it: gem install fpm" >&2
  exit 1
fi

# --- Create staging directory ---
STAGING=$(mktemp -d)
trap 'rm -rf "$STAGING"' EXIT
echo "Staging directory: $STAGING"

# --- Step 1: Compile Ruby ---
echo ""
echo ">>> Compiling Ruby ${RUBY_VERSION} (this takes 5-10 minutes)..."
# Use configure --prefix with the FINAL install path, then make install
# DESTDIR=$STAGING. This bakes the correct load paths into the binary
# while installing files into the staging area.
RUBY_SRC_URL="https://cache.ruby-lang.org/pub/ruby/${RUBY_VERSION%.*}/ruby-${RUBY_VERSION}.tar.gz"
RUBY_BUILD_TMP=$(mktemp -d)
echo "    Downloading ruby-${RUBY_VERSION}.tar.gz..."
curl -fSL -o "$RUBY_BUILD_TMP/ruby.tar.gz" "$RUBY_SRC_URL"
tar -xzf "$RUBY_BUILD_TMP/ruby.tar.gz" -C "$RUBY_BUILD_TMP"
cd "$RUBY_BUILD_TMP/ruby-${RUBY_VERSION}"
echo "    Configuring..."
./configure --prefix="$INSTALL_PREFIX/ruby" $RUBY_CONFIGURE_OPTS --enable-shared --quiet
echo "    Building..."
make -j "$(nproc)" --quiet
echo "    Installing to staging..."
make install DESTDIR="$STAGING" --quiet
cd "$PROJECT_DIR"
rm -rf "$RUBY_BUILD_TMP"
echo "    Ruby compiled with prefix $INSTALL_PREFIX/ruby"

# --- Step 2: Strip Ruby (reduce size) ---
echo ""
echo ">>> Stripping Ruby installation..."
BEFORE_SIZE=$(du -sm "$STAGING$INSTALL_PREFIX/ruby" | cut -f1)

# Remove documentation, test files, and build artifacts
rm -rf "$STAGING$INSTALL_PREFIX/ruby/share/ri"
rm -rf "$STAGING$INSTALL_PREFIX/ruby/share/doc"
rm -rf "$STAGING$INSTALL_PREFIX/ruby/share/man"
find "$STAGING$INSTALL_PREFIX/ruby" -name '*.o' -delete
find "$STAGING$INSTALL_PREFIX/ruby" -name '*.a' -delete

# Strip binaries and shared objects
find "$STAGING$INSTALL_PREFIX/ruby/bin" -type f -executable -exec strip --strip-unneeded {} \; 2>/dev/null || true
find "$STAGING$INSTALL_PREFIX/ruby/lib" -name '*.so' -exec strip --strip-unneeded {} \; 2>/dev/null || true

AFTER_SIZE=$(du -sm "$STAGING$INSTALL_PREFIX/ruby" | cut -f1)
echo "    Ruby size: ${BEFORE_SIZE} MB -> ${AFTER_SIZE} MB"

# --- Step 3: Install bundler ---
echo ""
echo ">>> Installing bundler..."
# The staged Ruby binary can't run directly (its prefix paths don't
# exist on the build host). Use the system gem to install into the
# staged Ruby's gem directory instead.
GEM_INSTALL_DIR="$STAGING$INSTALL_PREFIX/ruby/lib/ruby/gems/$RUBY_MINOR"
gem install bundler --no-document --install-dir "$GEM_INSTALL_DIR"
echo "    bundler installed"

# --- Step 4: Stage application code ---
echo ""
echo ">>> Staging application code..."
APP_DIR="$STAGING$INSTALL_PREFIX/app"
mkdir -p "$APP_DIR"

# Copy application directories
cp -r "$PROJECT_DIR/lib" "$APP_DIR/"
cp -r "$PROJECT_DIR/bin" "$APP_DIR/"
cp -r "$PROJECT_DIR/conf" "$APP_DIR/" 2>/dev/null || true

# Copy gemspec and Gemfile (for reference; gems are installed separately)
cp "$PROJECT_DIR/openvox-mcp.gemspec" "$APP_DIR/"
cp "$PROJECT_DIR/Gemfile" "$APP_DIR/"

echo "    Application code staged"

# --- Step 5: Bundle gems (production only) ---
echo ""
echo ">>> Installing runtime gems..."
VENDOR_DIR="$STAGING$INSTALL_PREFIX/vendor/ruby/$RUBY_MINOR"
mkdir -p "$VENDOR_DIR"

# Install runtime gems into vendor dir using system gem.
# Native extensions will be compiled against the build host's Ruby, which
# must be the same minor version as the embedded Ruby (both 3.3.x).
gem install mcp --version '~> 0.7' --no-document --install-dir "$VENDOR_DIR"
gem install puma --version '~> 6.0' --no-document --install-dir "$VENDOR_DIR"
gem install rackup --version '~> 2.1' --no-document --install-dir "$VENDOR_DIR"
gem install semantic_logger --version '~> 4.17' --no-document --install-dir "$VENDOR_DIR"
echo "    Runtime gems installed"

# --- Step 6: Create wrapper scripts ---
echo ""
echo ">>> Creating wrapper scripts..."
WRAPPER_DIR="$STAGING$INSTALL_PREFIX/bin"
mkdir -p "$WRAPPER_DIR"

for wrapper in openvox-mcp-server openvox-mcp-stdio; do
  if [[ -f "$SCRIPT_DIR/wrappers/$wrapper" ]]; then
    cp "$SCRIPT_DIR/wrappers/$wrapper" "$WRAPPER_DIR/$wrapper"
    chmod 0755 "$WRAPPER_DIR/$wrapper"
  else
    echo "WARNING: wrapper $SCRIPT_DIR/wrappers/$wrapper not found, skipping" >&2
  fi
done
echo "    Wrapper scripts created"

# --- Step 7: Stage configuration ---
echo ""
echo ">>> Staging configuration files..."
mkdir -p "$STAGING$CONFIG_DIR"

if [[ -f "$PROJECT_DIR/dist/openvox-mcp.yml.default" ]]; then
  cp "$PROJECT_DIR/dist/openvox-mcp.yml.default" "$STAGING$CONFIG_DIR/openvox-mcp.yml"
else
  echo "WARNING: dist/openvox-mcp.yml.default not found" >&2
fi

echo "    Configuration staged"

# --- Step 8: Stage systemd unit ---
echo ""
echo ">>> Staging systemd unit..."
mkdir -p "$STAGING$SYSTEMD_DIR"

if [[ -f "$PROJECT_DIR/dist/openvox-mcp.service" ]]; then
  cp "$PROJECT_DIR/dist/openvox-mcp.service" "$STAGING$SYSTEMD_DIR/openvox-mcp.service"
else
  echo "WARNING: dist/openvox-mcp.service not found" >&2
fi

echo "    systemd unit staged"

# --- Step 9: Create symlinks in /usr/local/bin ---
echo ""
echo ">>> Creating /usr/local/bin symlinks..."
mkdir -p "$STAGING/usr/local/bin"
ln -sf "$INSTALL_PREFIX/bin/openvox-mcp-server" "$STAGING/usr/local/bin/openvox-mcp-server"
ln -sf "$INSTALL_PREFIX/bin/openvox-mcp-stdio" "$STAGING/usr/local/bin/openvox-mcp-stdio"
echo "    Symlinks created"

# --- Step 10: Create var directories ---
echo ""
echo ">>> Creating var directories..."
mkdir -p "$STAGING$INSTALL_PREFIX/var/tmp"
mkdir -p "$STAGING$INSTALL_PREFIX/var/keys"
echo "    var directories created"

# --- Step 11: Build package ---
echo ""
echo ">>> Building ${OUTPUT_TYPE} package..."
mkdir -p "$PROJECT_DIR/$OUTPUT_DIR"

# Build depends array
DEPENDS_FLAGS=()
for dep in $PKG_DEPENDS; do
  DEPENDS_FLAGS+=(--depends "$dep")
done

# Package-type-specific flags
TYPE_FLAGS=()
if [[ "$OUTPUT_TYPE" == "deb" ]]; then
  TYPE_FLAGS+=(--deb-priority "$PKG_PRIORITY")
fi

fpm -s dir -t "$OUTPUT_TYPE" \
  --name "$PKG_NAME" \
  --version "$PKG_VERSION" \
  --architecture "$PKG_ARCH" \
  --vendor "$PKG_VENDOR" \
  --maintainer "$PKG_MAINTAINER" \
  --license "$PKG_LICENSE" \
  --url "$PKG_URL" \
  --description "$PKG_DESCRIPTION" \
  "${DEPENDS_FLAGS[@]}" \
  "${TYPE_FLAGS[@]}" \
  --category "$PKG_CATEGORY" \
  --before-install "$SCRIPT_DIR/scripts/preinst.sh" \
  --after-install "$SCRIPT_DIR/scripts/postinst.sh" \
  --before-remove "$SCRIPT_DIR/scripts/prerm.sh" \
  --after-remove "$SCRIPT_DIR/scripts/postrm.sh" \
  --config-files "$CONFIG_DIR/" \
  --config-files "$SYSTEMD_DIR/openvox-mcp.service" \
  --directories "$INSTALL_PREFIX/var" \
  --package "$PROJECT_DIR/$OUTPUT_DIR/" \
  -C "$STAGING" \
  .

echo ""
echo "=== Build complete ==="
ls -lh "$PROJECT_DIR/$OUTPUT_DIR/"*."${OUTPUT_TYPE}" 2>/dev/null || echo "Package file not found in $OUTPUT_DIR/"
