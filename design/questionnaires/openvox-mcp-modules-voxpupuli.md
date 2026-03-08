# openvox-mcp-modules-voxpupuli — Design Questionnaire

**Status**: ANSWERED — design session completed 2026-03-08
**Plugin Type**: Depth plugin for Voxpupuli module development
**Inherits From**: openvox-mcp (core governance always loaded)

---

## Overview

This questionnaire guides the design of the `openvox-mcp-modules-voxpupuli` depth plugin.
The plugin provides tools for AI assistants working with Voxpupuli module development,
including module standards, testing workflows, and community contribution patterns.

---

## M1: Tool Scope

**Question**: Which module development tools should this plugin provide?

### Proposed Tool Categories

| Category | Description | Priority |
|----------|-------------|----------|
| Metadata Validation | metadata.json compliance | High |
| Module Structure | Directory layout validation | High |
| Module Info | Retrieve module details | High |
| Migration Guide | Puppet to OpenVox migration | High |
| Dependency Analysis | Module dependency checking | Medium |
| Forge Integration | Publication workflow | Medium |
| Test Scaffolding | rspec-puppet setup | Medium |
| Release Automation | Version bumping, changelog | Low |

### Sub-questions

- **M1a**: Should migration guidance cover Puppet Labs → Voxpupuli transfers?
- **M1b**: How should the plugin handle deprecated module patterns?
- **M1c**: Should Forge API integration be read-only or include publishing prep?

---

## M2: Resource Types

**Question**: What resources should the plugin expose?

### Proposed Resources

| URI Pattern | Description |
|-------------|-------------|
| `openvox://modules/metadata-schema` | metadata.json JSON Schema |
| `openvox://modules/structure` | Standard module layout |
| `openvox://modules/voxpupuli-standards` | Voxpupuli coding standards |
| `openvox://modules/testing-guide` | Testing requirements |
| `openvox://modules/release-workflow` | Release process documentation |
| `openvox://modules/migration-checklist` | Migration to Voxpupuli checklist |
| `openvox://modules/naming-conventions` | Module naming rules |

### Sub-questions

- **M2a**: Should standards resources differentiate between required and recommended?
- **M2b**: Should migration resources include automated migration scripts?
- **M2c**: How should version-specific standards be handled?

---

## M3: Module Standards

**Question**: Which Voxpupuli standards should be enforced?

### Standard Categories

| Category | Enforcement | Tool |
|----------|-------------|------|
| Metadata completeness | Required | validate_metadata |
| SPDX license headers | Required | validate_license |
| Directory structure | Required | check_structure |
| Test presence | Required | check_tests |
| Documentation | Recommended | check_docs |
| Rubocop compliance | Recommended | validate_style |
| puppet-lint compliance | Required | validate_manifest |

### Sub-questions

- **M3a**: Should the plugin differentiate between new modules and migrations?
- **M3b**: How should legacy modules (pre-Voxpupuli) be handled?
- **M3c**: Should there be a "strict" vs "lenient" validation mode?

---

## M4: Testing Requirements

**Question**: What testing support should the plugin provide?

### Testing Tools

| Tool | Purpose | Support Level |
|------|---------|---------------|
| rspec-puppet | Unit testing | Scaffolding + validation |
| rspec-puppet-facts | Fact fixtures | Documentation |
| Litmus | Acceptance testing | Documentation |
| PDK | Test harness | Integration |
| onceover | Control repo | Documentation |

### Sub-questions

- **M4a**: Should the plugin generate test scaffolding for new classes/defines?
- **M4b**: How should acceptance tests be handled (optional vs required)?
- **M4c**: Should test coverage thresholds be configurable per module?

---

## M5: Forge Integration

**Question**: How should Puppet Forge integration work?

### Forge Features

| Feature | Use Case | Security Note |
|---------|----------|---------------|
| Module search | Find existing modules | None |
| Dependency check | Verify availability | None |
| Version lookup | Check latest versions | None |
| Download | Fetch modules | Network access |
| Publish prep | Prepare for release | No actual publish |

### Sub-questions

- **M5a**: Should the plugin query Forge API or use cached/offline data?
- **M5b**: How should private Forge instances be supported?
- **M5c**: Should module download be supported (for dependency analysis)?

---

## M6: Migration Support

**Question**: What migration paths should be supported?

### Migration Scenarios

| From | To | Complexity |
|------|----|-----------:|
| puppetlabs-* | voxpupuli-* | High |
| Personal modules | Voxpupuli | Medium |
| PE modules | OpenVox | High |
| Puppet 7 → 8 | Version upgrade | Medium |
| puppet-* namespace | New namespace | Low |

