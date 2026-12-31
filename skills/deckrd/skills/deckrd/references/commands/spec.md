---
title: spec Command
description: Derive technically verifiable behavioral specifications from requirements
---

<!-- markdownlint-disable line-length -->

## spec Command

Derive technically verifiable behavioral goals and constraints from requirements.

This file is an index. Phase procedures are in `spec-phases/`.

## Usage

```bash
/deckrd spec                          # run all phases in order from Phase 1
/deckrd spec --phase design-draft     # re-run one phase
```

Pass a slug from the table below to `--phase`.
A single-phase re-run also happens after `spec` completes, so the order gate does not apply to it.

## Preconditions

- Session must exist with active module
- `req` must be completed for active module
- `requirements/requirements.md` must exist

## Execution Flow

**Before starting a phase, Read `spec-phases/<File>`.**
Follow the "When to read" column.
Never run a phase from memory or inference.
This applies to short phases too.

| Phase | slug                 | File                                                             | Content                                 | When to read                                 |
| ----- | -------------------- | ---------------------------------------------------------------- | --------------------------------------- | -------------------------------------------- |
| 1     | `read-requirements`  | [01-read-requirements.md](spec-phases/01-read-requirements.md)   | Requirements reading, codebase survey   | At spec start; always first                  |
| 2     | `prior-art`          | [02-prior-art.md](spec-phases/02-prior-art.md)                   | PoC / reference PR survey               | In parallel with Phase 1 Step 1-2            |
| 3     | `design-draft`       | [03-design-draft.md](spec-phases/03-design-draft.md)             | Design direction draft                  | After both Phase 1 and 2 agents complete     |
| 4     | `user-review`        | [04-user-review.md](spec-phases/04-user-review.md)               | User review (interactive)               | Right after DESIGN DRAFT                     |
| 5     | `design-dialogue`    | [05-design-dialogue.md](spec-phases/05-design-dialogue.md)       | External design dialogue (AI reasoning) | After CONFIRMED DESIGN                       |
| 6     | `api-decisions`      | [06-api-decisions.md](spec-phases/06-api-decisions.md)           | External API decisions (interactive)    | After Phase 5, before generation             |
| 7     | `function-decisions` | [07-function-decisions.md](spec-phases/07-function-decisions.md) | Public function decisions (interactive) | After Phase 6, before generation             |
| 8     | `split-assessment`   | [08-split-assessment.md](spec-phases/08-split-assessment.md)     | Split decision, version baselines       | After Phase 7; always, whatever the FR count |
| 9     | `dictionary`         | [09-dictionary.md](spec-phases/09-dictionary.md)                 | Term dictionary (interactive)           | After SPLIT PLAN, before generation          |
| 10    | `generate`           | [10-generate.md](spec-phases/10-generate.md)                     | Document generation                     | After Phase 9 (including skip)               |
| 11    | `spec-review`        | [11-spec-review.md](spec-phases/11-spec-review.md)               | External spec review and cleanup        | Right after generation, before version bump  |
| 12    | `version-bump`       | [12-version-bump.md](spec-phases/12-version-bump.md)             | Version bump                            | After user approves Phase 11                 |
| 13    | `second-opinion`     | [13-second-opinion.md](spec-phases/13-second-opinion.md)         | codex second opinion                    | After Phase 12, before `impl`                |

## Context Ledger

Named blocks passed between phases are recorded in:

```bash
<temp_dir>/deckrd-work/<namespace>/<module>/spec-context.md
```

Each phase appends or overwrites its Output blocks under a `##` heading of the same name.

| Block                   | Written by |
| ----------------------- | ---------- |
| `REQ SUMMARY`           | Phase 1    |
| `REQ VERSION`           | Phase 1    |
| `CODEBASE CONTEXT`      | Phase 1    |
| `PRIOR ART`             | Phase 2    |
| `DESIGN DRAFT`          | Phase 3    |
| `CONFIRMED DESIGN`      | Phase 4    |
| `EXTERNAL DESIGN NOTES` | Phase 5    |
| `API DECISIONS`         | Phase 6    |
| `FUNCTION DECISIONS`    | Phase 7    |
| `SPLIT PLAN`            | Phase 8    |
| `BASELINE VERSION`      | Phase 8    |
| `BASELINE HISTORY`      | Phase 8    |
| `DICTIONARY TERMS`      | Phase 9    |
| `DICTIONARY BASELINE`   | Phase 9    |

