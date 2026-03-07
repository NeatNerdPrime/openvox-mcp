# OpenVox MCP Server

An open-source [Model Context Protocol](https://modelcontextprotocol.io/) (MCP) server for the OpenVox Puppet ecosystem. Provides AI tools with deep knowledge of OpenVox core projects and Voxpupuli modules, with built-in AI governance, transparency, and legal protection.

> *"The community is what drives the ecosystem, not the platform."* — Ben Ford

## Why This Exists

The Puppet ecosystem needs an open-source MCP server. Perforce Puppet has a closed-source MCP; this project provides the community-owned alternative. The OpenVox MCP Server is designed as an [AAIF](https://github.com/OpenVoxProject/openvox-mcp/blob/main/docs/aaif-alignment.md) implementation for the Puppet/OpenVox ecosystem.

### What It Does

- **Assists AI tools** (Claude, GPT, Gemini, Mistral, and others) in working correctly with OpenVox and Voxpupuli codebases
- **Enforces AI governance** through a tightly coupled three-layer system (declaration, integration, enforcement)
- **Protects contributors** with mandatory disclosure, license compliance, and clear accountability
- **Respects privacy** with privacy-by-design principles and configurable data handling

### What It Does NOT Do

- Force AI models to comply (MCP delivers policy; enforcement happens at CI/review gates)
- Replace human judgement (every contribution requires meaningful human review)
- Restrict self-hosted environments (Tier 3 is advisory, not mandatory)

## Projects in Scope

### OpenVox Core (~80 repositories)

openvox-puppet, openvox-server, openvoxdb, openvoxdb-cli, openbolt, container-openbolt, container-openvoxagent, container-openvoxdb, container-openvoxserver, hiera, hiera-eyaml, openvox-docs, openvox-helm-chart, openvoxserver-ca, and more.

### Voxpupuli Ecosystem (~379 modules)

Community-maintained Puppet modules under the Voxpupuli organization.

## Architecture

Single MCP server with a plugin architecture. Governance is always loaded; depth plugins are optional.

```ruby
server = OpenvoxMCP.server(plugins: [:puppet, :server, :modules])
# Governance is always loaded — cannot be bypassed
# Depth plugins are loaded conditionally
```

### Transport

Both transports are supported from day one:

| Transport | Use Case | Entry Point |
|-----------|----------|-------------|
| HTTP (Streamable) | Primary — serves external AI tools | `bin/openvox-mcp-server` |
| stdio | Local development convenience | `bin/openvox-mcp-stdio` |

### Governance Tools (v0.1.0)

The core governance layer provides 8 tools:

| Tool | Description |
|------|-------------|
| `validate_commit` | Validate commit message for AI policy compliance (stage-aware) |
| `check_disclosure` | Check AI disclosure trailers |
| `check_file_access` | Check if file can be accessed/modified |
| `get_policy` | Get AI policy information |
| `get_tier` | Determine tier classification for a repository |
| `format_trailer` | Generate properly formatted AI disclosure trailer |
| `validate_license` | Check license SPDX identifier |
| `record_provenance` | Record AI provenance information |

### Policy Resources (v0.1.0)

8 policy resources are available at `openvox://policy/*`:

| Resource | Description |
|----------|-------------|
| `openvox://policy/summary` | AI policy summary (instructions field) |
| `openvox://policy/full` | Complete policy (all 9 areas) |
| `openvox://policy/licenses` | License allowlist |
| `openvox://policy/dco` | DCO v1.1 text |
| `openvox://policy/provenance-format` | Provenance file spec |
| `openvox://policy/trailers` | Trailer reference |
| `openvox://policy/deny-list` | Security deny-list |
| `openvox://policy/protected-files` | Protected files list |

### Depth Plugins

Depth plugins are separate gems discovered automatically via gem naming convention (`openvox-mcp-*`).
Install a plugin gem and restart the server --- no code changes required.

| Plugin | Version | Status | Description |
|--------|---------|--------|-------------|
| [`openvox-mcp-puppet`](https://github.com/OpenVoxProject/openvox-mcp-puppet) | 0.2.0 | Available | 15 Puppet tools, 6 resources, 4 renderers |
| `openvox-mcp-server` | 0.1.0 | Built-in scaffold | OpenVox Server tools (4 tools, 2 resources) |
| `openvox-mcp-modules` | 0.1.0 | Built-in scaffold | Voxpupuli module tools (4 tools, 3 resources) |

See [docs/plugins.md](docs/plugins.md) for plugin installation, MCP client configuration, and `.openvox-mcp.yml` options.

## Quick Start

### Prerequisites

- Ruby >= 2.7.0
- Bundler

### Installation

```bash
git clone https://github.com/OpenVoxProject/openvox-mcp.git
cd openvox-mcp
bundle install
```

### Running

```bash
# HTTP server (primary)
bin/openvox-mcp-server

# stdio mode (local development)
bin/openvox-mcp-stdio
```

## Configuration

The MCP server is configurable via `.openvox-mcp.yml` in your project root. See `docs/architecture.md` for full configuration reference.

### MCP Client Configuration

To use the OpenVox MCP Server with an AI coding tool, configure it in the tool's MCP settings.

> **Note:** `.mcp.json` is a client-specific convention, not part of the MCP specification. Each client has its own format and file location. See [docs/plugins.md](docs/plugins.md) for a full cross-client reference and [design/issues/026](design/issues/026-mcp-client-configuration-portability.md) for the portability analysis.

**Claude Code** (`.mcp.json` in project root):

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

**Claude Code** (HTTP, `.mcp.json` in project root):

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "sse",
      "url": "http://localhost:9393"
    }
  }
}
```

Always use **absolute paths**. The `cwd` field is not supported by any known MCP client.

### Installing Plugins

```bash
# Install the puppet plugin gem
gem install openvox-mcp-puppet

