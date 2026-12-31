# Phase 1: Tasklist Resolve and Checklist Build

Pick exactly one task and get its checklist.
Read [session-resume.md](../session-resume.md) before any of these:

- writing the session entry
- handling `--resume`
- restoring a selected item

## Input routing

| Input                                           | Phase 1a: id-manager | Phase 1a: tasklist-builder | Phase 1b: checklist-builder input                                    |
| ----------------------------------------------- | -------------------- | -------------------------- | -------------------------------------------------------------------- |
| Natural-language                                | `assign`             | Run (twice)                | None: [print the list and stop](#print-the-list-and-stop)            |
| `N-` ID (`N-007-02`, `N-007`, ranges, `*`)      | Skip                 | Skip                       | [`N-` ID input](#n--id-input)                                        |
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
A Task ID input means a `T-` ID. An `N-` ID follows [`N-` ID input](#n--id-input).

## Phase 1a: Tasklist Build

Run in order, each after the previous returns: id-manager, tasklist-builder, item selection.
If a Task ID input has no existing `tasks.md`, spawn no Role.
Tell the user to run `/deckrd tasks` or give a natural-language instruction.
Then end the session (Phase 6).

1. Spawn **id-manager** ([Role](../roles/id-manager.md)) with `skill_dir`, `local_dir`, `temp_dir`,
   `operation: resolve`, `input` (the Task ID input as given), and `tasks_md`
   (`<docs_dir>/<namespace>/<module>/tasks/tasks.md` of the active module).
   [`<docs_dir>`](../../SKILL.md#document-root-docs_dir) defines how to resolve it and write the path.
   Read the active module with:

   ```bash
   DECKRD_LOCAL_DATA="<local_dir>" bash "<skill_dir>/scripts/bdd-session.sh" active
   ```

   On exit 1, report the error. With no output, report that no module is active.
   In both cases spawn no Role, and end the session (Phase 6).

2. Spawn **tasklist-builder** ([Role](../roles/tasklist-builder.md)) with `skill_dir`, `local_dir`, `temp_dir`,
   `tasks` (the id-manager output, unchanged), and the same `tasks_md`.
3. Handle the returned status, then select the item.

### Natural-language input

A natural-language input is **broken down only**: write the task list, print it, and stop. No code changes.

1. Spawn **tasklist-builder** to [decompose](../roles/tasklist-builder.md#operation-decompose) the request.
   Pass `skill_dir`, `local_dir`, and `temp_dir`.
   Pass `instruction` (the request as given). No `tasks`.
   It sees nothing else of the conversation.
   So also pass `answers` in either case:
   - You asked the user anything before Phase 0.
   - The request relies on something said earlier.

   On `STATUS: questions`, ask the user, and spawn it again with the same `instruction` and `answers`.
   `answers` is cumulative: every question asked so far with its answer, and the earlier context relied on.
2. Tell the user the `OMITTED:` lines, if any.
3. Spawn **id-manager** with `operation: assign`, and `tasks` (the hierarchy). No `input`, no `tasks_md`.
4. Spawn **tasklist-builder** with `tasks` (the `assign` output, unchanged). No `tasks_md`.
5. [Print the list and stop](#print-the-list-and-stop).

The hierarchy `decompose` returns and `assign` takes has this form, without IDs:

```text
- Target: <name>
  - Scenario: <title>
    - Handoff:

      > <instruction>

    - Depends-on: <title of another Scenario, or ->
```

### Print the list and stop

Read the written task list. Print its items grouped by Target, then category label, in Task ID order:

```text
N-007: parseConfig
  [Normal]
    N-007-01  reads a valid TOML file               pending
  [Error]
    N-007-02  error when the file does not exist    pending
    N-007-03  error on a broken TOML file           pending  (derived)

TASKLIST: <path>
Next: /bdd-coder:bdd-coder N-007-*
```

- A title's label becomes the group heading. Print a `(derived)` suffix after the status.
- Write one `Next:` line per Target.
- Do not select an item.
- Do not write the [session entry](../session-resume.md#session-entry).
  It may hold an interrupted run `--resume` still needs.
- Skip Phases 2 to 5, and end the session (Phase 6). Also stop when the list has a single item.

### Returned status

- id-manager `STATUS: invalid-input`: Report `DETAIL` and end the session (Phase 6). Do not spawn tasklist-builder.
- id-manager `STATUS: failed`: Report `DETAIL` and end the session (Phase 6). Do not make up IDs or re-run
  automatically.
- tasklist-builder `STATUS: invalid-input`: Report `DETAIL` and end the session (Phase 6).
- tasklist-builder `STATUS: questions`: `decompose` only: ask the user, and spawn it again with `answers`.
- tasklist-builder `STATUS: decomposed`: `decompose` only: pass the hierarchy to id-manager `assign`.
- tasklist-builder `created` / `reused` / `updated`: Select one item.
  Keep the returned path as **TASKLIST PATH**.

### Item selection

A natural-language input selects nothing ([print the list and stop](#print-the-list-and-stop)).
For a range or `T01-*`, [multi-task-run.md](multi-task-run.md) picks the items.
On `updated`, show the `CHANGED` line before selecting.

Scenario ID or Case ID input:

- Take the item whose `Handoff` is the requested ID (`T-01-02` → `T01-02`). Do not move to another item.
- Do not use `NEXT`: with a partial `resolve` output, it can point to an item that was not requested.
- The requested item runs even when `done`: tell the user, then pass that item to Phase 1b.
- Uncheck nothing here.
  [Phase 1b](#phase-1b-checklist-build) reopens the task only after the checklist is built.
  So a `BLOCKED` build keeps every completion mark.
  A `done` task with a Case of several inputs is thus never reopened.
  checklist-builder reports `BLOCKED`, and the session ends.
- If the item is `needs-split`, do not spawn checklist-builder.
  Tell the user to split the Case via `/deckrd tasks --force`.
  Then end the session (Phase 6).

For a Target ID input, select from the list:

- Exactly one `pending` item: use it without asking.
- Two or more `pending` items: show the list (ID / Title / Status) and ask which to run.
  Default: the first `pending` item whose `Depends-on` items are all `done`.
- `needs-split`, `done`, and `removed` items cannot be selected.
  For `needs-split`, tell the user to split the Case via `/deckrd tasks --force`.
  That command starts every Target over.
- No `pending` item: report it and end the session (Phase 6).

Then write the [session entry](../session-resume.md#session-entry).

Pass **only the selected item's `Handoff`** to Phase 1b. Never pass the task list file to checklist-builder or
bdd-coder.
It lists other tasks, which breaks "1 delegation = 1 task".
The rule is in `docs/.deckrd/rules/deckrd-rule-bdd-cycle.md`. "Pass the list and say to do only `L-02`" breaks it too.

### `--tasklist`

The task list frontmatter's `source` field decides the route:

- `source: natural-language`: read the task list yourself. Spawn neither id-manager nor tasklist-builder,
  except to [migrate an old list](#migrating-an-old-natural-language-list) first.
- `source: tasks`: run the three steps above. `input` is the frontmatter `task_id`,
  and `tasks_md` the frontmatter `tasks_md`. tasklist-builder reconciles the existing list.
  [Check the path](#derived-list-path) before spawning either Role.

In both routes, take the `--item L-02` item, or the first `pending` item without `--item`.
If that `--item` is not `pending`, or no item is `pending`, report it and end the session (Phase 6).
Exception: the recorded `done` item of a single-task [`--resume`](../session-resume.md#resume).
Then keep the path as **TASKLIST PATH**, write the session entry, and pass the item's `Handoff` as above.

### Derived list path

For `source: tasks`, tasklist-builder does not take the given path.
It writes the list at the path it derives:
`<temp_dir>/tasklist/<ns>/<module>/<task_id>.tasklist.md`. `task_id` is from the list frontmatter;
`<ns>/<module>` is the `module` of the `tasks_md` frontmatter.

The given file may not be this file (e.g. renamed or copied).
The list's `module` may also differ.
In either case, report both paths and end the session (Phase 6). Spawn no Role and change no file:
another list's `L-` IDs can name other tasks.

After tasklist-builder returns, the returned path must be the given file. Otherwise end the session the same way.

### Migrating an old natural-language list

An old-format list has items without a `Task ID` or `Checklist` field. Migrate it before selecting the item:

1. Group these items by `Target`, in list order, into the [hierarchy](#natural-language-input).
   Make one Scenario per item. Give it the title, the `Handoff`, and `Depends-on: -`.
2. Spawn **id-manager** with `operation: assign` and this hierarchy.
3. Spawn **tasklist-builder** with the `assign` output as `tasks` and the list path as `tasklist`.
4. Handle the returned status, tell the user the assigned `N-` IDs, and read the list again.

## `N-` ID input

An `N-` ID runs Scenarios of a task list a natural-language input already wrote.
Spawn neither id-manager nor tasklist-builder, and never build a list here.

| Form     | Selects                                              |
| -------- | ---------------------------------------------------- |
| Scenario | That Scenario                                        |
| Range    | Scenarios `YY` to `ZZ` of the Target, both included  |
| All      | Every `pending` Scenario of the Target               |
| Target   | One `pending` Scenario of the Target, picked by user |

The patterns of the forms, one per line, in table order:

```text
^N-[0-9]{3,}-(0[1-9]|[1-9][0-9]+)$
^N-[0-9]{3,}-(0[1-9]|[1-9][0-9]+)\.\.(0[1-9]|[1-9][0-9]+)$
^N-[0-9]{3,}-\*$
^N-[0-9]{3,}$
```

A Scenario number is `01`-`99`, then `100` and higher with no leading zero.
A range expands and compares its ends numerically: `N-007-98..101` is `98`, `99`, `100`, `101`.

Any other `N-` form, such as a Case ID (`N-007-01-01`), is invalid.
Report it and end the session (Phase 6).
Quote `N-007-*` in a shell to prevent glob expansion.

### Find the task list

Run this with the Target ID (`N-007`) for every form, including Scenario and range.
A Scenario missing from the list must not read as a missing list.

```bash
bash "<skill_dir>/scripts/find-n-tasklist.sh" "<temp_dir>" <Target ID>
```

- 0: The printed path is **TASKLIST PATH**.
- 1: Report the error.
- 2: Tell the user the ID is not found, and to give the request again to break down.
- 3: Report the listed files. Do not pick one.
- 4: Report the error as is. Do not treat the ID as not found.

On any code other than 0, end the session (Phase 6).

### Select the items

Read the task list yourself, and match items by `Task ID`.
A Scenario or range end missing from the list, or a reversed range, ends the session (Phase 6).
For a missing one, show the Target's `Task ID`s. Do not ask for a new breakdown.

- Scenario: that item. It runs even when `done`: tell the user first.
- Range and `N-007-*`: drop non-`pending` items, and tell the user which were skipped.
  With none left, report "nothing to run" and end the session (Phase 6).
- `N-007`: select among the Target's `pending` items by the list rules of [Item selection](#item-selection).
  Use only its choice: write no session entry and pass nothing on until [Dependencies](#dependencies) passes.
  First [restore](../session-resume.md#resume) the item of an interrupted run, if it applies.

Run several items in task list order (`L-` order), which puts dependencies first.

### Dependencies

Before any code is written, check every selected item's `Depends-on` items.
Each must be `done`, or selected and run earlier.
Otherwise run nothing: report the `Task ID`s to run first, and end the session (Phase 6).

Then write the [session entry](../session-resume.md#session-entry) and pass the item's `Handoff` to Phase 1b.
For the range form and `N-007-*`, follow [multi-task-run.md](multi-task-run.md) instead.

## Phase 1b: Checklist Build

Spawn **checklist-builder** ([Role](../roles/checklist-builder.md)) with these:

- `skill_dir`, `local_dir`, `temp_dir`
- `checklist_path`
- `instruction` (the item's `Handoff`)
- `tasks_md` for a Task ID
- `directory` (repository root)

Rules:

- `checklist_path` is the selected item's `Checklist` value, as is: do not compute the path again.
  Do not pass `scope` or the task list file.
- Natural-language item: `instruction` is the `Handoff` body.
  Add `task_id` (the item's `Task ID`, e.g. `N-007-01`). Pass no `tasks_md`.
- It writes exactly that file, and always builds it again with every Case unchecked.

When to do each step:

- Step 1: every input, before spawning.
- Steps 2 and 3: a Task ID input only.
- Step 4: an item of a `source: natural-language` list only.

Do Steps 2 to 4 only after it returns the checklist path.
On `BLOCKED` or any other early end, uncheck nothing.

1. If a checklist exists at the path, and it or one of its
   [Target checklists](../checklist-path.md#target-checklists) has a checked item or a `state:` other than `todo`,
   tell the user its progress is discarded,
   and that `/bdd-coder:bdd-coder --resume` continues it instead. Do not ask; the rebuild is the rule.
2. After the build, uncheck this task's Cases in `tasks.md`.
   - Scenario ID: every Case of the Scenario.
   - Case ID: only that Case line.

   Then recalculate the Target's Status.
   Follow [write-back.md](write-back.md) Step 3.
   A `done` Target always becomes `in progress`, also when no Case stays checked.
   This overrides the `none` row of that step.
3. This task's task list is `<temp_dir>/tasklist/<ns>/<module>/T-XX.tasklist.md`.
   For a Case ID, it is `<Case ID>.tasklist.md` in the same directory.
   Find the item whose `Handoff` is this task (`TXX-YY` or `TXX-YY-ZZ`).
   If the list exists and that item is `done`, set it to `- [ ]` and `Status: pending`.
   The list then agrees with `tasks.md`.
   Do not touch other items.
4. If the selected item is `done`, set it to `- [ ]` and `Status: pending`.
   A failed re-run then does not stay `done`.
   Do not touch other items.

When the path is returned (or given by `--checklist`), keep it as **CHECKLIST PATH**.
Then delete its [old Target checklists](#old-target-checklists).
Write the [session entry](../session-resume.md#session-entry) only after two things are done.
These are the reopen steps above and [Gaps](#gaps).
`--resume` skips this Phase once the checklist is recorded.

### Old Target checklists

Without `--resume`, delete every [Target checklist](../checklist-path.md#target-checklists).
These are the ones next to CHECKLIST PATH.
Delete them as soon as the build returns the path, or `--checklist` gives it.
Do this before you write the session entry.

- For a `--checklist` path, check these files for a checked item or a `state:` other than `todo`.
  If found, first tell the user that its progress is discarded. For a built path, Step 1 has already done this.
- On `--resume`, and when the build ends in `BLOCKED`, delete nothing.

### Gaps

The checklist-builder report of a Task ID input may have `GAPS:` lines.
Then spawn **id-manager** once ([Role](../roles/id-manager.md#operation-add-gaps)), with these:

- `skill_dir`, `local_dir`, `temp_dir`
- `operation: add-gaps`
- `gaps` (the `GAPS:` lines, unchanged)
- the same `tasks_md`

Handling:

- With no `GAPS:` line, do not spawn id-manager: go on to the next Phase.
- A `NO-OWNER:` line is a spec gap with no Target in `tasks.md`. Never pass it to `add-gaps`:
  report it to the user, and repeat it in the final report.
- A `CONFLICT:` line means two spec files disagree. Never pass it to `add-gaps`:
  report it to the user, and repeat it in the final report.
- For a natural-language item, do not spawn it either (no `tasks.md`).
  Keep the `GAPS:` lines in the report to the user. They are outside the item's `Handoff`,
  so the checklist has no Case for them.
- For a Task ID input, a gap (spec or category) is not in the current checklist.
  So this run does not implement it. Never add it to the checklist.
  It only goes to `tasks.md`, to be implemented later.

The checklist is already built.
So go on to the next Phase after any of these results unless stated below.
Never edit `tasks.md` by hand to record a gap.

`add-gaps` returns:

- `STATUS: updated`: Report the added `T-` IDs (the `ADDED` line) as later tasks.
  Repeat them in the final report.
  With `SUMMARY: no table`, say that no summary row was added.
- `STATUS: reused`: A normal response: nothing was added.
- `STATUS: invalid-input`: Report `DETAIL` to the user.
- `STATUS: failed`: Report `DETAIL` as is, including the path of a kept copy. If it says `tasks.md` is not restored,
  end the session (Phase 6).

### BLOCKED

If checklist-builder reports `BLOCKED`, no checklist exists. Report the `BLOCKED` line verbatim, then handle it
by the line after `BLOCKED:`. Except for an ambiguous instruction, end the session (Phase 6).

- `<Task ID> has <N> inputs in one Case`: Tell the user to split the Case via `/deckrd tasks --force`.
  Tell them to run the new Task ID afterwards.
  Do NOT expand the inputs yourself or fall back to a natural-language checklist.
- `missing parameter checklist_path`: Do not guess or build a path.
- `missing parameter task_id`: Do not make up an ID.
- `missing parameter tasks_md`: Do not switch to a natural-language checklist.
- `ambiguous instruction — <question>`: Ask the user that question and add the answer to `instruction`.
  Spawn checklist-builder again with the other values unchanged.
