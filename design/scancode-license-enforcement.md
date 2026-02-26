# ScanCode License Enforcement — Cross-Project Standard

**Applies to**: All Puppet-related projects, including but not limited to:

- OpenVoxProject repositories (~80 repos)
- Voxpupuli repositories (379 repos)
- puppet-openproject
- Profile modules
- Role modules
- Any project adopting the OpenVox MCP governance framework

## Standard

### 1. SPDX License Headers

Every source file must have an SPDX header as the first comment:

```ruby
# SPDX-License-Identifier: GPL-3.0-only
```

```puppet
# SPDX-License-Identifier: Apache-2.0
```

```yaml
# SPDX-License-Identifier: MIT
```

### 2. License Allowlist

Accepted licenses (GPL-3.0-compatible):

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

Rejected licenses (not permitted in any project):

- BSL-1.1 (Business Source License)
- SSPL-1.0 (Server Side Public License)
- GPL-2.0-only (incompatible with GPL-3.0)
- Any proprietary or paywall license

### 3. ScanCode CI Integration

Projects must integrate ScanCode Toolkit in CI:

```yaml
# GitHub Actions example
- name: License compliance check
  uses: nexB/scancode-action@v1
  with:
    path: .
    output-format: json
```

ScanCode checks:

- SPDX headers present on every file
- License identifiers match allowlist
- No verbatim code from incompatibly-licensed sources
- Copyright holder information present

### 4. DCO (Developer Certificate of Origin)

All contributions require a `Signed-off-by` trailer:

```
Signed-off-by: Name <email@example.com>
```

Enforced via the DCO GitHub App or equivalent CI check.

### 5. AI Disclosure

All AI-assisted contributions require role trailers:

```
AI-Co-Author: Claude Opus 4.6 (Anthropic) <noreply@anthropic.com>
AI-Assisted-By: Gemini 2.5 (Google) <noreply@google.com>
```

See the OpenVox MCP AI Policy (Area A) for the full list of valid trailers.

## Source of Truth

The canonical definition of these standards lives in this repository (`openvox-mcp`):

- AI Policy: `AI_POLICY.md`
- Design session: `design/session.md`
- Design issues: `design/issues/`
