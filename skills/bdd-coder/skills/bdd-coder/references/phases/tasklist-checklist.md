<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->

# Phase 1: Tasklist Resolve and Checklist Build

Pick exactly one task and get its checklist. Read [session-resume.md](../session-resume.md)
before you write the session entry, handle `--resume`, or restore a selected item.

## Spawning the Roles

Only the orchestrator (this skill) spawns these Roles. An agent never spawns another agent:
it returns its output to the orchestrator, which passes it to the next Role.

Every Role call in this phase passes `skill_dir`, `local_dir`, and `temp_dir`: the path arguments
defined in [Spawning a Role](../../SKILL.md#spawning-a-role).
The inputs listed for each call below come in addition to them.

When id-manager, tasklist-builder, or checklist-builder returns `invalid-input`,
report `DETAIL` to the user and end the session (Phase 6). No later step runs.
Do the same when id-manager returns `STATUS: failed` for `resolve` or `assign`.
The [Gaps](#gaps) steps handle their own `failed` results.

## Input routing

| Input                                                         | Phase 1a: id-manager -> tasklist-builder            | Phase 1b: checklist-builder `instruction`     |
| ------------------------------------------------------------- | --------------------------------------------------- | --------------------------------------------- |
| Natural-language                                              | Interpret and split -> `assign` -> tasklist-builder | `Handoff` of the selected item                |
| Target ID (`T01`)                                             | `resolve` -> tasklist-builder                       | `Handoff` of the selected item (`T01-02`)     |
| Scenario ID (`T01-02`)                                        | `resolve` -> tasklist-builder                       | `Handoff` of the only item                    |
| Case ID (`T-01-02-03`)                                        | `resolve` -> tasklist-builder                       | `Handoff` of the only item                    |
| Range (`T01-01..03`)                                          | `resolve` -> tasklist-builder                       | `Handoff` of each item in the range, in order |
| All under a Target (`T01-*`)                                  | `resolve` -> tasklist-builder                       | `Handoff` of each `pending` item, in order    |
| `--tasklist <path> [--item L-02]`, `source: tasks`            | `resolve` -> tasklist-builder                       | `Handoff` of the `--item` or selected item    |
| `--tasklist <path> [--item L-02]`, `source: natural-language` | tasklist-builder                                    | `Handoff` of the `--item` or selected item    |

For a range or `T01-*`, follow [multi-task-run.md](multi-task-run.md).

### Inputs that use an existing checklist

- `--checklist <path>`: skip id-manager, tasklist-builder, and checklist-builder.
  Use `<path>` as given as **CHECKLIST PATH**, and save it in the [session entry](../session-resume.md#session-entry).
- `--resume`: follow [Resume](../session-resume.md#resume). When it continues with the recorded `checklist`,
  skip id-manager, tasklist-builder, and checklist-builder, and use that checklist.

## Phase 1a: Tasklist Build

### Natural-language split

The orchestrator interprets the request and splits it into a Target hierarchy.
When this needs to look at the code, the orchestrator investigates it itself (Read, Grep, Glob, or a semantic
code search tool). explore-agent only detects the environment, so do not spawn it for this.

When the target of the request is unclear, the orchestrator asks the user directly.
Such questions are allowed until the split is final in Phase 1a.
Finalize the split from the answers, then call `assign`. After the split is final, ask no scope questions.

Write the hierarchy in this form, the [input of `assign`](../roles/id-manager.md#assign):

```text
- Target: <name>
  - Scenario: <title>
    - Handoff: <handoff>
    - Depends-on: <dependencies>
```

Every Scenario has a `Handoff` and a `Depends-on`. `Depends-on` is one line: the titles of the Scenarios
it depends on, separated by commas, or `-` when there are none.
So a Scenario title contains no comma, is unique in the whole hierarchy, and is not `-`.

Each `Handoff` is complete within its own item: checklist-builder receives only that one,
so it names the target and the behaviors without relying on another item or on the conversation.
It includes the constraints of the request that apply to the item.
Do not mention the content of other items.

Before `assign`, check that the hierarchy has no omissions and no duplicates:
the Scenarios cover the whole request, and no two of them cover the same behavior.
Also check that, for each Target, the Scenarios and their Handoffs cover the normal, error, and edge categories
([5 category criteria](../roles/checklist-builder/build.md#wbs-100-rule-and-mece-principle)),
unless the request excludes one: checklist-builder adds no Case for a missing category of an `N-` item.

### Role calls

When tasklist-builder returns, [select the item](#item-selection) and go on to checklist-builder in Phase 1b.
A range or `T01-*` builds a queue instead ([multi-task run](multi-task-run.md#resolve-the-selection-before-any-code-is-written)).

For a Task ID input, pass `tasks_md` as `<docs_dir>/<namespace>/<module>/tasks/tasks.md`.
`<docs_dir>` is the environment variable `DECKRD_DOCS`, else `DECKRD_DOCS_DIR`, else `docs/.deckrd`.
A variable that is unset or empty does not count. Check the variables first.
Pass the path relative to the project root. Make it absolute only when the file is outside the project root.
`/deckrd tasks` records this form in its task lists, and tasklist-builder rejects a rerun
whose `tasks_md` differs from the list. For `--tasklist`, pass the frontmatter value unchanged.

For a Task ID input, spawn the two Roles in this order:

1. Spawn **id-manager** ([Role](../roles/id-manager.md#resolve)) with `operation: resolve`,
   `instruction` (the Task ID input), and `tasks_md`.
2. Spawn **tasklist-builder** ([Role](../roles/tasklist-builder.md)) with `input` (the Task ID input),
   `tasks` (the output of `resolve`, unchanged), and `tasks_md`.

For a natural-language input, the orchestrator first [interprets the request and splits it](#natural-language-split)
into a Target hierarchy. Then:

1. Spawn **id-manager** ([Role](../roles/id-manager.md#assign)) with `operation: assign` and
   `instruction` (the Target hierarchy).
2. Spawn **tasklist-builder** with `input=natural-language` and `tasks` (the output of `assign`, unchanged).

`assign` creates the `N-` tasks and [reserves](../roles/id-manager.md#reservation) their numbers
before the task list and the session entry are written. Another session therefore never gets the same `N-XX`.

With two or more natural-language requests, run these two steps for one request at a time.

For `--tasklist <path>`, read `source` in the frontmatter of the list.

- `source: tasks`: spawn **id-manager** with `operation: resolve`, `instruction` (the frontmatter `task_id`),
  and `tasks_md` (the frontmatter `tasks_md`). Then spawn **tasklist-builder** with `input` (`--tasklist <path>`),
  `tasks` (the output of `resolve`, unchanged), and that `tasks_md`.
- `source: natural-language`: the items already have `N-` IDs, so do not run `assign`.
  Spawn **tasklist-builder** with `input` (`--tasklist <path>`).

### Item selection

When tasklist-builder returns `created`, `reused`, or `updated`, keep the returned path as **TASKLIST PATH**.

Select exactly one item. A range, `T01-*`, and a resumed queue do not use the rules below:
they follow the [multi-task run](multi-task-run.md). Before you ask, check whether [Resume](../session-resume.md#resume)
restores the recorded item without asking.

- `--item <L-XX>`: use that item without asking.
  When the list has no such item, report the reason and end the session (Phase 6).
- Exactly one `pending` item: use it without asking.
- Two or more `pending` items: show the list (ID / Title / Status) and ask which one to run.
  Default: the first `pending` item whose `Depends-on` items are all `done`.
- `needs-split`, `done`, and `removed` items cannot be selected. For `needs-split`, tell the user to split
  the Case in tasks.md (by hand or via `/deckrd tasks`), then run the same Target ID again.
  When `--item` names such an item, report the reason and end the session (Phase 6).
- On `updated`, show the `CHANGED` line before selecting.
- No `pending` item: report it and end the session (Phase 6).

Then write the [session entry](../session-resume.md#session-entry).
Its `checklist` stays `null` until Phase 1b returns the path.

## Phase 1b: Checklist Build

Spawn **checklist-builder** ([Role](../roles/checklist-builder.md)) for the selected item with these
[inputs](../roles/checklist-builder/io.md#inputs):

| Input            | Value                                      |
| ---------------- | ------------------------------------------ |
| `instruction`    | The `Handoff` of the item                  |
| `task_id`        | The `Task ID` of the item                  |
| `checklist_path` | The `Checklist` of the item                |
| `tasks_md`       | `T-` item only: the `tasks_md` of Phase 1a |
| `directory`      | Repository root                            |

Pass only these inputs and the path arguments `skill_dir`, `local_dir`, and `temp_dir`.
For an `N-` item, do not pass `tasks_md`.

Never pass the task list or `scope` to checklist-builder.
Do not pass the task list to bdd-coder either: it lists other tasks, which breaks "1 delegation = 1 task"
(`docs/.deckrd/rules/deckrd-rule-bdd-cycle.md`). "Pass the list and say to do only `L-02`" breaks it too.

tasklist-builder decides the `<scope>` and the checklist path of each item, as
[checklist-paths.md](../checklist-paths.md#checklist-path) and its [`<scope>`](../checklist-paths.md#scope) section define.
checklist-builder writes the checklist to the `checklist_path` that it receives.

### Checklist-builder results

When the path is returned, keep it as **CHECKLIST PATH**
and write the [session entry](../session-resume.md#session-entry).

A checklist is not reused. The only checklist used again is one whose implementation was interrupted
([One task, one checklist](../checklist-paths.md#one-task-one-checklist)).
For an unfinished checklist that is not stale, checklist-builder returns `INTERRUPTED: <path>`:
tell the user, keep `<path>` as **CHECKLIST PATH**, write the session entry, and continue with that file.
Do NOT rebuild or replace it.

When a `REBUILT` line comes with the path, show it to the user. For removed Cases, say that their tests
stay in the code.

If checklist-builder reports `BLOCKED` (a Case lists more than one input), it wrote no checklist:

1. Report the `BLOCKED` line verbatim, with the remedy: split the Case in tasks.md, by hand or via
   `/deckrd tasks`. Then re-run bdd-coder with the Task ID.
   For an `N-` ID, the remedy is to split the task, as the line says.
2. End the session (Phase 6). Do NOT expand the inputs yourself or fall back to a natural-language checklist.

In a multi-task run, the re-run is `--resume` ([Stop on failure](multi-task-run.md#stop-on-failure)).

### Reopened tasks

A task or a Case added to `tasks.md` turns done work back into work in progress.
Run these steps for a `T-` item after checklist-builder returns the path, and before [Gaps](#gaps):

1. When a `REPLACED` line comes with the path, uncheck each Case that it names, without any further condition.
   Replace `<Case IDs>` with those IDs, separated by `|`:

   <!-- dprint-ignore -->
   ```bash
   tmp="<temp_dir>/tasks-uncheck-$$.md"
   sed -E 's/^([[:space:]]*)- \[[xX]\] (\*\*(<Case IDs>)\*\*)/\1- [ ] \2/' "<tasks_md>" >"$tmp" &&
     cat "$tmp" >"<tasks_md>" && rm "$tmp"
   ```

   Tell the user which Cases were unchecked. When the command fails, report the error and end the session (Phase 6).
2. In the Task Summary table of `tasks_md`, when the row of the item's Target is `done` and the Target has a
   `- [ ]` Case line, set that row to `in progress`. This also covers an added Scenario.

Change nothing else in `tasks.md`.

### Gaps

When checklist-builder returns `GAPS` lines, make a task list for them in this order:

1. Spawn **id-manager** ([Role](../roles/id-manager.md#add-gaps)) with `operation: add-gaps`,
   `instruction` (the `GAPS` lines, unchanged), and `tasks_md`.
2. Spawn **id-manager** with `operation: resolve`, `instruction` (the added Target ID in `ADDED`), and `tasks_md`.
3. Spawn **tasklist-builder** with `input` (that Target ID),
   `tasks` (the output of `resolve`, unchanged), and `tasks_md`.

Then tell the user the added IDs (the `ADDED` line) and continue with the current item.

Steps 2 and 3 need an `ADDED` line. Without one, skip them and continue with the current item:

- `STATUS: reused`: the tasks are already in `tasks.md`.
- `STATUS: failed`: no task was added. Warn the user with `DETAIL` and the `GAPS` lines.

This also applies when step 2 returns `failed`: warn the user, skip step 3, and continue with the current item.

Without a `GAPS` line, do not run `add-gaps`.
