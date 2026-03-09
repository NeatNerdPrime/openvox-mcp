# Multi-Key Authentication — Per-Client API Keys

**Labels**: security, transport, authentication
**Priority**: High
**Area**: HTTP transport, server configuration, authentication middleware
**Status**: Design complete — questionnaire answered (K1-K6), implementation pending
**Reported By**: HTTP security implementation review (2026-03-07)
**Date**: 2026-03-07
**Related**: #036 (HTTP security hardening), v1.0.0 OAuth 2.1 roadmap

## Summary

The v0.3.0 authentication middleware supports a single API key read from
one environment variable (`OPENVOX_MCP_API_KEY`). All clients share the
same key, there is no per-client identity, and key rotation requires all
clients to update simultaneously.

This is insufficient for production deployments where multiple AI tools
(Claude Code, Cursor, CI pipelines, monitoring) connect to the same
server instance. Operators need:

- Per-client keys with distinct identities
- Audit trail showing which client made which request
- Key rotation without disrupting all clients
- Key revocation without restarting the server

## Current State (v0.3.0)

| Aspect | Implementation | Limitation |
|--------|---------------|------------|
| Key source | Single env var (`OPENVOX_MCP_API_KEY`) | One key for all clients |
| Client identity | `env['openvox.client_id'] = 'api_key'` (hardcoded) | No differentiation |
| `per_client` config flag | Exists in `AuthConfig` | Dead code — not wired |
| Key rotation | Replace env var, restart server | All clients must update |
| Key revocation | Remove env var, restart server | Kills all clients |

## Proposed Design: Server-Side Keyfile

### Keyfile format

A YAML file (`openvox-mcp-keys.yml`) containing hashed keys with client
metadata. The server reads this file at startup and optionally reloads
on SIGHUP.

```yaml
# openvox-mcp-keys.yml
# Permissions: 0600 (owner read/write only)
version: "1.0"
keys:
  - name: claude-code
    key_hash: "$argon2id$v=19$m=65536,t=3,p=4$salt$hash"
    created_at: "2026-03-07"
    expires_at: "2026-09-07"      # optional — null means no expiry
    enabled: true
  - name: cursor-ide
    key_hash: "$argon2id$v=19$m=65536,t=3,p=4$salt$hash"
    created_at: "2026-03-07"
    enabled: true
  - name: ci-pipeline
    key_hash: "$argon2id$v=19$m=65536,t=3,p=4$salt$hash"
    created_at: "2026-03-07"
    enabled: false                 # revoked
```

### Configuration

```yaml
# .openvox-mcp.yml
http:
  authentication:
    type: api_key
    key_source: auto              # auto (default) | env | keyfile
    keyfile_path: openvox-mcp-keys.yml   # relative to config or absolute
    api_key_env: OPENVOX_MCP_API_KEY     # fallback when key_source: env
```

### Key lifecycle

```
generate → hash → store in keyfile → distribute plaintext to client → authenticate
```

The `--generate-key` CLI subcommand handles the first three steps:

```bash
# Generate key and append to keyfile
bin/openvox-mcp-server --generate-key --name claude-code
# Output:
#   Key generated for 'claude-code': ovmcp_abc123...
#   Appended hash to openvox-mcp-keys.yml
#   Store the plaintext key securely — it cannot be recovered.
```

### Authentication flow changes

When `key_source: keyfile`:

1. Read all enabled, non-expired keys from keyfile at startup
2. On each request, extract Bearer token
3. Compare against each key hash (constant-time per comparison)
4. On match: set `env['openvox.client_id']` to the key name
5. On no match: return 401
6. Log includes client name for audit

When `key_source: auto` (default):

- Auto-detects keyfile at configured path; uses keyfile if present, env var otherwise
- Backward-compatible — existing env var deployments continue working

## Design Questions

### K1: Hashing algorithm

**Options**:
- **(a) argon2id** — Memory-hard, recommended for password/key hashing. Requires `argon2` gem (~30KB, C extension).
- **(b) bcrypt** — Well-established, already available in Ruby stdlib via `bcrypt` gem. Slower than argon2 for high-throughput (one hash per request per key).
- **(c) SHA-256 with HMAC** — Fast, no extra deps, but not memory-hard. Acceptable if keys are high-entropy (which `ovmcp_` keys are — 32+ bytes of urlsafe_base64).

**Considerations**: API keys are not passwords — they are high-entropy random
strings, not human-chosen. Dictionary attacks are irrelevant. The threat
model is keyfile compromise, where the attacker gets the hashes and tries
to reverse them. For 32-byte random keys, even SHA-256 is computationally
infeasible to brute-force. However, argon2id/bcrypt provide defense-in-depth.

Performance: with N keys, each request performs up to N hash comparisons.
At 300 rpm with 10 keys, that is 3000 hashes/min. bcrypt at ~100ms/hash
would add 300 seconds of CPU per minute — unacceptable. argon2 is similarly
slow. SHA-256 HMAC at ~1μs/hash would add 3ms/min — negligible.

### K2: Keyfile reload strategy

**Options**:
- **(a) Startup only** — Keys loaded once. Restart to add/remove keys.
- **(b) SIGHUP reload** — Send SIGHUP to reload keyfile without restart. Standard Unix pattern.
- **(c) Filesystem watch** — Auto-reload on file change. More complex, platform-dependent.

