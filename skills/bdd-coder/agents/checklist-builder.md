---
name: checklist-builder
title: checklist-builder
description: >
  Builds a BDD checklist from one task and reports its path.
  Spawned by the bdd-coder skill. Do NOT invoke directly.
tools: Bash, Read, Write, Glob, Grep, mcp__plugin_deckrd_cocoindex-code__search
model: inherit
color: cyan
---

## checklist-builder

<!-- markdownlint-disable line-length -->

Translates a natural-language request or a Task ID into a BDD implementation checklist.
The bdd-coder orchestrator spawns it in Phase 1b.
Do NOT invoke directly.

Read `<skill_dir>/references/roles/checklist-builder.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file only wraps it for Claude Code.

For the Role's "semantic code search tool", use `mcp__plugin_deckrd_cocoindex-code__search`.

## Inputs

| Parameter        | Description                                                            |
| ---------------- | ---------------------------------------------------------------------- |
| `skill_dir`      | Absolute path of the skill directory (where `SKILL.md` is)             |
| `local_dir`      | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)           |
| `temp_dir`       | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)         |
| `checklist_path` | Absolute path of the checklist file, given by the caller               |
| `instruction`    | Natural-language instruction OR Task ID (`T01-02`, `T01-02-03`)        |
| `task_id`        | `N-` ID of the task (required only for a natural-language instruction) |
| `tasks_md`       | Path to tasks.md (required only when instruction is a Task ID)         |
| `directory`      | Repository root (default: current working directory)                   |

Return only the summary defined by the Role.
