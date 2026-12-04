from __future__ import annotations

import json
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Any

REQUIRED_SENTENCE_FIELDS = frozenset({"category", "sentence", "translation"})
OPTIONAL_SENTENCE_FIELDS = frozenset({"usage"})
SENTENCE_FIELDS = REQUIRED_SENTENCE_FIELDS | OPTIONAL_SENTENCE_FIELDS
CATEGORY_CODE_PATTERN = re.compile(r"^[a-z0-9]+(?:_[a-z0-9]+)*$")


@dataclass(frozen=True)
class ValidationIssue:
    source: Path
    message: str
    sentence_index: int | None = None

    def render(self) -> str:
        if self.sentence_index is None:
            return f"{self.source}: {self.message}"
        return f"{self.source}: sentences[{self.sentence_index}]: {self.message}"


class ContentValidationError(Exception):
    def __init__(self, issues: list[ValidationIssue]) -> None:
        self.issues = tuple(issues)
        super().__init__("\n".join(issue.render() for issue in self.issues))


@dataclass(frozen=True)
class ValidationResult:
    source_file_count: int
    sentence_count: int


def discover_source_files(source_directory: Path) -> tuple[Path, ...]:
    if not source_directory.exists():
        return ()
    return tuple(sorted(source_directory.glob("*.json")))


def validate_source_directory(source_directory: Path) -> ValidationResult:
    source_files = discover_source_files(source_directory)
    issues: list[ValidationIssue] = []
    sentence_count = 0

    for source_file in source_files:
        sentence_count += _validate_source_file(source_file, issues)

    if issues:
        raise ContentValidationError(issues)

    return ValidationResult(
        source_file_count=len(source_files),
        sentence_count=sentence_count,
    )


def _validate_source_file(source_file: Path, issues: list[ValidationIssue]) -> int:
    try:
        decoded = json.loads(source_file.read_text(encoding="utf-8"))
    except json.JSONDecodeError as error:
        issues.append(
            ValidationIssue(
                source=source_file,
                message=(
                    f"invalid JSON at line {error.lineno}, "
                    f"column {error.colno}: {error.msg}"
                ),
            )
        )
        return 0

    if not isinstance(decoded, dict):
        issues.append(ValidationIssue(source_file, "root value must be an object"))
        return 0

    _validate_root_fields(source_file, decoded, issues)
    sentences = decoded.get("sentences")
    if not isinstance(sentences, list) or not sentences:
        issues.append(
            ValidationIssue(source_file, 'field "sentences" must be a nonempty array')
        )
        return 0

    for index, sentence in enumerate(sentences):
        _validate_sentence(source_file, index, sentence, issues)

    return len(sentences)


def _validate_root_fields(
    source_file: Path,
    decoded: dict[str, Any],
    issues: list[ValidationIssue],
) -> None:
    unknown_fields = sorted(set(decoded) - {"sentences"})
    for field in unknown_fields:
        issues.append(ValidationIssue(source_file, f'unknown field "{field}"'))


def _validate_sentence(
    source_file: Path,
    sentence_index: int,
    sentence: Any,
    issues: list[ValidationIssue],
) -> None:
    if not isinstance(sentence, dict):
        issues.append(
            ValidationIssue(
                source_file,
                "sentence must be an object",
                sentence_index,
            )
        )
        return

    unknown_fields = sorted(set(sentence) - SENTENCE_FIELDS)
    for field in unknown_fields:
        issues.append(
            ValidationIssue(
                source_file,
                f'unknown field "{field}"',
                sentence_index,
            )
        )

    for field in sorted(REQUIRED_SENTENCE_FIELDS):
        if not _is_nonempty_string(sentence.get(field)):
            issues.append(
                ValidationIssue(
                    source_file,
                    f'required field "{field}" must be a nonempty string',
                    sentence_index,
                )
            )

    category = sentence.get("category")
    if _is_nonempty_string(category) and not is_valid_category_code(category):
        issues.append(
            ValidationIssue(
                source_file,
                'field "category" must be a lowercase snake_case code',
                sentence_index,
            )
        )

    if "usage" in sentence and not _is_nonempty_string(sentence["usage"]):
        issues.append(
            ValidationIssue(
                source_file,
                'optional field "usage" must be a nonempty string when provided',
                sentence_index,
            )
        )


def _is_nonempty_string(value: Any) -> bool:
    return isinstance(value, str) and bool(value.strip())


def is_valid_category_code(value: str) -> bool:
    return CATEGORY_CODE_PATTERN.fullmatch(value) is not None
