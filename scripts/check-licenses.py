#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
"""
License compliance checker for ScanCode output.

Usage: python scripts/check-licenses.py scan-results.json
"""

import json
import sys
from pathlib import Path

# OpenVox license allowlist (from AI_POLICY.md Section B)
ALLOWLIST = {
    # Preferred
    'GPL-3.0-only',
    'GPL-3.0-or-later',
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
    'Ruby',
    'PSF-2.0',
    'Python-2.0',
}

# Explicitly rejected licenses
REJECTED = {
    'BSL-1.1',       # Business Source License
    'SSPL-1.0',      # Server Side Public License
    'GPL-2.0-only',  # GPL-2.0 is not compatible with GPL-3.0
    'AGPL-3.0-only', # AGPL adds network distribution requirements
}

# Patterns to ignore (test fixtures, vendored code, etc.)
IGNORE_PATTERNS = [
    'spec/fixtures/',
    'vendor/',
    'node_modules/',
]


def should_ignore(path: str) -> bool:
    """Check if a path should be ignored."""
    for pattern in IGNORE_PATTERNS:
        if pattern in path:
            return True
    return False


def check_licenses(scan_file: str) -> int:
    """Check licenses in ScanCode output."""
    with open(scan_file) as f:
        data = json.load(f)

    violations = []
    warnings = []

    for file in data.get('files', []):
        path = file.get('path', '')

        if should_ignore(path):
            continue

        for lic in file.get('licenses', []):
            key = lic.get('spdx_license_key', '')
            if not key:
                key = lic.get('key', '')

            if not key:
                continue

            if key in REJECTED:
                violations.append(f"{path}: {key} (REJECTED)")
            elif key not in ALLOWLIST:
                # Check if it's a valid SPDX expression we might accept
                if 'AND' in key or 'OR' in key:
                    # Complex expression - warn but don't fail
                    warnings.append(f"{path}: {key} (complex expression)")
                else:
                    warnings.append(f"{path}: {key} (unknown)")

    # Print results
    print(f"Scanned {len(data.get('files', []))} files")
    print()

    if violations:
        print('LICENSE VIOLATIONS (blocking):')
        for v in violations:
            print(f'  ✗ {v}')
        print()

    if warnings:
        print('LICENSE WARNINGS (review required):')
        for w in warnings:
            print(f'  ⚠ {w}')
        print()

    if violations:
        print(f'\n{len(violations)} violation(s) found. Build FAILED.')
        return 1

    if warnings:
        print(f'\n{len(warnings)} warning(s). Please review.')
    else:
        print('No license issues found.')

    print('License check PASSED.')
    return 0


def main():
    if len(sys.argv) != 2:
        print(f'Usage: {sys.argv[0]} <scan-results.json>')
        sys.exit(1)

    scan_file = sys.argv[1]
    if not Path(scan_file).exists():
        print(f'File not found: {scan_file}')
        sys.exit(1)

    sys.exit(check_licenses(scan_file))


if __name__ == '__main__':
    main()
