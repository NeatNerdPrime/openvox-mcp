# Bidirectional Version Validation

**Labels**: feature, architecture, discussion-needed, puppet-plugin
**Priority**: High
**Area**: openvox-mcp-puppet / Version Support
**Status**: Open — design decision made (P4), community input requested

## Summary

The openvox-mcp-puppet plugin should support both **backward validation** (validating code against established production versions) and **forward validation** (validating code against upcoming major releases). This enables migration planning and early adoption of new language features.

This issue documents the design decision, its trade-offs, and requests community input on implementation details.

## Context

During the P4 (Puppet Version Support) design session, the following was established:

- **Puppet 8 / OpenVox**: Full support
- **Puppet 7**: Full support
- **Puppet 6**: Limited (syntax only)
- **Puppet 5**: None
- **OpenVox Puppet 9** (upcoming, Ruby 4+): Supported via `--upcoming` flag

With Puppet 9 based on Ruby 4+, forward validation becomes especially valuable — Ruby 4 introduces breaking changes that affect modules, gems, and the runtime itself.

## The two directions

### Backward validation (default)

Validates code against the **currently targeted** Puppet version. This is what users expect: "does my code work with the version I'm running?"

- Source of truth: the installed Puppet binary
- Deprecations: **warning** (still works, will stop later)
- Unknown features: **error** (not available in this version)

### Forward validation (`--upcoming` flag)

Validates code against the **next major** Puppet version. This answers: "will my code survive an upgrade?"

- Source of truth: the upcoming version's Puppet binary (must be installed)
- Deprecations removed in upcoming: **error** (will break on upgrade)
- New features in upcoming: **warning** (available but not yet in production)

The polarity flips: what was a deprecation warning becomes an error, and what was an error (unknown feature) becomes a warning (available in next version).

## Implementation approach

### Two-component architecture

| Component | Purpose | Cost | Maintenance |
|-----------|---------|------|-------------|
| **Binary selector** | Invokes the correct Puppet binary per target version | Low | Negligible — subprocess call |
| **Deprecation database** | Deterministic lookup: "feature X requires version Y" | Medium | ~20-50 entries per major version, sourced from puppet-specifications |

### Binary selector (low cost)

The plugin already requires a Puppet installation (P1b). Forward validation simply means invoking a **different** Puppet binary:

```ruby
# Backward (default): use detected/configured puppet
puppet_binary = resolve_puppet_binary(config.target_version)

# Forward (--upcoming): use next major version's binary
puppet_binary = resolve_puppet_binary(config.target_version + 1)
```

The user must have both binaries installed. This is their responsibility, not the plugin's. Container-based setups (P3b) make this trivial — just pull a different image tag.

### Deprecation database (medium cost)

A curated table mapping features to version requirements:

```yaml
# Example entries
deprecations:
  - feature: "Hiera 3 backends"
    deprecated_in: "4.0"
    removed_in: "5.0"
    migration: "Convert to Hiera 5 data provider"

  - feature: "legacy facts (non-structured)"
    deprecated_in: "8.0"
    removed_in: "9.0"
    migration: "Use structured facts ($facts hash)"

  - feature: "puppet:// mount points"
    deprecated_in: "7.0"
    removed_in: "8.0"
    migration: "Use file content from modules directly"

features:
  - feature: "deferred() function"
    available_from: "6.0"
    description: "Delayed evaluation of function calls"

  - feature: "native Ruby 4 types"
    available_from: "9.0"
    description: "Direct Ruby 4 type integration"
```

Source of truth: `puppet-specifications` repository, Puppet/OpenVox CHANGELOGs.

### What is explicitly out of scope

**Speculative validation** — validating against a version for which no binary exists. If no Puppet 9 binary is installed, the plugin cannot forward-validate against Puppet 9. It will not guess or speculate about unreleased behaviour.

## Pros

