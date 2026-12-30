<!-- markdownlint-disable MD013 -->
# ProStateKit Template Sync Review

## Metadata

- **Status:** Active
- **Owner:** Repository Maintainers
- **Last Updated:** 2026-12-30
- **Scope:** Project workflow, validation tool, and dependency coverage in template sync reviews.
- **Related:** [Template Update Procedure](../../TEMPLATE_UPDATE_PROCEDURE.md), [Contributing](../../CONTRIBUTING.md), [Workflow Security](../workflow-security.md), [Packaging](../packaging.md)

Use this checklist alongside the [template candidate review](../../TEMPLATE_UPDATE_PROCEDURE.md#step-7-review-each-candidate-file) and [module validation](../../TEMPLATE_UPDATE_PROCEDURE.md#step-12-validate-by-adopted-module). Include the results in the [sync summary](../../TEMPLATE_UPDATE_PROCEDURE.md#step-14-finalize-the-sync).

## Check Project Consumers

- [ ] Record the ProStateKit revision, upstream comparison revisions, and selected modules from the [sync marker](../../.template-sync/marker.yml). List the workflow controls, tool settings, and dependencies that changed.
- [ ] Trace each changed setting to its project consumers. Include local-only paths and the portions of merged files that ProStateKit preserves. Use the [manifest](../../.template-sync/manifest.yml) and marker to explain ownership, then read each consumer's effective setting.
- [ ] Compare applicable action pins, checkout settings, permissions, runner and tool selections, installation commands, and test invocations. Compare the purpose of a project dependency with its template counterpart before deciding whether an upstream change applies.
- [ ] Separate packages copied into the endpoint bundle from build or development dependencies. Check the lockfile, which scripts import each package, and what [Build-Bundle.ps1](../../src/tools/Build-Bundle.ps1) copies. Record advisory results for each scope separately. Mark an advisory check that could not run or obtain data as unavailable, with the reason.
- [ ] For each affected workflow, record the event, branch and path filters, job and step conditions, and matrix entries. Use these to list the jobs expected to run. Check the native run for the reviewed commit and event and record what actually ran, skipped, or had no run. Include suites or steps that a successful workflow filtered out. [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [ ] For each applicable difference, record the source and project evidence, the native check result when available, and the disposition. Record the repair or alignment, the approved exception and its authority, or the tracked follow-up and its release condition. Keep pending, failed, skipped, and unavailable evidence visible.
- [ ] Keep this comparison read-only. Use the existing [protected-file process](../../TEMPLATE_UPDATE_PROCEDURE.md#step-9-handle-protected-files) for any proposed repair that needs approval. Put any repair to a local workflow in authorized scope before editing it.

Start with these consumers when forming the review list. Follow any additional dependency or workflow caller found in the reviewed range.

| Area | ProStateKit consumers to inspect |
| --- | --- |
| Shared workflow controls | [Workflow Security](../../.github/workflows/workflow-security.yml), [Pre-commit CI](../../.github/workflows/precommit-ci.yml), [Data CI](../../.github/workflows/data-ci.yml), and [PowerShell CI](../../.github/workflows/powershell-ci.yml). Compare each changed control with the project workflow below that uses it. |
| Project workflow controls | [Validate](../../.github/workflows/validate.yml), [Fixture Compatibility](../../.github/workflows/fixture-compat.yml), [Build Bundle](../../.github/workflows/build-bundle.yml), and the [manual Release guard](../../.github/workflows/release.yml). Inspect each job and its checkout or other relevant steps. |
| Validation tools | [Local validation](../../tools/Invoke-Validation.ps1), the [pre-commit requirements](../../requirements-pre-commit.txt), [pre-commit hooks](../../.pre-commit-config.yaml), [Downstream pytest](../../.github/workflows/downstream-pytest.yml), and the project and shared workflow jobs that invoke them. |
| Dependencies | [Package manifest](../../package.json), [lockfile](../../package-lock.json), [bundle builder](../../src/tools/Build-Bundle.ps1), and [runtime distribution](../runtime-distribution.md). The build copies the YAML parser and its runtime dependency into the bundle. Compare such packages separately from development tools. |

Use one entry per affected consumer in the summary. Give the project path and job or step, the upstream and project values, applicable event and scope, evidence link, and disposition. For a local-only consumer, identify the shared control or dependency role that made it relevant to the review.

## Worked Example

This replay compares the [PR #22 merge](https://github.com/franklesniak/ProStateKit/commit/d7d4ede7f95ed53ce9675d2980915a2faf0cfe48) with [main after PR #49](https://github.com/franklesniak/ProStateKit/commit/cb5372e26f801502536625a9fa9b24b64a3009bbf). The native PR runs are separate evidence for the commits and events they tested.

| Area | At PR #22 | Later disposition and evidence |
| --- | --- | --- |
| Action pins and checkout | Validate used `@v6` references for checkout, Node, and Python setup. Fixture Compatibility used `@v6` for checkout and Node setup. The shared Pre-commit CI used full v7 action pins and disabled credential persistence. The historical [Validate run](https://github.com/franklesniak/ProStateKit/actions/runs/52471261110) passed with the older settings. | Validate and Fixture Compatibility now use full action pins. The project checkout controls were hardened in [PR #25](https://github.com/franklesniak/ProStateKit/pull/25). |
| Workflow security coverage | The [Workflow Security run](https://github.com/franklesniak/ProStateKit/actions/runs/52471261031) passed under the then-current downstream contract scope. | [Issue #29](https://github.com/franklesniak/ProStateKit/issues/29) is closed. Downstream CI now runs strict validation, and the four project jobs have explicit permissions. The source-only watcher remains scoped to the upstream repository. |
| Tool installation | Validate selected Python `3.x` and installed unpinned pre-commit. Validate and Fixture Compatibility installed Pester with a minimum of 5.0. | [Issue #30](https://github.com/franklesniak/ProStateKit/issues/30) is closed. Validate selects Python 3.14 and verifies the pinned pre-commit runner. Both project jobs use verified Pester 6.2.0. See the later [Validate run](https://github.com/franklesniak/ProStateKit/actions/runs/52827929299). |
| PR test coverage | Data CI covered two named pytest suites. The historical PR run list had no retained downstream pytest job. Build Bundle ran its [bundle guard](https://github.com/franklesniak/ProStateKit/actions/runs/52471261128). The run list did not show Fixture Compatibility for that head. | [Issue #31](https://github.com/franklesniak/ProStateKit/issues/31) is closed. The [Downstream pytest run](https://github.com/franklesniak/ProStateKit/actions/runs/52827929257) ran the retained suite on PR #49. Build Bundle and Fixture Compatibility did not match that PR's documentation and marker changes. Release remained manual. |
| Dependency role | The lockfile covered both the runtime YAML parser and development tooling such as `glob`. | [PR #25](https://github.com/franklesniak/ProStateKit/pull/25) updated the bundled `js-yaml` parser and recorded production-only audit evidence. [PR #23](https://github.com/franklesniak/ProStateKit/pull/23) updated the development dependency `glob`. Runtime pinning and release readiness remain tracked in [issue #6](https://github.com/franklesniak/ProStateKit/issues/6). |

The current main push ran Validate, Pre-commit CI, Data CI, Workflow Security, PowerShell CI, Check Placeholders, and Markdown and Toolchain Checks. The [PowerShell run](https://github.com/franklesniak/ProStateKit/actions/runs/52830699752) ran the analyzer and Pester on Windows, Ubuntu, and macOS. Downstream pytest ran on the PR event.

For runtime or fixture changes, reevaluate the path filters and inspect the resulting jobs. The PR #49 evidence applies to its documentation and marker paths.
