# Provenance File Access Model and YAML Linting

**Labels**: governance, architecture, bug
**Priority**: High
**Area**: E — Scope Limitations, B — License Compliance (B3)
**Status**: Resolved (2026-03-02)

## Summary

The `.ai-provenance.yml` file is classified as protected (AI cannot write),
yet the `record_provenance` MCP tool writes to it directly, bypassing the
protection check. Additionally, Ruby's `Hash#to_yaml` produces YAML output
that fails yamllint's default indentation rules. Both issues must be
resolved to avoid confusing end users and breaking CI lint pipelines.

## Problem

### 1. Contradictory access model

The `ProtectedFiles::AI_FILES` list includes `.ai-provenance.yml`, which
causes `check_file_access` to return:

```json
{
  "success": false,
  "message": "Write access denied — file is protected",
  "reason": "protected_file",
  "protection_reason": "AI provenance/policy file"
}
```

Meanwhile, `record_provenance` calls `Provenance.add_entry()` →
`Provenance.save()` → `File.write(path, data.to_yaml)` with no protection
check whatsoever. The tool succeeds in writing the file that the access
checker says is forbidden.

This creates a paradox:
- An AI tool calling `check_file_access` before writing is told "no"
- The same AI tool calling `record_provenance` succeeds in modifying
  the same file
- A diligent AI client that checks access before acting will never call
  `record_provenance` because it believes the file is off-limits

**Observed in**: puppet-openproject (Tier 2), 2026-03-02. The AI tool
correctly recorded 7 provenance entries via `record_provenance`, but
`check_file_access` simultaneously reported the file as write-protected.

### 2. yamllint-incompatible YAML output

`Provenance.save()` uses Ruby's `data.to_yaml` (Psych library) which
produces YAML with sequence items at the same indentation level as
their parent mapping key:

```yaml
entries:
- commit: 44c08897
  files:
  - path: README.md
    sources:
    - type: project_code
      reference: Existing README
```

yamllint's default `indentation` rule (`indent-sequences: true`) expects:

```yaml
entries:
  - commit: 44c08897
    files:
      - path: README.md
        sources:
          - type: project_code
            reference: Existing README
```

This caused **42 yamllint errors** in a 220-line provenance file.
End users running `yamllint .` in their project will see dozens of
errors in a file they did not author and cannot easily fix (since
the MCP tool regenerates it).

## Requirements

### R1: Clarify the access model for `.ai-provenance.yml`

The file must move from "fully protected" to a **structured-append**
access model:

| Operation | Allowed | Actor |
|-----------|---------|-------|
| Read | Yes | AI tool, human |
| Initialize (create empty) | Yes | MCP `record_provenance` tool only |
| Append entry | Yes | MCP `record_provenance` tool only |
| Modify existing entries | No | Human only |
| Delete entries | No | Human only |
| Delete file | No | Human only |
| Overwrite structure/version | No | Human only |

The key principle: AI tools may **add provenance records** but may not
**alter or remove** existing ones. This preserves the append-only audit
trail while allowing the MCP tool to function as designed.

### R2: `check_file_access` must reflect the nuanced model

When `check_file_access` is called for `.ai-provenance.yml` with
`operation: write`, the response should distinguish between:

```json
{
  "success": true,
  "message": "Structured append allowed via record_provenance tool",
  "path": ".ai-provenance.yml",
  "operation": "write",
  "allowed": false,
  "append_via_tool": true,
  "tool": "record_provenance",
  "protection_reason": "AI provenance file — append-only via MCP tool"
}
```

This tells the AI client: "You cannot write this file directly, but
you can append entries through the `record_provenance` tool."

### R3: YAML output must pass yamllint defaults

The `Provenance.save()` method must produce YAML that passes yamllint
with default configuration. This means using indented sequences.

**Option A**: Use Psych's `indentation` and `line_width` options:

```ruby
def save(repo_path, data)
  provenance_path = File.join(repo_path, PROVENANCE_FILE)
  yaml = data.to_yaml(indentation: 2, line_width: 120)
  File.write(provenance_path, yaml)
end
```

Note: Psych's `to_yaml` does not support `indent-sequences` directly.
The indentation parameter controls mapping indentation but sequences
still render at the same level.

**Option B** (recommended): Post-process the YAML to indent sequences:

```ruby
def save(repo_path, data)
  provenance_path = File.join(repo_path, PROVENANCE_FILE)
  yaml = YAML.dump(data, indentation: 2, line_width: 120)
  yaml = indent_yaml_sequences(yaml)
  File.write(provenance_path, yaml)
end

def indent_yaml_sequences(yaml)
  lines = yaml.lines
  result = []
  indent_stack = [0]

  lines.each do |line|
    if line.match?(/^\s*- /)
      # Indent sequence items by 2 relative to parent
      current = line.match(/^(\s*)/)[1].length
      expected_parent = indent_stack.last
      if current <= expected_parent
        line = ('  ' * 1) + line
      end
    end
    result << line
  end
  result.join
end
```

