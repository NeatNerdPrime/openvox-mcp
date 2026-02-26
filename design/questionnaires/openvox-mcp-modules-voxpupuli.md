# openvox-mcp-modules-voxpupuli — Design Questionnaire

**Status**: PENDING — awaiting design session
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

## Decision Summary Template

After completing the questionnaire, record decisions here:

| Question | Decision | Rationale |
|----------|----------|-----------|
| M1 | | |
| M1a | | |
| M1b | | |
| M1c | | |
| M2 | | |
| M2a | | |
| M2b | | |
| M2c | | |
| M3 | | |
| M3a | | |
| M3b | | |
| M3c | | |
| M4 | | |
| M4a | | |
| M4b | | |
| M4c | | |
| M5 | | |
| M5a | | |
| M5b | | |
| M5c | | |
| M6 | | |
| M6a | | |
| M6b | | |
| M6c | | |
| M7 | | |
| M7a | | |
| M7b | | |
| M7c | | |
| M8 | | |
| M8a | | |
| M8b | | |
| M8c | | |

---

*Created: 2026-02-26*
*Template version: 1.0*
