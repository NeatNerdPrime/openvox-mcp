# Network Deployment Architecture — Centralized MCP

**Labels**: feature, architecture, infrastructure, discussion-needed
**Priority**: Low
**Area**: Deployment / Network Infrastructure
**Status**: Open — initial analysis captured, requires security assessment

## Summary

Evaluate the feasibility and architecture of centralized (network-shared)
MCP server deployments where a single HTTP MCP instance serves multiple
clients/users across the network.

## Context

The question: "Is it a good idea to centralize MCPs in the network
infrastructure so they are running and launched only once and
clients/end users can connect to there?"

## Architecture Analysis

### What centralization enables

```
┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│ Workstation A │     │ Workstation B │     │   CI Runner   │
│ (Claude Code) │     │   (Cursor)    │     │  (pipeline)   │
└──────┬───────┘     └──────┬───────┘     └──────┬───────┘
       │                     │                     │
       └─────────────────────┼─────────────────────┘
                             │ HTTPS
                     ┌───────┴───────┐
                     │  OpenVox MCP  │
                     │  Server (HTTP)│
                     │  :9393/tls    │
                     └───────┬───────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
        ┌─────┴─────┐ ┌─────┴─────┐ ┌─────┴─────┐
        │  Puppet    │ │ PuppetDB  │ │   Forge   │
        │  Server    │ │           │ │   API     │
        └───────────┘ └───────────┘ └───────────┘
```

### Benefits of centralization

| Benefit | Description |
|---------|-------------|
| Single governance source | One policy version, universally enforced |
| Operational efficiency | One puppet binary, one update path, shared cache |
| Audit trail | All MCP interactions logged in one place |
| Resource sharing | One facterdb instance, one type cache |
| Version consistency | All users get the same tool versions |
| Infrastructure integration | Direct access to PuppetDB, puppet server, Hiera |

### Risks of centralization

| Risk | Severity | Mitigation |
|------|----------|------------|
| Remote code execution surface | **Critical** | Tools like check_syntax run `puppet parser validate`, which is process execution. Must sandbox. |
| Authentication gap | **High** | MCP protocol OAuth 2.1 support is immature (2025-03-26 spec draft). See Issue #024. |
| File access model breaks | **High** | `path` arguments reference client-local files. Server can't read them. |
| Single point of failure | **Medium** | If the MCP server goes down, all clients lose tooling |
| Network latency | **Medium** | Every tool invocation adds a network round-trip |
| Multi-tenancy isolation | **Medium** | One user's heavy tool run affects others |
| Configuration drift | **Low** | Server config may diverge from what developers expect |

### What can be centralized safely (v1)

**Read-only reference resources** have no security risk and no file access
requirement:

- `puppet://resources/resource_types` — type documentation
- `puppet://resources/functions` — function reference
- `puppet://resources/data_types` — type system reference
- `puppet://resources/facts` — core facts schema
- `puppet://resources/metaparameters` — metaparameter reference
- `puppet://resources/style_guide` — style conventions
- Governance resources (policy, protected files, deny list)

**Governance tools** that don't execute external processes:

- `governance/check_file_access` — policy check, no I/O
- `governance/list_protected_files` — returns static list
- `governance/check_deny_list` — string matching

### What should NOT be centralized without hardening

Tools that execute shell commands, read arbitrary files, or modify state:

- `puppet/check_syntax` — runs `puppet parser validate`
- `puppet/check_lint` — runs `puppet-lint`
- `puppet/check_style` — runs `rubocop`
- `puppet/check_catalog` — runs `puppet apply --noop`
- `puppet/check_unit` — runs `rspec`
- `puppet/check_acceptance` — runs beaker
- `puppet/check_mutation` — runs mutant
- `puppet/scaffold` — generates files
- `puppet/migrate` — modifies files

## Phased Centralization Approach

### Phase 1: Read-only resource server

- Deploy HTTP MCP with only resources registered (no tools)
- TLS termination via reverse proxy (nginx/caddy)
- Basic authentication (API key or mTLS)
- Serves reference data to all team members

### Phase 2: Governance enforcement server

- Add governance tools (no shell execution)
- Central policy version control
- Audit logging of policy queries

### Phase 3: CI/CD integration server

- Tools enabled for CI/CD runners only (network-restricted)
- Code is already present on the build host
- Sandboxed execution (container per invocation)
- No developer-facing tool execution over the network

### Phase 4: Full multi-tenant server (requires significant work)

- User authentication and authorization (Issue #024)
- Per-user sandboxing (namespaces, cgroups)
- Rate limiting
- Resource quotas
- File upload mechanism for `content` parameter
- Comprehensive audit logging

## Deployment Topologies

### Topology A: Sidecar (recommended for v1)

```
Developer workstation:
  ├── Claude Code ←stdio→ openvox-mcp (full, local)
  └── Claude Code ←http→  openvox-mcp (central, resources-only)
```

### Topology B: Central (future, requires Issue #024)

```
Central server:
  └── openvox-mcp (http, full, authenticated, sandboxed)

Developer workstation:
  └── Claude Code ←http→ central openvox-mcp
```

### Topology C: Federated (long-term, v2.x)

```
Org MCP hub:
  ├── openvox-mcp-puppet (http, reference resources)
  ├── openvox-mcp-server (http, PuppetDB/server integration)
  └── openvox-mcp-modules (http, Forge integration)

Developer workstation:
  └── Claude Code ←stdio→ openvox-mcp (local tools + proxies to hub)
```

## Related

- Issue #021: systemd service packaging
- Issue #022: Transport selection guidance
- Issue #024: Authentication and authorization for HTTP transport
- ROADMAP.md: v0.3.0 (OAuth 2.1), v2.x (federation)
