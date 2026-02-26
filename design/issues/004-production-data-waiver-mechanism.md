# Production Infrastructure Data — Waiver Mechanism

**Labels**: security, ai-policy, design-needed, discussion-needed
**Priority**: Medium
**Area**: D — Security Boundaries (D4)
**Status**: Open — mechanism to be designed

## Summary

AI tools can read production infrastructure configuration (node classifications, Hiera production data, role/profile manifests, ENC data) in read-only/advisory mode. The MCP server flags this data as sensitive and instructs AI tools not to include it in outputs, provenance declarations, or external requests.

End users can override this restriction via a **waiver file** — the exact format and mechanism for this waiver needs to be designed.

## Context

Production infrastructure data is non-secret but sensitive. It reveals:
- Which servers run which roles
- Network topology and addressing
- Resource allocation and scaling
- Service dependencies and relationships

AI tools often need this data to write correct code (e.g., a profile class referencing Hiera data). Blanket prohibition would reduce the usefulness of the MCP tools. The waiver mechanism allows informed users to grant broader access when they judge it safe.

## Design Questions

1. **File format**: Should the waiver be a YAML file (e.g., `.ai-waiver.yml`), a section in an existing config, or something else?
2. **Granularity**: Should the waiver be per-project, per-directory, per-file, or per-data-path?
3. **Scope**: Should the waiver grant full access or still maintain some restrictions (e.g., "read but don't send to external APIs")?
4. **Approval**: Should the waiver require signing (consistent with commit signing policy)?
5. **Expiry**: Should waivers have a time-to-live, or remain valid until explicitly revoked?
6. **Audit**: Should waiver usage be logged? (Likely yes, consistent with accountability requirements)
7. **Tier differences**: Same waiver mechanism across all tiers, or different?

## Possible Formats

### Option 1 — Standalone file
```yaml
# .ai-waiver.yml
version: "1.0"
waivers:
  - scope: "hieradata/production/**"
    access: read
    justification: "AI tools need production Hiera data to validate profile classes"
    approved_by: "Hugo Antonio Sepulveda Manriquez <hugo@example.com>"
    expires: "2027-02-26"
```

### Option 2 — Section in MCP config
```yaml
# .openvox-mcp.yml
security:
  production_data:
    advisory: true
    waivers:
      - path: "hieradata/production/**"
        justification: "..."
```

### Option 3 — Inline marker in files
```yaml
# hieradata/production/common.yaml
# AI-ACCESS: granted, approved-by: Hugo Antonio Sepulveda Manriquez, expires: 2027-02-26
---
profile::webserver::port: 8443
```

## Recommendation

To be decided during implementation phase. Option 1 (standalone file) is the cleanest separation of concerns and easiest to audit.

## Related

- AI Policy Area D: Security Boundaries
- AI Policy Area G: Data Handling & Privacy
- Issue #003: Security Deny-List
