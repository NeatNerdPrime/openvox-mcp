# ScanCode Toolkit Setup Guide

**SPDX-License-Identifier**: GPL-3.0-only

Step-by-step guide to setting up ScanCode Toolkit for license compliance scanning.

## What is ScanCode?

[ScanCode Toolkit](https://github.com/aboutcode-org/scancode-toolkit) scans codebases for license information, copyright notices, and dependencies. It is part of the mandatory license enforcement at Tier 1 and 2.

## Installation

### Via pip (recommended)

```bash
pip install scancode-toolkit
```

### Via Docker

```bash
docker pull ghcr.io/aboutcode-org/scancode-toolkit:latest
```

### Verify Installation

```bash
scancode --version
```

## Basic Usage

### Scan a Project

```bash
scancode --license --copyright --info --json-pp scan-results.json /path/to/project
```

### Key Options

| Option | Description |
|--------|-------------|
| `--license` | Detect licenses |
| `--copyright` | Detect copyright notices |
| `--info` | Collect file information |
| `--json-pp` | Pretty-printed JSON output |
| `--spdx-rdf` | SPDX RDF output |
| `--only-findings` | Only show files with findings |

## CI Integration

### GitHub Actions

```yaml
name: License Compliance
on: [push, pull_request]

jobs:
  scancode:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Install ScanCode
        run: pip install scancode-toolkit

      - name: Run ScanCode
        run: |
          scancode --license --copyright --info \
            --only-findings \
            --json-pp scan-results.json \
            .

      - name: Check for violations
        run: |
          python -c "
          import json, sys

          # OpenVox license allowlist (from AI_POLICY.md Section B)
          ALLOWLIST = {
              # Preferred
              'GPL-3.0-only',
              # Accepted (GPL-3.0 compatible)
              'MIT',
              'Apache-2.0',
              'BSD-2-Clause',
              'BSD-3-Clause',
              'ISC',
              'CC0-1.0',
              'MPL-2.0',
              'LGPL-3.0-only',
              'LGPL-3.0-or-later',
              'Unlicense',
              'Zlib',
          }

          with open('scan-results.json') as f:
              data = json.load(f)

          violations = []
          for file in data.get('files', []):
              for lic in file.get('licenses', []):
                  key = lic.get('spdx_license_key', '')
                  if key and key not in ALLOWLIST:
                      violations.append(f'{file[\"path\"]}: {key}')

          if violations:
              print('License violations found:')
              for v in violations:
                  print(f'  - {v}')
              sys.exit(1)

          print('All licenses compliant.')
          "

      - name: Upload results
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: scancode-results
          path: scan-results.json
```

### GitLab CI

```yaml
license-compliance:
  image: python:3.12
  stage: test
  script:
    - pip install scancode-toolkit
    - scancode --license --copyright --info --only-findings --json-pp scan-results.json .
    - python scripts/check-licenses.py scan-results.json
  artifacts:
    when: always
    paths:
      - scan-results.json
```

## Allowlist Management

The project maintains license allowlists in `LICENSES/`:

```
LICENSES/
├── preferred/    # GPL-3.0-only and recommended licenses
├── accepted/     # GPL-3.0-compatible licenses we accept
└── rejected/     # Licenses explicitly not accepted
```

To propose adding a license to the allowlist, open a PR with the license text in the appropriate directory and justification.

## Troubleshooting

### Common Issues

**Slow scans**: use `--processes N` to parallelize (N = number of cores)

```bash
scancode --license --processes 4 --json-pp results.json .
```

**False positives**: ScanCode may detect license fragments in comments or documentation. Review the output and use `--ignore` to exclude paths:

```bash
scancode --license --ignore "vendor/*" --ignore "*.min.js" .
```

**Missing SPDX headers**: the CI check validates that every source file has an SPDX header. Add headers using the template:

```ruby
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
```

## Resolving Violations

1. Identify the file and detected license from the scan report
2. Check if the license is on the allowlist
3. If not allowlisted: either replace the dependency, request allowlist addition, or remove the file
4. Re-run the scan to confirm resolution

See `AI_POLICY.md` Section B2 for the enforcement policy.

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

## Complete CI Script

For a standalone license check script (`scripts/check-licenses.py`):

```python
#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors

import json
import sys
from pathlib import Path

ALLOWLIST = {
    'GPL-3.0-only',
    'MIT',
    'Apache-2.0',
    'BSD-2-Clause',
    'BSD-3-Clause',
    'ISC',
    'CC0-1.0',
    'MPL-2.0',
    'LGPL-3.0-only',
    'LGPL-3.0-or-later',
    'Unlicense',
    'Zlib',
}

REJECTED = {
    'BSL-1.1',      # Business Source License
    'SSPL-1.0',     # Server Side Public License
    'GPL-2.0-only', # GPL-2.0 is not compatible with GPL-3.0
    'AGPL-3.0-only', # AGPL adds network distribution requirements
}

def check_licenses(scan_file: str) -> int:
    with open(scan_file) as f:
        data = json.load(f)

    violations = []
    warnings = []

    for file in data.get('files', []):
        for lic in file.get('licenses', []):
            key = lic.get('spdx_license_key', '')
            if not key:
                continue

            if key in REJECTED:
                violations.append(f"{file['path']}: {key} (REJECTED)")
            elif key not in ALLOWLIST:
                warnings.append(f"{file['path']}: {key} (unknown)")

    if violations:
        print('LICENSE VIOLATIONS (blocking):')
        for v in violations:
            print(f'  - {v}')

    if warnings:
        print('LICENSE WARNINGS (review required):')
        for w in warnings:
            print(f'  - {w}')

    if violations:
        print(f'\n{len(violations)} violation(s) found. Build failed.')
        return 1

    if warnings:
        print(f'\n{len(warnings)} warning(s). Please review.')

    print('License check passed.')
    return 0

if __name__ == '__main__':
    if len(sys.argv) != 2:
        print(f'Usage: {sys.argv[0]} <scan-results.json>')
        sys.exit(1)
    sys.exit(check_licenses(sys.argv[1]))
```

## Pre-commit Hook

Add ScanCode as a pre-commit hook for early detection:

```yaml
# .pre-commit-config.yaml
repos:
  - repo: local
    hooks:
      - id: scancode-license
        name: ScanCode License Check
        entry: bash -c 'scancode --license --only-findings --json-pp /tmp/scan.json . && python scripts/check-licenses.py /tmp/scan.json'
        language: system
        pass_filenames: false
        stages: [commit]
```

Note: Pre-commit ScanCode runs can be slow. Consider running only on CI for large projects.
