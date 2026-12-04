# Content Builder

The independent content builder validates flat English-only authoring JSON under `assets/content/` and prepares schema version 2 category-first output.

## Validation and build

```bash
uv run --frozen python -m content_builder
```

Use `--source-directory` to validate another flat source directory during development or testing. The source directory may contain zero JSON files. Invalid content reports source files and zero-based sentence positions.

## Authoring contract

Each JSON source file is an object with exactly one field, `sentences`, which must be a nonempty array. Each sentence contains required nonempty string fields:

- `category`
- `sentence`
- `translation`

`usage` is optional and must be a nonempty string when supplied. Unknown fields, including obsolete `language`, are rejected. Sentence IDs are not required.

Category codes use lowercase snake_case. Display titles are generated from codes and are not authored fields. English content is authored through Codex; the builder performs no automatic language detection and uses no external service.

## Duplicate handling

Duplicate candidates use deterministic NFC Unicode normalization, case folding and collapsed whitespace on the original sentence. Display text and meaningful diacritics are preserved. Compatible duplicates merge into one sentence and retain distinct nonempty usage values. Translation or category disagreement is reported as a conflict with both source locations.

## Generated contract

The builder emits schema version 2 at `web/generated/catalog.json` and under `web/generated/sentences/`. The catalog is category-first, packages contain at most 500 sentences, and package checksums are SHA-256 values over deterministic UTF-8 JSON. No generated contract contains `language`.

Preparation uses source fingerprints and provenance outside published output. Missing or incompatible state triggers a full build. Output is staged and replaced only after successful validation; full and incremental builds from identical sources must be equivalent.