### K3: Key expiration enforcement

**Options**:
- **(a) Check on every request** — Compare `expires_at` against current time. Simple, correct.
- **(b) Lazy expiration on reload** — Only check expiry when keyfile is reloaded. Expired keys linger until reload.
- **(c) No expiration** — Expiry is a keyfile field but not enforced. Operator responsibility.

### K4: Maximum number of keys

**Options**:
- **(a) No limit** — Operator's responsibility.
- **(b) Soft limit with warning** — Warn above 50 keys (performance).
- **(c) Hard limit** — Reject keyfile with more than N keys.

### K5: Fallback behavior

When `key_source: keyfile` but the keyfile is missing or empty:

**Options**:
- **(a) Abort startup** — Fail fast, clear error.
- **(b) Fall back to env var** — Try `OPENVOX_MCP_API_KEY` as single key.
- **(c) Allow unauthenticated** — Dangerous, but matches `type: none` semantics.

### K6: CLI subcommand scope

**Options**:
- **(a) Generate only** — `--generate-key` prints key and hash, does not touch keyfile.
- **(b) Generate and append** — `--generate-key` appends hash to keyfile, prints plaintext.
- **(c) Full key management** — `--generate-key`, `--revoke-key NAME`, `--list-keys`, `--rotate-key NAME`.

## Relationship to OAuth 2.1

Multi-key is a stepping stone. When OAuth 2.1 lands (v1.0.0), the keyfile
becomes one of several identity backends. The middleware already has a
`type` selector (`api_key | mtls | oauth2 | none`); multi-key refines
`api_key` without changing the selector model.

OAuth 2.1 provides true identity federation, token expiration, and scopes.
Multi-key provides "good enough" per-client identity for deployments that
don't need or want an OAuth infrastructure.

## Implementation Scope

| Component | Change |
|-----------|--------|
| `AuthConfig` | Add `key_source`, `keyfile_path` attributes |
| `Middleware::Authentication` | Multi-key matching, client identity from keyfile |
| `bin/openvox-mcp-server` | `--generate-key [--name NAME]` subcommand |
| `Tools::GenerateApiKey` | Update to optionally write hash to keyfile |
| `SecurityLogger` | Include client name in auth events |
| New: key hashing module | Wrap chosen algorithm (K1) |
| New: keyfile parser | Load/validate/reload keyfile |
| Spec coverage | All new code paths |

**Estimated size**: ~200-300 lines of new code, ~150 lines of specs.

## Decision Summary (K1-K6)

| ID | Decision | Rationale |
|----|----------|-----------|
| K1 | **SHA-256 + per-key salt** (default), configurable via `algo:` field | Fast (~1μs), no deps, 128-bit quantum security. Per-key algo field enables gradual migration. |
| K1a | HMAC secret in keyfile header (if HMAC mode used) | N/A for default; documented for alternative mode. |
| K1b | **Yes** — `algo:` field per key entry | Enables migration without big-bang re-keying. |
| K2 | **SIGHUP reload** | Standard Unix pattern. Systemd ExecReload in v0.5.0 service file. |
| K2a | **Keep previous keys + log error** | Availability over consistency. Matches nginx/PostgreSQL. |
| K3 | **Check on every request** | Immediate enforcement, negligible overhead. |
| K3a | **Yes** — warn to stderr within 7 days | Low cost, high value for operators. |
| K4 | **Soft limit at 50 keys** with warning | Suggests OAuth 2.1 for larger deployments. |
| K5 | **Abort startup** with clear error | Fail fast. Message: run `--generate-key`. |
| K5a | **Abort if wider than 0400** | Stricter than SSH's 0600. Server only reads. |
| K6 | **Full key management** | `--generate-key`, `--list-keys`, `--revoke-key`, `--rotate-key`. |
| K6a | **Create keyfile if missing** (0400 + version header) | Frictionless first-time setup. |
| K6b | **Metadata only** in `--list-keys` | Never show hashes. Name, created, expires, enabled. |

## Keyfile Format (Final)

```yaml
# openvox-mcp-keys.yml — permissions: 0400
version: "1.0"
keys:
  - name: claude-code
    algo: sha256_salt
    key_hash: "random_salt_hex$sha256_hex"
    created_at: "2026-03-07"
    expires_at: null
    enabled: true
  - name: cursor-ide
    algo: sha256_salt
    key_hash: "random_salt_hex$sha256_hex"
    created_at: "2026-03-07"
    expires_at: "2026-09-07"
    enabled: true
  - name: ci-pipeline
    algo: sha256_salt
    key_hash: "random_salt_hex$sha256_hex"
    created_at: "2026-03-07"
    enabled: false
```

## CLI Surface (Final)

```
bin/openvox-mcp-server --generate-key --name NAME   # Generate key, append hash, print plaintext
bin/openvox-mcp-server --list-keys                   # Show name, created, expires, enabled
bin/openvox-mcp-server --revoke-key NAME             # Set enabled: false
bin/openvox-mcp-server --rotate-key NAME             # Generate new, disable old
```

## Not In Scope

- User management / admin accounts — the operator IS the admin
- Role-based access control — all authenticated clients have equal access
- Key storage in database — keyfile is sufficient for MCP server scale
- OAuth 2.1 implementation — separate roadmap item (v1.0.0)
