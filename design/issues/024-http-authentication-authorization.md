# Authentication and Authorization for HTTP Transport

**Labels**: feature, security, architecture, blocking
**Priority**: High (blocks centralized deployment)
**Area**: Security / HTTP Transport
**Status**: Open — research phase

## Summary

Define the authentication and authorization model for the HTTP transport.
This is a prerequisite for any network-exposed deployment of the MCP server
(Issue #023). Without this, the HTTP server is an unauthenticated remote
code execution endpoint.

## Current State

The HTTP transport (`bin/openvox-mcp-server`) currently has:

- **Authentication**: None
- **Authorization**: None (all tools available to all callers)
- **TLS**: None (plaintext HTTP)
- **Rate limiting**: None
- **Audit logging**: stderr only (via Rack::CommonLogger)

This is acceptable for `localhost` development use. It is NOT acceptable
for any network-exposed deployment.

## MCP Protocol Authentication Support

The MCP specification (2025-03-26 draft) defines OAuth 2.1 as the
standard authentication mechanism for HTTP transport:

- Server advertises OAuth metadata at `/.well-known/oauth-authorization-server`
- Client performs OAuth 2.1 authorization code flow with PKCE
- Bearer tokens in `Authorization` header

**Current SDK support**: The MCP Ruby SDK (v0.7.1) does not implement
OAuth 2.1 server-side. This would need to be built or integrated.

## Proposed Authentication Options

### Option A: API Key (simplest, Phase 1)

```yaml
# .openvox-mcp.yml
http:
  auth:
    type: api_key
    keys:
      - name: ci-runner
        key: ${OPENVOX_MCP_API_KEY_CI}
        scopes: [tools, resources]
      - name: developer-readonly
        key: ${OPENVOX_MCP_API_KEY_DEV}
        scopes: [resources]
```

Client passes `Authorization: Bearer <key>` header.

**Pro**: Simple, works today, no external dependencies.
**Con**: Not MCP-spec compliant, no token rotation, no user identity.

### Option B: mTLS (infrastructure-grade)

Mutual TLS with client certificates. Each client has a certificate
signed by a trusted CA.

**Pro**: Strong identity, no shared secrets, infrastructure-native.
**Con**: Certificate management overhead, not MCP-spec compliant.

### Option C: OAuth 2.1 (MCP-spec compliant)

Full OAuth 2.1 implementation per MCP specification.

**Pro**: Spec-compliant, user identity, token refresh, scopes.
**Con**: Requires OAuth provider (Keycloak, Authentik, etc.), significant
implementation effort.

### Option D: Reverse proxy delegation (pragmatic)

Let nginx/caddy/Traefik handle authentication. The MCP server trusts
the `X-Forwarded-User` or `X-Remote-User` header.

**Pro**: Leverages existing infrastructure, supports any auth method.
**Con**: Trust boundary at the proxy, no end-to-end verification.

## Proposed Authorization Model

Regardless of authentication mechanism, authorization should be
scope-based:

| Scope | Description | Risk |
|-------|-------------|------|
| `resources:read` | Read reference resources | None |
| `governance:read` | Query governance policy | None |
| `governance:write` | Modify governance waivers | Low |
| `tools:check` | Run check_* tools (read-only analysis) | Medium |
| `tools:scaffold` | Run scaffold tool (generates files) | Medium |
| `tools:migrate` | Run migrate tool (modifies files) | High |
| `tools:execute` | Run tools that execute external processes | High |
| `admin` | Server configuration, plugin management | Critical |

## Implementation Phases

### Phase 1 (v0.3.0): API key + TLS

- API key authentication via config file
- TLS termination via reverse proxy (documented)
- Scope-based authorization (resources vs tools)
- Rate limiting (token bucket per key)

### Phase 2 (v1.0.0): mTLS or OAuth 2.1

- Evaluate MCP SDK OAuth 2.1 support maturity
- Implement chosen mechanism
- Per-user audit logging
- Token rotation

### Phase 3 (v2.x): Full RBAC

- Role-based access control
- Team/organization scopes
- Policy-driven authorization (governance layer decides)
- Integration with external identity providers (LDAP, SAML, OIDC)

## Security Considerations

- Any tool that runs `puppet`, `rubocop`, `rspec`, `mutant`, etc. is
  effectively a remote shell. Treat it accordingly.
- The `content` parameter allows arbitrary code to be sent to the server
  for analysis. Even `puppet parser validate` can have side effects via
  custom functions or ENC hooks.
- Sandboxing (container-per-request or seccomp) should be considered
  for Phase 2+ deployments.

## Related

- Issue #021: systemd service packaging
- Issue #022: Transport selection guidance
- Issue #023: Network deployment architecture
- ROADMAP.md: v0.3.0 (OAuth 2.1 integration)
