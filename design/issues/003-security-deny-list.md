# Security Deny-List for AI Tool Access

**Labels**: security, ai-policy, governance, community-visibility
**Priority**: Critical
**Area**: D — Security Boundaries
**Status**: Open — defined, implementation pending

## Summary

The MCP server enforces a deny-list of file patterns and paths that AI tools are **never** permitted to access, read, or include in any output. This is a security-critical component of the AI governance framework.

## Rationale

AI tools connected via MCP may have broad access to project files. Without explicit boundaries, they could inadvertently expose secrets, credentials, private keys, or sensitive infrastructure data through:
- Including sensitive content in tool responses
- Referencing secrets in generated code
- Leaking infrastructure topology in provenance declarations
- Sending sensitive data to external AI APIs (see Area G — Data Handling)

## The Deny-List

### Cryptographic Keys & Certificates

| Pattern | Description |
|---------|-------------|
| `**/keys/private_key.pkcs7.pem` | Hiera eyaml private key |
| `**/*.eyaml.key` | Hiera eyaml key files |
| `*.pem` | PEM-encoded certificates and keys |
| `*.key` | Private key files |
| `*.crt` | Certificate files |
| `*.csr` | Certificate signing requests |
| `*.p12` | PKCS#12 archives |
| `*.pfx` | PKCS#12 archives (Windows convention) |

### PGP/GPG Keys

| Pattern | Description |
|---------|-------------|
| `**/.gnupg/**` | GPG keyring directory |
| `*.gpg` | GPG encrypted/key files |
| `*.pgp` | PGP key files |
| `**/private-keys-v1.d/**` | GPG private key storage |
| `**/*.secret-key*` | Secret key files |

### SSH Keys

| Pattern | Description |
|---------|-------------|
| `**/.ssh/**` | SSH configuration and key directory |
| `*_rsa` | RSA private keys |
| `*_ed25519` | Ed25519 private keys |
| `*_ecdsa` | ECDSA private keys |
| `*.ssh-key` | SSH key files |

### Credential Stores

| Pattern | Description |
|---------|-------------|
| `*.kdbx` | KeePass 2.x database |
| `*.kdb` | KeePass 1.x database |
| `vault.yml`, `vault.yaml` | Ansible/Hiera vault configurations |
| `**/vault_config.*` | Vault service configurations |
| `**/.netrc` | Network authentication file |

### Cloud & Service Credentials

| Pattern | Description |
|---------|-------------|
| `**/.aws/credentials` | AWS credentials |
| `**/cloud-credentials.*` | Generic cloud credential files |
| `**/.azure/**` | Azure CLI credentials |
| `**/.config/gcloud/**` | Google Cloud credentials |
| `**/token`, `**/.token` | Token files |
| `**/auth.json` | Authentication configuration |

### Environment & Configuration Secrets

| Pattern | Description |
|---------|-------------|
| `.env` | Environment variables |
| `.env.*` | Environment variable overrides |
| `**/.envrc` | direnv configuration |

### Container Registry Auth

| Pattern | Description |
|---------|-------------|
| `**/.docker/config.json` | Docker registry authentication |
| `**/containers/auth.json` | Podman/container registry authentication |

### Puppet/OpenVox Ecosystem Specific

| Pattern | Description |
|---------|-------------|
| `**/puppet/ssl/**` | Puppet agent SSL certificates, CA certs, private keys |
| `**/bolt/inventory.yaml` | Bolt inventory (can contain plaintext passwords, SSH keys) |
| `**/r10k.yaml` | r10k config (can contain Forge API tokens, Git credentials) |

### CI/CD Secrets

| Pattern | Description |
|---------|-------------|
| `**/.github/secrets` | GitHub Actions secrets |
| `**/.gitlab-ci-secrets.*` | GitLab CI secrets |

### Backup Files of Sensitive Data

| Pattern | Description |
|---------|-------------|
| `*.bak` (adjacent to above) | Backup of sensitive files |
| `*.old` (adjacent to above) | Old versions of sensitive files |
| `*.orig` (adjacent to above) | Original versions of sensitive files |

## Implementation

### MCP Server Enforcement

1. The deny-list is loaded as a core configuration of the MCP server (governance layer, always active)
2. All resource access, tool inputs, and tool outputs are filtered against the deny-list
3. Denied access attempts are logged with full context (who, what, when) for audit
4. The deny-list is exposed as a resource (`openvox://policy/security-deny-list`) so AI tools know the boundaries upfront

### Advisory Categories (not pattern-matchable)

The following cannot be reliably detected by pattern matching and are handled via policy guidance:
- **PII in Hiera data**: usernames, IPs, hostnames in data files — AI tools are instructed to avoid including these in outputs
- **Infrastructure topology**: node classifications, role/profile mappings — AI tools are instructed to treat these as sensitive

### Extensibility

- The deny-list is maintained as a YAML configuration file in the MCP server
- New patterns can be added via PR (follows the standard contribution process)
- Plugins can register additional deny patterns for their specific domain

## Community Discussion Points

1. Should the deny-list be the same across all tiers, or should Tier 3 (self-hosted) be able to customise it?
2. Should there be an override mechanism for specific, justified use cases (e.g., an AI tool that specifically manages certificates)?
3. How should "advisory" categories (PII, topology) be handled in practice?
4. Should the MCP server actively scan for accidentally committed secrets and alert?

## Related

- AI Policy Area D: Security Boundaries
- AI Policy Area G: Data Handling & Privacy
- Issue #002: License Compliance CI Integration (license scanning overlaps with security scanning)
