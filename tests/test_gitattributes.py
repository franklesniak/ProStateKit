"""Check the local attribute policy alongside the generated-profile materialization tests."""

from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
TEXT_PATHS = (
    "README.md",
    ".cursor/rules/repository-instructions.mdc",
    "templates/powershell/Example.Tests.ps1",
    ".github/linting/PSScriptAnalyzerSettings.psd1",
    "src/example/module.psm1",
    "package.json",
    ".markdownlint.jsonc",
    "pyproject.toml",
    ".github/scripts/lint-nested-markdown.js",
    ".remarkrc.mjs",
    "src/prostatekit/example.py",
    ".github/workflows/precommit-ci.yml",
    ".claude/hooks/session-start.sh",
    ".gitattributes",
    "nested/.gitattributes",
    ".github/CODEOWNERS",
    "CODEOWNERS",
    "docs/CODEOWNERS",
    "nested/CODEOWNERS",
    ".gitignore",
    ".remarkignore",
    ".dockerignore",
    "nested/.gitignore",
    ".tflint.hcl",
    ".github/workflows/downstream-pytest.yml",
    ".github/scripts/validate_workflow_security.py",
    "src/runner/Runner.ps1",
    "LICENSE",
    "templates/terraform/Example.tftest.hcl",
    "main.tf",
    "terraform.tfvars",
    "example.tftpl",
    "backend.tfbackend",
    "pytest.ini",
    "tests/PowerShell/read-guardrail-yaml.cjs",
    "tests/fixtures/expected",
    "evidence/sample/compliant-detect/summary.txt",
    "evidence/sample/noncompliant-detect/summary.txt",
    "evidence/sample/parse-failure/dsc.raw.txt",
    "evidence/sample/parse-failure/summary.txt",
    "evidence/sample/partial-failure/summary.txt",
    "evidence/sample/successful-remediate/summary.txt",
    "requirements-pre-commit.txt",
)
BINARY_PATHS = (
    "tests/fixtures/screenshot.png",
    "tests/snapshots/archive.zip",
    "testdata/fixture.ttf",
)
UNPINNED_PATHS = (
    "nested/LICENSE",
    "nested/evidence/sample/parse-failure/dsc.raw.txt",
    "nested/pytest.ini",
    "nested/tests/PowerShell/read-guardrail-yaml.cjs",
    "settings.ini",
    "tests/PowerShell/helper.cjs",
)


def test_repository_git_attributes(tmp_path: Path) -> None:
    """Check LF pins, root anchoring and binary precedence with Git itself."""
    environment = {
        key: value for key, value in os.environ.items() if not key.upper().startswith("GIT_")
    }
    environment.update(
        GIT_ATTR_NOSYSTEM="1",
        GIT_CONFIG_NOSYSTEM="1",
        GIT_CONFIG_GLOBAL=os.devnull,
    )
    subprocess.run(
        ["git", "init", "--quiet", "--template="],
        cwd=tmp_path,
        env=environment,
        check=True,
        capture_output=True,
        timeout=30,
    )
    tracked = subprocess.run(
        ["git", "ls-files", "-z", "--", ":(glob)**/.gitattributes"],
        cwd=ROOT,
        env=environment,
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
        timeout=30,
    )
    paths = tracked.stdout.removesuffix("\0").split("\0")
    assert ".gitattributes" in paths, "Expected a tracked root .gitattributes"
    for path in paths:
        source = ROOT / path
        assert source.is_relative_to(ROOT) and source.resolve() == source and source.is_file(), path
        destination = tmp_path / source.relative_to(ROOT)
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, destination)
    empty_global_attributes = tmp_path / "empty-global-attributes"
    empty_global_attributes.touch()
    result = subprocess.run(
        [
            "git",
            "-c",
            f"core.attributesFile={empty_global_attributes}",
            "check-attr",
            "-z",
            "text",
            "eol",
            "diff",
            "merge",
            "filter",
            "--",
            *TEXT_PATHS,
            *BINARY_PATHS,
            *UNPINNED_PATHS,
        ],
        cwd=tmp_path,
        env=environment,
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
        timeout=30,
    )
    fields = result.stdout.split("\0")
    assert fields[-1] == ""
    attributes = {
        (path, name): value
        for path, name, value in zip(fields[0:-1:3], fields[1::3], fields[2::3], strict=True)
    }

    for path in TEXT_PATHS:
        assert attributes[path, "text"] == "set", path
        assert attributes[path, "eol"] == "lf", path
    for path in BINARY_PATHS:
        assert attributes[path, "text"] == "unset", path
        assert attributes[path, "diff"] == "unset", path
        assert attributes[path, "merge"] == "unset", path
        assert attributes[path, "filter"] == "unspecified", path
    for path in UNPINNED_PATHS:
        assert attributes[path, "eol"] == "unspecified", path
