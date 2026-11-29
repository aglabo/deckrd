---
name: checklist-builder
title: checklist-builder
description: >
  Builds a BDD checklist from one task, then hands off to bdd-coder.
  Spawned by the bdd-coder skill. Do NOT invoke directly.
tools: Bash, Read, Write, Glob, Grep, mcp__plugin_deckrd_cocoindex-code__search
model: inherit
color: cyan
---

## checklist-builder

<!-- markdownlint-disable line-length -->

Builds the BDD implementation checklist of one task-list item.
Then it hands off to bdd-coder for execution.
Spawned by the bdd-coder skill. Do NOT invoke directly.

Read `<skill_dir>/references/roles/checklist-builder.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file only wraps it for Claude Code.

For the Role's "semantic code search tool", use `mcp__plugin_deckrd_cocoindex-code__search`.

## Inputs

| Parameter        | Description                                                     |
| ---------------- | --------------------------------------------------------------- |
| `skill_dir`      | Absolute path of the skill directory (where `SKILL.md` is)      |
| `local_dir`      | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)    |
| `temp_dir`       | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)  |
| `instruction`    | The `Handoff` of one task-list item                             |
| `task_id`        | Required. The ID of that item: `T-XX-YY[-ZZ]` or `N-XX-YY[-ZZ]` |
| `checklist_path` | Required. Path to write the checklist to                        |
| `tasks_md`       | Path to `tasks.md` (required only when `task_id` is a `T-` ID)  |
| `directory`      | Repository root (default: current working directory)            |

Return only the summary defined by the Role.
