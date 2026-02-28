# Depth Plugins — Comprehensive Decision Record

**Session Date**: 2026-02-27
**Status**: IN PROGRESS — Puppet plugin COMPLETE, consistency review COMPLETE, Server plugin next
**Participants**: Hugo Antonio Sepulveda Manriquez (project lead), Claude Opus 4.5 (AI, P1-P3), Claude Opus 4.6 (AI, P4-P7)

---

## Table of Contents

1. [Session Context](#session-context)
2. [Design Principles](#design-principles)
3. [Decision Trees](#decision-trees)
4. [openvox-mcp-puppet Decisions](#openvox-mcp-puppet-decisions)
5. [Roadmap Items](#roadmap-items)
6. [Knowledge Corrections](#knowledge-corrections)
7. [Resume Information](#resume-information)

---

## Session Context

This session is part of the OpenVox MCP Server project implementation. Prior to this session:

- **Phase 1-6**: Core MCP server implemented (96 tests passing)
- **GitLab CI/CD**: Enhanced with mutation testing, security gates (commit `3a08895`)
- **Questionnaires**: Created for 3 depth plugins (commit `7f27fae`)

This session: Interactive design Q&A for depth plugin specifications.

```mermaid
flowchart TB
    subgraph "Project Timeline"
        P1[Phase 1: Design] --> P2[Phase 2: Core Implementation]
        P2 --> P3[Phase 3: Documentation]
        P3 --> P4[Phase 4: Depth Plugins]
        P4 --> P5[Phase 5: CI/CD]
        P5 --> P6[Phase 6: Community Review]
        P6 --> DS[Design Session: Depth Plugin Specs]
    end

    DS --> PUPPET[openvox-mcp-puppet]
    DS --> SERVER[openvox-mcp-server]
    DS --> MODULES[openvox-mcp-modules]

    style DS fill:#f9f,stroke:#333,stroke-width:2px
    style PUPPET fill:#ff9,stroke:#333
    style SERVER fill:#9ff,stroke:#333
    style MODULES fill:#9f9,stroke:#333
```

---

## Design Principles

These principles guide all depth plugin decisions (inherited from core):

```mermaid
mindmap
  root((Design Principles))
    Depth over Breadth
      Full tool suites
      Comprehensive coverage
      No compromise on quality
    Governance Always Present
      Cannot be bypassed
      Plugin loads with core
      Policy enforced
    Security First
      Required installations
      No circumvention
      Clear expectations
    Community Driven
      Major changes voted
      VDK under discussion
      Beaker consensus
    Configurable Defaults
      Config first + auto-detect fallback
      Background indexing
      Flexible presence
    Excellence Philosophy
      Small price for quality
      30s indexing acceptable
      V1 should be a banger
```

---

## Decision Trees

### P1: Tool Scope Decision

```mermaid
flowchart TD
    P1{P1: Tool Scope?}
    P1 -->|Option A| A[Minimal: 4 tools]
    P1 -->|Option B| B[Balanced: 6-7 tools]
    P1 -->|Option C| C[Comprehensive: 8+ tools]

    C -->|CHOSEN| DECISION1[Full suite - no compromise]

    DECISION1 --> RATIONALE1["V1 should be a 'banger'"]
    DECISION1 --> RATIONALE2[Depth over breadth principle]
    DECISION1 --> RATIONALE3[Fits core functionality philosophy]

    style C fill:#9f9,stroke:#333,stroke-width:2px
    style DECISION1 fill:#9f9,stroke:#333,stroke-width:2px
```

### P1a-c: Tool Scope Sub-decisions

```mermaid
flowchart TD
    subgraph P1a["P1a: Version Detection (AMENDED by P4a)"]
        V1[Auto-detect only]
        V2[Configurable only]
        V3[Config first + auto-detect fallback]
        V3 -->|CHOSEN| VD["Config first, auto-detect<br/>only when no config present"]
    end

    subgraph P1b["P1b: Puppet Installation"]
        I1[Required]
        I2[Optional/Degraded]
        I3[Embedded static]
        I1 -->|CHOSEN| ID["Required - guarantees<br/>custom type discovery"]
    end

    subgraph P1c["P1c: Deprecation Handling"]
        D1[Error]
        D2[Warning]
        D3[Info only]
        D2 -->|CHOSEN| DD["Warning - by definition<br/>still works, will stop later"]
    end

    style V3 fill:#9f9,stroke:#333
    style I1 fill:#9f9,stroke:#333
    style D2 fill:#9f9,stroke:#333
```

### P2: Resource Types Decision

```mermaid
flowchart TD
    P2{P2: Resources?}
    P2 --> R1[Proposed list only]
    P2 --> R2[Proposed + custom]

    R2 -->|CHOSEN| RDEC[All proposed +<br/>custom resources/functions/facts/types]

    RDEC --> SCOPE["Comprehensive coverage of ALL<br/>implementation possibilities"]

    subgraph P2_SUB["Sub-decisions"]
        P2A[P2a: Single URI<br/>not versioned]
        P2B[P2b: Discoverable +<br/>runtime topography]
        P2C[P2c: Dual format<br/>MD + JSON]
    end

    RDEC --> P2_SUB

    style R2 fill:#9f9,stroke:#333,stroke-width:2px
    style RDEC fill:#9f9,stroke:#333,stroke-width:2px
```

### P3: Validation Depth Decision

```mermaid
flowchart TD
    subgraph LEVELS["Validation Levels"]
        L1[1. Syntax - ruby]
        L2[2. Lint - puppet-lint]
        L3[3. Strict - puppet parser]
        L4[4. Catalog - puppet apply]
        L5[5. Unit - rspec-puppet]
        L6[6. Idempotency - Beaker]
    end

    L6 -->|ADDED| NEW["Level 6 added per user request"]

    NEW --> BEAKER["Beaker for acceptance testing<br/>(not Litmus - community consensus)"]

    subgraph P3_SUB["Sub-decisions"]
        P3A["P3a: Separated by default<br/>configurable chaining"]
        P3B["P3b: Required Puppet<br/>binary OR container"]
        P3C["P3c: Error + fail immediately<br/>AI suggestions = roadmap"]
    end

    BEAKER --> P3_SUB

    style L6 fill:#ff9,stroke:#333,stroke-width:2px
    style BEAKER fill:#9f9,stroke:#333,stroke-width:2px
```

### P4: Version Support Decision

```mermaid
flowchart TD
    P4{P4: Version Support?}
    P4 --> MATRIX[Version Matrix]

    MATRIX --> P8["Puppet 8 / OpenVox: Full"]
    MATRIX --> P7["Puppet 7: Full"]
    MATRIX --> P6["Puppet 6: Limited (syntax)"]
    MATRIX --> P9["Puppet 9 (upcoming): Via flag"]

    P9 --> BIDIR{Bidirectional Validation}
    BIDIR --> BACK["Backward (default)<br/>Validate against current"]
    BIDIR --> FWD["Forward (--upcoming)<br/>Validate against next major"]

    FWD --> FLIP["Polarity flip:<br/>deprecations → errors<br/>new features → warnings"]

    FLIP --> IMPL["Implementation:<br/>Binary selector + Deprecation DB"]

    subgraph P4_SUB["Sub-decisions"]
        P4A["P4a: Config first<br/>auto-detect fallback<br/>(amends P1a)"]
        P4B["P4b: Error + fail<br/>deterministic guidance<br/>(deprecation DB lookup)"]
        P4C["P4c: Migration =<br/>separate tool<br/>(deliberate action)"]
    end

    IMPL --> P4_SUB

    style P9 fill:#ff9,stroke:#333,stroke-width:2px
    style BIDIR fill:#9f9,stroke:#333,stroke-width:2px
    style FLIP fill:#9ff,stroke:#333
```

### P1a Amendment

```mermaid
flowchart LR
    ORIGINAL["P1a original:<br/>Auto-detect first,<br/>config overrides"]

    ORIGINAL --> CONTRADICTION["P4a contradiction:<br/>Config first,<br/>auto-detect fallback"]

    CONTRADICTION --> RESOLUTION["Resolution:<br/>P1a AMENDED to match P4a"]

    RESOLUTION --> FINAL["Final: Config first,<br/>auto-detect only when<br/>no config present"]

    style ORIGINAL fill:#f99,stroke:#333
    style FINAL fill:#9f9,stroke:#333
```

### P5: Integration Points Decision

```mermaid
flowchart TD
    P5{P5: Integration Points?}

    P5 --> TOOLS[Expanded Tool List]
    P5 --> NS[Unified Namespace]
    P5 --> HIERA[Hiera Split]

    TOOLS --> VALIDATION["Validation: puppet-lint,<br/>rubocop, yamllint,<br/>metadata-json-lint,<br/>puppet-syntax"]
    TOOLS --> TESTING["Testing: rspec-puppet,<br/>beaker, mutant"]
    TOOLS --> DEPS["Dependencies:<br/>Puppetfile (r10k)"]
    TOOLS --> NOTSUPP["NOT supported:<br/>PDK (migration only)"]

    NS --> META["puppet/check (meta-tool)"]
    META --> QUICK["--quick: syntax + lint"]
    META --> FULL["--full: all 7 levels"]
    META --> NOMUT["--no-mutant: skip mutation"]
    META --> CHANGED["--changed-only --since=REF"]

    HIERA --> PUPPET_H["puppet plugin:<br/>syntax, structure,<br/>data, facterdb lookup"]
    HIERA --> SERVER_H["server plugin:<br/>backends, coverage,<br/>live lookup"]

    style NOTSUPP fill:#f99,stroke:#333
    style META fill:#9f9,stroke:#333,stroke-width:2px
    style PUPPET_H fill:#9f9,stroke:#333
    style SERVER_H fill:#9ff,stroke:#333
```

### P5: Mutation Testing Scopes

```mermaid
flowchart TD
    MUT{Mutation Testing<br/>Scopes}

    MUT --> A["Scope A: Ruby-only mutant<br/>types, providers, facts, functions"]
    MUT --> B["Scope B: AI test quality gate<br/>Score AI-generated rspec tests"]
    MUT --> C["Scope C: Puppet DSL mutator<br/>Novel tool — groundbreaking"]

    A -->|v1| V1["v1 Implementation"]
    B -->|v1| V1
    C -->|v2+| ISSUE["Design Issue #018<br/>Community discussion"]

    V1 --> INCR["Incremental: --changed-only<br/>Git-based convention mapping"]

    style A fill:#9f9,stroke:#333
    style B fill:#9f9,stroke:#333
    style C fill:#ff9,stroke:#333
    style ISSUE fill:#ff9,stroke:#333
```

### P5c: Hiera Split by Concern

```mermaid
flowchart LR
    subgraph PUPPET["puppet plugin (dev-time)"]
        HS[check_hiera_syntax]
        HST[check_hiera_structure]
        HD[check_hiera_data]
        HL[check_hiera_lookup]
    end

    subgraph SERVER["server plugin (production-time)"]
        HB[check_hiera_backends]
        HC[check_hiera_coverage]
        HLV[check_hiera_live]
    end

    FDB[facterdb] --> HL
    RPF[rspec-puppet-facts] --> HL
    HL --> MOCK["Mocked lookup<br/>(no server needed)"]

    HLV --> REAL["Real server<br/>(live resolution)"]

    style PUPPET fill:#9f9,stroke:#333
    style SERVER fill:#9ff,stroke:#333
    style FDB fill:#ff9,stroke:#333
```

### P6: Error Messages Decision

```mermaid
flowchart TD
    P6{P6: Error Format?}
    P6 --> OPT_C["Option C enhanced:<br/>Annotated + swappable renderers"]

    OPT_C --> ARCH["Architecture: Error Model → Renderer → Output"]

    ARCH --> R1["AnnotatedText<br/>(default)"]
    ARCH --> R2["JSON"]
    ARCH --> R3["Graphviz DOT"]
    ARCH --> R4["Mermaid"]
    ARCH --> R5["SARIF (future)"]
    ARCH --> R6["JUnit XML (future)"]

    subgraph P6_SUB["Sub-decisions"]
        P6A["P6a: Suggestions<br/>configurable<br/>default: deterministic"]
        P6B["P6b: References<br/>configurable<br/>default: resource-uri"]
        P6C["P6c: Multi-file<br/>primary + secondary<br/>+ waiver warning"]
    end

    OPT_C --> P6_SUB

    subgraph GRAPHS["Error Graphs (v1)"]
        G1["Type 1: Error relationship<br/>primary → secondary → affected"]
        G2["Type 2: Pipeline flow<br/>passed → failed → skipped"]
    end

    OPT_C --> GRAPHS

    style OPT_C fill:#9f9,stroke:#333,stroke-width:2px
    style R3 fill:#9ff,stroke:#333
    style R4 fill:#9ff,stroke:#333
```

### P6c: Multi-File Error with Waiver

```mermaid
flowchart TD
    ERR{Error type?}

    ERR -->|Single-file| SINGLE["Standard error output<br/>No waiver needed"]
    ERR -->|Multi-file| MULTI["Primary + secondary locations"]

    MULTI --> WAIVER["⚠ Advisory: may have<br/>downstream side effects<br/>or upstream causes"]

    MULTI --> GRAPH["Embedded mermaid graph<br/>showing error relationships"]

    WAIVER --> CONFIG{"--no-waiver?"}
    CONFIG -->|yes| SUPPRESS["Waiver suppressed"]
    CONFIG -->|no| SHOW["Waiver displayed"]

    style MULTI fill:#ff9,stroke:#333,stroke-width:2px
    style WAIVER fill:#ff9,stroke:#333
    style GRAPH fill:#9ff,stroke:#333
```

### P7: Testing Integration Decision

```mermaid
flowchart TD
    P7{P7: Testing Integration?}

    P7 --> P7A{P7a: Test Scaffolding?}
    P7 --> P7B{P7b: Coverage Analysis?}
    P7 --> P7C{P7c: Fixture Handling?}

    P7A --> SCAFFOLD["Full scaffolding +<br/>mutation gate"]
    SCAFFOLD --> AST["Puppet::Pops::Parser<br/>→ AST extraction"]
    AST --> GEN["Generate complete<br/>rspec-puppet specs"]
    GEN --> MUTANT["Score with mutant<br/>(mutation quality gate)"]

    P7B --> REPORT["Combined report<br/>4 metrics"]
    REPORT --> M1["SimpleCov<br/>line/branch"]
    REPORT --> M2["Manifest coverage<br/>(AST-based)"]
    REPORT --> M3["Resource coverage<br/>(catalog-based)"]
    REPORT --> M4["Mutation score<br/>(mutant)"]

    P7C --> FIXTURE["Option B: validate + generate"]
    FIXTURE --> VAL["Validate .fixtures.yml<br/>vs metadata.json"]
    FIXTURE --> GEN["Generate from metadata<br/>(explicit action)"]
    FIXTURE --> NOPE["Option C (transitive)<br/>deferred to VDK"]

    style SCAFFOLD fill:#9f9,stroke:#333,stroke-width:2px
    style REPORT fill:#9f9,stroke:#333,stroke-width:2px
    style FIXTURE fill:#9f9,stroke:#333,stroke-width:2px
    style NOPE fill:#f99,stroke:#333
```

### P7a: AST-Driven Spec Generation Pipeline

```mermaid
flowchart LR
    MANIFEST["Puppet manifest<br/>(*.pp)"] --> PARSER["Puppet::Pops::Parser<br/>EvaluatingParser"]

    PARSER --> AST["AST nodes"]

    AST --> EXTRACT["Extract:<br/>classes, defined types,<br/>resources, params,<br/>relationships, conditionals"]

    EXTRACT --> GENERATE["Generate rspec-puppet:<br/>contain_*, with_*,<br/>that_requires,<br/>that_notifies"]

    GENERATE --> MUTANT_GATE["Mutation gate:<br/>mutant scores specs"]

    MUTANT_GATE --> PASS{Score acceptable?}
    PASS -->|Yes| DONE["✅ Specs validated"]
    PASS -->|No| GAPS["⚠ Test gaps identified<br/>surviving mutations reported"]

    style MANIFEST fill:#ff9,stroke:#333
    style DONE fill:#9f9,stroke:#333
    style GAPS fill:#f99,stroke:#333
```

### P8: Documentation Decision

```mermaid
flowchart TD
    P8{P8: Documentation?}

    P8 --> P8A{P8a: Worked Examples?}
    P8 --> P8B{P8b: Versioning?}
    P8 --> P8C{P8c: Resource Detail?}

    P8A --> EXEC["Executable + CI-tested<br/>Path A: custom Rake task"]
    EXEC --> KRAM["kramdown (dev dep)<br/>extract tagged code blocks"]
    EXEC --> RUBMD["rubocop-md (dev dep)<br/>lint Ruby in markdown"]
    EXEC --> FIXT["spec/fixtures/examples/<br/>single source of truth"]

    P8B --> RESEARCH["Research: 78 releases<br/>7.0.0 → 8.25.0"]
    RESEARCH --> STABLE["Zero changes:<br/>89 functions, 16 types,<br/>37 data types, 53 legacy"]
    STABLE --> SINGLE["Single docs +<br/>inline annotations"]
    SINGLE --> CAVEAT["⚠ Caveat: revisit if<br/>OpenVox diverges aggressively"]

    P8C --> FULL["Option C: full reference<br/>runtime-generated"]
    FULL --> PUPPET_DESC["puppet describe &lt;type&gt;<br/>at runtime"]
    FULL --> ALWAYS["Always matches<br/>installed version"]

    style EXEC fill:#9f9,stroke:#333,stroke-width:2px
    style SINGLE fill:#9f9,stroke:#333,stroke-width:2px
    style FULL fill:#9f9,stroke:#333,stroke-width:2px
    style CAVEAT fill:#ff9,stroke:#333
```

### Puppet Presence Resolution Chain

```mermaid
flowchart LR
    START[User starts development] --> CHECK{Puppet present?}

    CHECK -->|Binary| BINARY[Use puppet binary]
    CHECK -->|Container| CONTAINER[Use voxbox/container]
    CHECK -->|Neither| ERROR["❌ Error + fail<br/>Install puppet or<br/>use voxbox container"]

    BINARY --> FULL[Full functionality]
    CONTAINER --> FULL

    FULL --> INDEX[Background indexing]
    INDEX --> SPINNER[TTY spinner notification]
    SPINNER --> READY[Ready for use]

    style ERROR fill:#f99,stroke:#333
    style FULL fill:#9f9,stroke:#333
```

> **CR-1 Amendment** (consistency review): Original diagram showed a "Neither → Fallback"
> path with degraded mode. Removed per CR-1 decision: either puppet binary OR voxbox
> container is **required**. No fallback, no degraded mode. Consistent with P1b (Required)
> and P3b (Required, binary OR container).

### Acceptance Testing Decision

```mermaid
flowchart TD
    QUESTION{Which acceptance<br/>testing framework?}

    QUESTION --> LITMUS[Litmus]
    QUESTION --> BEAKER[Beaker]
    QUESTION --> BOTH[Both]

    LITMUS --> LITMUS_INFO["Maintained by Perforce<br/>Not community-owned"]
    BEAKER --> BEAKER_INFO["cfgmgmtcamp 2026 consensus<br/>voxpupuli-acceptance uses it"]

    BOTH -->|CHOSEN| DECISION["Beaker PRIMARY<br/>Litmus supported"]

    BEAKER_INFO --> VERIFIED["✓ Verified via gem spec:<br/>voxpupuli-acceptance depends on beaker"]

    style BOTH fill:#9f9,stroke:#333,stroke-width:2px
    style DECISION fill:#9f9,stroke:#333,stroke-width:2px
    style VERIFIED fill:#9f9,stroke:#333
```

---

## openvox-mcp-puppet Decisions

### Complete Decision Matrix

| # | Question | Decision | Rationale |
|---|----------|----------|-----------|
| **P1** | Tool Scope | **Option C: Full suite (15 tools)** | V1 "banger"; depth over breadth; no compromise (count updated from "8+" after consistency review) |
| **P1a** | Version Detection | **~~Auto-detect + configurable fallback~~ AMENDED: Config first, auto-detect fallback** | Explicit user intent takes priority; amended by P4a |
| **P1b** | Puppet Installation | **Required** | Guarantees custom type discovery; clear expectation |
| **P1c** | Deprecation Handling | **Warning** | By definition: works now, stops later; allows migration |
| **P2** | Resources | **All proposed + custom** | Comprehensive coverage of all Puppet implementation possibilities |
| **P2a** | Resource Versioning | **Single URI (not versioned)** | Puppet language stable; breaking changes rare |
| **P2b** | Custom Discovery | **Yes + runtime topography** | Custom resources matter; background indexing at startup |
| **P2c** | Documentation Format | **Dual (MD + JSON)** | Markdown for humans; JSON for AI parseability |
| **P3** | Validation Depth | **Add Level 6 (Idempotency)** | Beaker integration; raises MCP value immensely |
| **P3a** | Tool Separation | **Separated by default, configurable** | Fine control + chaining convenience |
| **P3b** | Puppet Presence | **Required (binary OR container)** | Flexibility in how Puppet is present |
| **P3c** | Missing Dependencies | **Error + fail immediately** | Strict; AI suggestions deferred to roadmap |
| **P4** | Version Support | **Matrix confirmed + bidirectional validation** | Puppet 7-8 full, Puppet 6 limited, Puppet 9 via --upcoming flag |
| **P4a** | Version Detection Priority | **Config first, auto-detect fallback** | Amends P1a; explicit intent > convenience; auto-detect only when no config |
| **P4b** | Version Feature Mismatch | **Error + fail with deterministic guidance** | Improvement path via curated deprecation database; NOT AI suggestions (distinct from P3c) |
| **P4c** | Migration Guidance | **Yes, separate tool** | Migration is deliberate; validation applies only to targeted version |
| **P5** | Integration Points | **Expanded tool list + unified puppet/check_* namespace** | Added rubocop, yamllint, metadata-json-lint, puppet-syntax, mutant |
| **P5a** | PDK Support | **Not supported — migration away only** | Perforce product, uncertain future; VDK may replace (Issue #016) |
| **P5b** | r10k Handling | **Puppetfile-only (conservative)** | Environment awareness deferred to community (Issue #019) |
| **P5c** | Hiera Placement | **Split by concern** | Dev-time Hiera in puppet (facterdb-powered); production-time in server |
| **P6** | Error Format | **Option C enhanced: annotated + swappable renderers** | Internal error model separated from rendering; change cost = near zero |
| **P6a** | Fix Suggestions | **Configurable, default deterministic** | Three modes: deterministic, always (rule-based), never |
| **P6b** | Documentation Refs | **Configurable, default via-resource-uri** | Self-contained MCP URIs (offline-safe); also always, when-available, never |
| **P6c** | Multi-File Errors | **Primary + secondary with waiver** | Root cause + affected locations; advisory waiver on cross-file analysis |
| **P7** | Testing Integration | **Full scaffolding + mutation gate + combined coverage** | AST-driven spec generation, mutant quality gate, 4-metric unified report |
| **P7a** | Test Scaffolding | **Full scaffolding + mutation gate** | Puppet::Pops::Parser verified (all 8 claims TRUE); generate complete rspec-puppet from AST |
| **P7b** | Test Coverage | **Combined report with 4 metrics** | SimpleCov line/branch, manifest coverage, resource coverage, mutation score |
| **P7c** | Test Fixtures | **Option B: validate + generate** | Validate .fixtures.yml vs metadata.json; generate from metadata; transitive resolution deferred to VDK |
| **P8** | Documentation | **Expanded list + executable examples** | 8 documents; worked examples CI-tested via custom Rake task with kramdown |
| **P8a** | Worked Examples | **Yes, executable + CI-tested (Path A)** | Custom Rake (kramdown + rubocop-md); no viable Ruby doctest gem; A+B hybrid fixture approach |
| **P8b** | Doc Versioning | **Single docs with inline annotations** | 78 releases analyzed: zero language surface changes; revisit if OpenVox diverges aggressively |
| **P8c** | Resource Type Detail | **Option C: full reference, runtime-generated** | `puppet describe` at runtime; eliminates versioning for types; always matches installed binary |

### Additional Decisions

| Item | Decision | Rationale |
|------|----------|-----------|
| **Acceptance Testing** | Beaker primary, Litmus supported | voxpupuli-acceptance uses Beaker; cfgmgmtcamp 2026 consensus |
| **Voxbox Fallback** | ~~Limited mode with explicit warning~~ **REMOVED (CR-1)**: no fallback mode | Either puppet binary or voxbox container required; error if neither found |
| **Runtime Indexing** | Background with TTY spinner | Configurable; 30s acceptable for large repos |
| **AI Resolution Suggestions** | Roadmap (post-v1) | Too ambitious for v1; core = error + fail |
| **Bidirectional Validation** | Binary selector + deprecation database | Forward validation via --upcoming flag; Issue #017 |
| **Speculative Validation** | Out of scope | No guessing about unreleased versions; requires installed binary |
| **Mutation Testing (Ruby)** | Scopes A+B in v1 | mutant for custom types/providers/facts + AI test quality gate |
| **Puppet DSL Mutator** | Design issue #018 (v2+) | Novel tool, groundbreaking, high R&D; community discussion |
| **Unified Check Namespace** | `puppet/check_*` + meta-tool `puppet/check` | --quick, --full, --no-mutant, --changed-only --since=REF |
| **Incremental Testing** | Git-based convention mapping | --changed-only uses git diff; no custom state store |
| **facterdb Hiera Lookup** | In puppet plugin | rspec-puppet + facterdb + rspec-puppet-facts; no server needed |
| **PDK Migration** | Migration tool only | PDK not supported; only tooling to migrate away from it |
| **Error Graphs** | Graphviz DOT + Mermaid (both v1) | Error relationship + pipeline flow; embedded in annotated text |
| **Waiver Warning** | Configurable (--no-waiver) | Shown on multi-file errors and best-effort suggestions only |
| **Renderer Architecture** | Swappable renderers | Text, JSON, DOT, Mermaid in v1; SARIF, JUnit XML future |
| **Puppet::Pops::Parser** | All 8 claims verified TRUE | parse_string/file, ResourceExpression, Parameter, HostClassDefinition, conditionals, relationships, Visitor pattern |
| **AST-driven scaffolding** | Full spec generation from manifest AST | Mechanical extraction of classes, resources, params, relationships, conditionals → rspec-puppet |
| **4-metric coverage** | Unified report | SimpleCov + manifest + resource + mutation = comprehensive quality picture |
| **Fixture generation** | Validate + generate (Option B) | metadata.json → .fixtures.yml; transitive resolution (Option C) deferred to VDK (Issue #016) |
| **Fixture merge behaviour** | Merge-not-overwrite | Hand-crafted entries preserved; removed deps flagged not deleted; consistent with P4a |
| **Executable documentation** | Custom Rake task (Path A) | kramdown for extraction, rubocop-md for linting, RSpec for assertions; no dead-gem deps |
| **Ruby doctest gap** | No viable gem exists | yard-doctest (YARD only), goodread (dead 2017), markdown_exec (no assertions); custom = best path |
| **Doc gemspec additions** | ~~kramdown (runtime)~~ kramdown (dev) + rubocop-md (dev) — **corrected by CR-2** | Both are doc-testing tools; neither needed at runtime |
| **Resource type docs** | Runtime-generated from Puppet binary | `puppet describe` + custom formatting; includes custom types; no static maintenance |
| **Language stability** | Verified: zero surface changes across 78 releases | 89 functions, 16 types, 37 data types, 53 legacy funcs — identical 7.0→8.25 |
| **Major version boundary** | Changed defaults, not language | strict, strict_variables, legacy facts, Hiera 3 — behavioural, not syntactic |
| **OpenVox divergence caveat** | Revisit if language surface changes | Trigger: any addition/removal of functions, types, data types, or syntax |
| **Reference doc generation** | Puppet uses `rakelib/generate_references.rake` | ERB templates, `puppet doc -r`, `puppet-strings`; no version logic; canonical `/puppet/latest/` |
| **CR-1: No fallback mode** | Either puppet binary OR voxbox required; error if neither | Removes "Neither → Fallback" path; consistent with P1b + P3b; no degraded mode |
| **CR-2: kramdown to dev dep** | Both kramdown and rubocop-md are dev dependencies | Doc-testing tools not needed at runtime; consistent classification |
| **CR-3: Mindmap corrected** | "Auto-detect + override" → "Config first + auto-detect fallback" | Mindmap now matches P4a amendment |
| **Issue #4: --strict in check_syntax** | `puppet parser --strict` merged into `puppet/check_syntax` | Same tool, adjustable strictness via flag; P3 Level 3 resolved |
| **Issue #5: check_catalog defined** | `puppet apply --noop` with facterdb mock facts (v1); design issue for community | Catalog compile without server; consistent with P5c facterdb; Issue #020 for future scope |
| **Issue #6: Scaffold tool named** | `puppet/scaffold` (v1: `--tests` only) | "Full scaffolding" language from P7a; broader name leaves room for future --module, --fixtures |
| **Issue #7: Migration tools named** | `puppet/migrate` with `--version` and `--from-pdk` flags | Coherent migration concept; subcommands keep namespace clean; consistent with puppet/check flags |
| **Issue #8: Sub-tool grouping** | Combined with `--only` flag (e.g., `check_lint --only=puppet-lint`) | P3a separation via flags; default runs all sub-tools; clean namespace preserved |
| **Issue #9: Tool count updated** | P1 updated from "8+" to "15 tools" | Accurate count after P5-P8 expansions; aids project planning |

---

## Roadmap Items

```mermaid
gantt
    title Roadmap Items Identified
    dateFormat  YYYY-MM-DD
    section v1.0
    Core functionality (error+fail)    :done, v1core, 2026-02-27, 30d
    section v2.0+
    AI resolution suggestions          :v2ai, after v1core, 60d
    VDK integration                    :v2vdk, after v1core, 45d
    section TBD
    Community discussion items         :tbd, after v2vdk, 30d
```

| Item | Description | Target | Status |
|------|-------------|--------|--------|
| AI Resolution Suggestions | Suggest modules/fixes for dependency errors | v2+ | Identified |
| VDK Integration | Vox Development Kit integration point | TBD | Design issue #016 |
| Bidirectional Validation | Forward validation via --upcoming flag + deprecation DB | v1 | Design issue #017 |
| Puppet DSL Mutator | Custom mutation engine for Puppet manifests | v2+ | Design issue #018 |

---

## Knowledge Corrections

During this session, a knowledge correction was made:

```mermaid
flowchart LR
    CLAIM["Initial claim:<br/>Litmus is Voxpupuli standard"]

    CLAIM --> CHALLENGE["User challenge:<br/>cfgmgmtcamp 2026 changed this"]

    CHALLENGE --> VERIFY["Verification:<br/>gem spec voxpupuli-acceptance"]

    VERIFY --> RESULT["Result: depends on beaker,<br/>not litmus"]

    RESULT --> CORRECTION["Correction accepted:<br/>Beaker primary, Litmus supported"]

    style CLAIM fill:#f99,stroke:#333
    style CORRECTION fill:#9f9,stroke:#333
```

**Lesson**: Knowledge cutoff (May 2025) missed cfgmgmtcamp 2026 developments. Behaviour file created: `conf/behaviour/knowledge-cutoff-awareness.yml`

---

## Resume Information

### Session State

| Aspect | Value |
|--------|-------|
| **Last completed** | P8c (Resource Type Detail) — **openvox-mcp-puppet COMPLETE** |
| **Next question** | S1 (openvox-mcp-server: Tool Scope) |
| **Branch** | `feature/gitlab-cicd-enhanced` |
| **Questions remaining** | S1-S8 (server), M1-M8 (modules) |

### Files Modified This Session

| File | Purpose |
|------|---------|
| `design/sessions/depth-plugins-design-session.md` | Live session document |
| `design/sessions/depth-plugins-decisions.md` | This comprehensive record |
| `conf/behaviour/knowledge-cutoff-awareness.yml` | Behaviour config |
| `design/issues/016-vox-development-kit-integration.md` | VDK design issue |
| `design/issues/017-bidirectional-version-validation.md` | Bidirectional validation design issue |

### To Resume on Another Workstation

```bash
# Clone/pull the repository
cd /path/to/openvox-mcp
git fetch origin
git checkout feature/gitlab-cicd-enhanced
git pull

# Read session state
cat design/sessions/depth-plugins-design-session.md

# Continue with S1 (openvox-mcp-server)
```

### Pending Questions Overview

```mermaid
flowchart TD
    subgraph PUPPET["openvox-mcp-puppet"]
        P1[P1 ✅]
        P2[P2 ✅]
        P3[P3 ✅]
        P4[P4 ✅]
        P5[P5 ✅]
        P6[P6 ✅]
        P7[P7 ✅]
        P8[P8 ✅]
    end

    subgraph SERVER["openvox-mcp-server"]
        S1[S1 ⏳]
        S2[S2 ⏳]
        S3[S3 ⏳]
        S4[S4 ⏳]
        S5[S5 ⏳]
        S6[S6 ⏳]
        S7[S7 ⏳]
        S8[S8 ⏳]
    end

    subgraph MODULES["openvox-mcp-modules"]
        M1[M1 ⏳]
        M2[M2 ⏳]
        M3[M3 ⏳]
        M4[M4 ⏳]
        M5[M5 ⏳]
        M6[M6 ⏳]
        M7[M7 ⏳]
        M8[M8 ⏳]
    end

    P4 --> P5 --> P6 --> P7 --> P8
    P8 --> S1
    S8 --> M1

    style P1 fill:#9f9
    style P2 fill:#9f9
    style P3 fill:#9f9
    style P4 fill:#9f9
    style P5 fill:#9f9
    style P6 fill:#9f9
    style P7 fill:#9f9
    style P8 fill:#9f9
    style S1 fill:#ff9
```

**Legend**: ✅ Complete | ⏸️ Next | ⏳ Pending

---

## Conversation Context

### Key Quotes from User

1. **On tool scope**: *"I don't want to compromise, the depth of tooling... should encompass nothing less than that. The v1 release should be a banger."*

2. **On deprecations**: *"Deprecations should - by definition - always be a warning, the definition of a deprecation is that it will stop working in a future release, but for now it still does."*

3. **On custom resources**: *"The AI tool should have a profound understanding of what lives in the end user puppet ecosystem."*

4. **On indexing time**: *"30 seconds is for a huge quantity acceptable... a small price to pay for obtaining excellence."*

5. **On Beaker vs Litmus**: *"Ever since cfgmgmtcamp 2026 it seemed to be the consensus that 'beaker' gained favor in the voxpupuli community."*

6. **On version detection priority** (P4a): *"Both, but reverse the order, so config first and if no config is found fallback to auto-detect."*

7. **On migration as separate tool** (P4c): *"Migrating to a newer version must be a well intended action. Validation should only be applied to the version it is targeted to."*

8. **On PDK** (P5a): *"Not supported, the only thing we intend to support is migrating away from it!"*

9. **On Puppet DSL mutator** (P5): *"This is groundbreaking. This can change the puppet ecosystem in so many possible positive ways."*

10. **On Hiera with facterdb** (P5c): *"There is a thing called 'facterdb' that helps a lot in module development with hiera lookups... In the development of a module the hiera lookup resolution is just scoped into a mocked setup."*

11. **On error graphs** (P6): *"I am having a brainfart and I believe there is an added value to be had when we can also generate a graph for visual representation in graphviz (so it can be read by low-level tools) and in mermaid (to enrich annotated text)."*

12. **On test scaffolding feasibility** (P7a): *"I'm not that convinced, how will the 'scaffolding + mutation gate' be able to generate specs that are representative of manifests contents?"*

13. **On parser verification** (P7a): *"Full scaffolding + mutation gate, this is the killer feature, however only do this if and only if the claims about the Puppet::Pops::Parser::EvaluatingParser is verified."*

14. **On combined coverage** (P7b): *"Combined report, all four metrics, solid choice, and I love it that previous answers are coming together consistently."*

15. **On fixture transitive resolution** (P7c): *"Option B makes total sense. Option C could be revisited if and only if the 'VDK' kicks off but that is now still a BIG IF."*

16. **On doc versioning research** (P8b): *"The case against single docs with annotation is that the puppet documentation itself is generated based on the codebase, and thus it is versioned by nature. I have to admit/backtrack on the statement that the puppet language changes on major versions only."*

17. **On research results** (P8b): *"The data is clear, single docs with inline annotations. Record it, also record the caveat for in the future and when it would diverge more aggressively."*

18. **On Puppet presence (CR-1)**: *"Option A is indeed solid. But can we amend that either the puppet binary OR the voxbox is at least required?"*

### Critical Thinking Applied

The session included active challenges on:

- Level 6 idempotency (execution vs validation scope)
- AI resolution suggestions (v1 feasibility)
- P1 MVP scope (all tools needed?)
- P2b topography (startup cost concerns)
- Litmus vs Beaker (corrected based on current data)

---

*Document generated: 2026-02-27*
*P1-P3 completed: 2026-02-27 (primary workstation, Claude Opus 4.5)*
*P4 completed: 2026-02-28 (secondary workstation, Claude Opus 4.6)*
*P5 completed: 2026-02-28 (secondary workstation, Claude Opus 4.6)*
*P6 completed: 2026-02-28 (secondary workstation, Claude Opus 4.6)*
*P7 completed: 2026-02-28 (secondary workstation, Claude Opus 4.6)*
*P8 completed: 2026-02-28 (secondary workstation, Claude Opus 4.6)*
***openvox-mcp-puppet: ALL DECISIONS COMPLETE (P1-P8, 26 decisions + 9 consistency review items)***
*Consistency review completed: 2026-02-28 (CR-1 through Issue #9, stale content fixed)*
*To be continued at S1 (openvox-mcp-server)*
