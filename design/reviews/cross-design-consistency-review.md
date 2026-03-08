# Cross-Design Consistency Review

**SPDX-License-Identifier**: GPL-3.0-only
**Date**: 2026-03-08
**Reviewer**: Claude Opus 4.6 (Anthropic)
**Scope**: All openvox-mcp design decisions across SC1-SC8, CI1-CI4, M1-M8,
           #036 (HTTP Security), #039 (Multi-Key Auth), #041 (Packaging),
           #042 (Container CI), ROADMAP.md, and core design session

---

## Summary

This review analyses all openvox-mcp design decisions for cross-cutting
consistency. The design corpus includes 8 scaffolding decisions (SC1-SC8),
4 CI generation decisions (CI1-CI4), 8 modules decisions (M1-M8), 2 security
design issues (#036, #039), 2 deployment design issues (#041, #042), and the
overall roadmap. The review also considers the live codebase state (gemspec,
CI configuration, existing tools/resources, HTTP security config).

**Overall assessment**: The design is broadly coherent. The three plugin
questionnaires share consistent architectural patterns (MCP resources, tool
granularity, governance integration). However, there are **3 contradictions**,
**6 friction points**, **4 tensions**, **8 harmonies**, and **5 gaps** that
warrant attention before implementation proceeds.

---

## Contradictions

### C1: Ruby Version Floor -- Gemspec vs CI3a vs Packaging

**Severity**: HIGH -- affects releasability

The gemspec declares `required_ruby_version = '>= 2.7.0'` (line 18 of
`openvox-mcp.gemspec`). Decision CI3a explicitly drops Ruby 3.1 and defines
the CI matrix as Ruby 3.2, 3.3, 3.4. The packaging decision P6 (#041) embeds
Ruby 3.3.10. The `.rubocop.yml` sets `TargetRubyVersion: 2.7`, which was
already flagged as finding S10 in #036.

These are three different Ruby version floors:
- **gemspec**: >= 2.7.0
- **CI matrix (CI3a)**: 3.2+
- **packaging (P6)**: 3.3.10 only
- **rubocop**: 2.7

The gemspec allows installation on Ruby 2.7-3.1, but no CI job tests those
versions. Users installing the gem on Ruby 3.0 or 3.1 would have no CI
coverage guaranteeing it works. The `semantic_logger ~> 4.17` dependency
itself requires Ruby >= 2.7, but the MCP Ruby SDK v0.7.1 may impose a higher
floor.

**Recommendation**: Align the gemspec `required_ruby_version` to `'>= 3.2.0'`
to match CI3a. Update `.rubocop.yml` `TargetRubyVersion` to `3.2`. The
packaging choice of 3.3.10 is compatible (it is within >= 3.2). This resolves
the three-way inconsistency cleanly. If Ruby 3.1 support is truly needed,
add it back to the CI matrix -- but CI3a explicitly rejected this.

**Decisions involved**: CI3a, P6, gemspec line 18, `.rubocop.yml` S10

---

### C2: Litmus vs Beaker -- Existing Code vs M4b

**Severity**: MEDIUM -- documentation contradiction, not a code conflict

Decision M4b mandates "Beaker (voxpupuli-acceptance), NOT Litmus" for
acceptance testing. However, the existing modules plugin code
(`lib/openvox_mcp/plugins/modules.rb`, line 118) contains the string
"Acceptance tests with Litmus (preferred) or Beaker" in the
`voxpupuli_standards_content` resource. This directly contradicts M4b.

The existing resource text says Litmus is "preferred". The M4b decision says
Beaker is "required" and Litmus is explicitly rejected in favour of alignment
with the voxbox ecosystem.

**Recommendation**: Update the `voxpupuli_standards_content` method in
`lib/openvox_mcp/plugins/modules.rb` to say "Acceptance tests with Beaker
(voxpupuli-acceptance)" and remove the Litmus reference. The M4b decision
was made deliberately; the resource text predates it.

**Decisions involved**: M4b, `lib/openvox_mcp/plugins/modules.rb:118`

---

### C3: key_source Default -- #036 vs #039 vs Implementation

**Severity**: LOW -- already resolved in code, but documentation lags

Design issue #036 documents `key_source: env` as the default in the
configuration schema (line 72 of the #036 issue). Design issue #039 also
documents `key_source: env` as the default (line 72 of the #039 issue).
However, the MEMORY.md notes that Session 10 changed the default from `'env'`
to `'auto'`, and the implemented `AuthConfig` class
(`lib/openvox_mcp/http_security_config.rb:50`) confirms `@key_source = 'auto'`.

The implementation is correct and the design issues are stale on this point.

**Recommendation**: Update the configuration schema examples in both #036 and
#039 to reflect `key_source: auto` as the default. Add a note that `auto`
resolves to `keyfile` if the keyfile exists, otherwise `env`.

**Decisions involved**: H1 (#036), K1 (#039), `AuthConfig` implementation

---

## Friction Points

### F1: Scaffolding Plugin Tool Names vs Modules Plugin Tool Names

**Severity**: MEDIUM -- naming collision risk

SC1 proposes tools with unprefixed names: `scaffold_dco`, `scaffold_license`,
`scaffold_config`, `scaffold_all`, `audit_compliance`, etc. (12 tools total).
The modules plugin already uses a `modules/` namespace prefix for its tools:
`modules/validate_metadata`, `modules/check_structure`, `modules/get_info`,
`modules/migration_guide`. The server plugin uses `server/` prefix:
`server/validate_puppetfile`, `server/check_environment`, etc.

The scaffolding plugin (SC1a = separate plugin) does NOT follow this namespace
convention. Its tools lack a prefix. This creates two issues:

1. **Naming ambiguity**: `scaffold_tests` (M1 modules tool list) vs the
   scaffolding plugin's namespace. The M1 decision proposes `scaffold_tests`
   as a modules plugin tool, but the scaffolding plugin owns the `scaffold_*`
   namespace pattern.

2. **Convention inconsistency**: Depth plugins use `plugin_name/tool_name`
   (e.g., `modules/validate_metadata`), but the scaffolding plugin would use
   unprefixed names (`scaffold_dco`). This breaks the established pattern.

**Recommendation**: Either (a) prefix scaffolding tools as
`scaffolding/scaffold_dco`, `scaffolding/audit_compliance`, etc., matching the
established plugin convention, or (b) rename the modules plugin's
`scaffold_tests` tool to `modules/scaffold_tests` and explicitly document that
the `scaffold_*` prefix is reserved for the scaffolding plugin across all
namespaces. Option (a) is strongly preferred for consistency.

**Decisions involved**: SC1, SC1a, M1 (`scaffold_tests`), existing module/server
tool naming convention

---

### F2: MCP Resource URI Scheme Collision

**Severity**: MEDIUM -- namespace design needs coordination

Three separate URI namespaces are proposed:

- **Core governance**: `openvox://policy/*` (8 resources, implemented)
- **Scaffolding (SC7)**: `openvox://templates/*` (8 resources, proposed)
- **Modules (M2)**: `openvox://modules/*` (10 resources, 3 implemented)
- **Server plugin**: `openvox://server/*` (2 resources, implemented)
- **Scaffolding (SC8b)**: `openvox://prompts/init-project` (1 prompt)

There is no collision today, but there is no documented URI scheme governance.
What prevents a future plugin from registering `openvox://policy/custom-thing`
and colliding with core? SC7b says "plugins register template fragments and
overrides" in the `openvox://templates/*` namespace, but M2 resources are in
`openvox://modules/*`. If the modules plugin needs template-like resources,
does it use `openvox://templates/modules/*` or `openvox://modules/templates/*`?

**Recommendation**: Document a URI namespace allocation table in the
architecture docs. Assign top-level path segments to specific plugins:
`policy/` = core governance, `templates/` = scaffolding, `modules/` = modules
plugin, `server/` = server plugin. Prohibit cross-namespace registration
except via explicit extension points.

**Decisions involved**: SC7, SC7b, M2, core resources, server resources

---

### F3: CI Generator Gem (CI1) -- Circular Dependency Risk

**Severity**: MEDIUM -- architecture concern

CI1 creates a separate `openvox-ci-generator` gem. This gem generates CI
pipelines for openvox-mcp projects. But who generates the CI for
`openvox-ci-generator` itself? If the generator depends on openvox-mcp (e.g.,
for governance validation via `audit_compliance`), and openvox-mcp depends on
the generator for its own CI pipeline, a circular dependency exists.

Currently, openvox-mcp has hand-written CI (`.gitlab-ci.yml` with 20 include
files). The generator would replace this. But the generator gem also needs CI.
If both are generated, the bootstrap problem is real.

**Recommendation**: The `openvox-ci-generator` gem must have its own
hand-written CI as the bootstrap. It generates CI for other projects but not
for itself. This should be explicitly stated in the CI1 decision to avoid
confusion during implementation. The generator is a development dependency
only (not a runtime dependency of openvox-mcp), so the gem dependency graph
is clean.

**Decisions involved**: CI1, CI1a

---

### F4: SC6c (No --force) and Protected Files (E1) Interaction

**Severity**: LOW -- design works, but UX friction exists

SC6c says scaffolding tools never overwrite existing files. E1 says files like
`LICENSE`, `GOVERNANCE.md`, `SECURITY.md`, `DCO` are protected (read-only for
AI tools). SC6a says scaffolding uses `File.exist?` check, not
`check_file_access`, for creation.

The friction: if a user wants to regenerate a `LICENSE` file (perhaps
switching from Apache-2.0 to GPL-3.0-only), the workflow is:
1. Delete the existing `LICENSE` (but E1 says it is protected)
2. Run `scaffold_license` to create the new one

Step 1 requires the user to manually delete a protected file. The AI tool
cannot delete it (E1 protection). `scaffold_license` cannot overwrite it
(SC6c). This is technically correct (governance files should not be modified
casually), but the workflow friction should be documented.

**Recommendation**: Document the "delete-and-regenerate" workflow explicitly
in the scaffolding plugin docs. Note that deletion of protected files requires
human action (by design, per E1). Consider adding a `scaffold_license --replace`
mode that detects the existing file, prompts the user to confirm deletion, and
then generates the replacement -- without violating SC6c (the tool does not
overwrite; it waits for deletion confirmation).

**Decisions involved**: SC6c, SC6a, E1

---

### F5: Existing CI Matrix vs CI3a -- Migration Path

**Severity**: LOW -- existing config needs updating

The current CI matrix in `.gitlab-ci-files/test/rspec-matrix.yml` tests Ruby
3.1, 3.2, and 3.3. Decision CI3a drops 3.1 and adds 3.4. The current CI does
NOT test Ruby 3.4 and still tests 3.1.

When the CI generator is implemented, it will produce a matrix without Ruby
3.1 and with Ruby 3.4. But until then, the hand-written CI is inconsistent
with the CI3a decision.

**Recommendation**: Update the hand-written CI matrix now to match CI3a
(drop 3.1, add 3.4). Do not wait for the generator -- the matrix decision is
independent of the generation mechanism.

**Decisions involved**: CI3a, `.gitlab-ci-files/test/rspec-matrix.yml`

---

### F6: generate_api_key Tool -- Core vs #039 CLI

**Severity**: LOW -- dual path, manageable

The `generate_api_key` tool is registered in core governance
(`lib/openvox_mcp/governance.rb:149`). Decision K6 in #039 adds CLI
subcommands (`--generate-key`, `--list-keys`, `--revoke-key`, `--rotate-key`)
that perform the same function but via the command line. The MCP tool says
"The key is NOT persisted -- the operator must store it", while the CLI
`--generate-key` appends the hash to the keyfile automatically.

There are now two code paths for key generation with different persistence
semantics. The MCP tool is stateless (returns key, operator stores it). The
CLI is stateful (writes to keyfile).

**Recommendation**: Update the `generate_api_key` MCP tool description to
note the existence of the CLI alternative and recommend the CLI for production
use. Consider deprecating the MCP tool for key generation in favour of the
CLI, as key generation is an operator task, not an AI assistant task.

**Decisions involved**: H1 (#036), K6 (#039), `generate_api_key` tool

---

## Tensions

### T1: M3c (No Lenient Mode) vs SC5b (Configurable Audit Depth)

**Severity**: MEDIUM -- philosophical tension

M3c explicitly rejects any strict/lenient toggle: "one standard for all. No
strict/lenient toggle." SC5b says the compliance audit tool has configurable
depth: "default checks files + commit history (trailers, DCO sign-off). User
can choose files-only mode."

These pull in opposite directions. M3c says there is one standard, no
flexibility. SC5b says the audit tool lets users choose how deeply to check.
If a user runs `audit_compliance` with files-only mode, they avoid commit
history checks that M3c would consider mandatory.

The resolution: M3c governs what IS required (the standard). SC5b governs
how DEEPLY the audit tool checks (the inspection depth). A user can run a
shallow audit, but the standard they are measured against remains unchanged.
This is philosophically consistent but practically confusing -- a shallow
audit could report "compliant" when the full audit would find issues.

**Recommendation**: Document that SC5b's configurable depth affects reporting
completeness, not the standard itself. The compliance score should indicate
which checks were performed (e.g., "8/8 file checks passed, 0/4 commit checks
performed -- partial audit"). This makes the depth choice transparent without
compromising the single standard.

**Decisions involved**: M3c, SC5b

---

### T2: SC1a (Scaffolding = Separate Plugin) vs M7a (Contributor Onboarding)

**Severity**: MEDIUM -- scope boundary ambiguity

SC1a says scaffolding is a separate plugin, not part of core. M7a says the
modules plugin has a guided contributor onboarding workflow (`onboard_contributor`
tool). The onboarding workflow (M7a) includes steps like "create feature
branch", "run linters", "commit with DCO sign-off" -- these are governance
actions. If a new contributor needs CONTRIBUTING.md but it does not exist,
does M7a's `onboard_contributor` suggest running `scaffold_contributing` from
the scaffolding plugin?

This creates a cross-plugin dependency: the modules plugin's onboarding tool
needs to know about the scaffolding plugin's tools. But plugins are
independently installable (architecture decision #6). A user might have the
modules plugin without the scaffolding plugin.

**Recommendation**: The `onboard_contributor` tool should detect whether the
scaffolding plugin is available. If available, it recommends scaffold tools.
If not, it links to documentation. This is consistent with the existing plugin
architecture pattern (`if available?(:scaffolding)`). Document this cross-plugin
interaction explicitly.

**Decisions involved**: SC1a, M7a, architecture decision #6 (plugin pattern)

---

### T3: CI2b (No Fork CI) vs M7a (Contributor Onboarding)

**Severity**: MEDIUM -- contributor experience tension

CI2b says "No fork CI -- contributors test locally, CI runs on GitLab after
merge request." M7a provides a detailed onboarding workflow that includes
"Run tests: bundle exec rake spec" and "Push and create PR." But between
local testing and the merge request, there is no CI feedback loop for the
contributor.

For openvox-mcp-puppet (hosted on GitHub, per CI2a), contributors DO get
GitHub Actions CI on their fork. But for openvox-mcp (hosted on GitLab), they
do not. This creates an inconsistent contributor experience between the two
repos.

The tension: M7a promises a guided, low-friction workflow, but CI2b removes
a key feedback mechanism (fork CI). Contributors may submit PRs that fail CI
because they could not run the full matrix locally (e.g., they lack Docker,
or do not have all Ruby versions).

**Recommendation**: CI2b acknowledges that GitHub Actions is "available for
contributors who fork to GitHub, but it's not required." Consider providing a
lightweight CI configuration that contributors can use on their forks (even
if it is a subset of the full matrix). Alternatively, document the Docker-based
local test environment prominently in the `onboard_contributor` output so
contributors can replicate CI locally.

**Decisions involved**: CI2b, M7a, CI2a

---

### T4: #041 P2 Layout vs Keyfile Permissions (K5a)

**Severity**: LOW -- solvable, but needs documentation

Decision K5a says the keyfile must have permissions no wider than 0400 (owner
read only). The #041 packaging layout puts keys in `/opt/openvox-mcp/var/keys/`.
The service runs as the `openvox-mcp` system user. The keyfile must be owned
by `openvox-mcp:openvox-mcp` with 0400 permissions.

But the CLI key management commands (`--generate-key`, etc.) need to write to
the keyfile. K6 documentation says the CLI writes to the keyfile. If the
service is running as `openvox-mcp` and the operator runs CLI commands as
root (or their own user), the file ownership and permission model becomes
complex.

The MEMORY.md notes that "Write ops must temporarily chmod 0600, write, chmod
0400 back." This works if the writing process owns the file. If the operator
(root) writes to a file owned by `openvox-mcp`, ownership changes unless
care is taken.

**Recommendation**: Document that CLI key management commands should be run
as the `openvox-mcp` user (e.g., `sudo -u openvox-mcp openvox-mcp-server
--generate-key --name foo`). The postinst script should set ownership of
`/opt/openvox-mcp/var/keys/` to `openvox-mcp:openvox-mcp`. The wrapper
scripts should handle this automatically.

**Decisions involved**: K5a, K6, P2, P3

---

## Harmonies

### H1: Three-Layer Governance Consistency

The three-layer governance system (declaration, integration, enforcement) is
consistently applied across all plugins:

- **Core**: declares policy via resources (`openvox://policy/*`), integrates
  into every tool response, enforces via `validate_commit`, `validate_license`
- **Scaffolding**: integrates by auto-suggesting fixes (SC8c), enforces via
  `audit_compliance` (SC5d CI integration)
- **Modules**: integrates via M1b (warn + suggest fix), enforces via
  `validate_metadata`, `check_structure`, `validate_manifest`

All three plugins follow the same pattern. This is a strong signal of
architectural consistency.

**Decisions involved**: Design session decision #1, SC8c, SC5d, M1b, M3

---

### H2: Plugin Separation Pattern

SC1a (scaffolding = separate plugin), architecture decision #6 (plugin
pattern), M1 (modules = separate plugin with 8 categories), and the existing
puppet plugin extraction all follow the same pattern:

- Core governance is always loaded
- Depth plugins are optional and independently installable
- Plugins register tools on the shared MCP server instance
- Plugin availability is checked at load time

This is the strongest architectural harmony in the design.

**Decisions involved**: SC1a, decision #6, M1, puppet plugin extraction

---

### H3: Tier-Aware Design

Tier awareness (Tier 1 = core, Tier 2 = community, Tier 3 = external) is
consistently applied:

- SC2b: default Tier 3, configurable
- SC5a: tier-aware compliance audit
- M2a: REQUIRED/RECOMMENDED/OPTIONAL tagging per tier
- Design session A2-A3: signing and human review requirements scaled by tier
- Design session C2: dependency approval scaled by tier
- Design session H1: maintainers can tighten but not weaken tier baseline

The tier model is the primary governance scaling mechanism and is used
uniformly.

**Decisions involved**: SC2b, SC5a, M2a, session decisions A2-A3, C2, H1

---

### H4: Safety-First File Handling

SC6c (no --force), SC6a (File.exist? check), E1 (protected files), and M6
(report + diff patches, no automated migration) all align on a conservative
approach to file modification:

- Never overwrite without explicit human action
- Detect-and-report, not detect-and-fix
- Scaffolding creates, never modifies
- Migration suggests, never applies

This is philosophically consistent with F1 (human bears primary
responsibility) and F4 (no delegation).

**Decisions involved**: SC6c, SC6a, E1, M6, M6a, F1, F4

---

### H5: Template and Resource Distribution

SC7 (MCP resources for templates), M2 (MCP resources for standards), and the
core resources (`openvox://policy/*`) all use the same distribution mechanism:
bundled content exposed via MCP resource URIs. Templates, standards, and
policies are all gem-coupled (SC7a), always available (no network dependency),
and discoverable via `resources/list`.

**Decisions involved**: SC7, SC7a, M2, core resources

---

### H6: ResponseHelper Three-Level Semantics

The #035 ResponseHelper reform (success/finding/error) is consistently
referenced across all plugin designs:

- SC1c: tools report `created`, `existed`, `needs_attention`
- SC5c: structured JSON + human-readable summary
- M1b: warn + suggest fix (non-blocking) -- this is a "finding"
- M2b: report + code suggestions -- findings, not errors

All plugins produce responses that fit the three-level model.

**Decisions involved**: #035, SC1c, SC5c, M1b, M2b

---

### H7: Auto-Suggest Pattern

SC8c (auto-suggest scaffold tools when validation fails) and M6b (flag
license issues + defer to `scaffold_license`) both implement the same
pattern: a validation tool detects a problem and suggests a specific scaffold
tool to fix it. This transforms the system from gatekeeping to enabling.

**Decisions involved**: SC8c, M6b, #034

---

### H8: JSON Schema Validation Pattern

CI4 (JSON Schema for CI matrix config), SC3a (Mustache-style templates with
schema validation), M2 (metadata-schema resource), and the core governance
design (per-field validation in validate_commit, validate_license) all use
schema-driven validation. The pattern is: define the schema, validate before
action, report violations with actionable messages.

**Decisions involved**: CI4, SC3a, M2, core validation tools

---

## Gaps

### G1: No MCP Tool for CI Pipeline Generation

The CI1 decision creates a separate gem (`openvox-ci-generator`) with a Rake
task (`rake ci:generate`). However, no MCP tool is proposed for triggering CI
generation. An AI assistant working on a project cannot generate CI pipelines
via the MCP interface -- it must know to run a Rake task.

This is inconsistent with the general pattern where every significant
operation has an MCP tool. Scaffolding has `scaffold_*` tools. Modules has
validation tools. But CI generation has no tool.

**Recommendation**: Add a `ci/generate` MCP tool to either the scaffolding
plugin or a new CI plugin that wraps the `openvox-ci-generator` Rake task.
Alternatively, document this as an intentional exclusion (CI generation is an
operator task, not an AI task). Either decision is valid, but it should be
explicit.

**Decisions involved**: CI1, SC1 (tool scope), decision #4 (tool surface)

---

### G2: No MCP Resource for HTTP Security Configuration Guide

The HTTP security implementation (#036, #039) is extensive (6 middleware
modules, TLS, keyfile management), but no MCP resource exposes security
configuration guidance. An AI assistant helping an operator configure the
server has no resource to reference.

Compare: the modules plugin has `openvox://modules/voxpupuli-standards`. The
server plugin has `openvox://server/puppetfile-guide`. But there is no
`openvox://security/http-config-guide` or similar.

**Recommendation**: Add an `openvox://policy/http-security-guide` resource to
the core governance module. It should cover authentication setup, TLS
configuration, key management, and the security logging options. This is
operator-facing documentation exposed via MCP.

**Decisions involved**: H1-H8 (#036), K1-K6 (#039), core resources

---

### G3: scaffold_tests Ownership Ambiguity

The M1 proposed tool list includes `scaffold_tests` (generate rspec-puppet
test scaffolding). The SC1 proposed tool list does NOT include test
scaffolding -- scaffolding is limited to governance/compliance artifacts
(DCO, LICENSE, etc.).

However, the `scaffold_*` naming pattern is established by the scaffolding
plugin. Having `scaffold_tests` in the modules plugin breaks the expectation
that all `scaffold_*` tools belong to the scaffolding plugin.

**Recommendation**: Rename the modules plugin's test scaffolding tool to
`modules/generate_tests` or `modules/init_tests` to avoid the naming
collision. Reserve `scaffold_*` for the scaffolding plugin exclusively.

**Decisions involved**: M1 (scaffold_tests), SC1 (scaffold_* namespace)

---

### G4: No Explicit Design for Plugin Dependency Declaration

SC1a, M7a, and M6b all reference cross-plugin interactions:
- M6b: modules plugin references `scaffold_license` from scaffolding plugin
- SC3d: scaffolding templates are plugin-aware (puppet plugin adds fragments)
- SC8b: `openvox://prompts/init-project` orchestrates tools from multiple plugins

But there is no formal mechanism for declaring plugin dependencies. The
`available?` check is runtime detection, not a dependency declaration. A plugin
cannot express "I require the scaffolding plugin for full functionality" in its
gemspec or configuration.

**Recommendation**: Add a plugin dependency declaration mechanism. Plugins
should declare optional and required dependencies on other plugins. At load
time, the plugin loader can warn about missing optional dependencies and abort
for missing required ones. This aligns with the gem dependency model already
familiar to Ruby developers.

**Decisions involved**: SC1a, SC3d, M6b, M7a, decision #6

---

### G5: Container Build (#042) Not Addressed by Any Decision Document

Design issue #042 describes a broken container build that has failed on every
main pipeline since pipeline #5419. This is a release blocker. However, no
questionnaire or decision document addresses how container builds should work
in the generated CI pipeline (CI1-CI4 scope).

CI1b discusses templates for GitLab CI and GitHub Actions, but the template
list (`rspec.yml.erb`, `rubocop.yml.erb`, `security.yml.erb`,
`integration.yml.erb`) does not include a container build template. The
container build is outside the CI generation scope.

**Recommendation**: Either (a) add container build and release templates to
the CI generator scope (CI1b), or (b) document that container builds remain
hand-written CI because they have project-specific requirements (Dockerfile,
registry credentials) that do not fit the matrix generation pattern. Option (b)
is likely more practical. Fix #042 independently of the generator design.

**Decisions involved**: CI1b, #042, #041

---

## Recommendations

### Priority 1: Fix Contradictions (Before Next Release)

1. **C1**: Align `required_ruby_version` in gemspec to `'>= 3.2.0'`. Update
   `.rubocop.yml` `TargetRubyVersion` to `3.2`. Update CI matrix to drop 3.1,
   add 3.4 (F5).

2. **C2**: Update `voxpupuli_standards_content` in
   `lib/openvox_mcp/plugins/modules.rb` to replace "Litmus (preferred) or
   Beaker" with "Beaker (voxpupuli-acceptance)".

3. **C3**: Update configuration schema examples in #036 and #039 to reflect
   `key_source: auto` as the default.

### Priority 2: Resolve Naming and Namespace Issues (Before Plugin Implementation)

4. **F1/G3**: Establish a tool naming convention document. All plugin tools
   use `plugin_name/tool_name` prefix. Rename `scaffold_tests` to
   `modules/generate_tests`. Prefix scaffolding tools as `scaffolding/*`.

5. **F2**: Document the URI namespace allocation table. Reserve path segments
   per plugin.

### Priority 3: Address Tensions (During Implementation)

6. **T1**: Add partial audit transparency to `audit_compliance` output so
   that configurable depth (SC5b) does not mask the single standard (M3c).

7. **T2**: Implement cross-plugin detection in `onboard_contributor` (M7a).
   If scaffolding plugin is absent, link to documentation instead of tool
   suggestions.

8. **T3**: Provide a minimal local test script or Docker-based test
   environment documentation as part of M7a's onboarding output, compensating
   for CI2b's lack of fork CI.

### Priority 4: Fill Gaps (During v0.4.0-v0.5.0)

9. **G1**: Decide whether CI generation gets an MCP tool or remains Rake-only.
   Document the decision either way.

10. **G2**: Add `openvox://policy/http-security-guide` resource to core.

11. **G4**: Design a plugin dependency declaration mechanism. Even a simple
    `OPTIONAL_PLUGINS` constant in each plugin class would suffice initially.

12. **G5**: Fix #042 independently. Add container build templates to CI
    generator scope if feasible.

### Priority 5: Maintain Harmonies

The 8 identified harmonies (H1-H8) represent the strongest design patterns.
These should be explicitly documented as architectural principles to guide
future design decisions:

- Three-layer governance (H1)
- Plugin separation (H2)
- Tier-aware scaling (H3)
- Safety-first file handling (H4)
- Resource-based distribution (H5)
- Three-level response semantics (H6)
- Auto-suggest enablement (H7)
- Schema-driven validation (H8)

---

*Review completed 2026-03-08 by Claude Opus 4.6 (Anthropic)*