# Verify plugin discovery
bin/openvox-mcp-stdio --plugin puppet
```

Plugins are auto-discovered when installed as gems. The `--plugin` flag explicitly loads a specific plugin and is optional when the gem is installed.

### Per-Repository Overrides

Repositories can tighten or opt out of AI policy via `.ai-policy-override.yml`:

```yaml
# Tighten: require additional review for AI contributions
ai_pr_threshold: 3  # stricter than default 5

# Opt out: disable AI modifications entirely
ai_modification: disabled
```

Overrides can only tighten policy or opt out — never weaken existing protections.

## AI Governance

This project implements a comprehensive AI governance framework. See `AI_POLICY.md` for the full policy covering:

- **Attribution & Disclosure** (Area A) — mandatory, no exceptions
- **License Compliance** (Area B) — DCO + SPDX + LicenseFinder CI
- **Coding Standards** (Area C) — linting, testing, dependency gates
- **Security Boundaries** (Area D) — deny-lists, network restrictions
- **Scope Limitations** (Area E) — protected files, remote access controls
- **Accountability** (Area F) — asymmetric shared responsibility
- **Data Handling & Privacy** (Area G) — vetted providers, privacy by design
- **Community Consent & Opt-out** (Area H) — tighten or opt out, never weaken
- **Contribution Quality** (Area I) — same bar minimum, higher preferred

### The Hammer Principle

> Delegating responsibility to an AI tool is equivalent to saying "my hammer broke the window" — the person who swung the hammer is accountable.

## Documentation

| Document | Description |
|----------|-------------|
| [AI_POLICY.md](AI_POLICY.md) | Full AI governance policy |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Contribution guide (human and AI workflows) |
| [GOVERNANCE.md](GOVERNANCE.md) | Project governance and decision-making |
| [SECURITY.md](SECURITY.md) | Security policy and vulnerability reporting |
| [DCO](DCO) | Developer Certificate of Origin v1.1 |
| [docs/architecture.md](docs/architecture.md) | Technical architecture |
| [docs/plugins.md](docs/plugins.md) | Plugin usage, MCP client configuration, and development |
| [docs/commit-trailers.md](docs/commit-trailers.md) | Commit trailer reference and templates |
| [docs/license-finder-setup.md](docs/license-finder-setup.md) | LicenseFinder CI setup guide |
| [docs/voxbox-setup.md](docs/voxbox-setup.md) | Voxbox container setup guide |
| [docs/ai-providers.md](docs/ai-providers.md) | Vetted AI provider list |
| [docs/deny-list.md](docs/deny-list.md) | Security deny-list reference |
| [docs/incident-response.md](docs/incident-response.md) | Incident response process |
| [docs/meaningful-review.md](docs/meaningful-review.md) | Meaningful review definition |

## Design History

The complete design was conducted as a structured dialog session. Every decision was discussed, challenged, and explicitly confirmed. See:

- [design/session.md](design/session.md) — full design session with all decisions
- [design/decisions.md](design/decisions.md) — decision log with rationale and Mermaid diagrams
- [design/history.md](design/history.md) — conversation history and design principles
- [design/issues/](design/issues/) — 15 community issues created during design

## License

This project is licensed under the **GNU General Public License v3.0 only** (GPL-3.0-only).

See [LICENSE.md](LICENSE.md) for the full license text.

Contributors may license their work under any GPL-3.0-compatible license. See [CONTRIBUTING.md](CONTRIBUTING.md) for details.

## Authors

See [AUTHORS](AUTHORS) for project authors and contributors.
