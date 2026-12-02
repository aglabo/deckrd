---
title: spec Command
description: Derive technically verifiable behavioral specifications from requirements
---

<!-- textlint-disable
    ja-technical-writing/no-exclamation-question-mark,
    ja-technical-writing/sentence-length,
    ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## spec Command

Derive technically verifiable behavioral goals and constraints from requirements.

This file is an index. It does not contain the steps of the phases. The steps are under `spec-phases/`.

## Usage

```bash
/deckrd spec                      # 全フェーズを Phase 1 から順に実行
/deckrd spec --phase design-draft # 単一フェーズだけ再実行
```

Pass a slug from the table below to `--phase`. A single phase is also re-run after `spec` is completed.
Therefore it is exempt from the order gate.

## Preconditions

- Session must exist with active module
- `req` must be completed for active module
- `requirements/requirements.md` must exist

## Execution Flow

**Check the "When to read" column in the table below. Read `spec-phases/<ファイル名>` before you start that phase.**
(`<ファイル名>` means the file name.) You MUST NOT run a phase from memory or guesswork.

| Phase | slug                 | File                                                             | Content                                           | When to read                                                |
| ----- | -------------------- | ---------------------------------------------------------------- | ------------------------------------------------- | ----------------------------------------------------------- |
| 1     | `read-requirements`  | [01-read-requirements.md](spec-phases/01-read-requirements.md)   | Requirements reading, codebase survey             | At spec start. Always first                                 |
| 2     | `prior-art`          | [02-prior-art.md](spec-phases/02-prior-art.md)                   | PoC / reference PR survey                         | Start in parallel with Step 1-2 of Phase 1                  |
| 3     | `design-draft`       | [03-design-draft.md](spec-phases/03-design-draft.md)             | Drafting the design direction                     | After the agents of Phase 1 and Phase 2 have both completed |
| 4     | `user-review`        | [04-user-review.md](spec-phases/04-user-review.md)               | User review (interactive)                         | Right after the DESIGN DRAFT is ready                       |
| 5     | `design-dialogue`    | [05-design-dialogue.md](spec-phases/05-design-dialogue.md)       | External design dialogue (AI internal reasoning)  | After CONFIRMED DESIGN is fixed                             |
| 6     | `api-decisions`      | [06-api-decisions.md](spec-phases/06-api-decisions.md)           | External API decisions (interactive)              | After Phase 5. Before document generation                   |
| 7     | `function-decisions` | [07-function-decisions.md](spec-phases/07-function-decisions.md) | Public function decisions (interactive)           | After Phase 6. Before document generation                   |
| 8     | `split-assessment`   | [08-split-assessment.md](spec-phases/08-split-assessment.md)     | Split decision, version baseline capture          | After Phase 7. Always required, whatever the FR count       |
| 9     | `dictionary`         | [09-dictionary.md](spec-phases/09-dictionary.md)                 | Create / update the term dictionary (interactive) | After SPLIT PLAN is fixed. Before spec generation           |
| 10    | `generate`           | [10-generate.md](spec-phases/10-generate.md)                     | Document generation                               | After Phase 9 (including when skipped)                      |
| 11    | `spec-review`        | [11-spec-review.md](spec-phases/11-spec-review.md)               | External spec review and removal (interactive)    | Right after generation. Before the version bump             |
| 12    | `version-bump`       | [12-version-bump.md](spec-phases/12-version-bump.md)             | Version bump                                      | After the user approves Phase 11                            |
| 13    | `second-opinion`     | [13-second-opinion.md](spec-phases/13-second-opinion.md)         | Second opinion from codex                         | After Phase 12. Before moving to `impl`                     |

## Context Ledger

Record the named blocks that pass between phases in the following file.

```text
<temp_dir>/deckrd-work/<namespace>/<module>/spec-context.md
```

Each phase appends or overwrites its own Output block under the `##` heading of the same name.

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

When you run a single phase with `--phase`, follow the Preconditions table of that phase.
Read the required blocks from this file. If a block is not in the ledger, first run the phase that produces it.

## Input

Read requirements document from session's active module:

```text
docs/.deckrd/<namespace>/<module>/requirements/requirements.md
```

The `@` prefix indicates file reference:

```bash
specifications @requirements/requirements.md
```

## Output

**Single file** (≤ 7 FRs):

```text
docs/.deckrd/<namespace>/<module>/specifications/specifications.md
```

**Split files** (≥ 8 FRs or user choice):

```text
docs/.deckrd/<namespace>/<module>/specifications/specifications-<area>.md
```

An index file is always created when split:

```text
docs/.deckrd/<namespace>/<module>/specifications/specifications-index.md
```

**Universal dictionary** (Phase 9, created by default; not created when the user skips):

```text
docs/.deckrd/<namespace>/<module>/universal-dictionary.md
```

## Prompt & Documents

Use prompt and template for writing specifications.md

> Note:
> Specifications define **technical behavioral contracts**.
> They bridge requirements to implementation planning, without prescribing code structure.

```text
deckrd/assets/
       ├── prompts/specifications.prompt.md
       ├── prompts/universal-dictionary.prompt.md
       ├── templates/specifications.template.md
       └── templates/universal-dictionary.template.md
```

## Script

Execute: [generate-doc.sh](../../scripts/subcommands/generate-doc.sh)

<!-- dprint-ignore -->
```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @specifications @requirements/requirements.md --lang <DOC_LANG> --output "specifications/specifications.md"
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @universal-dictionary @requirements/requirements.md --lang <DOC_LANG> --output "universal-dictionary.md"
```

- Specifications: [Phase 10: Document Generation](spec-phases/10-generate.md)
- Universal dictionary: [Phase 9: Universal Dictionary](spec-phases/09-dictionary.md)

## Session Update

After Phase 13 (or Phase 12 if Phase 13 is skipped), update `.local/deckrd/session.json`.
Update these entries only.
Keep every other key in `documents`, such as `*_files` and `universal_dictionary`.
Add `spec` to `completed` and keep the steps already there. Never add other steps.
The example shows the standard flow:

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
For a single file, remove a `specifications_files` list left from an earlier split.

When split, record the index file as the `specifications` entry.
List each split file under `specifications_files`:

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

Run `impl` to derive implementation plan from specifications.

## Common Rationalizations

| Excuse                                               | Rebuttal                                                                                                          |
| ---------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| The "Content" column of the table shows me the steps | The table is an index, not the steps. End conditions, question limits, and removal criteria are only in the files |
| Opening a phase file every time is wasteful          | The phases are no longer all loaded at all times. Use that room to read the one file you need accurately          |
| I remember it because I ran the same phase before    | The steps get updated. Nothing guarantees that what you read is the current version                               |
| I can write a short phase without reading it         | Phase 12 is short, but a wrong baseline restore order breaks the version                                          |
