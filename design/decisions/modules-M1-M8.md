# Modules Design Decisions (M1-M8)

**SPDX-License-Identifier**: GPL-3.0-only
**Date**: 2026-03-08
**Session**: 12 (Modules Design)
**Questionnaire**: `design/questionnaires/openvox-mcp-modules-voxpupuli.md`
**Design Issue**: Modules plugin design for Voxpupuli module development

---

## M1: Tool Scope

**Decision**: All 8 categories — comprehensive module development support

**Rationale**: Voxpupuli module development requires a complete toolchain covering metadata validation, structure checking, migration support, dependency analysis, Forge integration, test scaffolding, and release automation. Providing all categories makes the plugin a one-stop solution for module maintainers and contributors.

**Sub-decisions**:

- **M1a**: **Yes** — cover full Puppet Labs → Voxpupuli transfer workflow.
  Module transfers are a common scenario in the Voxpupuli community. Providing guidance and automation reduces friction for new community contributions.

- **M1b**: **Warn + suggest fix (non-blocking)** for deprecated patterns.
  Legacy code should not block development, but AI assistants should nudge developers toward modern patterns. Non-blocking warnings educate without frustrating.

- **M1c**: **Stub Forge integration** — swappable backend for forge.puppet.com → upcoming OpenVox "Gorge" forge alternative.
  Perforce Puppet Forge may be superseded by community-run alternatives. Designing with a swappable backend ensures the plugin remains relevant as the ecosystem evolves.

### Proposed Tool List

| Tool | Purpose | Category |
|------|---------|----------|
| `validate_metadata` | Validate metadata.json compliance | Metadata Validation |
| `check_structure` | Validate module directory layout | Module Structure |
| `get_module_info` | Retrieve module details from metadata | Module Info |
| `migration_guide` | Generate Puppet → OpenVox migration guide | Migration Guide |
| `migration_checklist` | Generate project-specific migration checklist | Migration Guide |
| `check_dependencies` | Analyze module dependencies | Dependency Analysis |
| `forge_search` | Search Forge for modules (stubbed backend) | Forge Integration |
| `forge_check_version` | Check latest Forge version (stubbed backend) | Forge Integration |
| `scaffold_tests` | Generate rspec-puppet test scaffolding | Test Scaffolding |
| `transfer_prep` | Prepare module for Voxpupuli transfer | Migration Support |
| `release_prep` | Prepare module for release (version, changelog) | Release Automation |
| `validate_manifest` | Run puppet-lint on manifests | Module Standards |
| `onboard_contributor` | Guide new contributor setup | Community Patterns |

---

## M2: Resource Types

**Decision**: Comprehensive resource set with tiered requirements

**Rationale**: Exposing module standards, testing guides, and migration checklists as MCP resources makes them discoverable and consumable by AI clients. Resources provide the documentation foundation that tools rely on.

**Sub-decisions**:

- **M2a**: **Yes** — REQUIRED / RECOMMENDED / OPTIONAL tagging, tier-aware.
  Not all standards apply equally to all modules. Tier tagging allows flexibility (e.g., experimental modules vs. production-ready modules) while maintaining clear expectations.

- **M2b**: **Report + code suggestions (diff patches)**. No runnable migration scripts.
  Automated file modification during migration is too risky (license changes, namespace conflicts). Instead, generate reports with suggested diff patches that developers review and apply manually. Preserves developer control.

- **M2c**: **Both** — auto-detect Puppet version from `metadata.json` requirements hash, with manual override via parameter.
  Most modules declare Puppet version requirements in metadata. Auto-detection reduces parameter burden. Manual override handles edge cases (pre-release testing, multi-version support).

### Proposed Resources

| URI Pattern | Description | Tier |
|-------------|-------------|------|
| `openvox://modules/metadata-schema` | metadata.json JSON Schema | ALL |
| `openvox://modules/structure` | Standard module layout | ALL |
| `openvox://modules/voxpupuli-standards` | Voxpupuli coding standards | REQUIRED |
| `openvox://modules/testing-guide` | Testing requirements (rspec-puppet, Beaker) | REQUIRED |
| `openvox://modules/release-workflow` | Release process documentation | RECOMMENDED |
| `openvox://modules/migration-checklist` | Migration to Voxpupuli checklist | REQUIRED (migrations) |
| `openvox://modules/naming-conventions` | Module naming rules | REQUIRED |
| `openvox://modules/maturity-model` | Module maturity stages (alpha → stable) | OPTIONAL |
| `openvox://modules/contributor-guide` | New contributor onboarding | RECOMMENDED |
| `openvox://modules/governance` | Voxpupuli governance summary | OPTIONAL |

---

## M3: Module Standards

