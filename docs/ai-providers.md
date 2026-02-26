# Vetted AI Provider List

**SPDX-License-Identifier**: GPL-3.0-only
**Maintained by**: Hugo Antonio Sepulveda Manriquez <hugo@neatnerds.be>
**Last updated**: 2026-02-26
**Status**: best effort — see note below

This list is maintained at best effort. Inclusion means the provider's data handling practices have been reviewed at a point in time. It does not constitute legal advice or a guarantee. Providers may change their practices without notice.

For the machine-readable version, see `ai-providers.yml`.

## Vetted Providers

| Provider | Products | Data Retention | Training Opt-Out | Reviewed |
|----------|----------|---------------|-----------------|----------|
| Anthropic | Claude (all models) | Per API terms | Available | 2026-02-26 |
| OpenAI | GPT-4, GPT-4o, o1, o3 | Per API terms | API usage not trained by default | 2026-02-26 |
| Google | Gemini (all models) | Per API terms | Available | 2026-02-26 |
| Mistral AI | Mistral, Mixtral | Per API terms | Available | 2026-02-26 |

## Self-Hosted Models

Self-hosted models are pre-approved. No data policy acknowledgment needed. All other policy requirements still apply. See `AI_POLICY.md` Area G and issue #010.

## Using an Unvetted Provider

If your provider is not on this list:

1. Complete a self-assessment confirming the provider's data handling is acceptable
2. Declare that usage does not violate local national laws or organizational restrictions
3. Use standard AI trailers with the actual provider name

## Contributing to This List

To add a provider, open a PR with:

- Provider name and products
- Link to data handling / privacy policy
- Summary of retention and training opt-out options
- Date of review
