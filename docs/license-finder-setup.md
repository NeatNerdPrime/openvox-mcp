# LicenseFinder Setup Guide

**SPDX-License-Identifier**: GPL-3.0-only

Step-by-step guide to setting up LicenseFinder for license compliance scanning.

## What is LicenseFinder?

[LicenseFinder](https://github.com/pivotal/LicenseFinder) is a Ruby-native tool
that scans project dependencies for license compliance. It is part of the
mandatory license enforcement at Tier 1 and 2.

LicenseFinder analyses your project's dependency manager (Bundler for Ruby)
and reports the license of each dependency against an approved allowlist.

## Installation

### Via Gemfile (recommended)

```ruby
group :development, :test do
  gem 'license_finder', '~> 7.2'
end
```

Then:

```bash
bundle install
```

### Via gem install

```bash
gem install license_finder
```

### Verify Installation

```bash
bundle exec license_finder version
```

## Configuration

### Project Configuration

Create `config/license_finder.yml`:

```yaml
---
decisions_file: doc/dependency_decisions.yml
enabled_package_managers:
  - bundler
```

### Dependency Decisions

License decisions are stored in `doc/dependency_decisions.yml`. Use the CLI
to manage them:

```bash
# Permit a license
bundle exec license_finder permitted_licenses add "MIT"
bundle exec license_finder permitted_licenses add "Apache-2.0"
bundle exec license_finder permitted_licenses add "GPL-3.0-only"

# Approve a specific gem (for non-standard licenses)
bundle exec license_finder approval add mutant \
  --why "Mutant EULA permits free use for open-source projects (GPL-3.0-only)"
```

## Basic Usage

### Check All Dependencies

```bash
bundle exec license_finder
```

### Generate a Report

```bash
bundle exec license_finder report --format csv > license-report.csv
```

### List Approved Licenses

```bash
bundle exec license_finder permitted_licenses list
```

## CI Integration

### GitLab CI

```yaml
security:license_compliance:
  stage: security_scan
  extends: .ruby_base
  script:
    - bundle exec license_finder --quiet
    - bundle exec license_finder report --format csv > license-report.csv
  artifacts:
    when: always
    expire_in: 30 days
    paths:
      - license-report.csv
```

### GitHub Actions

```yaml
name: License Compliance
on: [push, pull_request]

jobs:
  license-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Set up Ruby
        uses: ruby/setup-ruby@v1
        with:
          bundler-cache: true

      - name: Check licenses
        run: bundle exec license_finder --quiet

      - name: Generate report
        if: always()
        run: bundle exec license_finder report --format csv > license-report.csv

      - name: Upload report
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: license-report
          path: license-report.csv
```

## License Allowlist

The project maintains an allowlist via `doc/dependency_decisions.yml`.

### Permitted Licenses

| SPDX Identifier | Type |
|-----------------|------|
| GPL-3.0-only | Preferred |
| GPL-3.0-or-later | Accepted |
| MIT | Accepted |
| Apache-2.0 | Accepted |
| BSD-2-Clause | Accepted |
| BSD-3-Clause | Accepted |
| ISC | Accepted |
| CC0-1.0 | Accepted |
| MPL-2.0 | Accepted |
| LGPL-3.0-only | Accepted |
| LGPL-3.0-or-later | Accepted |
| Unlicense | Accepted |
| Zlib | Accepted |
| Ruby | Accepted |

### Rejected Licenses

These licenses are not permitted in any project:

- BSL-1.1 (Business Source License)
- SSPL-1.0 (Server Side Public License)
- GPL-2.0-only (incompatible with GPL-3.0)
- Any proprietary or paywall license

### Special Cases: Custom EULAs

Some gems use custom licenses that are not standard SPDX identifiers. These
require per-gem approval:

| Gem | License | Approval Reason |
|-----|---------|-----------------|
| `mutant` | Custom EULA | Free for open-source projects (GPL-3.0-only qualifies) |
| `mutant-rspec` | Custom EULA | Free for open-source projects (GPL-3.0-only qualifies) |

**Important**: The mutant EULA explicitly permits free use for FOSS projects.
Commercial use requires a separate commercial license. Projects using
openvox-mcp are GPL-3.0-only and therefore qualify for free use. If your
project uses a different license, verify compliance with the mutant EULA
at https://github.com/mbj/mutant before including mutant as a dependency.

## Troubleshooting

### Common Issues

**Unapproved dependency**: A new gem was added with a license not on the
allowlist. Either:
1. Add the license to permitted licenses: `bundle exec license_finder permitted_licenses add "LICENSE-ID"`
2. Approve the specific gem: `bundle exec license_finder approval add GEM_NAME --why "reason"`
3. Remove the dependency if the license is incompatible

**Unknown license**: LicenseFinder couldn't detect the license automatically.
Check the gem's LICENSE file and either approve it or mark it:

```bash
bundle exec license_finder licenses add GEM_NAME "LICENSE-ID"
```

**Missing SPDX headers**: SPDX header checking is handled separately by the
`validate:spdx` CI job. LicenseFinder checks dependency licenses, not source
file headers. Add headers using the template:

```ruby
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
```

## MCP Tool Integration

The MCP server provides a `validate_license` tool that checks SPDX identifiers:

```json
{
  "method": "tools/call",
  "params": {
    "name": "validate_license",
    "arguments": {
      "spdx_id": "MIT"
    }
  }
}
```

Response:
```json
{
  "allowed": true,
  "status": "accepted",
  "reason": "MIT is a GPL-3.0-compatible license"
}
```

### License Status Values

| Status | Meaning |
|--------|---------|
| `preferred` | GPL-3.0-only, the project's primary license |
| `accepted` | GPL-3.0-compatible, allowed for dependencies |
| `rejected` | Explicitly incompatible or problematic |
| `unknown` | Not in the allowlist, requires review |

## Pre-commit Hook

LicenseFinder is integrated via overcommit for early detection:

```yaml
# .overcommit.yml
PreCommit:
  BundleAudit:
    enabled: true
    on_warn: fail
```

For license-specific pre-commit checks, run LicenseFinder in the overcommit
hook or as part of the CI pipeline. LicenseFinder is fast (Ruby-native) and
suitable for pre-commit use unlike Python-based alternatives.
