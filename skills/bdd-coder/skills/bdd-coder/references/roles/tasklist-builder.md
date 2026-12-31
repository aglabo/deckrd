---
title: "Role: tasklist-builder"
description: "Procedure for breaking the id-manager `resolve` output, or its `assign` output for a natural-language request, into a task list, one item per checklist. Canonical steps for the tasklist-builder agent"
version: 2.6.0
---

## Role: tasklist-builder

<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for building a task list before checklist-builder runs.

- Claude Code: the `tasklist-builder` agent runs this Role in a sub-context.
  The agent file is `agents/tasklist-builder.md` at the plugin root.
- Without agents: the main session follows it step by step itself.

Path resolution:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`.
  It is the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it.
  This covers project files, `docs/...`, and caller-given paths.
  Never resolve these against the skill directory.
  Exception: [`<docs_dir>`](../../SKILL.md#document-root-docs_dir) paths and absolute caller-given paths.
  Use these as given, even outside the project.
- Local data is under `local_dir` (absolute, from the caller). Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir` (absolute, from the caller). Write `<temp_dir>/...`. Never build this path from `local_dir`.

## Where task lists live

Task lists live under `<temp_dir>/tasklist/`, one subdirectory per module.
The subdirectory is the scope: `T-01` of one module never meets `T-01` of another.

| Source                                  | Directory                            |
| --------------------------------------- | ------------------------------------ |
| `resolve` output                        | `<temp_dir>/tasklist/<ns>/<module>/` |
| Natural language, with an active module | `<temp_dir>/tasklist/<active>/`      |
| Natural language, no active module      | `<temp_dir>/tasklist/`               |

- For `resolve` output, `<ns>/<module>` is the value of the `MODULE:` line in `tasks`.
- For natural language, get the active module with this command.
  A printed module selects `<temp_dir>/tasklist/<active>/`.
  No output with exit 0 means no active module: use `<temp_dir>/tasklist/`.
  On exit 1, write no file and return `STATUS: invalid-input`, with the command's error as `DETAIL`.

  ```bash
  DECKRD_LOCAL_DATA="<local_dir>" bash "<skill_dir>/scripts/bdd-session.sh" active
  ```

- Return the task list path as written under `<temp_dir>`, not relative to the repository root.
- Git ignores the default temporary directory (`**/temp/` in `<local_dir>/.gitignore`). Another directory inside the project needs its own ignore setting.
- Never open or edit the session file yourself. The caller (the bdd-coder skill) registers the task list in use there.

## Responsibility

Two operations:

- With `instruction`: only [decompose](#operation-decompose) the natural-language request.
- With `tasks`: build a task list where **each item is one task, and one item makes one checklist**.
  Each item has a `Handoff`: the exact input the caller passes to checklist-builder.

MUST NOT:

- Ask the user or spawn agents.
- Build checklists or choose which item to run.
- Write code or run tests.
- Edit `tasks.md`.
- Register anything in `<local_dir>/session.json`.

The caller does the asking, spawning, and choosing. It is also the only writer of the `bdd_coder` session entry.

## Inputs

| Parameter     | Description                                                                             |
| ------------- | --------------------------------------------------------------------------------------- |
| `skill_dir`   | Skill directory (has `SKILL.md`), absolute                                              |
| `local_dir`   | `DECKRD_LOCAL_DATA`, absolute                                                           |
| `temp_dir`    | `DECKRD_LOCAL_TEMP`, absolute                                                           |
| `tasks`       | id-manager `resolve` output (whole or partial), or `assign` output for natural language |
| `instruction` | Natural-language request, for `decompose`. Never given with `tasks`                     |
| `answers`     | Every question already asked with its answer, and earlier context the request relies on |
| `tasks_md`    | Path to `tasks.md`. Required with `resolve` output                                      |
| `tasklist`    | Old natural-language task list to migrate ([Step 3a](#step-3a-migrate-an-old-list))     |

[`resolve` output](id-manager.md#operation-resolve):

```text
MODULE: <ns>/<module>
SCOPE: <whole or partial>
TASK: <ID> | <status> | <title>
```

`SCOPE: whole`: the `TASK:` lines are every Scenario of the Target. `partial`: they are not.
This `SCOPE:` line is not the item field `Scope` (the task list directory).

[`assign` output](id-manager.md#operation-assign):

```text
- N-NNN: <Target name>
  - N-NNN-01: <title>
    - Handoff:

      > <instruction>

    - Depends-on: <title>
```

- `Depends-on` is the title of another Scenario, never an `N-` ID (the caller writes it before IDs exist).
- One `- Depends-on: <title>` line per dependency; `- Depends-on: -` when none. A missing line means `-`.

id-manager resolves Task IDs in every form:

- Target ID
- Scenario ID (`T01-02`, `T-01-02`)
- Case ID (`T-01-02-03`)
- Range (`T01-01..03`)
- All-under-parent (`T01-*`)

The caller passes the `resolve` output as `tasks` and picks the items.
If a raw form arrives as `tasks`, return `status: invalid-input`.

Both whole and partial `resolve` outputs are accepted:

- Partial: a new task list holds only the listed tasks. [Step 2a](#step-2a-reconcile-an-existing-task-list) keeps omitted items.
- Case ID input: its own task list, `<Case ID>.tasklist.md`. A Case item never goes into the Target list `T-XX.tasklist.md`.

## Operation: decompose

With `instruction`, run this instead of the [Procedure](#procedure). Assign no ID. Write no file but the step 6 prompt.
With both `instruction` and `tasks`, return `status: invalid-input`.

1. Read the code the request touches, so the Scenarios fit what exists.
   `answers` is part of the request: apply it like `instruction`. Do not ask the same question again.
2. Check that the request, with `answers`, decides every behavior and expected outcome.
   If not, return only the questions:

   ```text
   STATUS: questions
   QUESTION: <question>
   ```

3. Split the request into Targets and Scenarios, as many of each as needed.
   Give each Target Scenarios of all three categories. Start each title with its label:

   | Label      | Category | Covers                                |
   | ---------- | -------- | ------------------------------------- |
   | `[Normal]` | Normal   | Valid input, the expected behavior    |
   | `[Error]`  | Error    | Invalid input and error states        |
   | `[Edge]`   | Edge     | Boundary values, empty or large input |

   Legacy tags: `[正常]` = `[Normal]`, `[異常]` = `[Error]`, `[エッジケース]` = `[Edge]`.
   Accept them as equivalent. When updating a file that uses them, keep them.

   - At least one Scenario per category, and one per distinct behavior when a category has several.
   - Derive Error and Edge Scenarios even when the request names only normal behavior. Do not ask whether to add them.
   - Titles are unique across all Targets (`Depends-on` refers to titles).
     If two would be equal, name the Target in both (`[Normal] parseConfig reads a valid TOML file`).
   - End the title of a Scenario the request does not name with a space and `(derived)`.
   - Omit a category only when it cannot apply to the Target, and report it as an `OMITTED:` line.
   - An Error or Edge Scenario depends on the Normal Scenario that creates the code it tests.

4. Write one `Handoff` per Scenario. checklist-builder sees nothing else of the request, so it stands alone:
   - Cover its own Scenario only. Do not mention other Scenarios' content.
   - Include every request behavior and constraint that applies to the Scenario.
     Repeat a shared constraint (such as "never throws") in every `Handoff` it applies to.
   - Do not refer to another `Handoff` or item (such as "as above" or "same as `parseConfig`").
   - Do not invent an expected outcome, also for a derived Scenario.
     The request, `answers`, and code may not decide it.
     Then return `STATUS: questions` (step 2 form) instead of the hierarchy.
5. Check:
   - No two Scenarios have the same title.
   - Each `Depends-on` value is exactly one of those titles.
   - No gaps: every Target, behavior, and constraint of the request is in at least one `Handoff`.
     This includes answers and derived Scenarios.
   - No two Scenarios cover the same behavior.
6. Optional, when there are several Targets or you doubt coverage: ask `codex` for a second opinion.
   Give it only the request, `answers`, and the hierarchy.
   Never put any of this text on a command line.
   It may hold shell syntax such as backquotes or `$(...)`.
   Write the prompt with the Write tool to a new file under `<temp_dir>/deckrd-work/`.
   Pass it on stdin, then delete the file:

   ```bash
   codex exec -s read-only - <"<prompt file>"
   ```

   Apply only findings the request or code supports. `answers` wins over any finding.
   If `codex` is unavailable, go on without it.
7. Return the omitted categories, then the hierarchy in the [phase file](../phases/tasklist-checklist.md#natural-language-input) form:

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
File names use the canonical form `T-XX`. Handoffs use the short form `TXX` (`T01`).

### Step 2: `resolve` output

Use only `tasks`. Do not read `tasks_md`: it is only recorded and compared in the frontmatter.

1. In any of these cases, return `status: invalid-input`, and write or change no file:
   - `tasks_md` is missing.
   - `tasks` lacks a `MODULE:`, `SCOPE:`, or `TASK:` line, such as a raw ID or range (`T01-01..03`).
   - The `SCOPE:` line is not exactly `SCOPE: whole` or `SCOPE: partial` (e.g. `SCOPE: some`).
   - `tasks` is an id-manager failure output: `STATUS: invalid-input` or `STATUS: failed` with `DETAIL:`.
   - A `TASK:` ID is neither a Scenario ID `T-XX-YY` nor a Case ID `T-XX-YY-ZZ` (e.g. Target ID `T-01`).
   - The `TASK:` lines belong to more than one Target (`T-01-01` and `T-02-01`).
   - A Case ID line comes with any other `TASK:` line.
2. Read `<ns>/<module>` from the `MODULE:` line.
3. Output path: `<temp_dir>/tasklist/<ns>/<module>/<list ID>.tasklist.md`. The list ID is:
   - The Case ID `T-XX-YY-ZZ` when the `TASK:` line is a Case.
     Example: `<temp_dir>/tasklist/deckrd/libs/T-01-02-03.tasklist.md`.
   - otherwise the Target ID `T-XX` (`<temp_dir>/tasklist/deckrd/libs/T-01.tasklist.md`).

   If the file exists, go to [Step 2a](#step-2a-reconcile-an-existing-task-list) after building the items below. Never create a second task list for the same list ID.
4. Make one item per `TASK:` line, in line order. Split each line at its first two `|` characters.
   - Title: the title of the `TASK:` line.
   - Task ID: its ID, as printed (`T-01-02`).
   - Target: the Target ID (`T-XX`). `resolve` returns no Target names.
   - Handoff: the invocation form of the task ID, `TXX-YY` or `TXX-YY-ZZ` (e.g. `T01-02`, `T01-02-03`).
   - Depends-on: `-` (`resolve` records no dependencies).
   - Status: copy the `TASK:` line status as is (e.g. `needs-split (T-01-02-03 has 2 inputs)`).
     Do not recompute it ([id-manager](id-manager.md#status) decides it). Check a `done` item (`- [x]`); leave any other unchecked (`- [ ]`).
   - Scope and Checklist: follow [checklist-path.md](../checklist-path.md).
     Scope is the task list directory under `<temp_dir>/tasklist/` (`<ns>/<module>`).
     Checklist is that path with the canonical task ID of the item as `<ID>`.
     Scenario example: `<temp_dir>/checklist/deckrd/libs/T-01-02.checklist.md`.
     Case example: `T-01-02-03.checklist.md`.

### Step 2a: Reconcile an existing task list

Run only when the task list at the output path exists.
New items come from Step 2; the existing file holds item IDs and earlier items.
`tasks.md` is the source of truth for done and pending.
Every item in the `resolve` output takes its Status and checkbox from it.

1. Compare the existing frontmatter `module` and `tasks_md` with this run.
   If either differs, return `status: invalid-input` and leave the file unchanged.
2. Match each new item to an existing item by the whole `Handoff` (`TXX-YY` or `TXX-YY-ZZ`).
   A Case item lives in its own list with its own checklist path, so it never meets its Scenario item.

   | Case                                                                                  | Result                                                                                                            |
   | ------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
   | Matched existing item, `done` or not                                                  | Keep its ID. Take Title, Target, Status, and checkbox from the new item (`- [x]` only when that Status is `done`) |
   | Unmatched existing item is `done`                                                     | Keep it as is: ID, checkbox, and Status                                                                           |
   | New item has no match (a new Scenario or Case)                                        | Append it with the next free ID (`L-<max + 1>`)                                                                   |
   | Unmatched existing item is not `done`, `SCOPE: whole` (Scenario gone from `tasks.md`) | Keep it, and set Status to `removed (not in tasks.md)`                                                            |
   | Unmatched existing item is not `done`, `SCOPE: partial` (task not resolved)           | Keep it, and keep its Status as is                                                                                |

   `/deckrd tasks --force` splits a `needs-split` Case.
   It deletes the `T-` lists, so they are created anew.

   Old-format lists have items without Task ID, Scope, or Checklist. Add the missing fields to every such item, including `done` and unmatched ones. Adding them never changes Status.

   - A matched item takes them from its new item.
   - An unmatched item takes the task ID from its `Handoff` (`T01-02` → `T-01-02`).
     It takes Scope and Checklist by the Step 2 rule.

   An added field counts as a change.
3. Never renumber IDs.
4. An item omitted by `SCOPE: partial` is not a difference by itself. If nothing changed, leave the file as is and return `status: reused`.
   Otherwise rewrite the items, keep the frontmatter as is, and return `status: updated`.

### Step 3: Natural language

Use only `tasks` (id-manager has assigned the `N-` IDs).
With `tasklist`, go to [Step 3a](#step-3a-migrate-an-old-list) instead.
Take Targets and Scenarios as given.
Never split or merge Targets, assign IDs, or run `reserve-n-id.sh`.

Every line indented deeper than a `- Handoff:` line is Handoff body text.
Blank lines are included. See [id-manager](id-manager.md#operation-assign).
A line there such as `- Scenario: x` makes no item.

1. In any of these cases, return `status: invalid-input`, and write or change no file:
   - A Scenario has no `- Handoff:`.
   - A `Depends-on` title matches no Scenario title of `tasks`, or more than one.
   - A Scenario depends on itself, directly or through others (circular dependency).
2. Make one item per Scenario line (`- N-NNN-YY: <title>`).
   - Task ID: the Scenario ID, as printed (`N-007-01`, `N-1000-01`). `NNN` takes more digits over 999.
     Scenario numbers over 99 also take more digits (`N-007-100`).
     Use them as printed.
   - Target: the name on the `- N-NNN:` line above the Scenario.
   - Title: the title of the Scenario line.
   - Handoff: the Handoff body, unchanged.
   - Depends-on: match each title exactly against all Scenario titles in `tasks`, under every Target.
     Write the matched items' `L-` IDs, comma-separated, or `-` when the value is `-`.
   - Status: `pending`.
3. Order each item after the items it depends on. Otherwise keep the `tasks` order.
   Number `L-01`, `L-02`, … in this order (a later-listed Scenario can become `L-01`).
4. Output path: `<directory>/<content-slug>-<adjective>.tasklist.md`. Choose `<directory>` by [Where task lists live](#where-task-lists-live).
   - `<content-slug>`: kebab-case summary of all Targets and Scenarios, verb + noun, at most 4 words.
   - `<adjective>`: pick it with `adjective_random()`:

     ```bash
     SKILL_ROOT="<absolute path of the bdd-coder skill directory>"
     . "${SKILL_ROOT}/scripts/libs/naming.lib.sh"
     adjective=$(adjective_random)
     ```

     Always set `SKILL_ROOT` yourself (an inherited value may point to another skill).
   - If the file exists, pick another adjective. Never overwrite a task list.
5. Set Scope and Checklist of each item by [checklist-path.md](../checklist-path.md).
   - Scope: the same as the task list, which is the active module (`deckrd/libs`).
     With no active module, it is the task list file name without `.tasklist.md`.
     Example: `add-parser-calm`.
     It gives `<temp_dir>/checklist/add-parser-calm/N-007-01.checklist.md`.
   - Checklist: that path with the item's Task ID as `<ID>`.
     Example: `<temp_dir>/checklist/deckrd/libs/N-007-01.checklist.md`.
     Use the ID as printed, also over 999 (`N-1000-01.checklist.md`).

### Step 3a: Migrate an old list

An old-format natural-language list has items without Task ID, Scope, or Checklist.
`tasks` is the `assign` output for the hierarchy made from these items. Change `tasklist` in place:

1. Match each item without a Task ID to a Scenario.
   The item's Target names the `- N-NNN:` line.
   The items of one Target take its Scenarios in list order.
   If a Target's counts differ, return `status: invalid-input` and leave the file unchanged.
2. Add Task ID, Scope, and Checklist.
   Follow Step 3, items 2 and 5 for them.
   Scope comes from the frontmatter `module` and the file name of `tasklist`.
3. Change nothing else.
   Keep item IDs and checkboxes.
   Keep Status, Handoff, Depends-on, and frontmatter.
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

2. Write each item's task ID as the first field of its block.
   Use `` - Task ID: `T-01-02` `` or `` - Task ID: `N-007-01` ``.
   Write a `resolve` output Handoff inline in backticks: `` - Handoff: `T01-02` ``.
   Write a natural-language Handoff as an indented block quote under the field:

   ```markdown
   - Handoff:

     > Implement `parseConfig(path)` that reads a TOML file and returns a Config object.
     > Return an error when the file does not exist.
   ```

3. Write Scope and Checklist between `Handoff` and `Depends-on`.
   Use `` - Scope: `deckrd/libs` `` and `` - Checklist: `<path>` ``.
4. Create the task list directory if needed and write the file.
5. Check the written file:
   - No `{{` remains.
   - Every item has all eight fields.
   - Every `Depends-on` ID exists in the list.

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

| Condition                                                          | Action                                  |
| ------------------------------------------------------------------ | --------------------------------------- |
| Any Step 2 item 1 or Step 3 item 1 case; `tasks` is neither output | `status: invalid-input`; no file        |
| Existing task list has another `module` or `tasks_md`              | `status: invalid-input`; file unchanged |
| Step 2a changes nothing (omitted items are ignored)                | `status: reused`; file unchanged        |
| Step 2a changes the existing task list                             | `status: updated`; reconciled (Step 2a) |
| A `TASK:` line has status `needs-split`                            | Item gets that status; list is written  |

## Constraints

- `decompose` writes only its step 6 prompt file, and deletes it.
- Write only to a directory from [Where task lists live](#where-task-lists-live), or to the given `tasklist`.
- Never read `tasks.md` to resolve tasks. Never edit `tasks.md` or `session.json`.
- Never write code or run tests.
- One task list per invocation.
- Change an existing task list only through Step 2a or Step 3a. Never drop an item and never renumber IDs.
- Do not commit. Git operations belong to the user.
