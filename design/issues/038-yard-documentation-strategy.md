# YARD Documentation Strategy

**Labels**: documentation, code-quality, developer-experience
**Priority**: Medium
**Area**: All Ruby source files across openvox-mcp and openvox-mcp-puppet
**Status**: Open — design only, no implementation in current phase
**Reported By**: Comprehensive audit session (2026-03-04)
**Date**: 2026-03-04

## Summary

Neither openvox-mcp nor openvox-mcp-puppet has any YARD documentation.
Combined, the projects contain 72 Ruby files, 10,629 LOC, and 656
methods with zero `@param`, `@return`, `@example`, or `@raise` tags.
Comment density is 7.4% in both projects, consisting only of SPDX
headers, design decision references, and brief module descriptions.

This design issue scopes the work needed to bring both projects to a
documentation standard where development can continue without AI tools
as the primary source of API knowledge.

**Note**: This issue is a design document only. Implementation is
deferred until after feature completeness, before v1.0.0 publication.

## Current State

### openvox-mcp (core server)

| Metric | Value |
|--------|-------|
| Ruby files | 34 |
| Lines of code | 5,076 |
| Methods | 319 |
| Comment density | 7.4% |
| YARD tags | 0 |
| `.yardopts` | Not present |
| `yard` gem | Not in Gemfile |

### openvox-mcp-puppet (plugin)

| Metric | Value |
|--------|-------|
| Ruby files | 38 |
| Lines of code | 5,553 |
| Methods | 337 |
| Comment density | 7.4% |
| YARD tags | 0 |
| `.yardopts` | Not present |
| `yard` gem | Not in Gemfile |

### What exists

- SPDX license headers on all files
- Brief module/class descriptions (1-2 lines)
- Inline comments for complex logic
- Design decision references (e.g., `# Per decision P4a`)
- No method-level documentation

## What Needs to Happen

### 1. YARD Infrastructure

Add to both projects:

```ruby
# Gemfile (development group)
gem 'yard', '~> 0.9'
gem 'yard-rspec', '~> 0.1'  # Optional: document RSpec examples
```

```
# .yardopts
--output-dir doc/yard
--markup markdown
--charset utf-8
--protected
--no-private
--exclude spec/
--exclude vendor/
--tag decision:Decisions "Design Decision"
```

```ruby
# Rakefile
require 'yard'
YARD::Rake::YardocTask.new do |t|
  t.files = ['lib/**/*.rb']
  t.options = ['--output-dir', 'doc/yard']
end

desc 'Check YARD documentation coverage'
task 'yard:coverage' do
  output = `yard stats --list-undoc`
  puts output
  # Enforce minimum coverage
  match = output.match(/(\d+\.\d+)% documented/)
  if match && match[1].to_f < 80.0
    abort "YARD coverage #{match[1]}% is below 80% threshold"
  end
end
```

### 2. Documentation Standard

**All public methods**:
```ruby
# Validates a commit message against governance policy requirements.
#
# Checks for DCO sign-off, AI disclosure trailers, human review
# trailers, and commit message format compliance.
#
# @param message [String] the full commit message including trailers
# @param stage [String] validation stage: 'development', 'review', or 'merge'
# @return [MCP::Tool::Response] response with success/finding status
#   and detailed issues array
# @raise [ArgumentError] if message is nil or empty
#
# @example Validate a development commit
#   ValidateCommit.call(message: "Fix bug\n\nSigned-off-by: ...", stage: "development")
#
# @decision P1a: Commit trailers are the canonical attribution format
def self.call(message:, stage: 'merge')
```

**All classes/modules**:
```ruby
# Manages the file access protection model for governance-controlled files.
#
# Implements a three-tier protection system:
# - {FULLY_PROTECTED}: No AI modification (DCO, LICENSE, GOVERNANCE.md)
# - {APPEND_ONLY_FILES}: Append via designated tool only (.ai-provenance.yml)
# - {DenyList}: Read denied for security-sensitive paths
#
# @see #028 Provenance file access model design issue
# @see #035 ResponseHelper reform (finding vs error semantics)
module ProtectedFiles
```

### 3. Prioritized Rollout

| Phase | Scope | Files | Methods | Effort |
|-------|-------|-------|---------|--------|
| 1 | Core governance tools | 8 | ~80 | 4-6 hours |
| 2 | Plugin API (base classes, registration) | 6 | ~40 | 3-4 hours |
| 3 | Internal modules (config, deny-list, etc.) | 12 | ~100 | 4-6 hours |
| 4 | Puppet plugin tools and resources | 16 | ~120 | 4-6 hours |
| 5 | Remaining internal (private methods, etc.) | 30 | ~316 | 2-4 hours |
| **Total** | | **72** | **656** | **17-26 hours** |

### 4. CI Integration

Add YARD coverage check to CI pipeline:

```yaml
# .gitlab-ci-files/code_quality/yard.yml
quality:yard:
  extends: .ruby_base
  stage: code_quality
  script:
    - bundle exec yard stats --list-undoc
    - bundle exec rake yard:coverage
  allow_failure: true  # Advisory until Phase 3 complete
```

Target progression:
- Phase 1 complete: 30% coverage → enforce 25%
- Phase 2 complete: 50% coverage → enforce 45%
- Phase 3 complete: 70% coverage → enforce 65%
- Phase 4 complete: 85% coverage → enforce 80%
- Phase 5 complete: 95%+ coverage → enforce 90%

## Design Decisions Needed

This issue merits its own design session (not a full questionnaire) to
resolve:

1. **YARD output hosting**: Static HTML in `doc/yard/`, GitLab/GitHub
   Pages, or external documentation site?
2. **Custom tags**: Should `@decision` be a custom YARD tag linking to
   design decisions? Should `@mcp_tool` tag exist?
3. **Example format**: Inline `@example` tags vs. separate example files?
4. **Cross-project linking**: Can YARD link between openvox-mcp and
   openvox-mcp-puppet documentation?
5. **CI enforcement**: Hard failure or advisory warning for coverage drops?

## Scheduling

- **When**: After feature completeness, before v1.0.0 publication
- **Why then**: Documentation standards should be set after the API is
  stable. Documenting methods that will change in v0.2.0-v0.5.0 wastes
  effort.
- **Exception**: Plugin API documentation (Phase 2) could be done earlier
  if third-party plugin development needs to start before v1.0.0.

## Related

- #035 — ResponseHelper reform (method signatures will change)
- #032 — Scaffolding tools (new methods to document)
- #036 — HTTP security (new middleware to document)
- #037 — Generated CI (YARD coverage job in generated pipeline)
