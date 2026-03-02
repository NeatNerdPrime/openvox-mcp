# Release Preparation — Plugin Gem Packaging

**Labels**: packaging, roadmap
**Priority**: Medium
**Area**: Cross-cutting (build system)
**Status**: Open

## Summary

Plugin gems (starting with `openvox-mcp-puppet`) are developed as separate
repositories with local path references in the main `openvox-mcp` Gemfile.
Before any release, these references must be converted to proper RubyGems
dependencies with version constraints.

## Problem

During co-development, the `openvox-mcp` Gemfile references plugin gems via
local paths:

```ruby
gem 'openvox-mcp-puppet', path: '../openvox-mcp-puppet' if File.directory?('../openvox-mcp-puppet')
```

This is correct for local development (the `if File.directory?` guard ensures
CI environments skip the gem when the sibling checkout is absent), but it
means:

1. Plugin gems are not listed as formal dependencies in the gemspec
2. There is no version pinning or constraint between core and plugins
3. The RubyGems release cannot pull in plugins automatically
4. Users installing `openvox-mcp` from RubyGems get no plugins

## Requirements (for release preparation phase)

### R1: Gemspec plugin dependencies

Add plugin gems as optional runtime dependencies in `openvox-mcp.gemspec`:

```ruby
spec.add_dependency 'openvox-mcp-puppet', '~> 0.2'
```

Or use a meta-gem pattern where `openvox-mcp` is the aggregate and individual
plugins are standalone.

### R2: Version compatibility matrix

Define and document which plugin versions are compatible with which core
versions. Consider using a shared version constant or compatibility check
at plugin load time.

### R3: Plugin publishing workflow

Establish a release workflow that:
- Publishes plugin gems to RubyGems before the core gem
- Updates version constraints in the core gemspec
- Tags releases consistently across repositories

### R4: Bundler local overrides for development

Document the `bundle config local.*` workflow for cross-repo development:

```bash
bundle config local.openvox-mcp-puppet ~/git/Community/OpenVoxProject/openvox-mcp-puppet
```

This allows tracking a branch without path references in the Gemfile.

### R5: CI integration testing

Add a CI job that installs plugin gems from RubyGems (or a staging
repository) to verify the published dependency chain works end-to-end.

## Decision

Deferred to a future "release preparation" roadmap phase. The current
`if File.directory?` approach is sufficient for development and CI. Plugin
gems are loaded at runtime via `Gem::Specification` discovery (matching
`openvox-mcp-*` naming convention), so they do not need to be in the
Gemfile for the server to function.

## Related

- openvox-mcp-puppet gem: `~/git/Community/OpenVoxProject/openvox-mcp-puppet/`
- Plugin discovery: `lib/openvox_mcp/plugins.rb` (uses `Gem::Specification.each`)
- CI failure: `validate:ruby-syntax` job failed on `bundle install` with missing path
- ROADMAP.md: Release preparation phase added