**Decision**: Uniform standards for all modules — no legacy exceptions

**Rationale**: Maintaining separate standards for new vs. legacy modules creates confusion and technical debt. A single, consistent standard simplifies documentation, tooling, and community expectations. Legacy modules are expected to converge toward the standard over time.

**Sub-decisions**:

- **M3a**: **No** — same standards for new and migrated modules. No exceptions.
  Migrated modules are not second-class citizens. If a module is worth migrating, it's worth meeting current standards. This prevents the accumulation of legacy cruft.

- **M3b**: **Same standards for legacy modules**. No legacy exceptions.
  Legacy modules receive warnings + suggested fixes (per M1b). Over time, deprecation warnings guide maintainers toward compliance. No permanent exceptions.

- **M3c**: **No lenient mode** — one standard for all. No strict/lenient toggle.
  Multiple validation modes create confusion ("which mode should I use?"). A single standard is easier to document, test, and maintain. Warnings (non-blocking) provide the flexibility needed for incremental improvement.

### Standard Enforcement Table

| Category | Enforcement | Tool |
|----------|-------------|------|
| Metadata completeness | REQUIRED | validate_metadata |
| SPDX license headers | REQUIRED | validate_license (core) |
| Directory structure | REQUIRED | check_structure |
| Test presence | REQUIRED | check_tests |
| Documentation (README.md) | REQUIRED | check_docs |
| Rubocop compliance | RECOMMENDED | validate_style |
| puppet-lint compliance | REQUIRED | validate_manifest |

---

## M4: Testing Requirements

**Decision**: Full testing support — rspec-puppet scaffolding + Beaker acceptance tests

**Rationale**: Testing is non-negotiable for quality modules. Providing scaffolding reduces the barrier to writing tests. AI tools make achieving high coverage trivial, so there's no reason to accept low-quality, untested code.

**Sub-decisions**:

- **M4a**: **Yes** — generate rspec-puppet test scaffolding for new classes/defines.
  Test scaffolding gives developers a starting point. AI assistants can fill in test cases based on manifest logic. Reduces "blank page syndrome" when writing tests.

- **M4b**: **Required for all** — acceptance tests via Beaker (voxpupuli-acceptance), NOT Litmus.
  Beaker is part of the voxbox ecosystem. Litmus is Puppet Inc.'s alternative. For consistency within Voxpupuli and alignment with OpenVox tooling, Beaker is the standard. Acceptance tests catch integration issues that unit tests miss.

- **M4c**: **Configurable per-module** — developer decides coverage threshold, recommend maximum coverage.
  With AI tools, high coverage becomes trivial. Default to recommending 100% coverage. Allow per-module override for edge cases (legacy modules, experimental features). Coverage thresholds stored in `.openvox-mcp.yml`.

### Testing Tool Support

| Tool | Purpose | Support Level |
|------|---------|---------------|
| rspec-puppet | Unit testing | Scaffolding + validation |
| rspec-puppet-facts | Fact fixtures | Documentation |
| Beaker (voxpupuli-acceptance) | Acceptance testing | Required (scaffolding + docs) |
| PDK | Test harness | Integration (not required) |
| SimpleCov | Coverage tracking | Recommended |

---

## M5: Forge Integration

**Decision**: API with cache — query live API, cache locally, offline fallback

**Rationale**: Forge queries are essential for dependency analysis and version checking. Caching reduces network overhead and enables offline operation. Swappable backend design future-proofs against Forge alternatives (Gorge).

**Sub-decisions**:

- **M5a**: **API with cache** — query live API, cache locally, offline fallback.
  Real-time queries provide fresh data. Caching prevents rate-limiting and enables offline workflows. Cache invalidation is time-based (configurable TTL).

- **M5b**: **Multi-forge** — support multiple Forge URLs simultaneously, query all and merge results.
  Voxpupuli modules may reference modules from multiple Forges (public Puppet Forge, private corporate Forge, future Gorge instances). Querying all configured Forges and merging results ensures complete dependency resolution.

- **M5c**: **No module downloads** — metadata-only queries for dependency analysis.
  Downloading modules requires significant disk space and network bandwidth. Metadata (dependencies, versions, authors) is sufficient for most validation and analysis tasks. Actual module downloads are left to user-controlled tools (Puppetfile, PDK).

### Forge Backend Architecture

```
ForgeClient (interface)
  ├── PuppetForgeClient (forge.puppet.com)
  ├── GorgeClient (future OpenVox forge)
  └── PrivateForgeClient (corporate instances)

Query flow:
1. Check local cache (TTL: 1 hour default)
2. If stale/missing, query all configured Forges in parallel
3. Merge results (prefer higher versions, deduplicate by name)
4. Update cache
5. Return merged result
```

