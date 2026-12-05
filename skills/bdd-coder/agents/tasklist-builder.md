---
name: tasklist-builder
title: tasklist-builder
description: >
  Decomposes a natural-language request, or breaks id-manager output (`resolve` or `assign`)
  into a task list (one checklist per item).
  Spawned by the bdd-coder skill or `/deckrd tasks`. Do NOT invoke directly.
tools: Bash, Read, Write, Glob, Grep, mcp__plugin_deckrd_cocoindex-code__search
model: inherit
color: cyan
---

## tasklist-builder

<!-- markdownlint-disable line-length -->

Task list builder for bdd-coder.
Decomposes a natural-language request (`instruction`), or breaks id-manager output into a task list.
For a task list, `tasks` is the `resolve` output or the `assign` output.
A `resolve` output may hold Scenarios or a single Case. An `assign` output is for a natural-language request.
Spawned by the bdd-coder skill (at Phase 1a, before checklist-builder) or by `/deckrd tasks`.
Do NOT invoke directly.

Read `<skill_dir>/references/roles/tasklist-builder.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file only wraps it for Claude Code.

When the caller passes no `skill_dir`, use `${CLAUDE_PLUGIN_ROOT}/skills/bdd-coder`. A passed value wins.

## Inputs

| Parameter     | Description                                                                                |
| ------------- | ------------------------------------------------------------------------------------------ |
| `skill_dir`   | Absolute path of the skill directory (where `SKILL.md` is). Optional                       |
| `local_dir`   | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                               |
| `temp_dir`    | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                             |
| `tasks`       | The output of id-manager `resolve` (whole or partial), or of `assign` for natural language |
| `instruction` | The natural-language request, for `decompose`. Never given together with `tasks`           |
| `answers`     | Every question already asked with its answer, and earlier context the request relies on    |
| `tasks_md`    | Path to `tasks.md`. Required with `resolve` output                                         |

Return only the output that the Role defines for the operation.
That is its summary. For `decompose`, it is the questions or the hierarchy.