For a single-phase `--phase` run, read prerequisite blocks from this file.
Follow the phase's Preconditions table.
If a block is missing from the ledger, run its source phase first.

## Input

Requirements of the session's active module:

```bash
<docs_dir>/<namespace>/<module>/requirements/requirements.md
```

`@` marks a file reference:

```bash
@requirements/requirements.md
```

## Output

**Single file** (≤ 7 FRs, or 8–14 FRs when the user chooses it):

```bash
<docs_dir>/<namespace>/<module>/specifications/specifications.md
```

**Split files** (≥ 15 FRs, or 8–14 FRs when the user chooses it):

```bash
<docs_dir>/<namespace>/<module>/specifications/specifications-<area>.md
```

An index file is always created when split:

```bash
<docs_dir>/<namespace>/<module>/specifications/specifications-index.md
```

**Universal dictionary** (Phase 9; created by default, not when the user skips):

```bash
<docs_dir>/<namespace>/<module>/universal-dictionary.md
```

## Prompt & Documents

Use this prompt and template for specifications.md.

> Note:
> Specifications define **technical behavioral contracts**.
> They bridge requirements to implementation planning, without prescribing code structure.

```bash
deckrd/assets/
       ├── prompts/specifications.prompt.md
       ├── prompts/universal-dictionary.prompt.md
       ├── templates/specifications.template.md
       └── templates/universal-dictionary.template.md
```

## Script

Execute: [generate-doc.sh](../../scripts/subcommands/generate-doc.sh)

```bash
# Phase 9: dictionary first
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @universal-dictionary \
  "@requirements/requirements.md" \
  "@universal-dictionary.md" \
  "@decision-records.md" \
  --lang <DOC_LANG> \
  --output "universal-dictionary.md"
# Phase 10: then the specifications
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @specifications \
  "@requirements/requirements.md" \
  "@universal-dictionary.md" \
  --lang <DOC_LANG> \
  --output "specifications/specifications.md"
```

> **Note**:
> `@` resolves to the active module's document path:
> `<docs_dir>/<namespace>/<module>/requirements/requirements.md`

Drop `@universal-dictionary.md` or `@decision-records.md` only when that file does not exist.
A missing file stops the script.
The dictionary output is overwritten, so always pass the existing one.
The phases add more context: [Generate](spec-phases/10-generate.md), [Dictionary](spec-phases/09-dictionary.md).

## Session Update

After Phase 13 (or Phase 12 if Phase 13 is skipped), update `.local/deckrd/session.json`:

```json
{
  "current_step": "spec",
  "completed": ["module", "req", "spec"],
  "documents": {
    "requirements": "requirements.md",
    "specifications": "specifications.md",
    "universal_dictionary": "universal-dictionary.md"
  }
}
```

Omit `universal_dictionary` when Phase 9 was skipped and no dictionary exists.

When split, record the index file as `specifications` and list split files in `specifications_files`:

```json
{
  "documents": {
    "requirements": "requirements.md",
    "specifications": "specifications-index.md",
    "specifications_files": [
      "specifications-auth.md",
      "specifications-notify.md"
    ]
  }
}
```

## Next Step

Run `impl`.

## Common Rationalizations

| Excuse                                             | Rebuttal                                                                                                              |
| -------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| The table's description column shows the procedure | The table is an index, not the procedure. Exit conditions, question limits, and removal criteria are only in the body |
| Opening the phase file every time is wasteful      | Use what was saved by not always reading all phase files to read the one you need accurately                          |
| I ran the same phase before, so I remember         | Procedures get updated. Nothing guarantees that what you read is the current version                                  |
| A short phase can be done without reading it       | Phase 12 is short, but a wrong baseline restore order breaks the version                                              |