---

## M6: Migration Support

**Decision**: Report + code suggestions (diff patches). Defer license changes to scaffold_license.

**Rationale**: Migration is a high-stakes operation involving namespace changes, metadata updates, and potentially license changes. Automated file modification is too risky. Instead, provide detailed reports with actionable suggestions that developers review and apply manually.

**Sub-decisions**:

- **M6a**: **Report + code suggestions (diff patches)**. Consistent with M2b decision.
  Generate a migration report listing all required changes: namespace updates, metadata.json edits, CI config adjustments, etc. Include diff patches showing exact changes. Developer reviews and applies diffs manually. Safety through human oversight.

- **M6b**: **Flag license issues + defer to `scaffold_license` tool for resolution**.
  License changes are too sensitive for automated modification (legal implications, copyright holder consent). Migration tools detect license mismatches and recommend running `scaffold_license` from the scaffolding plugin. Separation of concerns: migration detects problems, scaffolding fixes them.

- **M6c**: **Yes** — dedicated `migration_checklist` tool that generates project-specific checklist.
  Each module's migration path is unique (dependencies, features, compatibility). A generic checklist is insufficient. `migration_checklist` analyzes the module and generates a custom checklist with ordered tasks, blockers, and validation steps. Example: "1. Update namespace in metadata.json (voxpupuli/puppet-foo), 2. Rename GitHub repo, 3. Update CI config, 4. Run validate_metadata, 5. Run check_structure..."

### Migration Workflow

```
1. User runs migration_checklist(module_path: "/path/to/module")
2. Tool analyzes module: metadata, dependencies, CI config, tests
3. Generates project-specific checklist with ordered tasks
4. User runs migration_guide(module_path: "/path/to/module", checklist: true)
5. Tool generates detailed report with diff patches for each task
6. User reviews diffs, applies changes manually
7. User runs validate_metadata, check_structure to verify compliance
8. If license change needed, user runs scaffold_license (scaffolding plugin)
9. User runs transfer_prep to finalize Voxpupuli transfer preparation
```

---

## M7: Community Patterns

**Decision**: Full community integration — onboarding, governance, transfer automation

**Rationale**: Voxpupuli is a community-driven organization with established contribution patterns, peer governance, and module transfer workflows. Embedding these patterns into the plugin reduces friction for new contributors and ensures consistency across the ecosystem.

**Sub-decisions**:

- **M7a**: **Yes** — guided contributor onboarding workflow (fork → setup → test → branch → PR).
  New contributors face a steep learning curve: Git workflows, PDK setup, test harness, linting tools, PR conventions. The `onboard_contributor` tool provides a step-by-step guide tailored to the specific module. Example: "1. Fork voxpupuli/puppet-foo to your account, 2. Clone: git clone https://github.com/YOUR_USER/puppet-foo.git, 3. Install dependencies: bundle install, 4. Run tests: bundle exec rake spec, 5. Create feature branch: git checkout -b fix_issue_123, 6. Make changes, 7. Run linters: bundle exec rake rubocop puppet-lint, 8. Commit with DCO sign-off: git commit -s, 9. Push and create PR."

- **M7b**: **Embed summary of Voxpupuli governance + link to full documentation**.
  Voxpupuli uses a peer governance model (no single BDFL, decisions by consensus). New contributors need to understand this to navigate the project. Embedding a summary (resource: `openvox://modules/governance`) provides context. Link to full documentation (voxpupuli.org) for deep dives.

- **M7c**: **Yes** — dedicated `transfer_prep` tool for preparing modules for Voxpupuli transfer.
  Transferring a module to Voxpupuli involves namespace changes (`YOUR_USER/puppet-foo` → `voxpupuli/puppet-foo`), metadata updates (author, source, issue tracker URLs), CI config changes (GitHub Actions → Voxpupuli CI standards), and documentation updates. `transfer_prep` automates preparation: generates checklist, suggests metadata edits, validates against Voxpupuli standards. Reduces errors during transfer.

### Community Integration Points

| Pattern | Tool/Resource | Purpose |
|---------|--------------|---------|
| New contributor setup | `onboard_contributor` tool | Step-by-step fork → test → PR workflow |
| Governance model | `openvox://modules/governance` | Explain peer governance, consensus process |
| Module transfer | `transfer_prep` tool | Automate Voxpupuli transfer preparation |
| Release process | `openvox://modules/release-workflow` | Document version bumping, changelog, tagging |
| Code review | `openvox://modules/review-checklist` | PR review criteria for maintainers |

---

## M8: Documentation

**Decision**: Comprehensive documentation with real-world examples, maturity model, step-by-step migration guide

