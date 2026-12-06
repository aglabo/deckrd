---
title: "spec Phase 10: Document Generation"
description: Generate each specification file from the accumulated phase context
---

<!-- markdownlint-disable line-length -->

## Phase 10: Document Generation

## Standalone Invocation

```bash
/deckrd spec --phase generate
```

## Preconditions

| Input            | Source    | If missing                                    |
| ---------------- | --------- | --------------------------------------------- |
| All blocks below | Phase 1-9 | Read from Context Ledger; else run that phase |

## Steps

Combined prompt context:

```text
REQ SUMMARY:          <Phase 1>
REQ VERSION:          <Phase 1>
CODEBASE CONTEXT:     <Phase 1>
PRIOR ART:            <Phase 2>
CONFIRMED DESIGN:     <Phase 4>
EXTERNAL DESIGN NOTES:<Phase 5>
API DECISIONS:        <Phase 6>
FUNCTION DECISIONS:   <Phase 7>
SPLIT PLAN:           <Phase 8>
DICTIONARY TERMS:     <Phase 9>
UNIVERSAL DICTIONARY: @universal-dictionary.md
REQUIREMENTS:         @requirements/requirements.md
```

Omit `UNIVERSAL DICTIONARY` only when `universal-dictionary.md` does not exist.
That is, Phase 9 was skipped.
Also, no dictionary was created before.
When it exists, the generated file MUST cite terms by UD-ID.
It MUST fill `1.3 Terminology`.
It MUST set frontmatter `dictionary` to `universal-dictionary.md v<dictionary version>`.
Without one, delete the `dictionary` line and section 1.3.

In the generated file, `based-on` MUST read `requirements.md v<REQ VERSION>`.
Replace the `{{REQ_VERSION}}` placeholder; never leave it literal.

For **each file** in SPLIT PLAN, execute:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @specifications \
  "@requirements/requirements.md" \
  "@universal-dictionary.md" \
  - \
  --lang <DOC_LANG> \
  --output "specifications/<filename>" <<'DECKRD_CONTEXT'
<accumulated context: every other field of the block above>
DECKRD_CONTEXT
```

Pass all accumulated context, so the spec reflects the real codebase and confirmed decisions.
Pass the free-text context on stdin with `-` and a quoted heredoc (`<<'DECKRD_CONTEXT'`).
Never put it inside a double-quoted argument: the shell would run any backticks or `$(...)` in it.
Close the heredoc on a line holding only `DECKRD_CONTEXT`; write nothing else on that line.
Drop `@universal-dictionary.md` when the file does not exist.

## Output

Specification files written under `specifications/` per SPLIT PLAN.

## Next Phase

[Phase 11: External Spec Review & Cleanup](11-spec-review.md)
