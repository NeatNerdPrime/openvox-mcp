# Voxbox Container Setup Guide

**SPDX-License-Identifier**: GPL-3.0-only

Step-by-step guide to using the Voxbox container for development and CI.

## What is Voxbox?

[Voxbox](https://github.com/voxpupuli/voxbox) is a container image maintained by Voxpupuli that provides a complete Puppet development environment. It includes Ruby, Puppet, and common development tools.

The OpenVox MCP Server recommends (but does not require) Voxbox for consistent development environments.

## Installation

### Pull the Image

```bash
docker pull ghcr.io/voxpupuli/voxbox:8
```

### Verify

```bash
docker run --rm ghcr.io/voxpupuli/voxbox:8 ruby --version
docker run --rm ghcr.io/voxpupuli/voxbox:8 puppet --version
```

## Development Usage

### Interactive Development

```bash
# Mount your project directory
docker run -it \
  -v $(pwd):/workspace \
  -w /workspace \
  ghcr.io/voxpupuli/voxbox:8 \
  /bin/bash
```

### Run Tests Inside Container

```bash
docker run --rm \
  -v $(pwd):/workspace \
  -w /workspace \
  ghcr.io/voxpupuli/voxbox:8 \
  bundle exec rspec
```

### Run Linters Inside Container

```bash
docker run --rm \
  -v $(pwd):/workspace \
  -w /workspace \
  ghcr.io/voxpupuli/voxbox:8 \
  bundle exec rubocop
```

## CI Integration

### GitHub Actions

```yaml
name: Tests
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    container:
      image: ghcr.io/voxpupuli/voxbox:8
    steps:
      - uses: actions/checkout@v4

      - name: Install dependencies
        run: bundle install

      - name: Run tests
        run: bundle exec rspec

      - name: Run linters
        run: bundle exec rubocop
```

### GitLab CI

```yaml
test:
  image: ghcr.io/voxpupuli/voxbox:8
  stage: test
  script:
    - bundle install
    - bundle exec rspec
    - bundle exec rubocop
```

## MCP validate_style Integration

The MCP server's `validate_style` tool can invoke linters that are available in the Voxbox container:

- RuboCop (Ruby)
- puppet-lint (Puppet manifests)
- metadata-json-lint (module metadata)
- yamllint (YAML files)
- shellcheck (shell scripts)
- markdownlint (Markdown documentation)

When running the MCP server inside Voxbox, all linters are available by default.

## Common Commands

| Command | Description |
|---------|-------------|
| `bundle exec rspec` | Run Ruby tests |
| `bundle exec rubocop` | Run Ruby linter |
| `puppet-lint manifests/` | Lint Puppet manifests |
| `metadata-json-lint metadata.json` | Validate module metadata |
| `yamllint .` | Lint YAML files |

## Without Voxbox

If you prefer not to use Voxbox, install the tools individually:

```bash
gem install rubocop puppet-lint metadata-json-lint
pip install yamllint
# shellcheck: install via package manager
# markdownlint: install via npm or gem
```

The MCP server works with locally installed tools. Voxbox is a convenience, not a requirement.

## MCP Server in Voxbox

### Running the MCP Server

```bash
# stdio mode (for Claude Code, etc.)
docker run -it \
  -v $(pwd):/workspace \
  -w /workspace \
  ghcr.io/voxpupuli/voxbox:8 \
  ruby bin/openvox-mcp-stdio

# HTTP mode (for external AI tools)
docker run -d \
  -v $(pwd):/workspace \
  -w /workspace \
  -p 8080:8080 \
  ghcr.io/voxpupuli/voxbox:8 \
  ruby bin/openvox-mcp-server
```

### Development with MCP

```bash
# Start interactive session with MCP server available
docker run -it \
  -v $(pwd):/workspace \
  -w /workspace \
  -e MCP_LOG_LEVEL=standard \
  ghcr.io/voxpupuli/voxbox:8 \
  /bin/bash

# Inside container:
bundle install
bundle exec rspec           # Run tests
bundle exec rubocop         # Run linter
ruby bin/openvox-mcp-stdio  # Start MCP server
```

## Validate Style Tool

The MCP `validate_style` tool (planned for depth plugins) integrates with Voxbox linters:

```json
{
  "method": "tools/call",
  "params": {
    "name": "puppet/validate_style",
    "arguments": {
      "path": "manifests/init.pp",
      "linters": ["puppet-lint", "metadata-json-lint"]
    }
  }
}
```

### Supported Linters

| Linter | Language | Voxbox | Standalone Install |
|--------|----------|--------|-------------------|
| RuboCop | Ruby | ✅ | `gem install rubocop` |
| puppet-lint | Puppet | ✅ | `gem install puppet-lint` |
| metadata-json-lint | JSON | ✅ | `gem install metadata-json-lint` |
| yamllint | YAML | ✅ | `pip install yamllint` |
| shellcheck | Shell | ✅ | Package manager |
| markdownlint | Markdown | ✅ | `gem install mdl` |
| erb | ERB templates | ✅ | Built into Ruby |

## Voxbox Versions

| Tag | Ruby | Puppet | Use Case |
|-----|------|--------|----------|
| `8` | 3.2+ | 8.x | Current, recommended |
| `7` | 2.7+ | 7.x | Legacy support |

Always use the latest major version matching your Puppet version.

## Troubleshooting

### Bundle install fails

```bash
# Ensure Gemfile.lock matches container Ruby version
rm Gemfile.lock
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/voxpupuli/voxbox:8 bundle install
```

### Permission issues

```bash
# Run as current user
docker run --rm -u $(id -u):$(id -g) -v $(pwd):/workspace -w /workspace ghcr.io/voxpupuli/voxbox:8 bundle exec rspec
```

### Network access in CI

Some tests may require network access. Ensure your CI environment allows outbound connections or mock external services.

## Alternative: Podman

Voxbox works with Podman (rootless containers):

```bash
podman pull ghcr.io/voxpupuli/voxbox:8
podman run -it -v $(pwd):/workspace:Z -w /workspace ghcr.io/voxpupuli/voxbox:8 /bin/bash
```

Note the `:Z` suffix for SELinux relabeling on Fedora/RHEL systems.
