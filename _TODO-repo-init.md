<!-- markdownlint-disable MD013 -->
# ProStateKit repository initialization

## Metadata

- **Status:** Draft
- **Owner:** ProStateKit maintainers
- **Last Updated:** 2026-12-29
- **Scope:** Template adoption decisions and outstanding repository settings.
- **Related:** [Project specification](docs/spec/ProStateKit.md), [release and setup tasks](_TODO.md)

## Discoverable Repository State

The initial review on 2026-12-29 UTC found existing project policies, issue forms, a pull request template, CODEOWNERS and Dependabot configuration. The checkout had no previous sync marker or initialization checklist. The [existing task list](_TODO.md) records earlier plans for reporting and branch protection.

## Manual GitHub Settings

The GitHub API observations and documentation checks below date from 2026-12-29 UTC. The owner authorized enabling private vulnerability reporting as the only settings change.

- [x] [Default branch](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-branches-in-your-repository/viewing-branches-in-your-repository). The repository response identified `franklesniak/ProStateKit` as public with `main` as its default branch. Keep that target.
- [x] [GitHub Discussions](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/enabling-or-disabling-github-discussions-for-a-repository). The repository response confirmed Discussions and Issues are enabled. Retain the Discussions link in the issue chooser.
- [x] [Issue labels](https://docs.github.com/en/issues/using-labels-and-milestones-to-track-work/managing-labels). The complete list included `triage`. The label endpoint confirmed the description `Needs triage` and color `d4c5f9`. Keep the existing label in all three forms.
- [x] [Private vulnerability reporting](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/configure-for-a-repository). GitHub initially reported this feature disabled. After enablement, the API confirmed it was active. The [security page](https://github.com/franklesniak/ProStateKit/security) linked to the [private reporting route](https://github.com/franklesniak/ProStateKit/security/advisories/new).
- [ ] [Main branch rules](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository). The branch response reported no protection. The protection endpoint confirmed this and both the ruleset and effective branch rule lists were empty. Maintainers plan to configure protection after CI check names stabilize.

## Maintainer Policy Decisions

Keep GitHub.com and both existing owners in [CODEOWNERS](.github/CODEOWNERS). Use minimal preservation unless the maintainer approves specific tailoring. Preserve the project specification, endpoint contracts, validation commands, workflow triggers and release controls.

- [x] Direct security researchers to GitHub private vulnerability reporting in [SECURITY.md](SECURITY.md) and the [issue chooser](.github/ISSUE_TEMPLATE/config.yml).
- [x] Use the owner’s approved direction in the [Code of Conduct](CODE_OF_CONDUCT.md). “Contact the maintainers via the contact information on their GitHub profiles.”

## Validation Coverage

The broader downstream pytest suite runs locally. See the [validation commands](CONTRIBUTING.md#validation) for the two files that Data CI tests.

[Validation](.github/workflows/validate.yml) and [Fixture Compatibility](.github/workflows/fixture-compat.yml) accept Pester 5.0 or newer. Validation also selects Python 3.x and installs pre-commit and PSScriptAnalyzer without exact version pins. These jobs can use different versions from [local development](CONTRIBUTING.md#development-setup). Check the installed versions when results differ.

## Protected-File Adoption Decisions

The inventory covers the repository constitution, three root agent files, six scoped guides, decision process, stakeholder roster, workflow security contract, sync catalog and two instruction schemas. Each change needs its own authorized scope in the sync marker. No removals are proposed.

## Unresolved Settings

- [ ] Which branch protections and completed check names should be required? State `not yet asked`. The owner will review completed CI runs before configuring and verifying protections. Workflow files cannot establish enforcement.
- [ ] Should the owner re-enable the Fixture Compatibility workflow? State `not yet asked`. The workflow API reported inactivity suspension. Preserve its schedule in source and verify a successful run after reactivation.

## Resolution Evidence

The public reporting link sent anonymous visitors to sign-in with the intended return address. The signed-in maintainer view opened a draft advisory form. These checks did not test an external reporter’s submission or delivery. No report was sent.

Use the sync marker for file decisions and the repository settings above for observed state. Confirm each future settings change through GitHub or a maintainer.
