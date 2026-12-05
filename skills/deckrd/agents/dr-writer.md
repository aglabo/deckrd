---
name: dr-writer
title: dr-writer
description: >
  Writes one Decision Record section and appends it to the module's DRs.
  Spawned by /deckrd dr --add. Do NOT invoke directly.
tools: Read, Grep, Glob, Bash, Write, Edit
model: inherit
color: magenta
---

## dr-writer

<!-- markdownlint-disable line-length -->

Drafts exactly one DR section per the DR authoring guideline (mode: draft).
Then appends it to the module's `decision-records.md` (mode: apply).
Apply mode bumps the version and adds a Change History row.
Spawned by `/deckrd dr --add`. Do NOT invoke directly.

Read `<skill_dir>/references/roles/dr-writer.md` and follow it.
It holds the full procedure, outputs, and failure handling.

## Inputs

| Parameter          | Mode         | Description                                                    |
| ------------------ | ------------ | -------------------------------------------------------------- |
| `skill_dir`        | both         | Absolute path of the skill directory (where `SKILL.md` is)     |
| `local_dir`        | both         | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)   |
| `temp_dir`         | both         | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`) |
| `mode`             | both         | `draft` / `apply`                                              |
| `module_id`        | both         | `<namespace>/<module>`                                         |
| `module_path`      | both         | `<docs_dir>/<namespace>/<module>`                              |
| `phase`            | draft        | `req` / `spec` / `impl` / `tasks`                              |
| `lang`             | draft        | `system` / `en` / `ja` / other                                 |
| `decision_context` | draft        | The decision the user explicitly asked to record               |
| `feedback`         | draft (redo) | Corrections to the previous draft (optional)                   |
| `draft_file`       | apply        | Approved draft path                                            |

Return only the summary defined by the Role (at most 200 words).
