"""Keep the workflow security instruction tied to a real local definition."""

from __future__ import annotations

import ast
import re
from pathlib import Path

import yaml

from tests._pytest_compat import pytest


ROOT = Path(__file__).resolve().parents[1]
INSTRUCTIONS = Path(".github/copilot-instructions.md")
GUIDE = Path("docs/workflow-security.md")
SYNC_MARKER = Path(".template-sync/marker.yml")
VALIDATOR = Path(".github/scripts/validate_workflow_security.py")
REFERENCE = re.compile(
    r"with `([A-Za-z_]\w*)` as described in the \[workflow security guide\]\(([^()\s]+)\)"
)
UPSTREAM_GUIDE_PATH = (
    r"/blob/(?:HEAD|[0-9a-f]{40})/docs/workflow-security\.md#updates-and-removal"
)


def read_regular_file(path: Path) -> str:
    assert path.is_file() and path.resolve() == path, f"Expected a regular, unlinked file: {path}"
    return path.read_text(encoding="utf-8")


def assert_workflow_guide_reference(instructions: Path, validator: Path) -> None:
    """Resolve the explicit function reference without importing the validator."""
    references = REFERENCE.findall(read_regular_file(instructions))
    assert len(references) == 1, "Expected one function reference to the workflow security guide"
    function, guide_url = references[0]
    marker = yaml.safe_load(read_regular_file(ROOT / SYNC_MARKER))
    source_repository = marker["template_sync"]["source_repo"].removesuffix(".git")
    expected_link = re.escape(source_repository) + UPSTREAM_GUIDE_PATH
    assert re.fullmatch(expected_link, guide_url), f"Unexpected upstream workflow security guide: {guide_url}"
    module = ast.parse(read_regular_file(validator), filename=str(validator))
    definitions = {
        node.name for node in module.body if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))
    }
    assert function in definitions, f"{function} is missing a top-level definition in {validator.name}"


def test_workflow_security_instruction_references_retained_validator() -> None:
    guide = read_regular_file(ROOT / GUIDE)
    assert f"[validator](../{VALIDATOR.as_posix()})" in guide
    assert_workflow_guide_reference(ROOT / INSTRUCTIONS, ROOT / VALIDATOR)


def test_workflow_security_instruction_rejects_a_stale_symbol(tmp_path: Path) -> None:
    instructions = tmp_path / INSTRUCTIONS.name
    original = read_regular_file(ROOT / INSTRUCTIONS)
    stale, replacements = REFERENCE.subn(
        lambda match: match.group(0).replace(f"`{match.group(1)}`", "`missing_workflow_description`", 1),
        original,
    )
    assert replacements == 1
    instructions.write_text(stale, encoding="utf-8")

    validator = ROOT / VALIDATOR
    assert validator.is_file()
    with pytest.raises(AssertionError, match="missing_workflow_description"):
        assert_workflow_guide_reference(instructions, validator)
