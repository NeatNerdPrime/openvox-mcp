# Generated CI Pipelines Design Decisions (CI1-CI4)

**SPDX-License-Identifier**: GPL-3.0-only
**Date**: 2026-03-08
**Session**: 12 (CI Generation Design)
**Questionnaire**: `design/questionnaires/openvox-mcp-ci-generation.yml`
**Design Issue**: #037 — Generated CI Pipelines for Openvox-MCP Projects

---

## CI1: Generator Architecture

**Decision**: Option A — Shared gem (openvox-ci-generator)

**Rationale**: Extracting the CI generator into a dedicated gem eliminates drift
between openvox-mcp projects. Templates and schema are bundled in the gem.
Projects maintain only their matrix configuration and project-specific overrides.
Updates to the gem automatically improve all projects. This is the same proven
pattern from CCCR (Control Configuration for Continuous Reusability), but
adapted for MCP server projects instead of Puppet control repositories.

**Sub-decisions**:

- **CI1a**: **No CCCR reuse** — CCCR is too tightly coupled to control-repo
  patterns (Puppet roles, profiles, Hiera). The openvox-mcp generator starts
  fresh. CCCR patterns inform the design (schema validation, template-driven
  generation, matrix config) but the code is written from scratch for MCP
  server projects.
- **CI1b**: **Separate templates per platform, shared matrix config** —
  GitLab CI and GitHub Actions have different syntax (`.gitlab-ci.yml` vs
  `.github/workflows/*.yml`), so platform-specific templates are required.
  However, the matrix configuration file (Ruby versions, transport modes,
  job dimensions) is shared. One matrix config generates both GitLab CI
  and GitHub Actions pipelines.

### Generator Structure

```
openvox-ci-generator/
├── lib/
│   ├── openvox/ci_generator.rb         # Core generator
│   ├── openvox/ci_generator/
│   │   ├── templates/
│   │   │   ├── gitlab/                 # GitLab CI templates
│   │   │   │   ├── rspec.yml.erb
│   │   │   │   ├── rubocop.yml.erb
│   │   │   │   ├── security.yml.erb
│   │   │   │   └── integration.yml.erb
│   │   │   └── github/                 # GitHub Actions templates
│   │   │       ├── rspec.yml.erb
│   │   │       ├── rubocop.yml.erb
│   │   │       ├── security.yml.erb
│   │   │       └── integration.yml.erb
│   │   ├── schema/
│   │   │   └── matrix_config.schema.json  # JSON Schema for validation
│   │   └── validator.rb
│   └── tasks/
│       └── ci_generator.rake           # Rake task: rake ci:generate
├── spec/
└── openvox-ci-generator.gemspec
```

---

## CI2: CI Platform Alignment

**Decision**: Option A — GitLab CI primary, GitHub Actions secondary

**Rationale**: GitLab CI is the primary CI platform because the openvox-mcp
projects are hosted on GitLab. GitHub Actions is generated as a secondary CI
for community contributors who fork to GitHub. Both pipelines are generated
from the same matrix configuration, ensuring feature parity. This approach
balances the reality of where the project is hosted (GitLab) with the
accessibility needs of the wider open-source community (GitHub).

**Sub-decisions**:

- **CI2a**: **No migration** — openvox-mcp-puppet keeps GitHub Actions as
  its primary CI (the project is hosted on GitHub). The generator produces
  GitHub Actions pipelines from the same templates. If the project is
  mirrored to GitLab in the future, the GitLab CI pipeline is already
  generated and ready to activate.
- **CI2b**: **No fork CI** — contributors test locally (using the same
  Docker-based test environment as CI), CI runs on GitLab after merge
  request. The generated GitHub Actions workflow is available for
  contributors who fork to GitHub, but it's not required for contributions.
  This keeps the CI complexity manageable.

---

## CI3: Matrix Dimensions

**Decision**: Option C — Ruby version + OS + transport (full matrix)

**Rationale**: Full matrix coverage ensures that openvox-mcp works correctly
across all supported Ruby versions, on the official Ruby Docker images, and
with both stdio and HTTP transports. Integration tests cover all combinations
to catch transport-specific or version-specific bugs. This is the most thorough
approach. The job count is manageable (3 Ruby versions × 2 transports = 6
integration jobs per project).

**Sub-decisions**:

- **CI3a**: **Ruby 3.2, 3.3, 3.4** — drop Ruby 3.1, align with Puppet 8
  minimum (Ruby 2.7+, but Puppet 8 modules increasingly require Ruby 3.2+).
  Ruby 3.4 is included as the upcoming version to ensure forward
  compatibility. This covers current production (3.2), current stable (3.3),
  and next stable (3.4).
