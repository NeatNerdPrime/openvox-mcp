# Transport Selection Guidance — stdio vs HTTP

**Labels**: documentation, architecture, decision-needed
**Priority**: Medium
**Area**: Deployment / Architecture
**Status**: Open — recommendations captured, formal guidance deferred

## Summary

Document clear guidance for when to use stdio vs HTTP transport, so that
operators and developers can make informed deployment decisions. The two
transports serve fundamentally different use cases.

## Transport Comparison

| Aspect | stdio | HTTP |
|--------|-------|------|
| Clients | 1:1 (single client per process) | 1:N (many clients per server) |
| Process lifecycle | Client-managed (spawned + killed by Claude Code) | Self-managed (daemon) |
| File access | Full local access (same user context) | Only files accessible to the service user |
| Network | None required (local IPC) | Requires port binding, optional TLS |
| Authentication | Implicit (OS user) | Required (see Issue #024) |
| Latency | Minimal (no network hop) | Network hop (localhost or remote) |
| systemd | Not suitable | Suitable (Issue #021) |
| Use case | Developer workstation | Shared infrastructure, CI/CD |

## Recommended Selection Matrix

### Use stdio when:

- Running on a developer workstation
- Tools need to access local files (check_syntax, scaffold, check_lint)
- Single user, single project at a time
- Claude Code is the only MCP client
- No infrastructure overhead desired

### Use HTTP when:

- Multiple users or clients need the same MCP server
- Running in CI/CD pipelines
- Providing read-only reference resources to a team
- Centralizing governance policy enforcement
- The server runs on a different host than the client
- Integration with non-Claude MCP clients (Cursor, custom tools)
- Running as a managed service (systemd, container, Kubernetes)

### Hybrid approach (recommended for teams):

- **stdio on workstations**: Full tool access, local file operations
- **HTTP on shared infrastructure**: Read-only resources, governance,
  reference data (resource types, functions, facts, style guide)
- **HTTP in CI/CD**: Validation pipeline execution where code is already
  present on the build host

## File Access Problem

Most puppet plugin tools accept a `path` argument pointing to local files.
When the MCP server runs on a different host:

- `puppet/check_syntax path=/home/dev/my-module/manifests/init.pp` fails
  because the file doesn't exist on the server
- `puppet/scaffold path=/home/dev/my-module` can't read the manifests

Solutions (all have trade-offs):

1. **Content parameter**: Tools already accept `content` as alternative to
   `path`. The client sends file content inline. Works for single files,
   unwieldy for multi-file operations.
2. **Shared filesystem**: NFS/CIFS mount. Adds infrastructure complexity.
3. **Git-based**: Server clones the repo. Adds latency, requires git access.
4. **Sidecar pattern**: stdio MCP for local ops, HTTP MCP for reference data.

The sidecar pattern (option 4) is the pragmatic recommendation for v1.

## Related

- Issue #021: systemd service packaging
- Issue #023: Network deployment architecture
- Issue #024: Authentication and authorization for HTTP transport
