# HTTP Security Hardening — Roadmap Phase v0.3.0

**Labels**: security, transport, mcp-protocol, roadmap
**Priority**: Critical
**Area**: HTTP transport, server configuration, middleware
**Status**: Design complete — questionnaire answered (H1-H8), implementation pending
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

### New middleware modules (6 files)

| Module | Purpose | Finding |
|--------|---------|---------|
| `AuthenticationMiddleware` | API key / Bearer token / mTLS / OAuth 2.1 | S1 |
| `OriginValidationMiddleware` | Origin header allowlist check | S2 |
| `RateLimitMiddleware` | Request rate limiting (token bucket) | S5 |
| `RequestSizeMiddleware` | Body size limit enforcement | S6 |
| `CorsMiddleware` | CORS header handling | S7 |
| `ContentTypeMiddleware` | JSON Content-Type enforcement for MCP endpoints | S6 |

### New MCP tool

| Tool | Purpose |
|------|---------|
| `generate_api_key` | Self-service API key generation for HTTP auth |

### New dependency

| Gem | Version | Purpose |
|-----|---------|---------|
| `semantic_logger` | ~> 4.17 | Logging: colorized terminal + structured JSON + syslog |

### Configuration schema (final design)

```yaml
# .openvox-mcp.yml additions
http:
  authentication:
    type: api_key          # api_key | mtls | oauth2 | none
    key_source: auto       # auto (default) | env | keyfile
    env_var: OPENVOX_MCP_API_KEY
    per_client: false
    clients: {}            # named client keys for per-client mode
  tls:
    enabled: false
    cert_path: null
    key_path: null
    mtls:
      enabled: false
      ca_cert_path: null
  origin:
    allowlist:
      - "http://localhost:*"
      - "http://127.0.0.1:*"
    strict_mode: false     # when true, require Origin on all requests
    suppress_default_warning: false
  rate_limiting:
    enabled: true
    implementation: builtin  # builtin | rack_attack | proxy
    unauthenticated_rpm: 60
    authenticated_rpm: 300
    per_ip: true
    per_key: true
    per_session: true
  max_request_size: 1048576  # 1 MB
  content_type_enforcement: true
  cors:
    enabled: false
    origins: []
    max_age: 3600
  security_logging:
    enabled: true
    level: failures       # failures | all | audit
    format: color         # color | json | text
    output: stderr        # stderr | stdout | file | syslog
    file_path: null
    syslog:
      enabled: false
      host: null
      port: 514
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
| Middleware modules | 6 | Large |
| Configuration schema | 2 | Medium |
| Server integration | 2 | Medium |
| Security logging (Semantic Logger) | 3 | Medium |
| Host binding safety | 1 | Small |
| generate_api_key tool | 2 | Small |
| Tests | 8-12 | Large |
| Documentation | 4-5 | Medium |
| **Total** | **~30 files** | **2-3 weeks** |

## Design Decisions (H1-H8 Summary)

| ID | Topic | Decision |
|----|-------|---------|
| H1 | Auth | Configurable: API key (default), mTLS, OAuth 2.1, none. New `generate_api_key` tool |
| H1a | Storage | vault > env > config priority chain |
| H1b | Keys | Both shared and per-client, configurable |
| H1c | Rotation | Deferred; roadmap manual overlap + vault auto |
| H2 | TLS | Built-in Puma TLS default, reverse proxy optional |
| H2a | Certs | All three documented (self-signed, Puppet CA, ACME) |
| H2b | Config | Both config file and CLI flags (CLI overrides) |
| H2c | mTLS | Additional to API keys (both required when enabled) |
| H3 | Origin | Rack middleware v0.3.0; upstream SDK deferred v1.0.0 |
| H3a | Allowlist | Localhost default + one-time warning; configurable |
| H3b | No Origin | Allow when absent, validate when present; configurable |
| H4 | Rate limit | Custom Rack middleware default; Rack::Attack + proxy configurable |
| H4a | Dimensions | Per-IP + per-key + per-session, configurable |
| H4b | Thresholds | Tiered: 60/min unauth, 300/min auth; configurable |
| H5 | Size | Both Rack middleware + Puma (defense in depth) |
| H5a | Max | 1 MB default, configurable |
| H5b | Content-Type | JSON for MCP, any for health check |
| H6 | CORS | No CORS default, configurable allowlist |
| H7 | Logging | Semantic Logger gem; configurable per-event-type; Vector.dev documented |
| H8 | Binding | `--allow-remote` required; without auth rejected by default |

## Dependencies

- **Blocks**: Production HTTP deployment, container deployment
- **Blocked by**: Nothing — can proceed immediately
- **Related**: #024 (HTTP authentication research, Phase 1), #022 (transport selection)

## Upstream Considerations

- **S2 (Origin validation)**: The MCP Ruby SDK v0.7.1 has no Origin
  validation in `StreamableHTTPTransport.handle_request`. The SDK only
  validates Accept and Content-Type headers. Rack middleware in
  openvox-mcp is the immediate fix for v0.3.0. Upstream PR to the SDK
  deferred to v1.0.0 — document the contribution scope, approach, and
  rationale as a separate design issue. The contribution should add
  Origin validation to `handle_post` and `handle_get` in the SDK's
  `streamable_http_transport.rb`, with a configurable allowlist passed
  to the transport constructor.
- **S8 (Session binding)**: SDK generates UUIDs for session IDs via
  `SecureRandom.uuid` with no binding to client identity. Sessions are
  stored in a simple `@sessions` hash. This is an SDK-level concern.
  Document as a known limitation; contribute binding mechanism upstream.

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
