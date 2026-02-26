# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| 0.x.x   | Current development — security fixes applied promptly |

## Reporting a Vulnerability

If you discover a security vulnerability in the OpenVox MCP Server, please report it responsibly.

### How to Report

1. **Do NOT open a public issue** for security vulnerabilities
2. Email: **security@openvoxproject.org** (or the project lead directly if this address is not yet active)
3. Include:
   - Description of the vulnerability
   - Steps to reproduce
   - Potential impact assessment
   - Suggested fix (if you have one)

### What to Expect

- Acknowledgment within 48 hours
- Assessment and severity classification within 7 days
- Fix timeline communicated based on severity:
  - **Critical**: patch within 72 hours
  - **High**: patch within 7 days
  - **Medium**: patch within 30 days
  - **Low**: next scheduled release

### Scope

The following are in scope for security reports:

- Authentication/authorization bypass in HTTP transport
- Information disclosure (secrets, credentials, PII leakage)
- Bypass of security deny-list (see `docs/deny-list.md`)
- Bypass of governance enforcement
- Remote code execution
- Dependency vulnerabilities

### Out of Scope

- MCP protocol-level issues (report to the MCP specification maintainers)
- AI model behavior (the MCP server cannot control model responses)
- Issues in upstream dependencies (report to the upstream project, but do notify us)

## Security Design

The OpenVox MCP Server implements security boundaries as documented in the AI Policy (Area D):

- **Deny-list**: sensitive paths and patterns are blocked by default (see `docs/deny-list.md`)
- **Network access**: read-only, allowlisted endpoints only (user-configurable)
- **CI/CD**: modifications allowed with mandatory flagging
- **Production data**: read-only advisory with explicit waiver mechanism

See `AI_POLICY.md` Section D for the full security boundary specification.
