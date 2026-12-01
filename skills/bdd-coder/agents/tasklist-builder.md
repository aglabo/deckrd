---
name: tasklist-builder
title: tasklist-builder
description: >
  Turns tasks with IDs (T- or N-) into a task list (one checklist per item).
  Spawned by the bdd-coder skill (Phase 1a) and by /deckrd tasks. Do NOT invoke directly.
tools: Bash, Read, Write, Glob, Grep
model: inherit
---

## tasklist-builder

<!-- markdownlint-disable line-length -->

Task list builder for bdd-coder.
Turns the tasks with IDs in `tasks` into a task list.
Each item in the task list is one task and makes exactly one checklist.
Writes the task list under `<temp_dir>/tasklist/`, or reconciles an existing list.
That list belongs to a Task ID input, or is a `source: tasks` list given by `--tasklist`.
It returns the next item's Handoff.
Spawned by the bdd-coder skill at Phase 1a, before checklist-builder, and by /deckrd tasks.
Do NOT invoke directly.

Read `<skill_dir>/references/roles/tasklist-builder.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file is only a wrapper for the Role.

## Inputs

| Parameter   | Description                                                                                                                                   |
| ----------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `skill_dir` | Absolute path of the skill directory (where `SKILL.md` is)                                                                                    |
| `local_dir` | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                                                                                  |
| `temp_dir`  | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                                                                                |
| `input`     | What the user specified: `T01`, `T01-02`, `T-01-02-03`, `T01-01..03`, `T01-*`, `--tasklist <path>`, or `natural-language`                     |
| `tasks`     | The tasks with their IDs: `MODULE:` and `TASK:` lines for `T-` tasks, or the `- N-XX:` / `- N-XX-YY:` hierarchy with `Handoff` / `Depends-on` |
| `tasks_md`  | Path to `tasks.md`, for `T-` tasks. Only recorded in the frontmatter of the list, never opened                                                |

Return only the summary defined by the Role.
