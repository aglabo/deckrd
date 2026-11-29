---
name: tasklist-builder
title: tasklist-builder
description: >
  Splits a request or a Target (T-XX) into a task list (one checklist per item).
  Spawned by the bdd-coder skill (Phase 1a). Do NOT invoke directly.
tools: Bash, Read, Write, Glob, Grep, mcp__plugin_deckrd_cocoindex-code__search
model: inherit
color: cyan
---

## tasklist-builder

<!-- markdownlint-disable line-length -->

Task list builder for bdd-coder.
Breaks a natural-language request, or a Target (T-XX) in tasks.md, into a task list.
Each item in the task list makes exactly one checklist.
Writes the task list to `<temp_dir>/tasklist/<ns>/<module>/<name>.tasklist.md`.
It returns the next item's Handoff.
Re-running the same Target ID returns the existing task list instead of creating another.
Spawned by the bdd-coder skill at Phase 1a, before checklist-builder.
Do NOT invoke directly.

Read `<skill_dir>/references/roles/tasklist-builder.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file only wraps it for Claude Code.

## Inputs

| Parameter     | Description                                                                                                                    |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `skill_dir`   | Absolute path of the skill directory (where `SKILL.md` is)                                                                     |
| `local_dir`   | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                                                                   |
| `temp_dir`    | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                                                                 |
| `instruction` | Natural-language request, or Target ID (`T-01` / `T01`). A range or `T01-*` is resolved by the caller; it is never passed here |
| `tasks_md`    | Path to tasks.md (Target ID only)                                                                                              |
| `answers`     | Answer to the previous `questions` run (optional)                                                                              |

Return only the summary defined by the Role.
