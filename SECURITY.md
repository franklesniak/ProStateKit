<!-- markdownlint-disable MD013 -->
# Security Policy

## Metadata

- **Status:** Active
- **Owner:** Repository Maintainers
- **Last Updated:** 2026-12-29
- **Scope:** Security reporting and handling guidance for ProStateKit.
- **Related:** [Secrets Guidance](docs/secrets.md), [Evidence Schema](docs/evidence-schema.md), [Packaging](docs/packaging.md)

## Supported Versions

| Version | Support Status |
| --- | --- |
| `0.1.0` | Preview. The maintainers address security issues before release. |

## Reporting A Vulnerability

Do not report security vulnerabilities through public GitHub issues.

Sign in to GitHub and [report the vulnerability privately](https://github.com/franklesniak/ProStateKit/security/advisories/new).

## What To Include

Include a clear description, reproduction steps, affected files or scripts, expected impact, and any suggested mitigation. Redact evidence before sharing it.

Do not include secrets, tenant identifiers, customer data, private logs, unredacted transcripts, full raw evidence bundles, or sensitive endpoint inventory.

## Sensitive Areas

- Runner execution context, especially when invoked under SYSTEM by the Intune Management Extension.
- SYSTEM context behavior and file-system access boundaries.
- Scheduled-task fallback used as a reboot continuation strategy.
- Runtime retrieval and secret-helper behavior.
- Evidence redaction for raw DSC output, transcripts, summaries, and normalized results.
- Bundle integrity, manifest validation, and SHA-256 checksums.
- Supply-chain pinning for DSC, PowerShell, resources, modules, and scripts.

## Disclosure

Coordinate disclosure privately with the maintainers through the GitHub advisory.
