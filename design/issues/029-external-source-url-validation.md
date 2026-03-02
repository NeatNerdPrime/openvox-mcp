# External Source URL Validation and Author Accreditation

**Labels**: governance, provenance
**Priority**: Medium
**Area**: B — License Compliance (B3)
**Status**: Resolved (2026-03-02)

## Summary

Provenance entries with `type: external_source` reference URLs that are too
vague (e.g., `https://dl.packager.io` instead of the specific installer page),
are never verified for existence, and lack author accreditation for blog posts
and forum answers.

## Problem

### 1. Vague URLs

The `record_provenance` tool accepts bare domain URLs as valid external source
references. This defeats the purpose of provenance tracking — a bare domain
tells the reader nothing about which specific page or document was consulted.

Example from real-world usage (puppet-openproject):
```yaml
- type: external_source
  reference: Packager.io
  url: https://dl.packager.io
```

Should be:
```yaml
- type: external_source
  reference: Packager.io OpenProject installer for Debian 12
  url: https://dl.packager.io/srv/opf/openproject/stable/14/installer/debian-12.sh
```

### 2. Missing author accreditation

When an AI tool references a blog post, forum answer, or community
contribution as an external source, there is no field to record the author.
This is a matter of proper accreditation — the person who wrote the
referenced content deserves attribution.

### 3. No URL existence checking

URLs in provenance entries are never verified. A typo or dead link goes
unnoticed until a human inspects the provenance file manually.

## Requirements

### Implemented (2026-03-02)

- `validate_entry` warns when `external_source` entries use bare domain URLs
- `validate_entry` warns when `external_source` entries omit the `url` field
- `Source` class accepts optional `author` field for content accreditation
- `record_provenance` passes `author` through to saved entries
- Governance schema includes `author` property in provenance files schema

### Deferred

- **URL existence checking**: Not implemented in validation (requires network
  access, adds latency, may fail in air-gapped environments). A separate
  `validate_provenance` tool can be added in the future for optional URL
  verification.

## Resolution

**Resolved**: 2026-03-02, branch `feature/puppet-plugin-implementation`

### Files changed

- `lib/openvox_mcp/provenance.rb` — `validate_external_source`, `author` field on `Source`
- `lib/openvox_mcp/tools/record_provenance.rb` — `author` passthrough in `build_sources`
- `lib/openvox_mcp/governance.rb` — `author` in provenance sources schema
- `spec/openvox_mcp/provenance_spec.rb` — Validation and Source serialization tests

## Related

- Design issue #028 — Provenance file access model
- AI Policy Area B3 — Provenance tracking
- Observed in: `puppet-openproject` MCP compliance session (2026-03-02)
