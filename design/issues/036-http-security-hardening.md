# HTTP Security Hardening — Roadmap Phase v0.3.0

**Labels**: security, transport, mcp-protocol, roadmap
**Priority**: Critical
**Area**: HTTP transport, server configuration, middleware
**Status**: Open — questionnaire pending (H1-H8)
**Reported By**: Comprehensive audit session (2026-03-04)
**Date**: 2026-03-04
**Questionnaire**: `design/questionnaires/openvox-mcp-http-security.yml`

## Summary

The openvox-mcp HTTP transport has no authentication, no TLS, no Origin
validation, no rate limiting, and no request size limits. Any network
client with access to the port has full MCP tool access. This violates
the MCP specification's security requirements and makes HTTP deployment
unsafe for remote Puppet infrastructure management.

This issue defines a dedicated roadmap phase (v0.3.0) for HTTP security
hardening, with 8 design questions (H1-H8) covering authentication,
TLS, Origin validation, rate limiting, request validation, CORS,
security logging, and host binding safety.

## MCP Specification Compliance

The MCP specification (2025-11-25) states:

| Requirement | Spec Level | Current State | Gap |
|-------------|-----------|---------------|-----|
| Origin header validation | **MUST** | Not implemented | S2 |
| Localhost binding default | **SHOULD** | Configurable, no enforcement | S4 |
| Authentication for remote | **MUST** | Not implemented | S1 |
| TLS for network transport | **SHOULD** | Not implemented | S3 |

Source: `docs/specification/2025-11-25/basic/transports.mdx` and
`docs/specification/2025-11-25/basic/security_best_practices.mdx`

## Security Findings (from audit)

| ID | Severity | Finding | Location |
|----|----------|---------|----------|
| S1 | **CRITICAL** | No HTTP authentication | `server.rb:73-77` |
| S2 | **CRITICAL** | No Origin header validation | SDK `streamable_http_transport.rb:23-34` |
| S3 | **CRITICAL** | No TLS/HTTPS | `server.rb:99-106` (Puma config) |
| S4 | **HIGH** | Host binding not enforced | `configuration.rb:39`, `bin/openvox-mcp-server` |
| S5 | **HIGH** | Rate limiting configured but never enforced | `configuration.rb:51` (dead config) |
| S6 | **HIGH** | No request size limits | `server.rb:51-54` |
| S7 | **MEDIUM** | No CORS headers | `server.rb:73-77` |
| S8 | **MEDIUM** | Session IDs not bound to client identity | SDK `streamable_http_transport.rb` |
| S9 | **MEDIUM** | No security event logging | `server.rb:75` (CommonLogger only) |
| S10 | **LOW** | TargetRubyVersion 2.7 in rubocop config | `.rubocop.yml:9` |

## Current HTTP Transport Code

The HTTP transport is a Rack application (`server.rb`) using Puma:

```ruby
# server.rb:73-77 — no middleware for auth, CORS, or Origin validation
app = Rack::Builder.new do
  use Rack::CommonLogger
  run mcp_app
end
```

```ruby
# configuration.rb:51 — dead rate limiting config
rate_limiting: {
  enabled: true,
  max_requests_per_minute: 60
}
# Never read or enforced by any middleware
```

## Implementation Scope

### New middleware modules (3-5 files)

| Module | Purpose | Finding |
|--------|---------|---------|
| `AuthenticationMiddleware` | API key / Bearer token validation | S1 |
| `OriginValidationMiddleware` | Origin header allowlist check | S2 |
| `RateLimitMiddleware` | Request rate limiting | S5 |
| `RequestSizeMiddleware` | Body size limit enforcement | S6 |
| `CorsMiddleware` | CORS header handling | S7 |

### Configuration schema changes

```yaml
# .openvox-mcp.yml additions
http:
  authentication:
    type: api_key          # api_key | mtls | none
    key_source: env        # env | config | vault
    env_var: OPENVOX_MCP_API_KEY
  tls:
    enabled: false
    cert_path: /etc/openvox-mcp/tls/cert.pem
    key_path: /etc/openvox-mcp/tls/key.pem
  origin:
    allowlist:
      - "http://localhost:*"
      - "http://127.0.0.1:*"
  rate_limiting:
    enabled: true
    max_requests_per_minute: 60
  max_request_size: 1048576  # 1 MB
  cors:
    enabled: false
    origins: []
  security_logging:
    enabled: true
    format: json
    output: stderr
```

### Server entry point changes

```ruby
# bin/openvox-mcp-server — host binding safety
if host != '127.0.0.1' && host != '::1' && !options[:allow_remote]
  abort "Cannot bind to #{host} without --allow-remote flag."
end
```

### Estimated effort

| Component | Files | Effort |
|-----------|-------|--------|
| Middleware modules | 5 | Large |
| Configuration schema | 2 | Medium |
| Server integration | 2 | Medium |
| Security logging | 2 | Medium |
| Host binding safety | 1 | Small |
| Tests | 5-8 | Large |
| Documentation | 3-4 | Medium |
| **Total** | **~25 files** | **2-3 weeks** |

## Dependencies

- **Blocks**: Production HTTP deployment, container deployment
- **Blocked by**: Nothing — can proceed immediately
- **Related**: #024 (HTTP authentication research, Phase 1), #022 (transport selection)

## Upstream Considerations

- **S2 (Origin validation)**: Consider contributing to MCP Ruby SDK
  (`lib/mcp/server/transports/streamable_http_transport.rb`). Current SDK
  has no Origin validation. Rack middleware in openvox-mcp is the immediate
  fix; upstream PR is the long-term solution.
- **S8 (Session binding)**: SDK generates UUIDs for session IDs with no
  binding to client identity. This is an SDK-level concern. Document as
  a known limitation; contribute binding mechanism upstream.

## Roadmap Placement

This issue defines **v0.3.0 — HTTP Security Hardening**, replacing the
previous v0.3.0 scope (which was "Integration Hardening" — a less specific
title). The previous v0.3.0 items are redistributed:

| Previous v0.3.0 item | New location |
|----------------------|--------------|
| MCP protocol conformance | Moved to v0.4.0 |
| Performance optimization | Moved to v0.4.0 |
| Error handling improvements | Addressed by #035 (v0.2.0) |
| Transport selection documentation | Included in v0.3.0 docs |
| API key authentication (#024, Phase 1) | **v0.3.0 core** |
| TLS termination guidance | **v0.3.0 core** |

## Related

- #024 — HTTP authentication & authorization (research phase → design phase)
- #022 — Transport selection guidance (documentation)
- #023 — Network deployment architecture (deployment patterns)
- #033 — isError misuse (fix before security hardening)
- #035 — ResponseHelper reform (prerequisite for reliable security responses)
