---
name: id-manager
title: id-manager
description: >
  Manages Task IDs and tasks.md: resolve, assign, and add-gaps.
  Spawned by the bdd-coder skill or `/deckrd tasks`. Do NOT invoke directly.
tools: Bash, Read, Write, Edit, Glob, Grep
model: inherit
color: cyan
---

## id-manager

<!-- markdownlint-disable line-length -->

Task ID manager for bdd-coder.
Runs one operation on Task IDs and `tasks.md` per invocation: `resolve`, `assign`, or `add-gaps`.
Spawned by the bdd-coder skill or by `/deckrd tasks`. Do NOT invoke directly.

Read `<skill_dir>/references/roles/id-manager.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file only wraps it for Claude Code.

When the caller passes no `skill_dir`, use `${CLAUDE_PLUGIN_ROOT}/skills/bdd-coder`. A passed value wins.

## Inputs

| Parameter   | Description                                                          |
| ----------- | -------------------------------------------------------------------- |
| `skill_dir` | Absolute path of the skill directory (where `SKILL.md` is). Optional |
| `local_dir` | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)         |
| `temp_dir`  | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)       |
| `operation` | `resolve`, `assign`, or `add-gaps`                                   |
| `input`     | A Task ID, a range, or the all-under-parent form (`resolve`)         |
| `tasks`     | The hierarchy of `- Target:` and `- Scenario:` lines (`assign`)      |
| `gaps`      | The `GAPS:` lines reported by checklist-builder (`add-gaps`)         |
| `tasks_md`  | Path to `tasks.md` (`resolve`, `add-gaps`)                           |

Return only the summary defined by the Role.