### Sub-questions

- **M6a**: Should migration tools modify files or only generate reports?
- **M6b**: How should license changes during migration be handled?
- **M6c**: Should the plugin provide a migration checklist tool?

---

## M7: Community Patterns

**Question**: How should Voxpupuli community patterns be integrated?

### Community Elements

| Element | Description | Exposure |
|---------|-------------|----------|
| Contribution guide | How to contribute | Resource |
| Review checklist | PR review criteria | Resource |
| Governance | Decision process | Resource |
| Module transfer | Adoption process | Resource + tool |
| Release process | How to release | Resource |

### Sub-questions

- **M7a**: Should the plugin provide a "new contributor" workflow?
- **M7b**: How should the plugin reference Voxpupuli governance (peer model)?
- **M7c**: Should module transfer preparation be automated?

---

## M8: Documentation

**Question**: What documentation should the plugin provide?

### Documentation Deliverables

| Document | Purpose |
|----------|---------|
| `README.md` | Plugin overview, installation, quick start |
| `docs/tools.md` | Complete tool reference |
| `docs/resources.md` | Resource URI reference |
| `docs/module-standards.md` | Voxpupuli module requirements |
| `docs/testing.md` | Testing guide |
| `docs/migration.md` | Migration guide |
| `docs/forge.md` | Forge integration guide |
| `docs/contributing.md` | Contributing to Voxpupuli modules |

### Sub-questions

- **M8a**: Should documentation include module examples?
- **M8b**: Should there be a "module maturity model" document?
- **M8c**: How detailed should migration documentation be?

---

## Decision Summary

See `design/decisions/modules-M1-M8.md` for full rationale.

| Question | Decision | Rationale |
|----------|----------|-----------|
| M1 | All 8 categories (13 tools) | Comprehensive module development support |
| M1a | Yes — full transfer workflow | Puppet Labs → Voxpupuli transfers are common |
| M1b | Warn + suggest fix (non-blocking) | Nudge toward modern patterns without frustrating |
| M1c | Stub Forge — swappable for Gorge | Puppet Forge may be superseded by OpenVox Gorge |
| M2 | Tiered resources (10 URIs) | REQUIRED/RECOMMENDED/OPTIONAL tagging |
| M2a | Yes — tier-aware tags | Flexibility for experimental vs production modules |
| M2b | Report + diff patches | No runnable migration scripts, developer reviews diffs |
| M2c | Both auto-detect + manual override | Auto-detect from metadata.json requirements hash |
| M3 | Uniform standards, no exceptions | Single standard for all modules |
| M3a | No — same for new and migrated | Migrated modules are not second-class citizens |
| M3b | Same standards for legacy | Warnings guide toward compliance over time |
| M3c | No lenient mode | One standard, warnings provide flexibility |
| M4 | Full testing support | rspec-puppet scaffolding + Beaker acceptance |
| M4a | Yes — scaffold tests | Reduces blank-page syndrome |
| M4b | Required — Beaker (NOT Litmus) | voxpupuli-acceptance, part of voxbox ecosystem |
| M4c | Configurable per module | AI makes high coverage trivial, recommend maximum |
| M5 | API with cache | Live API + local cache + offline fallback |
| M5a | API with cache | Time-based TTL, prevents rate limiting |
| M5b | Multi-forge | Query all configured Forges, merge results |
| M5c | No downloads | Metadata-only queries sufficient |
| M6 | Report + diff patches | Safe migration, human oversight |
| M6a | Report + code suggestions | Consistent with M2b |
| M6b | Flag + defer to scaffold_license | License changes too sensitive for automation |
| M6c | Yes — migration_checklist tool | Project-specific ordered task list |
| M7 | Full community integration | Onboarding, governance, transfer automation |
| M7a | Yes — guided onboarding | Fork → setup → test → branch → PR workflow |
| M7b | Embed summary + link | Voxpupuli peer governance model |
| M7c | Yes — transfer_prep tool | Automate Voxpupuli transfer preparation |
| M8 | Comprehensive docs | Real-world examples, maturity model |
| M8a | Yes — real-world examples | From Voxpupuli modules (nfs, apache) |
| M8b | Yes — maturity model | Alpha → beta → stable → mature with criteria |
| M8c | Step-by-step with before/after | Migration guides with code examples |

---

*Created: 2026-02-26*
*Answered: 2026-03-08*
