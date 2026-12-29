<!-- markdownlint-disable MD013 -->
# Schemas

## Metadata

- **Status:** Active
- **Owner:** Repository Maintainers
- **Last Updated:** 2026-12-29
- **Scope:** JSON Schema contracts and fixtures for ProStateKit evidence and bundle manifests.
- **Related:** [JSON Writing Style](../.github/instructions/json.instructions.md), [YAML Writing Style](../.github/instructions/yaml.instructions.md), [Evidence Schema](../docs/evidence-schema.md), [Packaging](../docs/packaging.md)

## Contracts

| Schema | Purpose | Valid Fixture | Invalid Fixture |
| --- | --- | --- | --- |
| [wrapper-result.schema.json](wrapper-result.schema.json) | Normalized `wrapper.result.json` evidence. | [wrapper-result.valid.json](examples/wrapper-result.valid.json) | [wrapper-result.invalid.json](examples/wrapper-result.invalid.json) |
| [bundle-manifest.schema.json](bundle-manifest.schema.json) | Bundle manifest provenance and validation metadata. | [bundle-manifest.valid.json](examples/bundle-manifest.valid.json) | [bundle-manifest.invalid.json](examples/bundle-manifest.invalid.json) |
| [release-readiness.schema.json](release-readiness.schema.json) | Release readiness report emitted by `Test-ReleaseReadiness.ps1`. | [release-readiness.valid.json](examples/release-readiness.valid.json) | [release-readiness.invalid.json](examples/release-readiness.invalid.json) |

## Validation

Run these checks from the repository root after [setting up the validation tools](../CONTRIBUTING.md#development-setup). Each command selects a separate data CI check. The first also validates every `wrapper.result.json` in [sample evidence](../evidence/sample/). The last checks all three product schemas against their declared metaschemas.

```bash
pre-commit run validate-wrapper-result-valid-examples --all-files
pre-commit run validate-bundle-manifest-valid-examples --all-files
pre-commit run validate-release-readiness-valid-examples --all-files
pre-commit run validate-prostatekit-schemas --all-files
```

Keep the product fixtures in the flat paths listed above. Pester checks that each valid example passes and its invalid counterpart fails. Update both fixtures with the schema in the same commit. Keep intentionally invalid data out of the positive hooks.

```powershell
Invoke-Pester -Path tests/PowerShell -Output Detailed
```

Template validation schemas use separate `schemas/examples/<schema-name>/valid/` and `invalid/` directories. Keep their dedicated checks separate from the product aliases and review validation documentation when hooks change.

## Fixture Rules

Examples must be synthetic, sanitized, and free of real endpoint, tenant, user, customer, or credential data. Bundle manifest examples keep literal `TBD` values until the pinned DSC version, build timestamp, source commit, and hashes are real.

Current fixtures use `schemaVersion` `1.0.0` and the expanded ProStateKit evidence contract documented in [ProStateKit.md](../docs/spec/ProStateKit.md) and [docs/evidence-schema.md](../docs/evidence-schema.md). The smaller bootstrap field lists are treated as lower bounds, not separate supported schemas.
