## Description

## Type Of Change

- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Breaking change
- [ ] Dependency update
- [ ] Schema or evidence contract change
- [ ] PowerShell runner or wrapper change
- [ ] Configuration/tooling change

Describe the impact of any breaking change or dependency update in the description.

## General Checklist

- [ ] I have read the [contributing guidelines](https://github.com/franklesniak/ProStateKit/blob/HEAD/CONTRIBUTING.md)
- [ ] My changes follow `.github/copilot-instructions.md` and applicable `.github/instructions/*`
- [ ] I have reviewed my own changes
- [ ] My changes introduce no new warnings in the applicable checks
- [ ] I have added or updated tests where appropriate
- [ ] I have updated docs for user-facing behavior changes
- [ ] I have not added secrets, tenant data, customer data, private logs, or unredacted evidence

### Pre-commit Verification

Mark each evidence source that applies. Human contributors may rely on CI alone for pre-commit only for [eligible documentation changes](https://github.com/franklesniak/ProStateKit/blob/HEAD/CONTRIBUTING.md#validation).

For CI evidence, link the passing full hook run from **Pre-commit CI** or **Validate** on a PR run associated with the latest PR head. Clear the CI box if a push makes the evidence stale. Agents must run `pre-commit run --all-files` locally before every commit.

- [ ] I ran `pre-commit run --all-files` locally and all applicable hooks passed.
- [ ] I verified that `pre-commit run --all-files` passed on a CI pull request run for the latest head.
- [ ] I have reviewed and committed all auto-fixes made by pre-commit hooks

### Data, Schemas and Workflows

- [ ] I ran the applicable data checks with pre-commit and verified that files and fixtures contain no personal data, secrets or production credentials.
- [ ] For each changed schema, I updated matching valid and invalid fixtures in the same commit unless protected-file isolation required separate commits in this change. I ran the applicable PowerShell tests.
- [ ] For nested schema examples, I ran `pytest tests/test_schema_examples.py -v`.
- [ ] For changes to schema hooks, I reviewed the validation documentation and obtained approval for any protected edits.
- [ ] For workflow changes, I ran `pre-commit run actionlint --all-files`.

### PowerShell

- [ ] PSScriptAnalyzer passes locally or in CI
- [ ] Pester tests pass locally or in CI
- [ ] Runtime paths fail closed when implementation is incomplete or proof is missing

### ProStateKit Contract Checks

- [ ] Detect behavior still maps to `dsc config test`
- [ ] Remediate behavior still verifies state after set
- [ ] Raw DSC output is preserved before normalization
- [ ] Normalized evidence schema is updated if result shape changed
- [ ] Partial convergence fails closed
- [ ] Missing or unparseable proof fails closed
- [ ] No secrets are written to configs, logs, transcripts, stdout, or evidence
- [ ] Reboot behavior remains durable and re-entrant where applicable

### Documentation

- [ ] README/docs updated for user-facing behavior changes
- [ ] Exit-code docs updated if exit semantics changed
- [ ] Evidence schema docs updated if evidence changed
- [ ] Reboot/secrets docs updated if relevant

## Related Issues

Closes #