**Option C**: Use a YAML emitter library that supports `indent-sequences`
natively (e.g., custom Psych emitter subclass).

### R4: `record_provenance` must enforce append-only semantics

The tool should verify:
1. If the file exists, load it and confirm the `version` field is
   unchanged before and after
2. The number of entries after save equals the number before save plus 1
3. No existing entries were modified (compare SHA256 of serialised
   existing entries before and after)

This prevents a bug or edge case from silently corrupting the audit trail.

### R5: Add `.yamllint` awareness to the MCP server

The MCP server should either:
- **Ship a recommended `.yamllint` config** that projects can adopt, or
- **Ensure all generated YAML passes the strictest common defaults**

Given that yamllint is widely used in Puppet/Ansible ecosystems, the
second option is strongly preferred.

## Proposed changes

### `protected_files.rb`

Introduce a new category `APPEND_ONLY_FILES` alongside `AI_FILES`:

```ruby
# AI-specific files — append-only via MCP tools
APPEND_ONLY_FILES = %w[
  .ai-provenance.yml
].freeze

# AI-specific files — fully protected from AI modification
AI_FILES = %w[
  .ai-waiver.yml
  .ai-policy-override.yml
].freeze
```

### `check_file_access.rb`

Add a branch for append-only files that returns a structured response
indicating tool-mediated access:

```ruby
def protected_file_response(path, operation)
  reason = ProtectedFiles.protection_reason(path)

  if ProtectedFiles.append_only?(path)
    append_only_response(path, operation, reason)
  elsif operation == 'write'
    protected_write_denied(path, operation, reason)
  else
    protected_read_allowed(path, operation, reason)
  end
end

def append_only_response(path, operation, reason)
  ResponseHelper.success(
    'Direct write denied — use record_provenance tool to append entries',
    {
      path: path, operation: operation, allowed: false,
      append_via_tool: true, tool: 'record_provenance',
      protection_reason: reason
    }
  )
end
```

### `provenance.rb`

Replace `File.write(provenance_path, data.to_yaml)` with a method
that produces yamllint-compliant output. Add append-only integrity
checks.

### Test coverage

- Spec: `check_file_access` returns `append_via_tool: true` for
  `.ai-provenance.yml`
- Spec: `provenance.save()` output passes yamllint indentation rules
- Spec: `record_provenance` rejects attempts to modify existing entries
- Spec: `record_provenance` preserves file version field

## Impact

- **Breaking**: Changes `check_file_access` response shape for
  `.ai-provenance.yml` (adds `append_via_tool` field)
- **Non-breaking**: `record_provenance` continues to work as before
  but with better output formatting and integrity checks
- **User-facing**: Projects using yamllint will no longer see errors
  in MCP-generated files

## Related

- Design issue #005 — Plugin MCP protected-files lists
- Design issue #009 — Fully autonomous AI contributions
- AI Policy Area B3 — Provenance tracking
- AI Policy Area E1 — Scope limitations
- Observed in: `puppet-openproject` MCP compliance session (2026-03-02)

## Resolution

**Resolved**: 2026-03-02, branch `feature/puppet-plugin-implementation`

All five requirements addressed:

| Requirement | Implementation |
|-------------|----------------|
| R1: Clarify access model | `.ai-provenance.yml` moved from `AI_FILES` to `APPEND_ONLY_FILES`; `append_only?` method added |
| R2: Nuanced check_file_access | Returns `success` with `append_via_tool: true` and `tool: record_provenance` |
| R3: yamllint-compliant output | Manual YAML emitter with indented sequences and proper string quoting |
| R4: Append-only integrity | Before/after verification: version preserved, entry count +1 |
| R5: yamllint awareness | All generated YAML passes strictest yamllint defaults (Option B from proposal) |

### Files changed

- `lib/openvox_mcp/protected_files.rb` — `APPEND_ONLY_FILES`, `append_only?` method
- `lib/openvox_mcp/tools/check_file_access.rb` — `append_only_response` branch
- `lib/openvox_mcp/provenance.rb` — Manual YAML emitter, replaces `data.to_yaml`
- `lib/openvox_mcp/tools/record_provenance.rb` — Integrity verification in `save_entry`
- `spec/openvox_mcp/protected_files_spec.rb` — 4 new tests for append-only
- `spec/openvox_mcp/tools_spec.rb` — 3 new tests for check_file_access
- `spec/openvox_mcp/provenance_spec.rb` — 13 new tests (YAML formatting, integrity, round-trip)
