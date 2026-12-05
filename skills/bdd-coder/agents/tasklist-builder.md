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

Either decompose a natural-language request (`instruction`), or break `tasks` into a task list.
`tasks` is id-manager output. It is either `resolve` output (Scenarios or a single Case).
Or it is `assign` output (natural-language request).
Spawned by the bdd-coder skill (Phase 1a, before checklist-builder) or `/deckrd tasks`. Do NOT invoke directly.

Read `<skill_dir>/references/roles/tasklist-builder.md` and follow it. It holds the procedure, inputs, outputs, and failure handling. `skill_dir`, `local_dir`, `temp_dir`: see Inputs.

Without a passed `skill_dir`, use `${CLAUDE_PLUGIN_ROOT}/skills/bdd-coder`. A passed value wins.

## Inputs

| Parameter     | Description                                                                             |
| ------------- | --------------------------------------------------------------------------------------- |
| `skill_dir`   | Skill directory (has `SKILL.md`), absolute. Optional                                    |
| `local_dir`   | `DECKRD_LOCAL_DATA`, absolute                                                           |
| `temp_dir`    | `DECKRD_LOCAL_TEMP`, absolute                                                           |
| `tasks`       | id-manager `resolve` output (whole or partial), or `assign` output for natural language |
| `instruction` | Natural-language request, for `decompose`. Never given with `tasks`                     |
| `answers`     | Every question already asked with its answer, and earlier context the request relies on |
| `tasks_md`    | Path to `tasks.md`. Required with `resolve` output                                      |

Return only the output the Role defines for the operation.
That is its summary. For `decompose`, it is the questions or the hierarchy.
