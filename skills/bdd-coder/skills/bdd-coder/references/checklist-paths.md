<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->

# Checklist paths and `<scope>`

This file is the only shared definition of the task IDs, the input flow, the task list path,
the checklist path, and `<scope>`.
Every Role and procedure that needs any of them follows this file.
`<temp_dir>` is the temporary directory defined in `SKILL.md`.
`<local_dir>` is the deckrd local data directory.

## Task IDs

| ID form                         | Task                    | Levels, in order       |
| ------------------------------- | ----------------------- | ---------------------- |
| `T-XX`, `T-XX-YY`, `T-XX-YY-ZZ` | A task in `tasks.md`    | Target, Scenario, Case |
| `N-XX`, `N-XX-YY`, `N-XX-YY-ZZ` | A natural-language task | Target, Scenario, Case |

A Task ID is an ID of a task in `tasks.md`. `N-` IDs are not written in `tasks.md`.
As a notation, however, the `Task ID` field of a task list and the `<Task ID>` and `<TaskID>` placeholders
of the Roles stand for either a `T-` ID or an `N-` ID.

id-manager normalizes IDs. For example, it normalizes the Task ID `T01-02` to `T-01-02`.
Only id-manager numbers IDs: the orchestrator never assigns a number.
The only exception is an `N-` Case ID such as `N-01-01-01`: checklist-builder numbers it within its own Scenario.

