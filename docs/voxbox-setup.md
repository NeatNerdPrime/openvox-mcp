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
