<!-- markdownlint-disable MD013 -->
# Contributing To ProStateKit

## Metadata

- **Status:** Active
- **Owner:** Repository Maintainers
- **Last Updated:** 2026-12-30
- **Scope:** Contribution expectations for ProStateKit source, docs, schemas, validation, and evidence examples.
- **Related:** [Repository Instructions](.github/copilot-instructions.md), [Execution Contract](docs/contract.md), [Evidence Schema](docs/evidence-schema.md)

Thank you for contributing. ProStateKit is a preview starter kit, so contribution quality depends on precise contracts, conservative wording, fail-closed behavior, and clear evidence.

## Expectations

- Keep pull requests small and reviewable.
- Do not include secrets in examples, tests, configs, logs, transcripts, prompts, or evidence.
- Keep sample configs safe for lab use and clearly labeled as samples.
- Runner behavior changes require Pester tests.
- Schema changes must update schema files, valid examples, invalid examples, tests, and docs together.
- Exit-code changes must update [docs/exit-codes.md](docs/exit-codes.md).
- Evidence changes must update [docs/evidence-schema.md](docs/evidence-schema.md).
- Reboot behavior changes must update [docs/reboots.md](docs/reboots.md).
- Secrets behavior changes must update [docs/secrets.md](docs/secrets.md).

## Development Setup

These instructions cover a full ProStateKit checkout with GitHub Actions, template sync support, agent instructions and the Markdown, PowerShell and schema tools.

Use Node.js 24 or newer for development and builds. Use PowerShell 7 with Pester 6.2.0 and PSScriptAnalyzer for the PowerShell checks. Activate an isolated Python 3.14 environment before installing validation tools.

```bash
npm ci --ignore-scripts
python -m pip install -r requirements-pre-commit.txt
python -m pip install PyYAML==6.0.5 jsonschema==4.26.0 check-jsonschema==0.40.0 pytest==9.0.3
pre-commit install
```

When updating `check-jsonschema` in the ProStateKit validation profile, align all five [hook revisions](.pre-commit-config.yaml) with the installation commands here and in the [Windows quickstart](docs/runbooks/windows-11-quickstart.md).

Also align the installation commands in `.github/workflows/data-ci.yml` and `.github/workflows/downstream-pytest.yml`. Review the Data CI command and obtain explicit maintainer authorization before updating its fingerprint in `.github/workflow-security-contract.yml`. Update the protected decision record in the sync marker in the same change. Follow the protected-file and marker rules in `.github/copilot-instructions.md`. Validate the workflows with `python .github/scripts/validate_workflow_security.py --strict` and run the checks below.

Keep the `yamllint` pin in the downstream pytest workflow and the Ubuntu setup below aligned with the pre-commit hook revision. The renderer pins match the versions enforced by the [instruction contract](.github/scripts/instruction_contract_support.py).

Dependabot checks pip dependencies at the repository root each week. Keep `requirements-pre-commit.txt` limited to the pinned runner. Review any new Python dependency source separately.

## Validation

In the full checkout described under [Development Setup](#development-setup), run the Markdown link check and repository Pester tests from the physical Git root. Use the exact path and letter case reported by `git rev-parse --show-toplevel`. Avoid path aliases and linked directories. Use the stored letter case for explicit file arguments. If you have a source archive, clone the repository first.

Run the repository validation gates before opening a pull request.

```bash
npm run validate
npm run lint:md
npm run lint:md:nested
npm run lint:md:links
npm run test:md:links
npm run test:md:nested
npm run test:toolchain-eol
pre-commit run --all-files
python -m pytest tests/test_schema_examples.py tests/test_copilot_setup.py
```

For an eligible human-authored pull request that changes only explanatory Markdown documentation, you may use [passing CI evidence](#pull-requests) for pre-commit. Run `npm run validate -- -SkipPreCommit` in place of `npm run validate` and omit the standalone local `pre-commit run --all-files` command. Complete the remaining local checks above. Follow the local repair procedure if pre-commit CI fails. Follow the [repository pre-commit policy](.github/copilot-instructions.md#pre-commit-ci-evidence-for-human-documentation-changes).

The **Downstream pytest** pull request job runs the retained suite, including slow tests, and reports skips. It requires the generated Markdown, marker YAML lint, and rendered-phrase regressions to pass, and it runs the local nested Markdown pre-commit hook. The [pytest configuration](pytest.ini) excludes upstream-only tests and rejects unknown markers. **Data CI** separately runs the schema-example and Copilot setup suites and fails on missing or skipped tests in either suite.

To reproduce the full downstream suite locally on Ubuntu, install these additional tools in the Python environment from [Development Setup](#development-setup), then run pytest. Without the additional tools, the YAML and rendered Markdown cases can skip locally. Some retained tests require permission to create symlinks.

```bash
python -m pip install yamllint==1.38.0 cmarkgfm==2025.10.22 html5lib==1.1
python -m pytest -m "not upstream_template_only" -ra
```

**PowerShell analysis scope.** The local analyzer in `npm run validate` checks `.ps1` and `.psm1` files under `.github/scripts`, `src`, `planes`, `tests` and `tools`. When PowerShell CI runs, its candidate helper scans the repository, including hidden directories and `.psd1` files. It excludes Git metadata, `node_modules` and the analyzer settings file. The workflow reports unsafe paths as errors. The workflow runs on pushes to any branch and on pull requests targeting any branch. Manual dispatch is also available. A local pass alone does not confirm the broader scan.

Run PowerShell tests with:

```powershell
Invoke-Pester -Path tests/ -Output Detailed
```

Pre-commit auto-fixes must be reviewed and included with the related change. Do not create separate formatting-only or lint-only commits.

## Code Standards

Read the relevant instruction file before changing matching files:

- Markdown: [.github/instructions/docs.instructions.md](.github/instructions/docs.instructions.md)
- PowerShell: [.github/instructions/powershell.instructions.md](.github/instructions/powershell.instructions.md)
- JSON: [.github/instructions/json.instructions.md](.github/instructions/json.instructions.md)
- YAML: [.github/instructions/yaml.instructions.md](.github/instructions/yaml.instructions.md)
- Git attributes: [.github/instructions/gitattributes.instructions.md](.github/instructions/gitattributes.instructions.md)

PowerShell code must use strict error handling, avoid secret leakage, and fail closed when proof is missing.

## Pull Requests

Before submitting:

- Record local and hosted `pre-commit run --all-files` results separately. Check the local box after all applicable hooks pass locally.
- Check the CI box after the full hook step passes in **Pre-commit CI** or **Validate** on a PR run associated with the latest head commit. Link the passing run in the description. Clear the CI box and remove stale evidence after a push until the new run passes.
- Agents must run `pre-commit run --all-files` locally before every commit. Complete all existing required CI checks before merge.
- Confirm Pester tests pass when PowerShell behavior changed.
- Include docs for user-facing behavior changes.
- Include sanitized evidence examples only when they are synthetic and reviewed.
- Explain any remaining TODOs or preview limitations.

## Template Sync Reviews

Use the [ProStateKit template sync checklist](docs/runbooks/template-sync-review.md) when reviewing updates from the upstream template. Include project workflow, tool, and dependency coverage in the sync summary.

## Questions Or Issues

Check existing issues and docs first, then open a focused issue with the component, expected behavior, observed behavior, relevant redacted evidence excerpts, and validation results.

## License

By contributing, you agree that your contributions are licensed under the MIT License used by this repository.
