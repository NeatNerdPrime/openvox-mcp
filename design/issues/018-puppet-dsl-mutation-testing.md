# Puppet DSL Mutation Testing Engine

**Labels**: feature, architecture, discussion-needed, puppet-plugin, groundbreaking
**Priority**: High (v2+)
**Area**: openvox-mcp-puppet / Testing Quality
**Status**: Open — design decision made (P5), community input requested

## Summary

A Puppet DSL-specific mutation testing engine that can mutate Puppet manifests
and verify that rspec-puppet tests catch the mutations. This is a novel tool
with no existing implementation — it would be the first of its kind in the
Puppet ecosystem.

## Context

During the P5 (Integration Points) design session, mutation testing was
discussed in three scopes:

- **Scope A**: Ruby-only mutant (custom types/providers/facts) — **v1**
- **Scope B**: AI test quality gate (score AI-generated tests) — **v1**
- **Scope C**: Puppet DSL mutator — **this issue (v2+)**

The mutant gem works on Ruby AST nodes. Puppet manifests use a different AST
(Puppet's own parser). A Puppet-specific mutator would need to:

1. Parse Puppet manifests into AST
2. Apply domain-specific mutations
3. Run rspec-puppet against each mutation
4. Report which mutations survived (test gaps)

## Proposed Puppet-Specific Mutations

| Mutation | Example | What it tests |
|----------|---------|---------------|
| Flip ensure | `ensure => present` → `ensure => absent` | Resource state enforcement |
| Remove relationship | `notify => Service['x']` → (removed) | Ordering correctness |
| Swap relationship | `require => X` → `before => X` | Relationship direction |
| Change parameter default | `$port = 8080` → `$port = 9999` | Parameter usage coverage |
| Remove resource | `file { '/etc/foo': ... }` → (removed) | Resource necessity |
| Flip boolean | `enable => true` → `enable => false` | Boolean parameter coverage |
| Change string | `'running'` → `'stopped'` | String value verification |
| Remove conditional branch | `if $x { ... }` → `{ ... }` | Conditional logic testing |
| Negate condition | `if $x` → `if !$x` | Condition correctness |
| Remove class include | `include ::ntp` → (removed) | Dependency declaration |
| Change numeric | `timeout => 300` → `timeout => 0` | Numeric parameter coverage |
| Remove parameter validation | `Stdlib::Port $port` → `$port` | Type safety |

## Value

This tool would be groundbreaking for the Puppet ecosystem:

1. **First of its kind**: No Puppet mutation testing tool exists today
2. **AI quality assurance**: Directly verifies that AI-generated Puppet tests
   are behaviourally meaningful, not just syntactically correct
3. **Module quality uplift**: Across 379+ Voxpupuli modules, systematically
   identifies test gaps
4. **Community differentiator**: A unique capability that no other Puppet
   tooling provides — positions OpenVox MCP as the quality standard
5. **FOSS alignment**: Built as open-source, benefiting the entire Puppet
   community

## Implementation Considerations

### Puppet AST access

Puppet's parser (`Puppet::Pops::Parser`) produces an AST that can be
traversed and modified. The plugin would need to:

```ruby
# Conceptual approach
ast = Puppet::Pops::Parser::EvaluatingParser.new.parse_string(manifest)
mutations = PuppetMutator.generate_mutations(ast)
mutations.each do |mutated_ast|
  write_mutated_manifest(mutated_ast)
  result = run_rspec_puppet
  report_survival(mutated_ast) if result.success?
end
```

### Performance

Mutation testing is inherently slow (one test suite run per mutation).
For Puppet modules:

- Average module: ~20-50 mutations × ~30s per rspec run = 10-25 minutes
- Large module: ~100-200 mutations × ~60s per rspec run = 1.5-3 hours
- Incremental mode (`--changed-only`): drastically reduces scope

### Dependencies

- Puppet parser (already required by P1b)
- rspec-puppet (already in tool list)
- mutant gem architecture (could extend or build standalone)

## Cost Estimate

| Component | Effort |
|-----------|--------|
| Puppet AST mutation engine | ~10-15 days |
| Mutation operator library (12+ operators) | ~5-7 days |
| rspec-puppet integration | ~3-5 days |
| Incremental mode | ~2-3 days |
| Reporting and mutation score | ~2-3 days |
| Testing and documentation | ~5-7 days |
| **Total** | **~27-40 days** |

## Community Discussion Points

1. **Which mutations matter most?** The proposed list has 12+ operators.
   Should the community prioritize which ones provide the most value?

2. **Integration with mutant**: Should this extend the mutant gem's
   architecture (new mutant strategy) or be a standalone tool? Extending
   mutant reuses infrastructure but adds a dependency on mutant's
   non-standard license.

3. **Reporting format**: Should mutation scores be integrated into existing
   CI reporting (JUnit XML, Cobertura) or have their own format?

4. **Voxpupuli bulk analysis**: Could this tool be run across all 379+
   modules to produce an ecosystem-wide test quality report?

5. **Contribution to puppet-lint**: Should some mutation insights be
   converted into puppet-lint rules? (e.g., "this resource has no test
   coverage" as a lint warning)

## Related

- P5: Integration Points (mutation testing decision)
- Issue #017: Bidirectional Version Validation
- mutant gem (Ruby-layer mutation testing)
- Puppet::Pops::Parser (Puppet AST access)
