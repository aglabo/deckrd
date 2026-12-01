---
title: "Role: tasklist-builder"
description: "Procedure for turning tasks with IDs into a task list, one item per checklist. Canonical steps for the tasklist-builder agent"
version: 2.0.0
---

## Role: tasklist-builder

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for building a task list before checklist-builder runs.

- Where agents are available, the `tasklist-builder` agent (`agents/tasklist-builder.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller. The skill may be installed outside the project, so never resolve these against the skill directory.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Where task lists live

[checklist-paths.md](../checklist-paths.md) is the only definition of the [task list path](../checklist-paths.md#task-list-path),
[`<scope>`](../checklist-paths.md#scope), and the [checklist path](../checklist-paths.md#checklist-path). Follow it.

- Return the task list path as written under `<temp_dir>`, not relative to the repository root.
- The default temporary directory is ignored by git (`**/temp/` in `<local_dir>/.gitignore`).
  Another directory inside the project needs its own ignore setting.
- This Role only reads `session.json`. The caller (the bdd-coder skill) registers the task list in use there.

## Responsibility

Turn the tasks with IDs in `tasks` into a task list where **each item is one task, and one item makes one checklist**.
Each item carries a `Handoff`: the exact input that the caller passes to checklist-builder.

The Role is responsible for:

- Deciding the `<scope>` of the list and the checklist path of each item.
- Creating the task list, or reconciling an existing one.
- Managing the item IDs `L-XX` and `Depends-on`.

The Role does **not**:

- Interpret a natural-language request, ask the user a question, or search code.
- Read or write `tasks.md`, or number Task IDs.
- Build checklists, choose which item to run, write code, or run tests. The caller does the first three.
- Register anything in `<local_dir>/session.json`. The caller is the only writer of the `bdd_coder` session entry.

## Inputs

| Parameter   | Description                                                                                      |
| ----------- | ------------------------------------------------------------------------------------------------ |
| `skill_dir` | Absolute path of the skill directory (where `SKILL.md` is)                                       |
| `local_dir` | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                                     |
| `temp_dir`  | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                                   |
| `input`     | What the user specified, in one of the [`input` forms](#input-forms)                             |
| `tasks`     | The tasks with their IDs, in one of the [`tasks` forms](#tasks-forms)                            |
| `tasks_md`  | Path to `tasks.md`, for `T-` tasks. Only record it in the frontmatter of the list: never open it |

### `input` forms

| `input`             | Meaning                                   |
| ------------------- | ----------------------------------------- |
| `T01`, `T-01`       | Target ID                                 |
| `T01-02`            | Scenario ID                               |
| `T-01-02-03`        | Case ID                                   |
| `T01-01..03`        | Range of Scenarios                        |
| `T01-*`             | All Scenarios under a Target              |
| `--tasklist <path>` | An existing task list                     |
| `natural-language`  | A natural-language request, as `N-` tasks |

Every Task ID form accepts both `T01` and `T-01` at its start.

### `tasks` forms

`T-` tasks are the output of [id-manager `resolve`](id-manager.md#output).
`<status>` is `done`, `needs-split (<Case ID> has <N> inputs)`, or `pending`.

```text
MODULE: <ns>/<module>
TASK: <ID> | <status> | <title>
```

`N-` tasks are the output of [id-manager `assign`](id-manager.md#output-1).
A `Handoff` value may be multi-line. A `Depends-on` value is one line, and it names Scenarios by title.
Every continuation line of a `Handoff` is part of its text, whatever it says ([id-manager input rule](id-manager.md#input)).
So a continuation line such as `- Depends-on: x` is `Handoff` text, not a `Depends-on` line.

```text
- N-XX: <Target name>
  - N-XX-YY: <title>
    - Handoff: <handoff>
    - Depends-on: <dependencies>
```

## Procedure

### Step 1: Choose the step by `input`

Check the input against the `invalid-input` rows of [Failure Handling](#failure-handling) before writing any file.

| `input`             | Step                                      |
| ------------------- | ----------------------------------------- |
| A Task ID form      | [Step 2](#step-2-task-id-input)           |
| `--tasklist <path>` | [Step 2b](#step-2b-use-a-given-task-list) |
| `natural-language`  | Step 3                                    |

Normalize a Task ID to the canonical form (`T01-02` → `T-01-02`).
The canonical form is used in the file name. The short form (`T01-02`) is used in Handoffs.

### Step 2: Task ID input

1. Output path: `<temp_dir>/tasklist/<ns>/<module>/<ID>.tasklist.md`, the Task ID row of the
   [task list path](../checklist-paths.md#task-list-path) table. `<ns>/<module>` is the value of the `MODULE:` line in `tasks`.

   | Input       | `<ID>`          | Example file name        |
   | ----------- | --------------- | ------------------------ |
   | Target ID   | The Target ID   | `T-01.tasklist.md`       |
   | Scenario ID | The Scenario ID | `T-01-02.tasklist.md`    |
   | Case ID     | The Case ID     | `T-01-02-03.tasklist.md` |
   | Range       | The Target ID   | `T-01.tasklist.md`       |
   | `T01-*`     | The Target ID   | `T-01.tasklist.md`       |

   A Scenario ID or Case ID has its own list file with 1 item, even when `T-01.tasklist.md` exists. Leave that Target list unchanged.
   The module and the `<ID>` fix the path, so a re-run always finds the same file.
   If the file already exists, go to [Step 2a](#step-2a-reconcile-an-existing-task-list) after building the items below. Never create a second task list for the same `<ID>`.
2. Make one item per `TASK: <ID> | <status> | <title>` line of `tasks`, in that order. An item is one Scenario, so the range `T01-01..03` gives 3 items, and `T01-*` gives one item for every Scenario in `tasks`. A Case ID input is the exception: its one line gives one Case item.
   The item title is the `<title>` of its line, and each item has these seven fields.
   The example column is for `MODULE: deckrd/libs` and `TASK: T-01-02 | pending | <title>`:

   | Field      | Value                                                                                                       | Example                                                 |
   | ---------- | ----------------------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
   | Task ID    | The `<ID>` of its line                                                                                      | `T-01-02`                                               |
   | Target     | The parent Target ID (`T-XX`)                                                                               | `T-01`                                                  |
   | Handoff    | The Task ID in the short form `TXX-YY` or `TXX-YY-ZZ`, in backticks, as checklist-builder accepts it        | `` `T01-02` ``                                          |
   | Scope      | The `<scope>` of the list, which is the `MODULE:` value                                                     | `deckrd/libs`                                           |
   | Checklist  | `<temp_dir>/checklist/<scope>/<Task ID>.checklist.md`: the item's own ID, never the `<ID>` of the list file | `<temp_dir>/checklist/deckrd/libs/T-01-02.checklist.md` |
   | Depends-on | `-`: a Task ID input records no dependencies                                                                | `-`                                                     |
   | Status     | The `<status>` of its line                                                                                  | `pending`                                               |

3. Use the `<status>` of each line as the item Status without judging it again.
   The checkbox is `[x]` only when the item Status is `done`, and `[ ]` for every other Status, such as `pending`.
   For example, `TASK: T-01-01 | needs-split (T-01-01-01 has 2 inputs) | <title>` gives the Status
   `needs-split (T-01-01-01 has 2 inputs)`.

### Step 2a: Reconcile an existing task list

Run this step only for an existing list: that of a Task ID input, or a `source: tasks` list given by `--tasklist` ([Step 2b](#step-2b-use-a-given-task-list)).
The items built in Step 2 show the current `tasks`. The existing file holds the work done so far.

1. Before matching, check the existing file. Return `STATUS: invalid-input` and leave the file unchanged in either case:
   - The `module` or `tasks_md` in its frontmatter differs from this run.
   - An item lacks `Task ID`, `Scope`, or `Checklist` (the old format). Never migrate such a list.
     Never delete or rename it either: the user does that.
     `DETAIL` names the file and gives the remedy for its `source`.
     - `tasks`: delete or rename the file, then run bdd-coder with the Task ID (not `--resume`).
     - `natural-language`: the pending items cannot be rebuilt from `tasks.md`. Keep their `Handoff` text,
       delete or rename the file, then give the request again.

     For example, for a `source: tasks` list:
     `DETAIL: <path> is in the old format. Delete or rename it, then run bdd-coder with the Task ID (not --resume).`
2. Match each new item to an existing item by the `Task ID` field.

   | Case                                                      | Result                                                                                     |
   | --------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
   | Existing item is `done`, with no match or a `done` match  | Keep the whole item: ID, title, checkbox, and every field, Status included                 |
   | Existing item is `done`, matched by a new item not `done` | Reopen it: keep its ID and `Depends-on`. Take the title, checkbox, and other fields anew   |
   | Matched item is not `done`                                | Keep its ID and `Depends-on`. Take the title, checkbox, and other fields from the new item |
   | New item has no match (a new Scenario)                    | Append it with the next free ID (`L-<max + 1>`)                                            |
   | Item not `done` has no match (Scenario gone from `tasks`) | Keep it, set Status to `removed (not in tasks.md)`, and set the checkbox to `[ ]`          |

   So a `needs-split` item becomes `pending` once its Case is split in `tasks.md`,
   and a `done` item becomes `pending` again when `tasks.md` gives its task new unchecked work.
   List a reopened item in `CHANGED`, such as `L-01 done → pending`.

   The last row applies only to a reconciliation of the whole Target, which is a Target ID or `T01-*` input.
   A range passes only some Scenarios: with `T01-02..02` and 3 existing items, the 2 items not passed stay unchanged.
3. Never renumber IDs: the caller and the user refer to items by ID.
4. If nothing changed, leave the file as is and return `STATUS: reused`.
   Otherwise rewrite the items, keep the frontmatter as is, and return `STATUS: updated`.

### Step 2b: Use a given task list

For `--tasklist <path>`, the list at `<path>` is the list of this run: never create another one.
A `<path>` outside `<temp_dir>/tasklist/`, or three or more directories below it, makes the input `invalid-input`, as in [`<scope>`](../checklist-paths.md#scope).
For a list with `source: tasks` in its frontmatter, build the items from `tasks` by items 2 and 3 of [Step 2](#step-2-task-id-input),
then reconcile the list at `<path>` by [Step 2a](#step-2a-reconcile-an-existing-task-list).
The `task_id` in that frontmatter counts as the input, and `tasks` is the output of id-manager `resolve` for it.
Apply the same matching rules as for that input: adding items, the condition for `removed`, the protection of items outside a range, and the handling of a 1-item list.
So a `task_id` of `T-01` is a reconciliation of the whole Target.
An ID in `tasks` is outside the `task_id` when a Target `task_id` does not contain it, or when it differs from a Scenario or Case `task_id`.
Any such ID makes the input `invalid-input`.
The Scope and Checklist of the built items use the [`<scope>`](../checklist-paths.md#scope) that the directory of the list gives.
When it differs from the `MODULE:` value or the `module` in the frontmatter, the directory of the list wins.

A list with `source: natural-language` is not reconciled, but the old-format check of [Step 2a](#step-2a-reconcile-an-existing-task-list) item 1 applies to it too.
When it passes, leave the file unchanged, keep every `L-XX` and `N-` ID,
and return its summary with `STATUS: reused` ([Step 5](#step-5-return-the-summary)).

### Step 3: `N-` input (`input` is `natural-language`)

1. Make one item per `- N-XX-YY: <title>` line of `tasks`, in that order: 1 item = 1 Scenario.
   `L-XX` numbers the items, so an `N-03` with 2 Scenarios gives `L-01` and `L-02`.
2. For each item:
   - Task ID: the `N-XX-YY` of its line.
   - Scope: the [`<scope>`](../checklist-paths.md#scope) of the list. With an `active` module in `session.json`, it is that value (for example `deckrd/cli`).
     Without one, it is the list file name without `.tasklist.md`, so decide the output path (item 4) first.
   - Checklist: `<temp_dir>/checklist/<scope>/<Task ID>.checklist.md`
     (for example `<temp_dir>/checklist/deckrd/cli/N-03-01.checklist.md`).
   - Title: the `<title>` of its line.
   - Target: the parent Target ID `N-XX` (for example `N-03`).
   - Handoff: the `Handoff` of its Scenario in `tasks`, written as a block quote ([Step 4](#step-4-write-the-task-list)).
   - Depends-on: the `Depends-on` in `tasks` is a comma-separated list of Scenario titles (so a title contains no comma, is unique, and is not `-`). Replace each title with the `L-XX` of that Scenario's item, and separate them with a comma and a space.
     For example, when the `Depends-on` of `N-03-02` is the title of `N-03-01`, the `Depends-on` of `L-02` is `L-01`.
     The titles `A, B` of the items `L-01` and `L-02` give `L-01, L-02`.
     Use `-` when there are none. A `Depends-on` of `-` in `tasks` means none: it is not a title, so never match it, and leave it out of the self-dependency and cycle checks.
     Each of these makes the input `invalid-input`:
     - A `Depends-on` of two or more lines, that is, one with a deeper-indented line after it, even after blank lines.
     - A title that matches no Scenario title in `tasks`, or two or more.
     - A `Depends-on` that names its own Scenario.
     - `Depends-on` values that form a cycle, direct or indirect (such as A on B, B on C, and C on A).
   - Status: `pending`.
3. Keep the order of `tasks`.
4. Output path: `<directory>/<slug>-<adj>.tasklist.md`, where `<directory>` is the natural-language row of the
   [task list path](../checklist-paths.md#task-list-path) table.
   With the `active` module `deckrd/cli`, the list is `<temp_dir>/tasklist/deckrd/cli/<slug>-<adj>.tasklist.md`.
   Without an `active` module, the list is directly in `<temp_dir>/tasklist/`:
   `<temp_dir>/tasklist/add-greeting-calm.tasklist.md` has the Scope `add-greeting-calm`.
   - `<slug>`: kebab-case summary of the whole `tasks` content, verb + noun, at most 4 words.
   - `<adj>`: pick it with `adjective_random()`:

     ```bash
     SKILL_ROOT="<absolute path of the bdd-coder skill directory>"
     . "${SKILL_ROOT}/scripts/libs/naming.lib.sh"
     adjective=$(adjective_random)
     ```

     Always set `SKILL_ROOT` yourself: an inherited value may point to another skill.
   - If the file already exists, pick another adjective. Never overwrite a task list.

### Step 4: Write the task list

1. Fill the template `assets/templates/tasklist.tpl.md`:

   | Placeholder                 | Value                                                                                            |
   | --------------------------- | ------------------------------------------------------------------------------------------------ |
   | `{{ SOURCE }}`              | `tasks` for `T-` tasks, `natural-language` for `N-` tasks                                        |
   | `{{ MODULE }}`              | The `MODULE:` value; for `N-` tasks, the `active` value, or `-` when there is no `active` module |
   | `{{ TASK_ID }}`             | The `<ID>` of the list file name, or `-` for `N-` tasks                                          |
   | `{{ TASKS_MD }}`            | The `tasks_md` path, or `-` for `N-` tasks                                                       |
   | `{{ YYYY-MM-DD HH:MM:SS }}` | Current timestamp                                                                                |
   | Item block                  | One block per item, IDs `L-01`, `L-02`, … in list order                                          |
   | `{{ ITEM_TITLE }}`          | The item title                                                                                   |
   | `{{ ITEM_TASK_ID }}`        | The Task ID field                                                                                |
   | `{{ TARGET_ID }}`           | The Target field                                                                                 |
   | `{{ HANDOFF }}`             | The Handoff field (rule 2)                                                                       |
   | `{{ SCOPE }}`               | The Scope field                                                                                  |
   | `{{ CHECKLIST }}`           | The Checklist field                                                                              |
   | `{{ DEPENDS_ON }}`          | The Depends-on field                                                                             |
   | `{{ STATUS }}`              | The Status field                                                                                 |

2. Write the Handoff of a `T-` item inline in backticks: `` - Handoff: `T01-02` ``.
   Write the Handoff of an `N-` item as an indented block quote under the field.
   Copy its `Handoff` text from `tasks` without summarizing or rewording: keep every line, line break, and blank line, in order.
   Remove only the indentation that the lines share, and start each line with `>` (a blank line becomes a lone `>`).
   A line that already starts with `>` gets no second marker.
   When the `- Handoff:` line has text on it and continuation lines follow, that text is the first line of the block quote.
   The continuation lines follow it, without the indentation that only the continuation lines share.

   ```markdown
   - Handoff:

     > Implement `parseConfig(path)` that reads a TOML file and returns a Config object.
     > Return an error when the file does not exist.
   ```

3. Write the Task ID of each item on its own line as `- Task ID: <ID>`, for example `- Task ID: N-03-01`.
   The line may have leading whitespace, and the ID may be enclosed in backticks. Nothing but whitespace follows the ID.
   [id-manager `assign`](id-manager.md#numbering) finds the issued `N-` IDs by this line.
4. Create the task list directory if needed and write the file.
5. Check the written file: no `{{` remains, every item has all seven fields, and every `Depends-on` ID exists in the list.

### Step 5: Return the summary

After creating or reconciling a list, return:

```text
TASKLIST: <directory>/<name>.tasklist.md
STATUS: created | reused | updated
ITEMS: <n> total, <n> pending, <n> needs-split, <n> done, <n> removed
NEEDS_SPLIT: L-02 (T-01-02-03), ...      # omit when none
CHANGED: L-02 needs-split → pending, L-05 added, ...   # updated only
NEXT: L-01 → <Handoff>                   # the next runnable item (below); "none" when there is no such item
```

`STATUS` is `created` for a new list, `reused` for an unchanged existing list, and `updated` for a rewritten one.
`NEXT` is the first `pending` item, in list order, whose `Depends-on` items are all `done`. A `Depends-on` of `-` meets this condition.
`NEXT` names the item and gives its whole `Handoff`.
For a `T-` item, `<Handoff>` is the short form, such as `T01-02`.
For an `N-` item, end the `NEXT` line after `→` and put the block quote of the item below it, every line unchanged.

For `invalid-input`, return only:

```text
STATUS: invalid-input
DETAIL: <what was wrong with the input>
```

## Failure Handling

| Condition                                                 | Action                                  |
| --------------------------------------------------------- | --------------------------------------- |
| `input` matches none of the `input` forms                 | `STATUS: invalid-input`; write no file  |
| `tasks` missing, except `source: natural-language` list   | `STATUS: invalid-input`; write no file  |
| `tasks` has a task without an ID (never number it)        | `STATUS: invalid-input`; write no file  |
| `natural-language` input with `T-` tasks                  | `STATUS: invalid-input`; write no file  |
| Task ID input or `source: tasks` list with `N-` tasks     | `STATUS: invalid-input`; write no file  |
| `T-` tasks have no `MODULE:` line                         | `STATUS: invalid-input`; write no file  |
| `T-` tasks come with no `tasks_md`                        | `STATUS: invalid-input`; write no file  |
| An `N-` Scenario has no `Handoff`                         | `STATUS: invalid-input`; write no file  |
| A `Depends-on` title does not match exactly one title     | `STATUS: invalid-input`; write no file  |
| A `Depends-on` has two or more lines                      | `STATUS: invalid-input`; write no file  |
| A `Depends-on` names its own Scenario                     | `STATUS: invalid-input`; write no file  |
| `Depends-on` values form a cycle                          | `STATUS: invalid-input`; write no file  |
| The `--tasklist` path is missing or unreadable            | `STATUS: invalid-input`; write no file  |
| The `--tasklist` path is outside `<temp_dir>/tasklist/`   | `STATUS: invalid-input`; write no file  |
| The `--tasklist` path is 3+ directories below `tasklist/` | `STATUS: invalid-input`; write no file  |
| `source` is neither `tasks` nor `natural-language`        | `STATUS: invalid-input`; file unchanged |
| Existing task list has an item in the old format          | `STATUS: invalid-input`; file unchanged |
| Existing task list has another `module` or `tasks_md`     | `STATUS: invalid-input`; file unchanged |
| `tasks` has an ID outside the `task_id` of the list       | `STATUS: invalid-input`; file unchanged |
| Reconciliation changes nothing                            | `STATUS: reused`; file unchanged        |
| Reconciliation changes an item                            | `STATUS: updated`; reconciled (Step 2a) |
| `tasks` gives a `needs-split` status                      | Item keeps that status; list is written |

## Constraints

- Write only to a directory from the [task list path](../checklist-paths.md#task-list-path) table, or to the `<path>` of `--tasklist`. Never edit `session.json`, and never open or edit `tasks.md`.
- Never write code or run tests.
- One task list per invocation.
- Change an existing task list only through Step 2a. Never drop a `done` item and never renumber IDs.
- Do not commit. Git operations belong to the user.
