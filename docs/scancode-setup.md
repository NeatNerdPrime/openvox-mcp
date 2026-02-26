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
          with open('scan-results.json') as f:
              data = json.load(f)
          violations = []
          for f in data.get('files', []):
              for lic in f.get('licenses', []):
                  key = lic.get('spdx_license_key', '')
                  if key and key not in ALLOWLIST:
                      violations.append(f'{f[\"path\"]}: {key}')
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
