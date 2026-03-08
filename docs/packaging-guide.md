# Packaging Guide — Build, Test & Verify

**SPDX-License-Identifier**: GPL-3.0-only

This guide covers building `.deb` (and `.rpm`) packages for the OpenVox MCP
Server and its plugins. It targets contributors, release engineers, and anyone
who needs to produce packages from source.

For **installing** a pre-built package, see [install-package.md](install-package.md).

## Prerequisites

### Build Host

The build host compiles Ruby from source and builds native gem extensions.
Install these packages before running the build script:

**Debian / Ubuntu:**

```bash
sudo apt-get install -y \
  build-essential \
  libssl-dev \
  zlib1g-dev \
  libyaml-dev \
  libffi-dev \
  libreadline-dev
```

**RHEL 9 / Rocky 9 / AlmaLinux 9:**

```bash
sudo dnf groupinstall -y "Development Tools"
sudo dnf install -y \
  openssl-devel \
  zlib-devel \
  libyaml-devel \
  libffi-devel \
  readline-devel
```

### Ruby Tooling

The build scripts require `ruby-build` (to compile Ruby) and `fpm` (to
produce the package). Both are already available if you develop openvox-mcp
locally with rbenv:

```bash
# Verify ruby-build is available
ruby-build --version
# ruby-build 20250221 or later

# Install fpm (if not already installed)
gem install fpm
fpm --version
# 1.17.0 or later
```

### Source Checkouts

The core build needs the openvox-mcp repository. The plugin build also needs
the openvox-mcp-puppet repository checked out alongside it:

```
~/git/Community/OpenVoxProject/
├── openvox-mcp/              # Core server
└── openvox-mcp-puppet/       # Puppet plugin (for plugin package)
```

## Building the Core Package

The core package bundles everything a production server needs: an embedded Ruby
3.3.10, all runtime gems (including native extensions like puma and nio4r),
application code, wrapper scripts, systemd unit, and a default configuration.

### Quick Build

```bash
cd /path/to/openvox-mcp
bash packaging/build.sh
```

This produces `pkg/openvox-mcp_0.3.0_amd64.deb` (with the version from
`packaging/config.sh`).

### Build with Options

```bash
# Specify version and output format
bash packaging/build.sh --version 0.4.0 --type deb

# Build an RPM instead
bash packaging/build.sh --version 0.4.0 --type rpm

# Custom output directory
bash packaging/build.sh --output-dir /tmp/packages

# Different Ruby version
bash packaging/build.sh --ruby-version 3.3.12
```

### Full Options

```bash
bash packaging/build.sh --help
```

### What the Build Does

The build script (`packaging/build.sh`) performs these steps in order:

1. **Source configuration** — reads `packaging/config.sh` and
   `packaging/config.local.sh` (if present)
2. **Parse CLI flags** — `--version`, `--output-dir`, `--ruby-version`, `--type`
3. **Compile Ruby** — calls `ruby-build` to compile Ruby into a staging area
   (5–10 minutes on modern hardware)
4. **Strip Ruby** — removes docs, `.o` files, debug symbols (~50% size
   reduction)
5. **Install bundler** — into the embedded Ruby
6. **Stage application code** — copies `lib/`, `bin/`, `conf/` into
   staging `app/` directory
7. **Bundle gems** — installs production-only gems into
   `vendor/ruby/3.3.0/` with native extensions compiled against the
   embedded Ruby
8. **Create wrappers** — copies `packaging/wrappers/openvox-mcp-{server,stdio}`
   into `bin/`
9. **Stage configuration** — copies `dist/openvox-mcp.yml.default` to
   `/etc/openvox-mcp/openvox-mcp.yml`
10. **Stage systemd unit** — copies `dist/openvox-mcp.service`
11. **Create symlinks** — `/usr/local/bin/openvox-mcp-{server,stdio}` →
    `/opt/openvox-mcp/bin/`
12. **Create var directories** — `var/tmp/` (PID files), `var/keys/` (keyfile)
13. **Call fpm** — produces the `.deb` or `.rpm` with pre/post install scripts
14. **Clean up** — removes the staging directory

### Expected Output

