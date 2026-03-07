# Generated CI Pipelines — CCCR Pattern for OpenVox MCP

**Labels**: ci, infrastructure, cross-project
**Priority**: High
**Area**: CI/CD, all openvox-mcp projects
**Status**: Open — questionnaire pending (CI1-CI4)
**Reported By**: Comprehensive audit session (2026-03-04)
**Date**: 2026-03-04
**Questionnaire**: `design/questionnaires/openvox-mcp-ci-generation.yml`

## Summary

openvox-mcp projects maintain independent CI configurations that are
already diverging: the core uses GitLab CI (modular YAML, 15 jobs), the
puppet plugin uses GitHub Actions (single workflow, 6 jobs). As more
plugins are created, this drift will compound — each project will
maintain its own CI with subtle differences in Ruby versions, security
scan tools, and quality gates.

The CCCR (Control Configuration for Continuous Reusability) pattern from
`neatnerds-control-repo` demonstrates a proven solution: define CI job
templates once, generate per-matrix pipelines from a schema-validated
configuration file. This issue proposes adapting that pattern for the
openvox-mcp project family.

## Current State

### openvox-mcp (GitLab CI)

```
.gitlab-ci.yml
.gitlab-ci-files/
├── global/         (4 files: stages, defaults, variables, resource-limits)
├── validate/       (3 files: yaml, ruby-syntax, spdx)
├── code_quality/   (3 files: rubocop, reek, flay)
├── security_scan/  (5 files: bundler-audit, ruby-audit, trivy, gitleaks, license-finder)
├── test/           (3 files: rspec, rspec-matrix, mutant)
├── build/          (2 files: gem, container)
└── release/        (3 files: rubygems, container, publish)
```

- 6 stages, 15 jobs, Ruby matrix (3.1, 3.2, 3.3)
- Modular YAML structure

### openvox-mcp-puppet (GitHub Actions)

```
.github/workflows/ci.yml
```

- Single workflow file
- Ruby matrix (3.1, 3.2, 3.3)
- Jobs: lint, test, build
- No security scanning
- No mutation testing

### Drift already observed

| Aspect | openvox-mcp | openvox-mcp-puppet |
|--------|-------------|-------------------|
| Platform | GitLab CI | GitHub Actions |
| Security scans | 5 tools | 0 tools |
| Quality gates | rubocop, reek, flay | rubocop only |
| Mutation testing | mutant (MR-triggered) | None |
| Coverage reporting | SimpleCov + Cobertura | SimpleCov only |
| SPDX validation | Dedicated job | None |
| License compliance | license_finder | None |

## CCCR Reference Architecture

The CCCR pattern (from `neatnerds-control-repo`) works as follows:

1. **Matrix config** (`os_support.yml`): Defines dimensions (OS versions,
   Ruby versions, Puppet versions)
2. **Job templates** (`.gitlab-ci-files/`): YAML fragments with placeholder
   variables for matrix values
3. **Generator** (`generate_ci_pipeline.rb`): Thor task that reads matrix
   config, validates against JSON Schema, applies templates for each
   combination, merges overrides, writes `generated-pipeline.yml`
4. **Two-stage pipeline**: Stage 1 generates the pipeline, Stage 2
   triggers it as a child pipeline

### Key generator features

- 437-line Thor task
- Schema-validated input (catches typos before generation)
- Template + override merge (per-OS/version customization)
- DRY: job defined once, generated for every matrix combination

## Proposed Adaptation

### Matrix config for openvox-mcp

```yaml
# openvox_ci_matrix.yml
project: openvox-mcp
version: "1.0.0"

matrix:
  ruby:
    - "3.1"
    - "3.2"
    - "3.3"
  transport:
    - stdio
    - http

overrides:
  ruby-3.1:
    allow_failure: false
  http:
    services:
      - name: ruby:3.3-slim
        alias: mcp-server

stages:
  - validate
  - code_quality
  - security_scan
  - test
  - build
  - release
```

### Generated output

From the matrix config above, the generator would produce:

```
Generated jobs:
  test:rspec[ruby-3.1]
  test:rspec[ruby-3.2]
  test:rspec[ruby-3.3]
  test:integration[ruby-3.1,stdio]
  test:integration[ruby-3.1,http]
  test:integration[ruby-3.2,stdio]
  test:integration[ruby-3.2,http]
  test:integration[ruby-3.3,stdio]
  test:integration[ruby-3.3,http]
  quality:rubocop
  quality:reek
  quality:flay
  security:bundler-audit
  security:ruby-audit
  security:trivy
  security:gitleaks
  security:license-finder
  validate:yaml
  validate:ruby-syntax
  validate:spdx
```

### Cross-platform output

If CI1b resolves to dual output, the generator produces both:
- `.gitlab-ci.yml` (GitLab CI format)
- `.github/workflows/ci.yml` (GitHub Actions format)

From the same templates and matrix config.

## Implementation Estimate

| Component | Files | Effort |
|-----------|-------|--------|
| Generator gem skeleton | 5 | Medium |
| Template system | 3-4 | Medium |
| Matrix schema | 1 | Small |
| GitLab CI output | 2 | Medium |
| GitHub Actions output | 2 | Medium |
| Rake integration | 1 | Small |
| Tests | 4-6 | Medium |
| Migration guide | 1 | Small |
| **Total** | **~22 files** | **1-2 weeks** |

## Benefits

1. **Zero drift**: All projects generated from same templates
2. **Matrix expansion**: Adding Ruby 3.4 = one line change, all jobs generated
3. **Security parity**: Security scans applied uniformly across all projects
4. **Reviewable**: Generated output is committed, diff-visible in MRs
5. **Schema-validated**: Typos in matrix config caught before generation

## Dependencies

- **Blocks**: Nothing directly (existing CI continues to work)
- **Blocked by**: Nothing — can proceed independently
- **Related**: #036 (HTTP security — new CI jobs for security tests)

## Related

- CCCR reference: `~/git/Neatnerds/NNID/puppet/control-repositories/neatnerds-control-repo/`
- #036 — HTTP security hardening (will add new CI jobs)
- #031 — Release preparation (CI must support gem publishing)
