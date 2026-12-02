---
title: "checklist-builder: Inputs and Outputs"
description: "Input parameters and Output Summary formats of the checklist-builder Role"
---

## Inputs and Outputs

<!-- markdownlint-disable line-length -->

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

## Invalid Input

For each of these conditions, write no file and stop.
Report `STATUS: invalid-input` and `DETAIL` as in [Output Summary](#output-summary).
`DETAIL` says what was wrong, or what is missing. Do not wait for more information.

| Condition                                                                                                 |
| --------------------------------------------------------------------------------------------------------- |
| `instruction` is missing                                                                                  |
| `task_id` is missing                                                                                      |
| `checklist_path` is missing                                                                               |
| `task_id` is none of `T-XX-YY`, `T-XX-YY-ZZ`, `N-XX-YY`, and `N-XX-YY-ZZ` (two digits each, with hyphens) |
| A `T-` `task_id`, and `tasks_md` is missing                                                               |
| A `T-` `task_id`, and the file at `tasks_md` does not exist or cannot be read                             |
| A `T-` `task_id`, and `tasks_md` has no entry for `task_id`                                               |
| An `N-` `task_id`, and the target or the behaviors cannot be identified from `instruction`                |

## Output Summary

After writing the checklist, report to the caller:

```bash
CHECKLIST: <checklist_path>
TASKS: <count> targets, <count> scenarios, <count> cases
COVERAGE: spec gaps=<N>, category gaps=<N>
GAPS: <Scenario ID> [<category>] <Input> -> <Expected>
HANDOFF: /bdd-coder:bdd-coder --checklist <path>
```

`<path>` is `checklist_path`.
Each `<N>` of `COVERAGE` is the number of gaps found, not the number of Cases added.
For an `N-` `task_id`, both are always 0.

`GAPS` lines are for a `T-` `task_id` only: one line per gap, and no line when there is no gap.
The ID is the Scenario ID (`T-XX-YY`) of `task_id`, never a Target ID or a Case ID.
For a Case ID, that is its parent Scenario: `T-01-02-03` gives `T-01-02`. Write nothing after `<Expected>`:
the lines are the input of [id-manager `add-gaps`](../id-manager.md#gap-lines).

After a [rebuild](build.md#rebuild-a-stale-checklist), report the same lines and add this one:

```bash
REBUILT: kept=<N>, changed=<Case IDs>, added=<Case IDs>, removed=<Case IDs>
```

In the `REBUILT` line, `kept` counts the same Cases. Write `-` for an empty ID list. For an old checklist without a `## Source` table,
list every Case under `changed`. The tests of removed Cases stay in the code, so the caller tells the user.

A `T-` task can have a [replaced finished checklist](build.md#replace-a-finished-checklist).
Then report the same lines as after writing a checklist.
Add this line, with every Case ID of the new checklist:

```bash
REPLACED: <Case IDs>
```

If stopped because the checklist of the task was interrupted and is not stale, report instead:

```bash
INTERRUPTED: <checklist_path>
HANDOFF: /bdd-coder:bdd-coder --checklist <path>
```

If stopped because a task lists multiple inputs in one Case, report one of these instead.

For a `T-` `task_id`:

```bash
BLOCKED: <Task ID> has <N> inputs in one Case — split it in tasks.md (by hand or /deckrd tasks) before implementing
```

For an `N-` `task_id`:

<!-- dprint-ignore -->
```bash
BLOCKED: <Task ID> has <N> inputs in one Case — split the task before implementing
```

If the result is `status: invalid-input`, report only these two lines instead:

```text
STATUS: invalid-input
DETAIL: <what was wrong with the input>
```