- **CI3b**: **Official `ruby:X.Y-slim` Docker images (no separate OS matrix)** —
  Use the official Ruby Docker images from Docker Hub. These are Debian-based,
  well-maintained, and consistent. A separate OS matrix (Bookworm vs Trixie)
  is unnecessary overhead for an MCP server project. The Ruby version is the
  primary compatibility dimension.
- **CI3c**: **Puppet 7 + 8 both in matrix for puppet plugin** — The
  openvox-mcp-puppet plugin adds Puppet version as a matrix dimension. It
  tests against both Puppet 7 (still supported) and Puppet 8 (current).
  Puppet 7 jobs are marked as allow-failure once Puppet 7 EOL approaches.

### Matrix Example (openvox-mcp core)

```yaml
matrix:
  ruby_versions:
    - "3.2"
    - "3.3"
    - "3.4"
  transports:
    - stdio
    - http

# Generates:
# - test:rspec[ruby-3.2,stdio]
# - test:rspec[ruby-3.2,http]
# - test:rspec[ruby-3.3,stdio]
# - test:rspec[ruby-3.3,http]
# - test:rspec[ruby-3.4,stdio]
# - test:rspec[ruby-3.4,http]
```

### Matrix Example (openvox-mcp-puppet plugin)

```yaml
matrix:
  ruby_versions:
    - "3.2"
    - "3.3"
    - "3.4"
  puppet_versions:
    - "7"
    - "8"
  transports:
    - stdio
    - http

# Generates:
# - test:rspec[ruby-3.2,puppet-7,stdio]
# - test:rspec[ruby-3.2,puppet-7,http]
# - test:rspec[ruby-3.2,puppet-8,stdio]
# - test:rspec[ruby-3.2,puppet-8,http]
# ... (3 Ruby × 2 Puppet × 2 transports = 12 combinations)
```

---

## CI4: Schema Validation

**Decision**: Option A — JSON Schema validation before generation

**Rationale**: JSON Schema validation catches errors before generation. Typos
in Ruby versions (e.g., `3.10` instead of `3.1.0`), invalid transport modes,
or structural errors are caught immediately. The schema is reusable by external
tools (e.g., IDE validation, pre-commit hooks). This is the same proven
pattern from CCCR. The schema evolves with the generator — new matrix
dimensions are added to the schema first, ensuring all projects can validate
their config against the current schema.

### Schema Structure (matrix_config.schema.json)

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Openvox CI Matrix Configuration",
  "type": "object",
  "properties": {
    "matrix": {
      "type": "object",
      "properties": {
        "ruby_versions": {
          "type": "array",
          "items": {
            "type": "string",
            "pattern": "^3\\.(2|3|4)$"
          },
          "minItems": 1
        },
        "puppet_versions": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": ["7", "8"]
          }
        },
        "transports": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": ["stdio", "http"]
          },
          "minItems": 1
        }
      },
      "required": ["ruby_versions", "transports"]
    }
  },
  "required": ["matrix"]
}
```

### Validation Workflow

```
1. Developer edits .ci-matrix.yml
2. Developer runs: rake ci:generate
3. Generator validates .ci-matrix.yml against schema
4. If invalid: error message with JSON Schema validation errors
5. If valid: generate .gitlab-ci.yml and .github/workflows/ci.yml
6. Developer reviews generated files (git diff)
7. Developer commits both .ci-matrix.yml and generated files
```

---

## Summary Table

| ID | Decision | Key Choice |
|----|----------|------------|
| CI1 | Shared gem architecture | openvox-ci-generator gem, templates bundled, no CCCR reuse |
| CI1a | CCCR reuse | No — start fresh, CCCR patterns inform design but code is new |
| CI1b | Platform templates | Separate templates per platform, shared matrix config |
| CI2 | Platform alignment | GitLab CI primary, GitHub Actions secondary |
| CI2a | Puppet plugin migration | No — keep GitHub Actions, generate from shared templates |
| CI2b | Fork CI | No — test locally, CI runs on GitLab after merge |
| CI3 | Matrix dimensions | Ruby version + OS + transport (full matrix) |
| CI3a | Ruby versions | 3.2, 3.3, 3.4 (drop 3.1, align with Puppet 8 minimum) |
| CI3b | OS images | Official `ruby:X.Y-slim` Docker images (no separate OS matrix) |
| CI3c | Puppet versions | Puppet 7 + 8 both in matrix for puppet plugin |
| CI4 | Schema validation | JSON Schema validation before generation |
