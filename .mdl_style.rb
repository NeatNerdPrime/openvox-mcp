# frozen_string_literal: true

# OpenVox MCP Server — markdownlint style rules
# See https://github.com/markdownlint/markdownlint/blob/main/docs/RULES.md
all
rule 'MD013', line_length: 240, ignore_code_blocks: true, tables: false
rule 'MD029', style: :ordered # Ordered lists use incremental numbers (1, 2, 3) not all 1s
exclude_rule 'MD033' # Inline HTML — needed for anchors and complex tables
rule 'MD007', indent: 2 # Unordered list indentation: 2-space indent per nesting level
exclude_rule 'MD024' # Multiple headings with same content — changelogs repeat "Added", "Changed", etc.
