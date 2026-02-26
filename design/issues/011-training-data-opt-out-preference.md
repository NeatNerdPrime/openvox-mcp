# Training Data Opt-Out — Project Position on AI Training

**Labels**: governance, ai-policy, community-question, legal, discussion-needed
**Priority**: Medium
**Area**: B — License Compliance (extension, outbound direction)
**Status**: Open — initial position defined, community discussion invited

## Summary

The AI policy addresses AI-generated code entering the project (inbound, Area B). This issue addresses the reverse: should the project signal a preference about its own code being used to train AI models (outbound)?

## Current Position (v1)

**Position B — Signal preference**: The project adds a machine-readable marker (e.g., `ai.txt`, `.ai-training`) expressing a preference that project code should not be used for AI model training without GPL-3.0 compliance. This has no legal force beyond what the GPL already provides, but serves as a clear, explicit signal.

## Context

### The GPL-3.0 angle

The project's code is GPL-3.0-only. The GPL requires that derivative works are also GPL-licensed. If training an AI model on GPL code makes the model weights a derivative work, then:
- The model weights would need to be GPL-licensed
- The model would need to be distributed with source (the weights)
- Any proprietary model trained on GPL code would be in violation

This is **legally untested as of 2026** — no court has ruled on whether AI training constitutes creation of a derivative work under the GPL. But it is the logical reading of the license.

### The practical reality

Regardless of the legal theory:
- Major AI companies have scraped and trained on GPL code
- Most AI providers' terms of service claim broad rights to training data
- Individual projects have limited enforcement power
- But a clear signal creates a record and establishes the project's intent

### The `ai.txt` convention

Similar to `robots.txt` for web crawlers, an `ai.txt` file signals preferences to AI training crawlers. While not universally respected, it:
- Is machine-readable
- Creates a documented record of the project's intent
- Is increasingly recognized by responsible AI companies
- Costs nothing to implement

## Implementation

### ai.txt in repository root
```
# ai.txt — AI Training Preferences for OpenVox MCP
# See: https://site.spawning.ai/spawning-ai-txt

User-Agent: *
Disallow-Training: yes
Preference: The code in this repository is licensed under GPL-3.0-only.
Preference: Training on this code without GPL-3.0 compliance is not authorized.
Preference: If you train on this code, your model must comply with GPL-3.0-only terms.
```

### SPDX headers (already required)
Every file already has SPDX headers (per B1), which machine-readably declares the license. AI training pipelines that respect license metadata can identify GPL code.

### README notice
A brief section in README.md stating the project's position on AI training.

## Community Discussion Points

1. **Is Position B strong enough?** Should the project take a harder stance (e.g., actively pursuing violations)?

2. **Is Position B too strong?** Does signaling a training opt-out conflict with the spirit of open source? Some argue that open source inherently permits any use, including training.

3. **GPL interpretation**: Does the community agree with the interpretation that AI training on GPL code creates a derivative work? This is a legal theory, not established law.

4. **Practical impact**: Will an `ai.txt` file actually prevent training? Most likely not. But it establishes intent and creates a record. Is that sufficient?

5. **Consistency**: The project uses AI tools (which were trained on open-source code) to contribute to a project that signals preference against AI training on its code. Is this hypocritical, or is it a reasonable boundary? (The distinction: using AI tools ≠ authorizing training on your code.)

6. **Per-file granularity**: Should some files opt out of training while others don't? Or is it all-or-nothing?

7. **Evolution**: As legal precedent develops (cases are ongoing in 2026), should the project's position automatically strengthen or weaken based on court rulings?

## The philosophical question

> *"To quote Ben Ford: The community is what drives the ecosystem, not the platform"*

If the community's code is what makes the ecosystem valuable, the community should have a say in how that code is used — including for AI training. This preference signal is the community asserting that right.

## Related

- AI Policy Area B: License Compliance (B3 — training data provenance, inbound)
- GPL-3.0-only license terms
- SPDX headers (B1 — per-file license declaration)
- Issue #009: Fully Autonomous AI Contributions (related philosophical questions)