```
=== OpenVox MCP Package Build ===
  Package:  openvox-mcp 0.3.0
  Ruby:     3.3.10
  Type:     deb
  Arch:     amd64
  Output:   pkg/

>>> Compiling Ruby 3.3.10 (this takes 5-10 minutes)...
>>> Stripping Ruby installation...
    Ruby size: 78 MB -> 38 MB
>>> Installing bundler...
>>> Staging application code...
>>> Installing runtime gems...
>>> Creating wrapper scripts...
>>> Staging configuration files...
>>> Staging systemd unit...
>>> Creating /usr/local/bin symlinks...
>>> Creating var directories...
>>> Building deb package...

=== Build complete ===
-rw-r--r-- 1 user user 35M Mar  8 14:30 pkg/openvox-mcp_0.3.0_amd64.deb
```

## Building the Plugin Package

The plugin package (`openvox-mcp-puppet`) ships the Puppet plugin gem into the
core package's vendor directory. It depends on the core package.

### Prerequisites

- The core `openvox-mcp` package must be **installed** on the build host (the
  plugin build uses the core's embedded Ruby to compile the gem)
- The `openvox-mcp-puppet` source must be checked out

### Quick Build

```bash
cd /path/to/openvox-mcp
bash packaging/build-plugin.sh
```

This produces `pkg/openvox-mcp-puppet_0.2.0_amd64.deb`.

### Build with Options

```bash
# Specify versions
bash packaging/build-plugin.sh --version 0.3.0 --core-version 0.3.0

# Custom source location
bash packaging/build-plugin.sh --source-dir /path/to/openvox-mcp-puppet

# RPM output
bash packaging/build-plugin.sh --type rpm
```

### What the Plugin Build Does

1. **Build the gem** — runs `gem build *.gemspec` in the plugin source directory
2. **Install into staging** — installs the gem into a staging
   `vendor/ruby/3.3.0/` using the core's embedded Ruby
3. **Call fpm** — produces the `.deb`/`.rpm` with a dependency on
   `openvox-mcp (>= 0.3.0)`

## Verifying Packages

After building, verify the packages before deployment or distribution.

### Inspect Package Contents

```bash
# List all files in the package
dpkg-deb -c pkg/openvox-mcp_0.3.0_amd64.deb

# Show package metadata (name, version, depends, description)
dpkg-deb -I pkg/openvox-mcp_0.3.0_amd64.deb

# Extract without installing (for inspection)
dpkg-deb -x pkg/openvox-mcp_0.3.0_amd64.deb /tmp/openvox-mcp-inspect
```

### Verification Checklist

After building, verify these items in the package:

**Core package (`openvox-mcp`):**

| Check | Command | Expected |
|-------|---------|----------|
| Embedded Ruby present | `dpkg-deb -c ... \| grep ruby/bin/ruby` | File listed |
| Wrapper scripts present | `dpkg-deb -c ... \| grep opt/openvox-mcp/bin/` | 2 files |
| Symlinks present | `dpkg-deb -c ... \| grep usr/local/bin/` | 2 symlinks |
| Application code present | `dpkg-deb -c ... \| grep app/lib/openvox_mcp` | Files listed |
| systemd unit present | `dpkg-deb -c ... \| grep systemd` | 1 file |
| Config present | `dpkg-deb -c ... \| grep etc/openvox-mcp` | 1 file |
| Vendor gems present | `dpkg-deb -c ... \| grep vendor/ruby` | Many files |
| Dependencies correct | `dpkg-deb -I ... \| grep Depends` | libc6, libssl3, zlib1g, libyaml-0-2 |
| Pre/post scripts present | `dpkg-deb -I ... \| grep -c script` | 4 scripts |
| Architecture | `dpkg-deb -I ... \| grep Architecture` | `amd64` |

**Plugin package (`openvox-mcp-puppet`):**

| Check | Command | Expected |
|-------|---------|----------|
| Plugin gem installed | `dpkg-deb -c ... \| grep openvox_mcp_puppet` | Gem files listed |
| Core dependency | `dpkg-deb -I ... \| grep Depends` | `openvox-mcp (>= 0.3.0)` |

### Quick Verification Script

```bash
# Core package
PKG=pkg/openvox-mcp_0.3.0_amd64.deb

echo "--- Package info ---"
dpkg-deb -I "$PKG"

echo ""
echo "--- Key files ---"
dpkg-deb -c "$PKG" | grep -E '(ruby/bin/ruby|openvox-mcp/bin/|usr/local/bin/|systemd|etc/openvox)'

echo ""
echo "--- Size ---"
ls -lh "$PKG"

echo ""
echo "--- Vendor gem count ---"
dpkg-deb -c "$PKG" | grep -c 'vendor/ruby.*gems/'
```

## Testing with Test Kitchen

Test Kitchen provides automated integration testing: it boots a VM, installs
the packages, and runs InSpec assertions to verify everything works.

### Prerequisites

Install test dependencies:

```bash
cd /path/to/openvox-mcp
bundle install
```

The Gemfile includes `test-kitchen`, `kitchen-vagrant`, and `kitchen-inspec`
in the development group.

You also need:
- **Vagrant** >= 2.3 — `vagrant --version`
- **libvirt** provider — `vagrant plugin list | grep libvirt`
- **Vagrant boxes** — `debian/bookworm64` and/or `debian/trixie64` for libvirt

Install boxes if needed:

```bash
vagrant box add debian/bookworm64 --provider libvirt
vagrant box add debian/trixie64 --provider libvirt
```

### Build First, Then Test

Test Kitchen installs the `.deb` packages into the VM. Build them first:

```bash
# Build packages
bash packaging/build.sh --version 0.3.0
bash packaging/build-plugin.sh --version 0.2.0 --core-version 0.3.0

# Verify packages exist
ls -lh pkg/*.deb
```

### Run Tests

```bash
# Full test cycle (create VM, converge, verify, destroy)
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen test debian-12

# Or step by step:
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen create debian-12     # Boot VM
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen converge debian-12   # Install packages
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen verify debian-12     # Run InSpec tests
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen destroy debian-12    # Tear down VM
```

### Test Platforms

| Platform | Box | Status |
|----------|-----|--------|
| `debian-12` | `debian/bookworm64` | Supported |
| `debian-13` | `debian/trixie64` | Supported |

### What the Tests Verify

The InSpec test suite (`packaging/test/integration/default/package_test.rb`)
checks:

| Test | What It Verifies |
|------|-----------------|
| Package installed | `dpkg -s openvox-mcp` succeeds |
| System user exists | `openvox-mcp` user with `/usr/sbin/nologin` shell |
| System group exists | `openvox-mcp` group |
| Embedded Ruby works | `/opt/openvox-mcp/ruby/bin/ruby --version` returns 3.3.x |
| Wrapper scripts executable | `openvox-mcp-server --help` succeeds via PATH |
| Symlinks correct | `/usr/local/bin/openvox-mcp-server` → `/opt/openvox-mcp/bin/` |
| Application code present | `/opt/openvox-mcp/app/lib/openvox_mcp.rb` exists |
| Vendor gems work | `require "puma"` succeeds with embedded Ruby + GEM_HOME |
| Config file present | `/etc/openvox-mcp/openvox-mcp.yml` with port 9393 |
| systemd unit present | `ExecStart` points to wrapper script |
| systemd unit enabled | Service is enabled on boot |
| Directory ownership | `var/tmp` and `var/keys` owned by `openvox-mcp` |
| Service smoke test | `systemctl start` + `curl localhost:9393` returns 401 |
| Plugin gem (if installed) | `require "openvox_mcp_puppet"` succeeds |

### Test Kitchen Troubleshooting

**Vagrant/libvirt not available:**

```bash
# Install vagrant
sudo apt-get install vagrant

# Install libvirt plugin
vagrant plugin install vagrant-libvirt

# Or use a different provider by editing packaging/kitchen.yml:
# driver:
#   name: vagrant
#   provider: virtualbox
```

**VM boot fails:**

```bash
# Check libvirtd is running
sudo systemctl status libvirtd

# Check vagrant boxes
vagrant box list
```

**Tests fail — debug in the VM:**

```bash
# Keep the VM running after test failure
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen converge debian-12
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen login debian-12

# Inside the VM:
sudo systemctl status openvox-mcp
sudo journalctl -u openvox-mcp --no-pager
/opt/openvox-mcp/ruby/bin/ruby --version
openvox-mcp-server --help
```

## Customizing the Build

### Environment Variables

Every build parameter is configurable via environment:

```bash
# Change vendor
PKG_VENDOR="Vox Pupuli" bash packaging/build.sh

# Change all metadata
PKG_NAME=my-mcp \
PKG_VERSION=1.0.0 \
PKG_MAINTAINER="Team <team@example.com>" \
PKG_LICENSE=Apache-2.0 \
  bash packaging/build.sh
```

### Persistent Overrides

Create `packaging/config.local.sh` (gitignored) for overrides that persist
across builds:

```bash
# packaging/config.local.sh
PKG_VENDOR="My Organization"
PKG_MAINTAINER="Release Team <release@example.com>"
OUTPUT_DIR="releases"
```

### Available Variables

See `packaging/config.sh` for the full list. Key variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `PKG_NAME` | `openvox-mcp` | Package name |
| `PKG_VERSION` | `0.3.0` | Package version |
| `PKG_VENDOR` | Hugo Sepulveda | Vendor field |
| `PKG_MAINTAINER` | Hugo Sepulveda | Maintainer field |
| `PKG_LICENSE` | `GPL-3.0-only` | License identifier |
| `PKG_ARCH` | `amd64` | Target architecture |
| `PKG_DEPENDS` | `libc6 libssl3 zlib1g libyaml-0-2` | Runtime dependencies |
| `RUBY_VERSION` | `3.3.10` | Ruby version to embed |
| `INSTALL_PREFIX` | `/opt/openvox-mcp` | Installation root |
| `OUTPUT_DIR` | `pkg` | Build output directory |
| `OUTPUT_TYPE` | `deb` | Package format (`deb` or `rpm`) |
| `PLUGIN_SOURCE_DIR` | `../openvox-mcp-puppet` | Plugin source location |

## RPM Builds

To produce `.rpm` packages (for RHEL 9 / Rocky 9 / AlmaLinux 9):

```bash
# Core
bash packaging/build.sh --type rpm --version 0.3.0

# Plugin
bash packaging/build-plugin.sh --type rpm --version 0.2.0 --core-version 0.3.0
```

The RPM build uses the same staging process. The dependency constraint syntax
adapts automatically (`openvox-mcp >= 0.3.0` instead of
`openvox-mcp (>= 0.3.0)`).

**Note**: RPM builds require `rpm` tools on the build host. On Debian:

```bash
sudo apt-get install rpm
```

### RPM Verification

```bash
# List contents
rpm -qlp pkg/openvox-mcp-0.3.0-1.x86_64.rpm

# Show info
rpm -qip pkg/openvox-mcp-0.3.0-1.x86_64.rpm

# Show dependencies
rpm -qRp pkg/openvox-mcp-0.3.0-1.x86_64.rpm
```

## Troubleshooting

### Build Fails: "ruby-build not found"

Install ruby-build. If using rbenv:

```bash
git clone https://github.com/rbenv/ruby-build.git ~/.rbenv/plugins/ruby-build
```

Or standalone:

```bash
git clone https://github.com/rbenv/ruby-build.git /tmp/ruby-build
sudo /tmp/ruby-build/install.sh
```

### Build Fails: "fpm not found"

```bash
gem install fpm
```

### Build Fails: Compilation Error

Missing build dependencies. Install the C toolchain and libraries listed in
[Prerequisites](#build-host).

### Package Too Large

The package should be 30–50 MB. If it's much larger, check that the Ruby
stripping step completed. You can also reduce size by excluding test files:

```bash
# After build, check what's taking space
dpkg-deb -c pkg/openvox-mcp_0.3.0_amd64.deb | awk '{print $3}' | sort -rn | head -20
```

### Plugin Build: "Embedded Ruby not found"

The plugin build requires the core package to be installed (it uses the
embedded Ruby at `/opt/openvox-mcp/ruby/bin/ruby`). Install the core package
first:

```bash
sudo apt install ./pkg/openvox-mcp_0.3.0_amd64.deb
```

## Release Workflow

A typical release workflow:

```bash
# 1. Ensure all tests pass
bundle exec rspec
bundle exec rubocop

# 2. Build core package
bash packaging/build.sh --version 0.3.0

# 3. Verify core package
dpkg-deb -I pkg/openvox-mcp_0.3.0_amd64.deb
dpkg-deb -c pkg/openvox-mcp_0.3.0_amd64.deb | head -40

# 4. Install core (needed for plugin build)
sudo apt install ./pkg/openvox-mcp_0.3.0_amd64.deb

# 5. Build plugin package
bash packaging/build-plugin.sh --version 0.2.0 --core-version 0.3.0

# 6. Verify plugin package
dpkg-deb -I pkg/openvox-mcp-puppet_0.2.0_amd64.deb

# 7. Run Test Kitchen integration tests
KITCHEN_YAML=packaging/kitchen.yml bundle exec kitchen test debian-12

# 8. Upload packages to release
# (manual or CI — see .github/workflows/release.yml)
```
