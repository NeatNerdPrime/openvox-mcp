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