1. **Migration confidence**: Teams can validate their entire codebase against the next version before upgrading, catching issues early
2. **Deterministic feedback**: The deprecation database provides immediate, actionable improvement paths (P4b decision)
3. **Low binary selector cost**: Subprocess invocation is cheap — the plugin doesn't reimplement the Puppet parser
4. **Natural Ruby 4 isolation**: Since validation uses subprocess calls, the plugin (running Ruby 3.x) can invoke a Puppet 9 binary (requiring Ruby 4) without runtime conflicts
5. **Aligns with depth philosophy**: A migration-aware MCP tool adds genuine value over just installing a newer puppet binary
6. **Gradual adoption**: Teams can test forward compatibility at their own pace, module by module

## Cons

1. **Deprecation database maintenance**: Requires curation on each major Puppet release (~20-50 entries per version). Becomes stale if not maintained.
2. **Dual binary requirement**: Forward validation requires the user to install two Puppet versions. Container-based setups mitigate this, but bare-metal users face complexity.
3. **Testing matrix expansion**: Plugin CI must test against multiple Puppet versions in both directions. The matrix grows with each supported version.
4. **False confidence risk during alpha/beta**: If a user installs a Puppet 9 alpha and forward-validates against it, the alpha's behaviour may change before GA. The plugin should warn about pre-release binaries.
5. **Scope expansion**: Every new major version requires updating the deprecation database, testing the binary selector, and validating the polarity flip logic.

## Value assessment

| Stakeholder | Value |
|-------------|-------|
| Module authors | Can verify upgrade readiness before committing to migration |
| Infrastructure teams | Risk reduction for major version upgrades across fleets |
| OpenVox project | Accelerates adoption of new versions by lowering migration friction |
| Voxpupuli | 379+ modules can be systematically checked for upgrade readiness |

## Cost assessment

| Component | Initial cost | Ongoing cost per major version |
|-----------|-------------|-------------------------------|
| Binary selector | ~2 days | ~2 hours (path updates) |
| Deprecation database | ~3 days (seed from puppet-specifications) | ~1-2 days (curate new entries) |
| Polarity flip logic | ~1 day | None (generic) |
| CI matrix expansion | ~1 day | ~2 hours (add version to matrix) |
| Documentation | ~1 day | ~2 hours (update version tables) |
| **Total** | **~8 days** | **~2-3 days per major version** |

## Benefit summary

The deprecation database is the key differentiator. Without it, forward validation is just "install a newer puppet binary and run your code" — which anyone can already do. The database transforms raw errors into **actionable migration guidance**: "this broke because feature X was removed in version Y; migrate to Z instead."

This aligns with P4b's decision: error + fail with deterministic version guidance.

## Community discussion points

1. **Database curation**: Should the deprecation database be community-maintained (PRs welcome) or core-team curated? Community maintenance scales better but risks inconsistency.

2. **Pre-release warning**: When the `--upcoming` binary is a pre-release (alpha, beta, RC), should the plugin add an explicit warning that results may change before GA?

3. **Version range support**: Should forward validation support jumping multiple versions (e.g., Puppet 6 → Puppet 9), or only adjacent major versions? Multi-version jumps would need chained deprecation lookups.

4. **Puppet-specifications as source**: The `puppet-specifications` repository documents language changes. Should the deprecation database be auto-generated from this repo, or manually curated? Auto-generation reduces maintenance but may miss nuances.

5. **Voxpupuli bulk checking**: With 379+ modules, should the plugin support batch forward-validation across an entire module ecosystem? This intersects with rate limiting (Issue #014) and migration tooling (Issue #015).

6. **Ruby 4 specifics**: OpenVox Puppet 9 on Ruby 4 introduces runtime-level changes (not just Puppet language changes). Should the deprecation database cover Ruby-level breaking changes that affect module code (e.g., `Gemfile` dependencies, native extensions)?

## Related

- P4: Puppet Version Support (this issue's parent decision)
- P4a: Config first, auto-detect fallback (version detection priority)
- P4b: Error + fail with deterministic version guidance
- P4c: Migration as separate tool (deliberate action)
- P1b: Puppet installation required
- P3b: Binary OR container presence
- Issue #015: Module Migration Guidance
- Issue #016: VDK Integration