An `N-XX` number is unique across all of `<temp_dir>`.
id-manager takes the highest `N-XX` in all task lists, checklists, and reservations of every scope,
and takes the next free number.
For example, with `N-01` in a task list of one scope and `N-03` in a checklist of another, the new number is `N-04`.
Before it returns a number, it reserves the number as the directory `<temp_dir>/id-manager/reserved/N-XX/`
([Reservation](roles/id-manager.md#reservation)), so concurrent sessions never get the same `N-XX`.

## Input flow and responsibilities

A natural-language input or a Task ID input passes through these in order:

```text
bdd-coder (orchestrator) -> id-manager -> tasklist-builder -> checklist-builder -> bdd-coder agent
```

Only tasklist-builder decides the `<scope>` and the checklist path of an item.
checklist-builder writes the checklist to the path that it receives.

`--checklist <path>` uses `<path>` as given and skips id-manager, tasklist-builder, and checklist-builder.
`--resume` with a recorded checklist uses that checklist and skips the same three.

## Checklist path

| Input                            | Checklist path                                   |
| -------------------------------- | ------------------------------------------------ |
| Task ID or natural-language item | `<temp_dir>/checklist/<scope>/<ID>.checklist.md` |
| `--checklist <path>`             | `<path>` as given                                |

`<ID>` is the canonical form of the ID: `T-XX-YY` for a Scenario ID, `T-XX-YY-ZZ` for a Case ID,
or the ID of a natural-language task-list item, such as `N-03-01`.

Examples for natural-language items:

| Input                                                                         | Checklist path                                                |
| ----------------------------------------------------------------------------- | ------------------------------------------------------------- |
| Item `N-03-01`, `active` is `deckrd/cli`                                      | `<temp_dir>/checklist/deckrd/cli/N-03-01.checklist.md`        |
| Item `N-01-01`, no `active` module, task list `add-greeting-calm.tasklist.md` | `<temp_dir>/checklist/add-greeting-calm/N-01-01.checklist.md` |

The scope keeps the same ID of different modules apart. `T-01-02` of `deckrd/libs` and of `deckrd/cli`
are separate files: `<temp_dir>/checklist/deckrd/libs/T-01-02.checklist.md` and
`<temp_dir>/checklist/deckrd/cli/T-01-02.checklist.md`.

## One task, one checklist

One task has one checklist at a time. checklist-builder does not reuse a checklist.
The only checklist it uses again is one whose implementation was interrupted.
Its path is recorded in `bdd_coder.checklist` of `<local_dir>/session.json`.

When checklist-builder runs and a file already exists at the checklist path,
the `## Progress` section and the `write_back` frontmatter key of that file decide the handling.
Apply the rows in order, and take the first one that matches:

| Checklist                                                            | Handling                                     |
| -------------------------------------------------------------------- | -------------------------------------------- |
| The `## Progress` section is missing, or a Case has no rows          | Interrupted                                  |
| A row is `red` or `green`, or `done` rows and `todo` rows are mixed  | Interrupted                                  |
| All rows are `todo`, and a row ends in `changed`                     | Interrupted                                  |
| All rows are `todo`, and `### Changed Files` has an entry            | Interrupted                                  |
| Every Case has rows, and all rows are `todo`                         | Not started: replace it with a new checklist |
| Every Case has rows, all rows are `done`, and `write_back` is `done` | Finished: replace it with a new checklist    |
| Every Case has rows, all rows are `done`, and no `write_back: done`  | Interrupted                                  |

Rows become `done` in Phase 3, before the quality gate and the write-back.
Only Phase 5 sets `write_back: done` ([write-back](phases/write-back.md#step-4d-write-back-mark)),
so a checklist without the key is not finished.

A finished checklist is built again only when its task has work again, such as an added Case.
The task then goes from done back to in progress: every `- [x]` Case of the task is unchecked, and implemented again.
No hash is compared ([Replace a finished checklist](roles/checklist-builder/build.md#replace-a-finished-checklist),
[Reopened tasks](phases/tasklist-checklist.md#reopened-tasks)).

An interrupted checklist is not created again: the run continues with that file.
The exception is a [stale](#stale-checklist) one, which checklist-builder rebuilds.
A rebuild keeps the progress of the Cases that did not change
([Rebuild a stale checklist](roles/checklist-builder/build.md#rebuild-a-stale-checklist)).

## Stale checklist

Only the checklist of a `T-` `task_id` with a `tasks_md` path can be stale. `N-` checklists are never compared.

The Cases of the task are the Case lines of `tasks_md` under `task_id`: every Case of a Scenario ID,
or the one Case of a Case ID. Hash them with:

<!-- dprint-ignore -->
```bash
bash "<skill_dir>/scripts/case-hashes.sh" "<tasks_md>" <Case ID>...
```

Pass every Case ID of the task in `tasks_md` and every Case ID in the `## Source` table of the checklist.
Each output line is `<Case ID> <hash>`, or `<Case ID> missing`.
A checkbox change in `tasks_md` does not change a hash.

| Case                                              | State   |
| ------------------------------------------------- | ------- |
| Its hash differs from the one in `## Source`      | changed |
| It is in `tasks_md` and not in `## Source`        | added   |
| It is in `## Source`, and the output is `missing` | removed |
| Otherwise                                         | same    |

A checklist is stale when a Case is changed, added, or removed, or when it has no `## Source` table.
When the script fails, do not treat the checklist as current: report the error and stop.

## Task list path

A task list is under `<temp_dir>/tasklist/`. This table defines its directory and file name:

| Source                               | Directory                            | File name                  |
| ------------------------------------ | ------------------------------------ | -------------------------- |
| Task ID                              | `<temp_dir>/tasklist/<ns>/<module>/` | `<ID>.tasklist.md`         |
| Natural language, `active` module    | `<temp_dir>/tasklist/<active>/`      | `<slug>-<adj>.tasklist.md` |
| Natural language, no `active` module | `<temp_dir>/tasklist/`               | `<slug>-<adj>.tasklist.md` |

- `<ns>/<module>` is the `module:` value in the frontmatter of `tasks_md`.
- `<active>` is the `active` module in `<local_dir>/session.json`.
- `<slug>` summarizes the content of a natural-language input, and `<adj>` is a random adjective.
- `<ID>` in this table is the canonical Task ID: `T-XX`, `T-XX-YY`, or `T-XX-YY-ZZ`.

For a range such as `T01-01..03` or the all-under-a-Target form such as `T01-*`,
`<ID>` is the Target ID: the task list is `T-01.tasklist.md`.
Each item has the checklist of its own ID.

A Scenario ID or Case ID has its own task list, even when the task list of its Target exists.
With `T-01.tasklist.md` in place, `T01-02` uses the separate file `T-01-02.tasklist.md`.

Examples for a Task ID input with `module: deckrd/libs` in `tasks_md`:

| Input        | Task list path                                           | Checklist path                                             |
| ------------ | -------------------------------------------------------- | ---------------------------------------------------------- |
| `T01-02`     | `<temp_dir>/tasklist/deckrd/libs/T-01-02.tasklist.md`    | `<temp_dir>/checklist/deckrd/libs/T-01-02.checklist.md`    |
| `T-01-02-03` | `<temp_dir>/tasklist/deckrd/libs/T-01-02-03.tasklist.md` | `<temp_dir>/checklist/deckrd/libs/T-01-02-03.checklist.md` |

## `<scope>`

| Input                                                               | `<scope>`                                                            |
| ------------------------------------------------------------------- | -------------------------------------------------------------------- |
| Task list in `<temp_dir>/tasklist/<module>/`                        | `<module>`                                                           |
| Task list in `<temp_dir>/tasklist/<ns>/<module>/`                   | `<ns>/<module>`                                                      |
| Task list directly in `<temp_dir>/tasklist/`                        | The task list file name without `.tasklist.md`                       |
| Task list outside `<temp_dir>/tasklist/`                            | None: the input is `invalid-input`                                   |
| Task list three or more directories below `<temp_dir>/tasklist/`    | None: the input is `invalid-input`                                   |
| Task ID                                                             | The `module:` value in the frontmatter of `tasks_md`                 |
| Natural language, `<local_dir>/session.json` has an `active` module | The `active` value                                                   |
| Natural language, no `active` module in `session.json`              | The file name of the task list of that input, without `.tasklist.md` |

When the directory of a task list differs from the current `active` value, the directory of the task list wins.

Examples:

| Input                                                      | `<scope>`                  |
| ---------------------------------------------------------- | -------------------------- |
| `<temp_dir>/tasklist/deckrd/libs/T-01.tasklist.md`         | `deckrd/libs`              |
| `<temp_dir>/tasklist/add-test-check-lang-neat.tasklist.md` | `add-test-check-lang-neat` |
| `T01-02`, with `module: deckrd/libs` in `tasks_md`         | `deckrd/libs`              |

## Input without a scope

When a Task ID is given and the frontmatter of `tasks_md` has no `module:`,
the input is `invalid-input`: neither a task list nor a checklist is created.

## Files at old paths

Files at old paths, such as `<temp_dir>/tasks/parse-config-calm-checklist.md`, are neither moved nor deleted.