**Rationale**: Documentation is the foundation of usability. Real-world examples demonstrate correct patterns. A maturity model provides a roadmap for module evolution. Step-by-step migration guides reduce errors and build confidence.

**Sub-decisions**:

- **M8a**: **Yes** — include real-world module examples showing correct patterns.
  Abstract documentation is hard to apply. Real-world examples from Voxpupuli modules (e.g., `voxpupuli/puppet-nfs`, `voxpupuli/puppet-apache`) show correct metadata, testing patterns, CI config, and documentation structure. Examples are versioned and maintained alongside the plugin.

- **M8b**: **Yes** — module maturity model document (alpha → beta → stable → mature) with criteria.
  Modules evolve through maturity stages. The maturity model defines each stage with concrete criteria:
  - **Alpha**: Basic structure, minimal tests, experimental features
  - **Beta**: Passing tests, documentation started, stability improving
  - **Stable**: High test coverage, complete docs, production-ready
  - **Mature**: Comprehensive tests, extensive docs, proven in production, active maintenance

  Provides a roadmap for module improvement. Tools can report current maturity level and suggest next steps.

- **M8c**: **Step-by-step migration documentation with before/after code examples**.
  Migration is complex. Step-by-step guides reduce cognitive load. Before/after code examples clarify what changes are needed. Example sections:
  - Namespace migration (before: `puppetlabs-nfs`, after: `voxpupuli-nfs`)
  - Metadata updates (before: Puppet Labs URLs, after: Voxpupuli URLs)
  - CI config (before: Travis, after: GitHub Actions with Voxpupuli standards)
  - License changes (before: Apache-2.0, after: GPL-3.0-only if required)

### Documentation Structure

| Document | Purpose |
|----------|---------|
| `README.md` | Plugin overview, installation, quick start |
| `docs/tools.md` | Complete tool reference (all 13 tools) |
| `docs/resources.md` | Resource URI reference (all 10 resources) |
| `docs/module-standards.md` | Voxpupuli module requirements (tiered) |
| `docs/testing.md` | Testing guide (rspec-puppet, Beaker) |
| `docs/migration.md` | Step-by-step migration guide with examples |
| `docs/forge.md` | Forge integration guide (multi-forge, caching) |
| `docs/contributing.md` | Contributing to Voxpupuli modules |
| `docs/maturity-model.md` | Module maturity stages with criteria |
| `docs/examples/` | Real-world module examples (nfs, apache, etc.) |

---

## Summary Table

| ID | Decision | Key Choice |
|----|----------|------------|
| M1 | All 8 categories | Full Puppet Labs → Voxpupuli workflow, warn on deprecated, stub Forge |
| M2 | Tiered resources | REQUIRED/RECOMMENDED/OPTIONAL tags, report+diff patches, auto-detect Puppet version |
| M3 | Uniform standards | No legacy exceptions, no strict/lenient toggle, one standard for all |
| M4 | Full testing support | rspec-puppet scaffolding, Beaker required, configurable coverage |
| M5 | API with cache | Multi-forge support, offline fallback, metadata-only queries |
| M6 | Safe migration | Report+diff patches, flag license issues, dedicated checklist tool |
| M7 | Community integration | Onboarding workflow, governance summary, transfer automation |
| M8 | Comprehensive docs | Real-world examples, maturity model, step-by-step migration guide |

---

## Proposed Tool List (Final)

| Tool | Purpose | Category | Priority |
|------|---------|----------|----------|
| `validate_metadata` | Validate metadata.json compliance | Metadata Validation | High |
| `check_structure` | Validate module directory layout | Module Structure | High |
| `get_module_info` | Retrieve module details from metadata | Module Info | High |
| `migration_guide` | Generate Puppet → OpenVox migration report | Migration Guide | High |
| `migration_checklist` | Generate project-specific migration checklist | Migration Guide | High |
| `check_dependencies` | Analyze module dependencies (multi-forge) | Dependency Analysis | Medium |
| `forge_search` | Search Forge for modules (stubbed backend) | Forge Integration | Medium |
| `forge_check_version` | Check latest Forge version (stubbed backend) | Forge Integration | Medium |
| `scaffold_tests` | Generate rspec-puppet test scaffolding | Test Scaffolding | Medium |
| `transfer_prep` | Prepare module for Voxpupuli transfer | Migration Support | High |
| `release_prep` | Prepare module for release (version, changelog) | Release Automation | Low |
| `validate_manifest` | Run puppet-lint on manifests | Module Standards | High |
| `onboard_contributor` | Guide new contributor setup (fork → PR) | Community Patterns | Medium |

**Total**: 13 tools covering all 8 categories, aligned with M1 decision.
