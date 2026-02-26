# openvox-mcp-puppet — Design Questionnaire

**Status**: PENDING — awaiting design session
**Plugin Type**: Depth plugin for Puppet language and agent
**Inherits From**: openvox-mcp (core governance always loaded)

---

## Overview

This questionnaire guides the design of the `openvox-mcp-puppet` depth plugin.
The plugin provides deep Puppet language and agent-specific tools for AI assistants
working with Puppet codebases.

---

## P1: Tool Scope

**Question**: Which Puppet-specific tools should this plugin provide?

### Proposed Tool Categories

| Category | Description | Priority |
|----------|-------------|----------|
| Manifest Validation | Syntax checking, puppet-lint integration | High |
| Resource Types | Built-in and custom type information | High |
| Catalog Compilation | Pre-compilation validation | Medium |
| Facts Schema | Facter facts documentation | Medium |
| Function Reference | Built-in and custom function docs | Medium |
| Data Types | Puppet type system reference | Medium |
| Node Classification | ENC integration guidance | Low |
| Report Processing | Report format documentation | Low |

### Sub-questions

- **P1a**: Should the plugin validate against a specific Puppet version or be version-aware?
- **P1b**: Should custom type/function discovery require a local Puppet installation?
- **P1c**: How should the plugin handle deprecated features (warn, error, document)?

---

## P2: Resource Types

**Question**: What resources should the plugin expose?

### Proposed Resources

| URI Pattern | Description |
|-------------|-------------|
| `openvox://puppet/resource-types` | Built-in resource type reference |
| `openvox://puppet/resource-types/{type}` | Specific resource type details |
| `openvox://puppet/functions` | Function reference |
| `openvox://puppet/data-types` | Type system reference |
| `openvox://puppet/metaparameters` | Metaparameter documentation |
| `openvox://puppet/facts` | Core facts schema |
| `openvox://puppet/reserved-words` | Reserved words list |

### Sub-questions

- **P2a**: Should resources be version-specific (e.g., `openvox://puppet/8/resource-types`)?
- **P2b**: Should custom resources from installed modules be discoverable?
- **P2c**: What format should resource documentation use (Markdown, YARD, JSON)?

---

## P3: Validation Depth

**Question**: How deep should manifest validation go?

### Validation Levels

| Level | Description | Tools Required |
|-------|-------------|----------------|
| 1. Syntax | Parser validation only | puppet parser validate |
| 2. Lint | Style and best practices | puppet-lint |
| 3. Type Check | Resource parameter validation | puppet parser validate --strict |
| 4. Catalog | Full compilation test | puppet apply --noop |
| 5. Unit | rspec-puppet execution | rake spec |

### Sub-questions

- **P3a**: Which validation levels should be available as separate tools vs combined?
- **P3b**: Should validation require local Puppet installation or use embedded rules?
- **P3c**: How should validation handle modules with dependencies not present locally?

---

## P4: Puppet Version Support

**Question**: Which Puppet versions should the plugin support?

### Version Matrix

| Version | Status | Support Level |
|---------|--------|---------------|
| Puppet 8 (OpenVox) | Current | Full |
| Puppet 7 | Maintenance | Full |
| Puppet 6 | EOL | Limited (syntax only) |
| Puppet 5 | EOL | None |

### Sub-questions

- **P4a**: Should version detection be automatic or configurable?
- **P4b**: How should the plugin handle version-specific features (e.g., deferred functions)?
- **P4c**: Should migration guidance from older versions be included?

---

## P5: Integration Points

**Question**: How should the plugin integrate with the Puppet ecosystem?

### Ecosystem Tools

| Tool | Integration Type | Priority |
|------|------------------|----------|
| puppet-lint | Validation tool | High |
| PDK | Development workflow | High |
| r10k | Environment management | Medium |
| Puppetfile | Dependency resolution | Medium |
| Hiera | Data lookup | Medium |
| Bolt | Task/plan context | Low |

### Sub-questions

- **P5a**: Should PDK be required or optional for full functionality?
- **P5b**: How should the plugin handle r10k-managed environments?
- **P5c**: Should Hiera data validation be in this plugin or openvox-mcp-server?

---

## P6: Error Messages

**Question**: How should error messages be formatted for AI consumption?

### Error Format Options

| Option | Format | Pros | Cons |
|--------|--------|------|------|
| A | Raw tool output | Familiar to Puppet users | May be verbose |
| B | Structured JSON | Machine-parseable | Less human-readable |
| C | Annotated output | Line numbers, suggestions | More complex |

### Sub-questions

- **P6a**: Should errors include fix suggestions?
- **P6b**: Should errors reference documentation URLs?
- **P6c**: How should multi-file errors (e.g., missing class) be reported?

---

## P7: Testing Integration

**Question**: How should the plugin support Puppet testing workflows?

### Testing Tools

| Tool | Purpose | Support Level |
|------|---------|---------------|
| rspec-puppet | Unit testing | Validation + scaffolding |
| Litmus | Acceptance testing | Documentation only |
| onceover | Control repo testing | Validation |
| puppet-debugger | Interactive debugging | Documentation only |

### Sub-questions

- **P7a**: Should the plugin provide test scaffolding tools?
- **P7b**: Should test coverage analysis be included?
- **P7c**: How should the plugin handle test fixtures?

---

## P8: Documentation

**Question**: What documentation should the plugin provide?

### Documentation Deliverables

| Document | Purpose |
|----------|---------|
| `README.md` | Plugin overview, installation, quick start |
| `docs/tools.md` | Complete tool reference |
| `docs/resources.md` | Resource URI reference |
| `docs/puppet-versions.md` | Version compatibility matrix |
| `docs/migration.md` | Migrating from older Puppet versions |

### Sub-questions

- **P8a**: Should documentation include worked examples for common tasks?
- **P8b**: Should documentation be versioned per Puppet version?
- **P8c**: What level of detail is needed for resource type documentation?

---

## Decision Summary Template

After completing the questionnaire, record decisions here:

| Question | Decision | Rationale |
|----------|----------|-----------|
| P1 | | |
| P1a | | |
| P1b | | |
| P1c | | |
| P2 | | |
| P2a | | |
| P2b | | |
| P2c | | |
| P3 | | |
| P3a | | |
| P3b | | |
| P3c | | |
| P4 | | |
| P4a | | |
| P4b | | |
| P4c | | |
| P5 | | |
| P5a | | |
| P5b | | |
| P5c | | |
| P6 | | |
| P6a | | |
| P6b | | |
| P6c | | |
| P7 | | |
| P7a | | |
| P7b | | |
| P7c | | |
| P8 | | |
| P8a | | |
| P8b | | |
| P8c | | |

---

*Created: 2026-02-26*
*Template version: 1.0*
