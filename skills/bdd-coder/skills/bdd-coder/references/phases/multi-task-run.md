# Multi-task run

Run several Scenarios sequentially in one invocation. Each Scenario is one task and one delegation.

| Form               | Pattern                              | Selects                                                                            |
| ------------------ | ------------------------------------ | ---------------------------------------------------------------------------------- |
| Range              | `^T-?[0-9]{2}-[0-9]{2}\.\.[0-9]{2}$` | Scenarios `YY` to `ZZ` of the Target (`T01-01..03` = `T01-01`, `T01-02`, `T01-03`) |
| All under a Target | `^T-?[0-9]{2}-\*$`                   | Every Scenario of the Target                                                       |

Quote `T01-*` in a shell to prevent glob expansion.

`N-` forms (`N-007-01..03`, `N-007-*`): select by
[`N-` ID input](tasklist-checklist.md#n--id-input) instead of
[Resolve the selection](#resolve-the-selection-before-any-code-is-written).
Then write the session entry as in its step 5, and [run the queue](#run-the-queue).

## Resolve the selection (before any code is written)

1. Run [Phase 1a](tasklist-checklist.md#phase-1a-tasklist-build) with the input as given (`T01-01..03` or `T01-*`).
   id-manager `resolve` expands it. Do not replace it with the Target ID.
2. Pick items by `Handoff`, in Scenario number order.
   - Range: the Scenarios in the range.
   - `T01-*`: every Scenario item. A Case ID run has its own task list, so the Target list holds no Case items.
3. If any check fails, report it and end the session (Phase 6). Nothing runs.

   - `resolve` returns `STATUS: invalid-input` (reversed range, or an ID of it is not in `tasks.md`): report
     `DETAIL`. Do not spawn tasklist-builder.
   - A selected item is `needs-split`: name the item and split the Case via `/deckrd tasks --force`.

4. Drop `done` and `removed` items and tell the user which were skipped.
   If none is left, report "nothing to run" and end the session (Phase 6).
5. Write the [session entry](../session-resume.md#session-entry) with `queue` (remaining item IDs, in order),
   `index: 0`, and `item: queue[0]`.

## Run the queue

On `--resume`, read the task list first.
An item from `queue[index]` on may lack a `Checklist` field.
Then the list has the old format. Reconcile it before running any item.

For a list with `source: natural-language`, skip these three steps.
Read the list yourself and spawn no Role.

1. Run [Phase 1a](tasklist-checklist.md#phase-1a-tasklist-build) as for
   [`--tasklist`](tasklist-checklist.md#--tasklist) with `source: tasks`, including its
   [path check](tasklist-checklist.md#derived-list-path).
2. Do not reselect items: keep the session entry's `queue`, `index`, and `checklist`.
3. Check the items from `queue[index]` on.
   If one is now `needs-split` or `removed`, report it and end the session (Phase 6).

- Phase 0 runs once. For each item, run Phase 1b to Phase 5 as a full pass, with that item's `Handoff` only.
  Exception, `--resume`: see the stop rule below.
  Quality gate, code review, and write-backs belong to the item.
- An item is complete when every Case is `DONE` / `DONE_WITH_CONCERNS` and Phase 4 passed.
  A resumed item that [skipped Phase 3](../session-resume.md#resume) has no status report.
  It is complete when Phase 4 passed ([write-back.md](write-back.md#step-1-completion-per-case)).
  Then advance `index` and `item`, and set `checklist` to `null` in the same write.
  After the last item, set `status: done` and end the session (Phase 6).
- **Fail-fast.** Stop at the first item that does not complete.
  That means a `BLOCKED` report, a failed quality gate, or an unfinished Case. Do not run the remaining items, and
  do not offer "skip".
- Also check `git status --short` / `git diff --stat`.
  Stop before the next item if they show files this item should not touch.
- On a stop, keep `status: in-progress`, `queue`, and `index`. Report the stopped item and its cause,
  the completed items, and the items not run. Tell the user to fix the cause and run
  `/bdd-coder:bdd-coder --resume`.
- `--resume` reuses `queue[index]`'s recorded checklist unchanged. It skips Phase 1b for that item and keeps its
  Progress. Phase 1b builds the checklists of later items only.
  If `queue[index]` has no recorded checklist (`checklist` is `null`), build it in Phase 1b as usual.
- Never commit or push, not even between items. All changes stay in the working tree.
