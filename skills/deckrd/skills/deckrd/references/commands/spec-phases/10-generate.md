---
title: "spec Phase 10: Document Generation"
description: Generate each specification file from the accumulated phase context
---

<!-- textlint-disable
    ja-technical-writing/no-exclamation-question-mark,
    ja-technical-writing/sentence-length,
    ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## Phase 10: Document Generation

## Standalone Invocation

```bash
/deckrd spec --phase generate
```

## Preconditions

| Required input                | Produced by | If missing                                                               |
| ----------------------------- | ----------- | ------------------------------------------------------------------------ |
| All blocks listed under Steps | Phase 1-9   | Read from the Context Ledger. If missing, run the phase that produces it |

## Steps

Build the combined prompt context from all prior phases and the module documents.
The script takes only one context argument, so pass the context on stdin (see the command below).

Omit `UNIVERSAL DICTIONARY` only when `universal-dictionary.md` does not exist
(Phase 9 was skipped and no dictionary was created before). When it exists, the
generated file MUST cite terms by UD-ID, fill `1.3 Terminology`, and set the
frontmatter `dictionary` to `universal-dictionary.md v<dictionary version>`.
Without a dictionary, delete the `dictionary` line and section 1.3.

In the generated file, `based-on` MUST read `requirements.md v<REQ VERSION>` —
replace the `{{REQ_VERSION}}` placeholder. Never leave it literal.

`<namespace>/<module>` must be the active module of the session.
Both the input and the output resolve from it.
Read every document before the pipeline starts.
A missing file then stops the run before any overwrite.

For **each file** in SPLIT PLAN, execute:

<!-- dprint-ignore -->
```bash
DOCS="<DECKRD_SKILL_DIR>/scripts/subcommands/module-docs.sh"
DICT="$(bash "$DOCS" universal-dictionary)" || exit 1
DRS="$(bash "$DOCS" decision-records)" || exit 1
REQ_DOC="$(bash "$DOCS" requirements)" || exit 1
{
  cat <<'DECKRD_CONTEXT'
REQ SUMMARY:
<Phase 1>
REQ VERSION:
<Phase 1>
CODEBASE CONTEXT:
<Phase 1>
PRIOR ART:
<Phase 2>
CONFIRMED DESIGN:
<Phase 4>
EXTERNAL DESIGN NOTES:
<Phase 5>
API DECISIONS:
<Phase 6>
FUNCTION DECISIONS:
<Phase 7>
SPLIT PLAN:
<Phase 8>
FR SCOPE:
<FRs of this file, only when split>
DICTIONARY TERMS:
<Phase 9>
DECKRD_CONTEXT
  if [[ -n $DICT ]]; then printf 'UNIVERSAL DICTIONARY:\n%s\n' "$DICT"; fi
  if [[ -n $DRS ]]; then printf 'DECISION RECORDS:\n%s\n' "$DRS"; fi
  printf 'REQUIREMENTS:\n%s\n' "$REQ_DOC"
} |
  bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @specifications \
    --lang <DOC_LANG> \
    --output "specifications/<filename>"
```

This gives the AI the actual codebase and the confirmed design decisions.

## Output

Specification files written under `specifications/` per SPLIT PLAN.

## Next Phase

[Phase 11: External Spec Review & Cleanup](11-spec-review.md)
