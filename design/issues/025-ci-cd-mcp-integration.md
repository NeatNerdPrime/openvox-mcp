# CI/CD Pipeline MCP Integration

**Labels**: feature, infrastructure, ci-cd
**Priority**: Medium
**Area**: Deployment / CI/CD
**Status**: Open — concept phase

## Summary

Define how the OpenVox MCP server integrates with CI/CD pipelines
(GitLab CI, GitHub Actions, Jenkins) to provide Puppet validation as a
pipeline service.

## Context

CI/CD is a natural deployment target for a centralized HTTP MCP server:

- Code is already present on the build host (no file access problem)
- Execution is sandboxed by the CI runner
- Authentication can be handled by CI secrets/tokens
- Results feed back into merge request / PR reviews

## Integration Patterns

### Pattern A: MCP server as CI service

The CI pipeline starts an MCP server, runs checks against it, stops it.

```yaml
# .gitlab-ci.yml
puppet-validate:
  services:
    - name: openvox-mcp:latest
      alias: mcp
  script:
    - curl -X POST http://mcp:9393/ -d '{"jsonrpc":"2.0","id":1,...}'
```

### Pattern B: CLI wrapper that speaks MCP

A thin CLI tool that starts a stdio MCP server internally, sends
JSON-RPC requests, and outputs results in CI-friendly format.

```yaml
puppet-validate:
  script:
    - openvox-mcp-check --quick --format junit .
```

### Pattern C: Shared MCP server in infrastructure

A persistent MCP server running as a service (Issue #021), accessed by
CI runners via HTTP. Requires authentication (Issue #024).

```yaml
puppet-validate:
  script:
    - |
      curl -X POST https://mcp.internal:9393/ \
        -H "Authorization: Bearer ${MCP_TOKEN}" \
        -d @check-request.json
```

## Output Formats for CI

CI pipelines need machine-readable output:

| Format | Use case |
|--------|----------|
| JUnit XML | Test result reporting (GitLab/GitHub native) |
| SARIF | Code scanning / security findings (GitHub) |
| GitLab Code Quality | GitLab code quality widget |
| TAP | Universal test output |
| JSON | Custom processing |

The renderer system (P6) already supports swappable output formats.
Adding CI-specific renderers (JUnit, SARIF, Code Quality) would enable
native integration.

## Proposed Deliverables

1. **CI-specific renderers**: JUnit XML, SARIF, GitLab Code Quality JSON
2. **Container image**: `ghcr.io/openvoxproject/openvox-mcp:latest` for
   use as CI service
3. **CI template library**: Reusable pipeline templates for GitLab CI
   and GitHub Actions
4. **CLI wrapper**: `openvox-mcp-check` command that handles JSON-RPC
   internally and outputs CI-friendly results

## Related

- Issue #021: systemd service packaging (daemon deployment)
- Issue #023: Network deployment architecture (shared server)
- Issue #024: Authentication for HTTP transport
- P6: Swappable renderers (existing framework for output formats)
