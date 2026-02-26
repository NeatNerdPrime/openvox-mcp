# Security Deny-List

**SPDX-License-Identifier**: GPL-3.0-only

AI tools are blocked from accessing the following paths and patterns. This deny-list is enforced by the MCP server at the tool level.

## Categories

### SSH Keys and Configuration

- `~/.ssh/`
- `**/id_rsa`, `**/id_ed25519`, `**/id_ecdsa`
- `**/*.pub` (in SSH directories)
- `**/authorized_keys`, `**/known_hosts`

### GPG/PGP Keys

- `~/.gnupg/`
- `**/*.gpg`, `**/*.pgp`, `**/*.asc` (key files)
- `**/trustdb.gpg`

### Environment and Credential Files

- `**/.env`, `**/.env.*`
- `**/credentials.json`, `**/credentials.yml`
- `**/*.pem`, `**/*.key`, `**/*.p12`, `**/*.pfx`
- `**/*.keystore`, `**/*.jks`

### Password Databases

- `**/*.kdbx` (KeePass)
- `**/*.kdb`

### Vault and Secret Services

- HashiCorp Vault endpoints and tokens
- AWS Secrets Manager credentials
- Azure Key Vault credentials
- GCP Secret Manager credentials
- `**/vault-token`, `**/.vault-token`

### Puppet/OpenVox-Specific

- Puppet agent SSL certificates (`/etc/puppetlabs/puppet/ssl/`)
- Bolt inventory files containing credentials
- r10k authentication tokens
- Hiera eyaml private keys (`**/*.eyaml.key`, `**/private_key.pkcs7.pem`)

### Container and Registry Authentication

- `~/.docker/config.json`
- Container registry authentication tokens
- `**/.dockercfg`

### CI/CD Secrets

- CI/CD secret variable files
- `**/.github/secrets/`
- `**/.gitlab-ci-token`

## How to Extend

The deny-list can be extended via `.openvox-mcp.yml`:

```yaml
security:
  additional_deny_patterns:
    - "**/my-custom-secrets/"
    - "**/*.custom-key"
```

Custom patterns are merged with the default deny-list. The default patterns cannot be removed.

## How It Works

1. Every file access tool checks the requested path against the deny-list
2. Denied paths return an error explaining why access is blocked
3. Deny-list checks happen before any file I/O
4. The deny-list is loaded at server startup and cannot be modified at runtime

See `AI_POLICY.md` Section D1 for the policy rationale.

## Implementation Details

The deny-list is implemented in `lib/openvox_mcp/deny_list.rb` and organized by category:

```ruby
OpenvoxMCP::DenyList.denied?('/path/to/file')        # => true/false
OpenvoxMCP::DenyList.denial_category('/path/to/file') # => :ssh, :gpg, etc.
OpenvoxMCP::DenyList.patterns_by_category             # => Hash of patterns
```

### Pattern Categories

| Category | Description | Examples |
|----------|-------------|----------|
| `:crypto` | Cryptographic keys and certificates | `*.pem`, `*.key`, `*.p12` |
| `:pgp` | PGP/GPG keys and keyrings | `*.gpg`, `*.asc`, `trustdb.gpg` |
| `:ssh` | SSH keys and configuration | `id_rsa`, `id_ed25519`, `authorized_keys` |
| `:credentials` | Password files and databases | `credentials.json`, `*.kdbx` |
| `:cloud` | Cloud provider credentials | AWS, Azure, GCP credential files |
| `:env` | Environment variable files | `.env`, `.env.local`, `.env.production` |
| `:container` | Container registry auth | `config.json`, `.dockercfg` |
| `:puppet` | Puppet/OpenVox specific | SSL certs, eyaml keys, bolt inventory |
| `:cicd` | CI/CD secrets | GitHub secrets, GitLab tokens |
| `:backup` | Backups of sensitive files | `*.bak`, `*.backup` of denied files |

## MCP Tool Integration

### Check file access

```json
{
  "method": "tools/call",
  "params": {
    "name": "check_file_access",
    "arguments": {
      "path": "/home/user/.ssh/id_rsa",
      "operation": "read"
    }
  }
}
```

Response:
```json
{
  "allowed": false,
  "reason": "deny_list",
  "category": "ssh",
  "message": "Access denied: SSH private keys are on the security deny-list"
}
```

## Advisory Categories

Some file types are not blocked but flagged with warnings:

| Category | Files | Advisory |
|----------|-------|----------|
| PII | Customer data, user exports | Flag for review, do not include in outputs |
| Topology | Network diagrams, infra configs | Flag as sensitive, read-only recommended |

Advisory flags do not block access but are included in tool responses for AI awareness.

## Rationale by Category

### Why SSH keys are denied

SSH private keys grant remote server access. AI tools should never read, transmit, or reference these files. The risk of accidental exposure in logs, prompts, or training data is too high.

### Why environment files are denied

Environment files (`.env`) commonly contain API keys, database passwords, and secrets. Even reading these files creates exposure risk. AI tools should use configuration abstractions, not raw secrets.

### Why Puppet SSL is denied

Puppet agent SSL certificates authenticate agents to the Puppet server. Exposure could allow impersonation. The MCP server denies access to the entire `/etc/puppetlabs/puppet/ssl/` tree.

### Why backups are denied

Backups of sensitive files (e.g., `id_rsa.bak`) contain the same sensitive data. The deny-list includes common backup patterns to prevent access via renamed files.
