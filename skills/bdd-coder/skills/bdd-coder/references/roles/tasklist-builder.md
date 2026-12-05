---
title: "Role: tasklist-builder"
description: "Procedure for breaking the id-manager `resolve` output, or its `assign` output for a natural-language request, into a task list, one item per checklist. Canonical steps for the tasklist-builder agent"
version: 2.5.0
---

## Role: tasklist-builder

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->
<!-- cspell:words MECE -->

This Role is the **canonical procedure** for building a task list before checklist-builder runs.

- In Claude Code, the `tasklist-builder` agent (`agents/tasklist-builder.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller. The skill may be installed outside the project, so never resolve these against the skill directory.
  Two kinds of path are used as given, also when they are outside the project: paths under [`<docs_dir>`](../../SKILL.md#document-root-docs_dir), and absolute paths given by the caller.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Where task lists live

A task list lives under `<temp_dir>/tasklist/`, in one subdirectory per module.
The module subdirectory is the scope, so `T-01` of one module never meets `T-01` of another.

| Source                                                              | Directory                            |
| ------------------------------------------------------------------- | ------------------------------------ |
| `resolve` output                                                    | `<temp_dir>/tasklist/<ns>/<module>/` |
| Natural language, `<local_dir>/session.json` has an `active` module | `<temp_dir>/tasklist/<active>/`      |
| Natural language, no active module                                  | `<temp_dir>/tasklist/`               |

- For `resolve` output, `<ns>/<module>` is the value of the `MODULE:` line in `tasks`.
- Return the task list path as written under `<temp_dir>`, not relative to the repository root.
- The default temporary directory is ignored by git (`**/temp/` in `<local_dir>/.gitignore`).
  Another directory inside the project needs its own ignore setting.
- This Role only reads `session.json`. The caller (the bdd-coder skill) registers the task list in use there.

## Responsibility

This Role has two operations. With `instruction`, it only [decomposes](#operation-decompose) a natural-language request.
With `tasks`, it breaks the input into a task list where **each item is one task, and one item makes one checklist**.
Each item carries a `Handoff`: the exact input that the caller passes to checklist-builder.

The Role does **not**: ask the user, spawn other agents, build checklists, choose which item to run, write code, run tests, edit `tasks.md`, or register anything in `<local_dir>/session.json`. The caller asks the user, spawns the agents, has the checklists built, and chooses the item. It is also the only writer of the `bdd_coder` session entry.

## Inputs

| Parameter     | Description                                                                                |
| ------------- | ------------------------------------------------------------------------------------------ |
| `skill_dir`   | Absolute path of the skill directory (where `SKILL.md` is)                                 |
| `local_dir`   | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                               |
| `temp_dir`    | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                             |
| `tasks`       | The output of id-manager `resolve` (whole or partial), or of `assign` for natural language |
| `instruction` | The natural-language request, for `decompose`. Never given together with `tasks`           |
| `answers`     | Every question already asked with its answer, and earlier context the request relies on    |
| `tasks_md`    | Path to `tasks.md`. Required with `resolve` output                                         |
| `tasklist`    | An old natural-language task list to migrate ([Step 3a](#step-3a-migrate-an-old-list))     |

The `resolve` output is defined in [id-manager.md](id-manager.md#operation-resolve):

```text
MODULE: <ns>/<module>
SCOPE: <whole or partial>
TASK: <ID> | <status> | <title>
```

`SCOPE: whole` means the `TASK:` lines are every Scenario of the Target; `SCOPE: partial` means they are not.
This `SCOPE:` line is not the item field `Scope`, which is the task list directory.

The `assign` output is defined in [id-manager.md](id-manager.md#operation-assign):

```text
- N-NNN: <Target name>
  - N-NNN-01: <title>
    - Handoff:

      > <instruction>

    - Depends-on: <title>
```

A `Depends-on` value is the title of another Scenario, never an `N-` ID: the caller writes it before the IDs exist.
A Scenario has one `- Depends-on: <title>` line per dependency, or `- Depends-on: -` when it has none.
A Scenario with no `- Depends-on:` line is treated as `-`.

Task IDs are resolved by id-manager, in every form: a Target ID, a Scenario ID (`T01-02`, `T-01-02`), a Case ID (`T-01-02-03`), a range (`T01-01..03`), and an all-under-parent form (`T01-*`).
The caller passes the `resolve` output as `tasks`, and picks the items itself.
If any of these raw forms reaches this Role as `tasks`, return `status: invalid-input`.

This Role accepts a whole or a partial `resolve` output, and tells them apart by the `SCOPE:` line.
With a partial output, a new task list holds only the tasks it lists, and [Step 2a](#step-2a-reconcile-an-existing-task-list) keeps the omitted items.
A Case ID input has its own task list, `<Case ID>.tasklist.md`: a Case item never goes into the Target list `T-XX.tasklist.md`.

## Operation: decompose

Run this instead of the [Procedure](#procedure) when `instruction` is given. It assigns no ID, and writes no file but the prompt of step 6.
With both `instruction` and `tasks`, return `status: invalid-input`.

1. Read the code that the request touches, so that the Scenarios fit what exists.
   `answers` is part of the request: apply it like `instruction`, and do not ask the same question again.
2. If the request, with `answers`, does not decide a behavior or an expected outcome, return only the questions:

   ```text
   STATUS: questions
   QUESTION: <question>
   ```

3. Split the request into Targets and their Scenarios, as many of each as it needs.
   Give each Target Scenarios of all three categories, and start each title with its label:

   | Label            | Category | Covers                                |
   | ---------------- | -------- | ------------------------------------- |
   | `[正常]`         | Normal   | Valid input, the expected behavior    |
   | `[異常]`         | Error    | Invalid input and error states        |
   | `[エッジケース]` | Edge     | Boundary values, empty or large input |

   - Make at least one Scenario per category, and one per distinct behavior when a category has several.
   - Derive the Error and Edge Scenarios even when the request names only the normal behavior.
     Do not ask whether to add them.
   - Give every Scenario a title that no other Scenario has, under any Target: `Depends-on` refers to titles.
     When two would be equal, name the Target in both (`[正常] parseConfig reads a valid TOML file`).
   - End the title of a Scenario that the request does not name with a space and `(derived)`.
   - Omit a category only when it cannot apply to the Target, and report it as an `OMITTED:` line.
   - An Error or Edge Scenario depends on the Normal Scenario that creates the code it tests.

4. Write one `Handoff` per Scenario. It is all that checklist-builder sees of the request, so it stands alone:
   - Write it for its own Scenario only. Do not mention the content of other Scenarios.
   - Include every behavior and constraint of the request that applies to the Scenario.
     Repeat a shared constraint (such as "never throws") in every `Handoff` that it applies to.
   - Do not refer to another `Handoff` or item (such as "as above" or "same as `parseConfig`").
   - Do not invent an expected outcome, also for a derived Scenario. When the request, `answers`, and the code
     do not decide it, return `STATUS: questions` (the form of step 2) instead of the hierarchy.
5. Check the titles and the 100% rule: no two Scenarios have the same title,
   each `Depends-on` value is exactly one of those titles, and every Target, behavior, and constraint of the request,
   including the answers and the derived Scenarios,
   is in at least one `Handoff`, and no two Scenarios cover the same behavior.
6. Optionally, when there are several Targets or you doubt the coverage, ask `codex` for a second opinion,
   giving it only the request, `answers`, and the hierarchy.
   The request may hold shell syntax such as backquotes or `$(...)`, so never put any of this text on a command line.
   Write the prompt with the Write tool to a new file under `<temp_dir>/deckrd-work/`, pass it on stdin,
   and delete the file afterwards:

   ```bash
   codex exec -s read-only - <"<prompt file>"
   ```

   Apply only the findings that the request or the code supports. `answers` wins over any finding.
   If `codex` is not available, go on without it.
7. Return the omitted categories, then the hierarchy in the form of
   [the phase file](../phases/tasklist-checklist.md#natural-language-input):

   ```text
   STATUS: decomposed
   OMITTED: <Target> [<category>] <reason>      # omit when none
   - Target: <name>
     - Scenario: <title>
       - Handoff:

         > <instruction>

       - Depends-on: <title of another Scenario, or ->
   ```

## Procedure

### Step 1: Classify the input

| `tasks`                                                                | Kind             |
| ---------------------------------------------------------------------- | ---------------- |
| `resolve` output: `MODULE:` and `TASK:` lines (Step 2 checks `SCOPE:`) | `resolve` output |
| `assign` output: `- N-NNN:` lines with their Scenarios                 | Natural language |
| Anything else, such as a raw ID or range (`T01-01..03`)                | `invalid-input`  |

The Target ID `T-XX` is the first two parts of the task IDs in `tasks` (`T-01-02` → `T-01`).
The canonical form `T-XX` is used in the file name. The short form `TXX` (`T01`) is used in Handoffs.

### Step 2: `resolve` output

id-manager has already resolved the Task IDs against `tasks.md`.
This step uses only `tasks`: do not read `tasks_md`, which is recorded and compared in the frontmatter.

1. Check the inputs. In any of these cases, return `status: invalid-input`, and write or change no file:
   - `tasks_md` is missing.
   - `tasks` lacks a `MODULE:`, `SCOPE:`, or `TASK:` line, such as a raw ID or range (`T01-01..03`).
   - The `SCOPE:` line is not exactly `SCOPE: whole` or `SCOPE: partial`, such as `SCOPE: some`.
   - `tasks` is a failure output of id-manager: a `STATUS: invalid-input` or `STATUS: failed` line with `DETAIL:`.
   - A `TASK:` ID is neither a Scenario ID `T-XX-YY` nor a Case ID `T-XX-YY-ZZ`, such as a Target ID (`T-01`).
   - The `TASK:` lines belong to more than one Target (`T-01-01` and `T-02-01`).
   - A Case ID line comes with any other `TASK:` line: id-manager returns a Case only on its own.
2. Read `<ns>/<module>` from the `MODULE:` line of `tasks`.
3. Output path: `<temp_dir>/tasklist/<ns>/<module>/<list ID>.tasklist.md`. The list ID is:
   - the Case ID `T-XX-YY-ZZ` when the `TASK:` line is a Case (`<temp_dir>/tasklist/deckrd/libs/T-01-02-03.tasklist.md`),
   - otherwise the Target ID `T-XX` (`<temp_dir>/tasklist/deckrd/libs/T-01.tasklist.md`).

   The module and the list ID fix the path, so a re-run always finds the same file.
   If the file already exists, go to [Step 2a](#step-2a-reconcile-an-existing-task-list) after building the items below. Never create a second task list for the same list ID.
4. Make one item per `TASK:` line of `tasks`, in line order. Split each line at its first two `|` characters.
   - Title: the title of the `TASK:` line.
   - Task ID: the ID of the `TASK:` line, as printed (`T-01-02`).
   - Target: the Target ID (`T-XX`). `resolve` returns no Target names.
   - Handoff: the invocation form of the task ID, `TXX-YY` or `TXX-YY-ZZ` (for example `T01-02`, `T01-02-03`), as checklist-builder accepts it.
   - Depends-on: `-`. `resolve` output does not record dependencies between tasks.
   - Status: the status of the `TASK:` line, copied as is (for example `needs-split (T-01-02-03 has 2 inputs)`).
     Do not recompute it: [id-manager](id-manager.md#status) decides it. A `done` item is checked (`- [x]`); any other item stays unchecked (`- [ ]`).
   - Scope and Checklist: follow [checklist-path.md](../checklist-path.md).
     Scope is the task list directory under `<temp_dir>/tasklist/` (`<ns>/<module>`).
     Checklist is that path with the canonical task ID of the item as `<ID>` (`<temp_dir>/checklist/deckrd/libs/T-01-02.checklist.md`, or `T-01-02-03.checklist.md` for a Case).

### Step 2a: Reconcile an existing task list

Run this step only when the task list at the output path already exists.
The items built in Step 2 show the current `resolve` output. The existing file holds the item IDs and the earlier items.
`tasks.md` is the source of truth for done and pending: every item that is in the `resolve` output takes its Status and checkbox from it.

1. Read the frontmatter of the existing file. If its `module` or `tasks_md` differs from this run, return `status: invalid-input` and leave the file unchanged.
2. Match each new item to an existing item by the whole `Handoff` (`TXX-YY` or `TXX-YY-ZZ`).
   A Case item lives in its own list, so it never meets its Scenario item. Each has its own checklist path.

   | Case                                                                                  | Result                                                                                                            |
   | ------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
   | Matched existing item, `done` or not                                                  | Keep its ID. Take Title, Target, Status, and checkbox from the new item (`- [x]` only when that Status is `done`) |
   | Unmatched existing item is `done`                                                     | Keep it as is: ID, checkbox, and Status                                                                           |
   | New item has no match (a new Scenario or Case)                                        | Append it with the next free ID (`L-<max + 1>`)                                                                   |
   | Unmatched existing item is not `done`, `SCOPE: whole` (Scenario gone from `tasks.md`) | Keep it, and set Status to `removed (not in tasks.md)`                                                            |
   | Unmatched existing item is not `done`, `SCOPE: partial` (task not resolved)           | Keep it, and keep its Status as is                                                                                |

   `/deckrd tasks --force`, which splits a `needs-split` Case, deletes the `T-` lists, so they are created anew.

   A list in the old format has items without Task ID, Scope, or Checklist. Add the missing fields to every such item, including `done` items and unmatched items. Adding them never changes Status.

   - A matched item takes them from its new item.
   - An unmatched item takes the task ID from its `Handoff` (`T01-02` → `T-01-02`), and Scope and Checklist by the rule of Step 2.

   An added field counts as a change.
3. Never renumber IDs: the caller and the user refer to items by ID.
4. An item omitted by `SCOPE: partial` is not a difference by itself. If nothing changed, leave the file as is and return `status: reused`.
   Otherwise rewrite the items, keep the frontmatter as is, and return `status: updated`.

### Step 3: Natural language

id-manager has already assigned the `N-` IDs. This step uses only `tasks`.
With `tasklist`, go to [Step 3a](#step-3a-migrate-an-old-list) instead.
Take the Targets and Scenarios as given: never split or merge Targets, assign IDs, or run `reserve-n-id.sh`.

Every line indented deeper than a `- Handoff:` line, blank lines included, is Handoff body text, as in [id-manager](id-manager.md#operation-assign).
A line there such as `- Scenario: x` makes no item.

1. Check the input. In any of these cases, return `status: invalid-input`, and write or change no file:
   - A Scenario has no `- Handoff:`.
   - A `Depends-on` title matches no Scenario title of `tasks`, or matches more than one.
   - A Scenario depends on itself, directly or through other Scenarios (circular dependency).
2. Make one item per Scenario line (`- N-NNN-YY: <title>`).
   - Task ID: the Scenario ID, as printed (`N-007-01`, `N-1000-01`). `NNN` takes more digits over 999.
   - Target: the name on the `- N-NNN:` line above the Scenario.
   - Title: the title of the Scenario line.
   - Handoff: the Handoff body of the Scenario, unchanged.
   - Depends-on: match each `Depends-on` title exactly against the Scenario titles of the whole `tasks` input, under every Target.
     Write the `L-` IDs of the matched items, comma-separated, or `-` when the value is `-`.
   - Status: `pending`.
3. Order the items so that each item comes after the items it depends on. Otherwise keep the order of `tasks`.
   Number `L-01`, `L-02`, … in this order, so a Scenario listed later can become `L-01`.
4. Output path: `<directory>/<content-slug>-<adjective>.tasklist.md`. Choose `<directory>` by the table in [Where task lists live](#where-task-lists-live).
   - `<content-slug>`: kebab-case summary of all Targets and Scenarios in `tasks`, verb + noun, at most 4 words.
   - `<adjective>`: pick it with `adjective_random()`:

     ```bash
     SKILL_ROOT="<absolute path of the bdd-coder skill directory>"
     . "${SKILL_ROOT}/scripts/libs/naming.lib.sh"
     adjective=$(adjective_random)
     ```

     Always set `SKILL_ROOT` yourself: an inherited value may point to another skill.
   - If the file already exists, pick another adjective. Never overwrite a task list.
5. Set Scope and Checklist of each item by [checklist-path.md](../checklist-path.md).
   - Scope: the same as the task list, which is the active module (`deckrd/libs`).
     With no active module, it is the task list file name without `.tasklist.md` (`add-parser-calm`, giving `<temp_dir>/checklist/add-parser-calm/N-007-01.checklist.md`).
   - Checklist: that path with the Task ID of the item as `<ID>` (`<temp_dir>/checklist/deckrd/libs/N-007-01.checklist.md`).
     Use the ID as printed, also over 999 (`N-1000-01.checklist.md`).

### Step 3a: Migrate an old list

A natural-language list in the old format has items without Task ID, Scope, or Checklist.
`tasks` is the `assign` output for the hierarchy made from these items. Change `tasklist` in place:

1. Match each item without a Task ID to a Scenario: the Target of the item names the `- N-NNN:` line,
   and the items of one Target take its Scenarios in list order.
   If the counts of a Target differ, return `status: invalid-input` and leave the file unchanged.
2. Add Task ID, Scope, and Checklist by the rules of Step 3, items 2 and 5.
   Scope comes from the `module` of the frontmatter and the file name of `tasklist`.
3. Change nothing else: keep the item IDs, checkboxes, Status, Handoff, Depends-on, and frontmatter.
4. Return `status: updated` with the [summary](#step-5-return-the-summary). Do not run Step 4.

### Step 4: Write the task list

1. Fill the template `assets/templates/tasklist.tpl.md`:

   | Placeholder            | Value                                                   |
   | ---------------------- | ------------------------------------------------------- |
   | `{{ SOURCE }}`         | `tasks` or `natural-language`                           |
   | `{{ MODULE }}`         | `<namespace>/<module>`, or `-` when there is no module  |
   | `{{ TASK_ID }}`        | The list ID of Step 2, or `-` for natural language      |
   | `{{ TASKS_MD }}`       | The `tasks_md` path, or `-` for natural language        |
   | `YYYY-MM-DD HH:MM:SS`  | Current timestamp                                       |
   | Item block             | One block per item, IDs `L-01`, `L-02`, … in list order |
   | `{{ ITEM_TASK_ID }}`   | The task ID of the item                                 |
   | `{{ ITEM_SCOPE }}`     | The `<scope>` of the item                               |
   | `{{ CHECKLIST_PATH }}` | The checklist path of the item                          |
   | `{{ ITEM_TITLE }}`     | The title of the item                                   |
   | `{{ TARGET_NAME }}`    | The Target of the item                                  |
   | `{{ HANDOFF }}`        | The Handoff of the item, written as in item 2 below     |
   | `{{ DEPENDS_ON }}`     | The `L-` IDs the item depends on, or `-`                |
   | `{{ STATUS }}`         | The Status of the item                                  |

2. Write the task ID of each item as the first field of its block: `` - Task ID: `T-01-02` `` or `` - Task ID: `N-007-01` ``.
   Write a `resolve` output Handoff inline in backticks: `` - Handoff: `T01-02` ``.
   Write a natural-language Handoff as an indented block quote under the field:

   ```markdown
   - Handoff:

     > Implement `parseConfig(path)` that reads a TOML file and returns a Config object.
     > Return an error when the file does not exist.
   ```

3. Write the Scope and Checklist of each item between `Handoff` and `Depends-on`: `` - Scope: `deckrd/libs` `` and `` - Checklist: `<path>` ``.
4. Create the task list directory if needed and write the file.
5. Check the written file: no `{{` remains, every item has all eight fields, and every `Depends-on` ID exists in the list.

### Step 5: Return the summary

```text
TASKLIST: <directory>/<name>.tasklist.md
STATUS: created | reused | updated
ITEMS: <n> total, <n> pending, <n> needs-split, <n> done, <n> removed
NEEDS_SPLIT: L-02 (T-01-02-03), ...      # omit when none
CHANGED: L-02 needs-split → pending, L-05 added, ...   # updated only
NEXT: L-01 → <Handoff>                   # first pending item; "none" when no item is pending
```

For `invalid-input`, return only:

```text
STATUS: invalid-input
DETAIL: <what was wrong with the input>
```

## Failure Handling

| Condition                                             | Action                                  |
| ----------------------------------------------------- | --------------------------------------- |
| `resolve` output given without `tasks_md`             | `status: invalid-input`; no file        |
| `tasks` is a failure output of id-manager             | `status: invalid-input`; no file        |
| `SCOPE:` line missing, or not `whole` / `partial`     | `status: invalid-input`; no file        |
| `TASK:` lines span two Targets                        | `status: invalid-input`; no file        |
| A Case `TASK:` line comes with other `TASK:` lines    | `status: invalid-input`; no file        |
| A Scenario of `assign` output has no `- Handoff:`     | `status: invalid-input`; no file        |
| `Depends-on` title matches no or several Scenarios    | `status: invalid-input`; no file        |
| `tasks` is neither output, such as a raw ID or range  | `status: invalid-input`; no file        |
| Self or circular `Depends-on`                         | `status: invalid-input`; no file        |
| A `TASK:` ID is not a Scenario ID or a Case ID        | `status: invalid-input`; no file        |
| Existing task list has another `module` or `tasks_md` | `status: invalid-input`; file unchanged |
| Step 2a changes nothing (omitted items are ignored)   | `status: reused`; file unchanged        |
| Step 2a changes the existing task list                | `status: updated`; reconciled (Step 2a) |
| A `TASK:` line has status `needs-split`               | Item gets that status; list is written  |

## Constraints

- `decompose` writes only the prompt file of its step 6, and deletes it.
- Write only to a directory from [Where task lists live](#where-task-lists-live), or to the given `tasklist`. Never read `tasks.md` to resolve tasks. Never edit `tasks.md` or `session.json`.
- Never write code or run tests.
- One task list per invocation.
- Change an existing task list only through Step 2a or Step 3a. Never drop an item and never renumber IDs.
- Do not commit. Git operations belong to the user.
