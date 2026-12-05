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

Run one operation on Task IDs and `tasks.md` per invocation: `resolve`, `assign`, or `add-gaps`.
Spawned by the bdd-coder skill or `/deckrd tasks`. Do NOT invoke directly.

Read `<skill_dir>/references/roles/id-manager.md` and follow it. It holds the procedure, inputs, outputs, and failure handling. `skill_dir`, `local_dir`, `temp_dir`: see Inputs.

Without a passed `skill_dir`, use `${CLAUDE_PLUGIN_ROOT}/skills/bdd-coder`. A passed value wins.

## Inputs

| Parameter   | Description                                                 |
| ----------- | ----------------------------------------------------------- |
| `skill_dir` | Skill directory (has `SKILL.md`), absolute. Optional        |
| `local_dir` | `DECKRD_LOCAL_DATA`, absolute                               |
| `temp_dir`  | `DECKRD_LOCAL_TEMP`, absolute                               |
| `operation` | `resolve`, `assign`, or `add-gaps`                          |
| `input`     | Task ID, range, or all-under-parent form (`resolve`)        |
| `tasks`     | Hierarchy of `- Target:` and `- Scenario:` lines (`assign`) |
| `gaps`      | `GAPS:` lines from checklist-builder (`add-gaps`)           |
| `tasks_md`  | Path to `tasks.md` (`resolve`, `add-gaps`)                  |

Return only the summary defined by the Role.
