<!-- textlint-disable
  ja-technical-writing/sentence-length -->

# Phase 5: Done Check and Write-back

Start only when every bdd-coder reported `DONE` / `DONE_WITH_CONCERNS` and Phase 4 passed.

## Step 1: Completion per Case

The source of truth is the **Phase 3 status report**, not any file's checkbox state:
nothing updates `tasks.md` before this phase, and a checklist can lag behind an interrupted run.

| Phase 3 status                 | Case result                 |
| ------------------------------ | --------------------------- |
| `DONE` / `DONE_WITH_CONCERNS`  | completed — check it        |
| `BLOCKED` / `SKIPPED` / absent | not completed — leave as is |

A Case that was already `done` in the checklist before the delegation is covered by that report:
it is completed when the delegation reports `DONE` / `DONE_WITH_CONCERNS`.

Checklist items (`[T-XX-YY-ZZ-R]` or `[N-XX-YY-ZZ-R]`, `-G`, `-F`) may corroborate but MUST NOT override the report.

### Stale Cases

`tasks.md` may have changed since the checklist was built. Before Step 2, for a checklist that meets the
[condition for tasks.md](#condition-for-tasksmd), compare it with `tasks.md` as in
[Stale checklist](../checklist-paths.md#stale-checklist).

- A changed or added Case is not completed, whatever the report says. An added Case was not implemented.
  The invocation is then not [complete](#complete-invocation). Name those Cases in the Step 5 report.
  Tell the user to change each changed or added `- [x]` line in `tasks.md` to `- [ ]`, then to run the Task ID again
  (not `--resume`), which rebuilds the checklist. A Task ID whose Case lines are all checked cannot be selected.
- A removed Case is no longer a Case of this invocation, and it does not block completion.
  Name it in the Step 5 report, and say that its tests stay in the code.
- A checklist without a `## Source` table cannot be compared. checklist-builder rebuilds an interrupted one,
  so this happens with `--checklist`. Warn the user, and write back as the report says.

## Complete invocation

The invocation is complete when all of these hold. Steps 4b, 4c, and 4d depend on it.

- Every Case of the invocation is completed (Step 1). A removed [stale Case](#stale-cases) does not count.
- At least one Case remains after the removed ones are left out.
- No Case is changed or added.
- A `T-` ID does not lack the `tasks_md` path ([condition for tasks.md](#condition-for-tasksmd)).

## Condition for tasks.md

Step 2, Step 3, and the `STATUS WRITE-BACK (tasks.md)` block of Step 5 run only for a `T-` ID
whose checklist file records a path in the `tasks_md` frontmatter key.
Otherwise, skip all three and never read or write `tasks.md`. This applies to:

- A `T-` ID with `tasks_md: -` or no `tasks_md` key.
- An `N-` ID: `N-` tasks are not in `tasks.md`.

Step 4 (checklist file) and Step 4b (task list) still run in these cases, each as its heading defines.

For such a `T-` ID, `tasks.md` stays out of date, so the invocation is not [complete](#complete-invocation).
Warn the user in the Step 5 report: add `tasks_md: <path of tasks.md>` to the frontmatter of the checklist,
then run `/bdd-coder:bdd-coder --resume`. Only when there is no session entry, run
`/bdd-coder:bdd-coder <Task ID> --checklist <checklist path>` instead: it clears a recorded queue.

## Step 2: Case checkboxes in tasks.md

In the file at the `tasks_md` path:

1. Normalize each completed Case ID to `T-XX-YY-ZZ` and find `- [ ] **T-XX-YY-ZZ**: <description>`.
   An invocation-form ID (`T01-02`) names a Scenario: it covers the Cases of `T-01-02` that the checklist holds,
   never a Case line that the checklist does not have.
2. Replace only the marker `- [ ]` with `- [x]`. Leave the description and the
   `Target` / `Scenario` / `Expected` lines untouched. A line already checked (`[x]` or `[X]`) stays as is.
3. Report in Step 5 any completed Case that has no matching line.

## Step 3: Task Summary

Recalculate the Status column **only** for the Test Targets implemented in this invocation,
by counting their `**T-XX-YY-ZZ**` Case lines.

| Checked Cases | Status                                                            |
| ------------- | ----------------------------------------------------------------- |
| all           | `done`                                                            |
| some          | `in progress`                                                     |
| none          | leave unchanged (never regress an `in progress` row to `pending`) |

Change nothing else in `tasks.md`.

## Step 4: Checklist file (all inputs, `T-` and `N-` IDs)

1. For every completed Case, confirm its `-R` / `-G` / `-F` items are `[x]`. Check any that were left,
   and list them in the Step 5 report.
2. Check the refactor gates here, not in bdd-coder (a split checklist hides parts of a Scenario from each instance):
   - `[T-XX-YY-TF]` or `[N-XX-YY-TF]` when every Case of the Scenario in the checklist has `-R` / `-G` / `-F` checked
   - `[T-XX-CF]` or `[N-XX-CF]` when every Scenario of the Target in the checklist has `-TF` checked
   - A gate that does not hold yet stays unchecked; that is not an error
3. Set the Test Target status: update the per-target status field if the file has one;
   otherwise add `<!-- status: done -->` or `<!-- status: in-progress -->` below the target heading.

## Step 4b: Task list (`T-` and `N-` IDs, only when TASKLIST PATH was used)

1. If the invocation is [complete](#complete-invocation), set the selected item to `- [x]` and `Status: done`.
   Do not touch other items.
2. Add `NEXT` to the report as [tasklist-builder](../roles/tasklist-builder.md#step-5-return-the-summary) defines it:
   the first `pending` item, in list order, whose `Depends-on` items are all `done`.
   A `Depends-on` of `-` meets this condition. Write `NEXT: <item ID> → <Handoff>`:
   - `T-` item: `<Handoff>` is the short form, such as `T01-02`.
   - `N-` item: end the `NEXT` line after `→` and put the block quote of the item below it, every line unchanged.
   - No such item, including when every `pending` item left has a `Depends-on` item that is not `done`: `NEXT: none`.
3. Add `/bdd-coder:bdd-coder --tasklist <TASKLIST PATH>` to the report.

## Step 4c: Session entry

If the invocation is [complete](#complete-invocation), set `status: done` in the
[session entry](../session-resume.md#session-entry). Otherwise leave `in-progress` and add
`/bdd-coder:bdd-coder --resume` to the report.

In a [multi-task run](multi-task-run.md), "this invocation" means the current item. While later items remain
in `queue`, advance `index` and `item` and set `checklist: null` instead; set `status: done` only after the last one.

## Step 4d: Write-back mark

If the invocation is [complete](#complete-invocation), and Steps 2 to 4c that apply are written, set `write_back: done`
in the frontmatter of the checklist, adding the key when it is missing. Otherwise leave it.
Do this for every input, in single-task and multi-task runs, even when there is no `session.json`.
Without the mark, the next run treats the checklist as
[interrupted](../checklist-paths.md#one-task-one-checklist).

## Step 5: Report

Output these blocks:

- `STATUS WRITE-BACK (tasks.md)`, including its `not found in tasks.md` lines: only under the
  [condition for tasks.md](#condition-for-tasksmd).
- `CHECKLIST BACKFILL`: `T-` and `N-` IDs.

```text
STATUS WRITE-BACK (tasks.md):
  T-01-01-01  [x]
  T-01-01-02  [x]
  T-01: done        (2/2 cases checked)
  T-02: in progress (1/3 cases checked — 2 cases remain)
  T-03-01-01  not found in tasks.md — skipped

CHECKLIST BACKFILL:
  T-01-01-02-F  [x]  (left unchecked by the bdd-coder instance)
```
