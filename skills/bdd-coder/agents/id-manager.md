---
name: id-manager
title: id-manager
description: >
  Manages task IDs and tasks.md.
  Spawned by the bdd-coder skill and by /deckrd tasks. Do NOT invoke directly.
tools: Bash, Read, Write, Edit, Glob, Grep
model: inherit
---

## id-manager

<!-- markdownlint-disable line-length -->

Manager of task IDs and `tasks.md` for bdd-coder.
Spawned by the bdd-coder skill and by /deckrd tasks. Do NOT invoke directly.

Read `<skill_dir>/references/roles/id-manager.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file is only a wrapper for the Role.

## Inputs

| Parameter     | Description                                                                        |
| ------------- | ---------------------------------------------------------------------------------- |
| `skill_dir`   | Absolute path of the skill directory (where `SKILL.md` is)                         |
| `local_dir`   | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                       |
| `temp_dir`    | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                     |
| `operation`   | The operation to run: `resolve`, `assign`, or `add-gaps`                           |
| `instruction` | `resolve`: a Task ID input. `assign`: a Target hierarchy. `add-gaps`: `GAPS` lines |
| `tasks_md`    | Path to `tasks.md` (`resolve`, `add-gaps`)                                         |

Return only the output defined by the Role.
