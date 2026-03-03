# Meaningful Human Review

**SPDX-License-Identifier**: GPL-3.0-only

## The Five-Point Definition

A meaningful human review means the reviewer has:

1. **Read and understood the diff** — not just skimmed, actually understood what the code does and why
2. **Verified alignment with project goals** — the change serves the project, not just the contributor
3. **Confirmed CI checks pass** per project CI documentation — CI is the objective baseline
4. **Checked AI trailers, DCO, and provenance entries** — all required metadata is present and accurate
5. **Applied professional judgement** to unmeasurable aspects — design, architecture, naming, fitness for purpose

Fulfilling these five points satisfies the duty of reasonable diligence under the accountability model (AI_POLICY.md Section F1).

## CI as Objective Baseline

CI checks provide the measurable portion of review:

- Tests pass
- Linters pass
- SPDX headers present
- License compliance (LicenseFinder)
- Required trailers present

These are necessary but not sufficient. Points 1, 2, and 5 require human judgement that CI cannot provide.

## What This Is NOT

- Clicking "approve" without reading the code
- Trusting that "the AI probably got it right"
- Rubber-stamping because CI is green
- Reviewing only the commit message

## The Hammer Principle

> Delegating responsibility to an AI tool is equivalent to saying "my hammer broke the window" — the person who swung the hammer is accountable.

Both the submitter and the reviewer share accountability. The submitter bears greater responsibility (they swung the hammer), but the reviewer accepted the result into the project.

See `AI_POLICY.md` Section F1 for the full accountability model.
