# Catalog Compilation Scope — puppet/check_catalog

**Labels**: feature, architecture, discussion-needed, puppet-plugin
**Priority**: Medium
**Area**: openvox-mcp-puppet / Validation Pipeline
**Status**: Open — v1 specification decided, community input requested on future scope

## Summary

The `puppet/check_catalog` tool (Level 4 in the unified check namespace) has a
v1 specification: `puppet apply --noop` with facterdb-provided mock facts. This
issue requests community input on what additional catalog-related functionality
should be considered for future versions.

## v1 Specification (decided)

- **What it does**: Compiles the catalog using `puppet apply --noop`
- **Fact source**: facterdb mock facts (consistent with P5c Hiera lookup simulation)
- **Server requirement**: None — fully local, development-time tool
- **Position in pipeline**: Between lint/style (Level 3) and unit tests (Level 5)
- **Speed**: Medium (catalog compilation takes seconds, not minutes)

## Community Discussion Points

1. **Catalog diff**: Should `puppet/check_catalog` support comparing catalogs
   between versions (e.g., before/after a change)? This is valuable for
   refactoring but adds complexity.

2. **Multi-OS compilation**: Should the tool compile against multiple facterdb
   fact sets (e.g., CentOS 7, Ubuntu 22.04, Debian 12) to verify cross-platform
   compatibility? If so, which fact sets should be default?

3. **Custom facts**: How should custom facts be provided for catalog compilation?
   Should they come from facterdb, a YAML file, or the module's own fact
   definitions?

4. **Relationship to server plugin**: The server plugin could do live catalog
   compilation against real node data. Should `puppet/check_catalog` in the
   puppet plugin be strictly development-time (mock facts), with a separate
   `server/check_catalog` for production data?

5. **Catalog size/complexity warnings**: Should the tool warn about catalogs
   that exceed certain thresholds (resource count, compilation time)?

6. **Integration with check_unit**: rspec-puppet already compiles catalogs
   internally. Is there overlap with `puppet/check_unit`? Should check_catalog
   be a pre-flight for check_unit?

## Related

- P3: Validation Depth (Level 4: Catalog)
- P5: Integration Points (unified check namespace)
- P5c: Hiera Split (facterdb-powered lookup simulation)
- Issue #019: r10k Environment Awareness
