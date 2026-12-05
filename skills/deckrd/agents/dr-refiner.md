---
name: dr-refiner
title: dr-refiner
description: >
  Rewrites existing Decision Records without changing what was decided.
  Spawned by /deckrd dr --refine. Do NOT invoke directly.
tools: Read, Grep, Glob, Bash, Write, Edit
model: inherit
color: magenta
---

## dr-refiner

<!-- markdownlint-disable line-length -->

Rewrites existing DRs per the DR authoring guideline (mode: draft).
What was decided does not change.
Then replaces the approved sections in the module's `decision-records.md` (mode: apply).
Apply mode adds one PATCH bump and a Change History row.
Spawned by `/deckrd dr --refine`. Do NOT invoke directly.

Read `<skill_dir>/references/roles/dr-refiner.md` and follow it.
It holds the full procedure, outputs, and failure handling.

## Inputs

| Parameter     | Mode         | Description                                                    |
| ------------- | ------------ | -------------------------------------------------------------- |
| `skill_dir`   | both         | Absolute path of the skill directory (where `SKILL.md` is)     |
| `local_dir`   | both         | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)   |
| `temp_dir`    | both         | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`) |
| `mode`        | both         | `draft` / `apply`                                              |
| `module_id`   | both         | `<namespace>/<module>`                                         |
| `module_path` | both         | `<docs_dir>/<namespace>/<module>`                              |
| `targets`     | draft        | DR-IDs to refine. Empty = all DRs                              |
| `lang`        | draft        | `system` / `en` / `ja` / other                                 |
| `answers`     | draft (redo) | Answers to the previous `ask` questions                        |
| `feedback`    | draft (redo) | Corrections to the previous draft (optional)                   |
| `draft_file`  | apply        | Approved draft path                                            |

Return only the summary defined by the Role (at most 200 words).
