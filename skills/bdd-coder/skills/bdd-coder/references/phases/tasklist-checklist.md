<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->

# Phase 1: Tasklist Resolve and Checklist Build

Pick exactly one task and get its checklist. Read [session-resume.md](../session-resume.md)
before you write the session entry, handle `--resume`, or restore a selected item.

## Input routing

| Input                                           | Phase 1a: id-manager | Phase 1a: tasklist-builder | Phase 1b: checklist-builder input                                    |
| ----------------------------------------------- | -------------------- | -------------------------- | -------------------------------------------------------------------- |
| Natural-language                                | `assign`             | Run                        | `Handoff` of the selected item                                       |
| Target ID (`T01`)                               | `resolve`            | Run                        | `Handoff` of the selected item (`T01-02`)                            |
| Range (`T01-01..03`)                            | `resolve`            | Run                        | `Handoff` of each item in the range, in order                        |
| All under a Target (`T01-*`)                    | `resolve`            | Run                        | `Handoff` of each `pending` item, in order                           |
| Scenario ID (`T01-02`)                          | `resolve`            | Run                        | `Handoff` of that item (`T01-02`)                                    |
| Case ID (`T01-02-03`)                           | `resolve`            | Run                        | `Handoff` of that item (`T01-02-03`)                                 |
| `--tasklist <path>`, `source: natural-language` | Skip                 | Skip                       | `Handoff` of the `--item` item, or first `pending`                   |
| `--tasklist <path>`, `source: tasks`            | `resolve`            | Run                        | `Handoff` of the `--item` item, or first `pending`                   |
| `--checklist <path>`                            | Skip                 | Skip                       | Skip checklist-builder; use the file                                 |
| `--resume`                                      | As restored          | As restored                | Restored from `session.json` ([Resume](../session-resume.md#resume)) |

For a range or `T01-*`, follow [multi-task-run.md](multi-task-run.md).

## Phase 1a: Tasklist Build

Run these in order, each after the previous one has returned: id-manager, tasklist-builder, item selection.
For a Task ID input whose `tasks.md` does not exist, spawn no Role: tell the user to run `/deckrd tasks`
or to give a natural-language instruction, and end the session (Phase 6).

1. Spawn **id-manager** ([Role](../roles/id-manager.md)) with `skill_dir`, `local_dir`, `temp_dir`,
   `operation: resolve`, `input` (the Task ID input as given), and `tasks_md`
   (`<docs_dir>/<namespace>/<module>/tasks/tasks.md` of the active module).
   [`<docs_dir>`](../../SKILL.md#document-root-docs_dir) says how to resolve it and how to write the path.
2. Spawn **tasklist-builder** ([Role](../roles/tasklist-builder.md)) with `skill_dir`, `local_dir`, `temp_dir`,
   `tasks` (the id-manager output, unchanged), and the same `tasks_md`.
3. Handle the returned status, then select the item.

### Natural-language input

Before step 1, interpret the instruction yourself and ask the user about anything unclear.
Then split it into this hierarchy of Targets and their Scenarios, without IDs:

```text
- Target: <name>
  - Scenario: <title>
    - Handoff:

      > <instruction>

    - Depends-on: <title of another Scenario, or ->
```

Give each Target Scenarios of all three categories, and start each title with its label:

| Label            | Category | Covers                                |
| ---------------- | -------- | ------------------------------------- |
| `[正常]`         | Normal   | Valid input, the expected behavior    |
| `[異常]`         | Error    | Invalid input and error states        |
| `[エッジケース]` | Edge     | Boundary values, empty or large input |

- Make at least one Scenario per category, and one per distinct behavior when a category has several.
- Derive the Error and Edge Scenarios even when the request names only the normal behavior.
  Ask the user when the expected outcome of one is unclear.
- Omit a category only when it cannot apply to the Target, and tell the user why.
- An Error or Edge Scenario depends on the Normal Scenario that creates the code it tests.

A `Handoff` is all that checklist-builder sees of the request, so write each one to stand alone:

- Write it for its own Scenario only. Do not mention the content of other Scenarios.
- Include every behavior and constraint of the request that applies to the Scenario.
  Repeat a shared constraint (such as "never throws") in every `Handoff` that it applies to.
- Do not refer to another `Handoff` or item (such as "as above" or "same as `parseConfig`").

Before step 1, check the 100% rule: every Target, behavior, and constraint of the request,
including the user's answers and the derived Scenarios,
is in at least one `Handoff`, and no two Scenarios cover the same behavior.

The steps are the same, with these values:

1. id-manager: `operation: assign`, and `tasks` (the hierarchy). No `input`, no `tasks_md`.
2. tasklist-builder: `tasks` (the `assign` output, unchanged). No `tasks_md`.

### Returned status

| Role             | Returned                         | Handling                                                                                              |
| ---------------- | -------------------------------- | ----------------------------------------------------------------------------------------------------- |
| id-manager       | `STATUS: invalid-input`          | Report `DETAIL` to the user and end the session (Phase 6). Do not spawn tasklist-builder              |
| id-manager       | `STATUS: failed`                 | Report `DETAIL` and end the session (Phase 6). Do not make up IDs, and do not re-run it automatically |
| tasklist-builder | `STATUS: invalid-input`          | Report `DETAIL` to the user and end the session (Phase 6)                                             |
| tasklist-builder | `created` / `reused` / `updated` | Select one item, and keep the returned path as **TASKLIST PATH**                                      |

### Item selection

For a range or `T01-*`, [multi-task-run.md](multi-task-run.md) picks the items instead.
On `updated`, show the `CHANGED` line before selecting.

For a Scenario ID or Case ID input, take the item whose `Handoff` is the requested ID (`T-01-02` → `T01-02`).
Do not use `NEXT`: with a partial `resolve` output, it can point to an item that was not requested.
A requested Scenario ID or Case ID runs even when its item is `done`: tell the user, then pass that item to Phase 1b.
Do not move to another item.
Uncheck nothing here. [Phase 1b](#phase-1b-checklist-build) reopens the task only after the checklist is built,
so a `BLOCKED` build keeps every completion mark. A `done` task with a Case of several inputs is thus never reopened:
checklist-builder reports `BLOCKED` for it, and the session ends.
If the requested item is `needs-split`, do not spawn checklist-builder: tell the user to split the Case
via `/deckrd tasks --force`, and end the session (Phase 6).

For a Target ID or natural-language input, select from the list:

- Exactly one `pending` item: use it without asking.
- Two or more `pending` items: show the list (ID / Title / Status) and ask which one to run.
  Default: the first `pending` item whose `Depends-on` items are all `done`.
- `needs-split`, `done`, and `removed` items cannot be selected. For `needs-split`, tell the user to split
  the Case via `/deckrd tasks --force`, which starts every Target over.
- No `pending` item: report it and end the session (Phase 6).

Then write the [session entry](../session-resume.md#session-entry).

Pass **only the selected item's `Handoff`** to Phase 1b. Never pass the task list file to checklist-builder
or bdd-coder: it lists other tasks, which breaks "1 delegation = 1 task"
(`docs/.deckrd/rules/deckrd-rule-bdd-cycle.md`). "Pass the list and say to do only `L-02`" breaks it too.

### `--tasklist`

The `source` field of the task list frontmatter decides the route:

- `source: natural-language`: read the task list yourself. Spawn neither id-manager nor tasklist-builder,
  except to [migrate an old list](#migrating-an-old-natural-language-list) first.
- `source: tasks`: run the three steps above. `input` is the `task_id` of the frontmatter,
  and `tasks_md` is the `tasks_md` of the frontmatter. tasklist-builder reconciles the existing list.
  [Check the path](#derived-list-path) before you spawn either Role.

In both routes, take the `--item L-02` item, or the first `pending` item without `--item`.
If that `--item` is not `pending`, or no item is `pending`, report it and end the session (Phase 6).
The exception is the recorded `done` item of a single-task [`--resume`](../session-resume.md#resume).
Then keep the path as **TASKLIST PATH**, write the session entry, and pass the item's `Handoff` as above.

### Derived list path

For `source: tasks`, tasklist-builder does not take the given path: it writes the list at the path that it derives,
`<temp_dir>/tasklist/<ns>/<module>/<task_id>.tasklist.md`. `task_id` is that of the list frontmatter,
and `<ns>/<module>` is the `module` of the `tasks_md` frontmatter.

If the given file is not this file (such as a renamed or copied list), or the `module` of the list differs,
report both paths and end the session (Phase 6). Spawn no Role and change no file:
the `L-` IDs of another list can name other tasks.

After tasklist-builder returns, the returned path must be the given file. Otherwise end the session the same way.

### Migrating an old natural-language list

A list in the old format has items without a `Task ID` or `Checklist` field. Migrate it before you select the item:

1. Group these items by their `Target`, in list order, into the [hierarchy](#natural-language-input):
   one Scenario per item, with its title and `Handoff`, and `Depends-on: -`.
2. Spawn **id-manager** with `operation: assign` and this hierarchy.
3. Spawn **tasklist-builder** with the `assign` output as `tasks` and the list path as `tasklist`.
4. Handle the returned status, tell the user the assigned `N-` IDs, and read the list again.

## Phase 1b: Checklist Build

Spawn **checklist-builder** ([Role](../roles/checklist-builder.md)) with `skill_dir`, `local_dir`, `temp_dir`,
`checklist_path`, `instruction` (the `Handoff` of the item), `tasks_md` for a Task ID, and `directory` (repository root).
`checklist_path` is the `Checklist` value of the selected item, as is: do not compute the path again,
and do not pass `scope` or the task list file.
For a natural-language item, `instruction` is the `Handoff` body, add `task_id` (the `Task ID` of the item,
such as `N-007-01`), and pass no `tasks_md`.
It writes exactly that file, and always builds it again with every Case unchecked.

Do Step 1 for every input, before you spawn it. Do Steps 2 and 3 for a Task ID input only, and only
after it returns the checklist path: on `BLOCKED` or any other early end, uncheck nothing.

1. If a checklist already exists at the path, and it or one of its
   [Target checklists](../checklist-path.md#target-checklists) has a checked item or a `state:` other than `todo`,
   tell the user that its progress is discarded,
   and that `/bdd-coder:bdd-coder --resume` continues it instead. Do not ask; the rebuild is the rule.
2. After the build, uncheck the Cases of this task in `tasks.md` (a Scenario ID: every Case of the Scenario;
   a Case ID: only that Case line), and recalculate the Status of the Target
   as in [write-back.md](write-back.md) Step 3. A `done` Target always becomes `in progress`,
   also when no Case stays checked: this overrides the `none` row of that step.
3. The task list of this task is `<temp_dir>/tasklist/<ns>/<module>/T-XX.tasklist.md`.
   For a Case ID, it is `<Case ID>.tasklist.md` in the same directory.
   If it exists and the item whose `Handoff` is this task
   (`TXX-YY` or `TXX-YY-ZZ`) is `done`, set it to `- [ ]` and `Status: pending`, so the list agrees with `tasks.md`.
   Do not touch other items.

When the path is returned (or given by `--checklist`), keep it as **CHECKLIST PATH**,
and delete its [old Target checklists](#old-target-checklists).
Write the [session entry](../session-resume.md#session-entry) after the reopen steps above and [Gaps](#gaps) are done:
`--resume` skips this Phase once the checklist is recorded, so an earlier write could lose them.

### Old Target checklists

Without `--resume`, delete every [Target checklist](../checklist-path.md#target-checklists) next to CHECKLIST PATH
as soon as the build returns the path, or `--checklist` gives it, and before you write the session entry.
A run that stops before Phase 3 would otherwise leave files that `--resume` takes for its own progress.

- For a path given by `--checklist`, first tell the user when one of these files has a checked item
  or a `state:` other than `todo`: its progress is discarded. For a built path, Step 1 has already done this.
- On `--resume`, and when the build ends in `BLOCKED`, delete nothing.

### Gaps

When the checklist-builder report of a Task ID input has `GAPS:` lines, spawn **id-manager**
([Role](../roles/id-manager.md#operation-add-gaps)) once, with `skill_dir`, `local_dir`, `temp_dir`,
`operation: add-gaps`, `gaps` (the `GAPS:` lines, unchanged), and the same `tasks_md`.
With no `GAPS:` line, do not spawn id-manager: go on to the next Phase.
A `NO-OWNER:` line is a spec gap with no Target in `tasks.md`. Never pass it to `add-gaps`:
report it to the user, and repeat it in the final report.
For a natural-language item, do not spawn it either, since there is no `tasks.md` to add to:
keep the `GAPS:` lines in the report to the user. They are outside the `Handoff` of the item,
so the checklist has no Case for them.

For a Task ID input, a gap (spec or category) is not in the current checklist, so this run does not implement it.
Never add it to the checklist: it only goes to `tasks.md`, to be implemented later.

The checklist is already built, so go on to the next Phase after any of these results unless the table says otherwise.
Never edit `tasks.md` by hand to record a gap.

| `add-gaps` returns      | Handling                                                                                                                                                                            |
| ----------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `STATUS: updated`       | Report the added `T-` IDs (the `ADDED` line) to the user, as tasks to implement later; repeat them in the final report. With `SUMMARY: no table`, say that no summary row was added |
| `STATUS: reused`        | A normal response: nothing was added                                                                                                                                                |
| `STATUS: invalid-input` | Report `DETAIL` to the user                                                                                                                                                         |
| `STATUS: failed`        | Report `DETAIL` as is, including the path of a kept copy. If it says `tasks.md` is not restored, end the session (Phase 6)                                                          |

### BLOCKED

If checklist-builder reports `BLOCKED`, no checklist exists. Report the `BLOCKED` line verbatim, then handle it
by this table. Except for an ambiguous instruction, end the session (Phase 6).

| Line after `BLOCKED:`                  | Handling                                                                                                                                                            |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `<Task ID> has <N> inputs in one Case` | Tell the user to split the Case via `/deckrd tasks --force` and run the new Task ID. Do NOT expand the inputs yourself or fall back to a natural-language checklist |
| `missing parameter checklist_path`     | Do not guess or build a path                                                                                                                                        |
| `missing parameter task_id`            | Do not make up an ID                                                                                                                                                |
| `missing parameter tasks_md`           | Do not switch to a natural-language checklist                                                                                                                       |
| `ambiguous instruction — <question>`   | Ask the user that question, add the answer to `instruction`, and spawn checklist-builder again with the other values unchanged                                      |
