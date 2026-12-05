<!-- textlint-disable
  ja-technical-writing/sentence-length -->

# Multi-task run

Runs several Scenarios in one invocation, one after another. Each Scenario is still one task and one delegation.

| Form               | Pattern                              | Selects                                                                            |
| ------------------ | ------------------------------------ | ---------------------------------------------------------------------------------- |
| Range              | `^T-?[0-9]{2}-[0-9]{2}\.\.[0-9]{2}$` | Scenarios `YY` to `ZZ` of the Target (`T01-01..03` = `T01-01`, `T01-02`, `T01-03`) |
| All under a Target | `^T-?[0-9]{2}-\*$`                   | Every Scenario of the Target                                                       |

Quote `T01-*` in a shell so that it is not expanded as a glob.

The `N-` forms (`N-007-01..03`, `N-007-*`) select by
[`N-` ID input](tasklist-checklist.md#n--id-input) instead of
[Resolve the selection](#resolve-the-selection-before-any-code-is-written).
Then write the session entry as in its step 5,
and [run the queue](#run-the-queue).

## Resolve the selection (before any code is written)

1. Run [Phase 1a](tasklist-checklist.md#phase-1a-tasklist-build) with the input as given (`T01-01..03` or `T01-*`).
   id-manager `resolve` expands it. Do not replace it with the Target ID.
2. Pick the items by `Handoff`, in Scenario number order: for a range, the Scenarios in the range;
   for `T01-*`, every Scenario item. A Case ID run has its own task list, so the Target list holds no Case items.
3. If any check fails, report it and end the session (Phase 6). Nothing runs.

   | Condition                                                                                       | Report                                                       |
   | ----------------------------------------------------------------------------------------------- | ------------------------------------------------------------ |
   | `resolve` returns `STATUS: invalid-input` (reversed range, or an ID of it is not in `tasks.md`) | `DETAIL`. Do not spawn tasklist-builder                      |
   | A selected item is `needs-split`                                                                | Name the item and split the Case via `/deckrd tasks --force` |

4. Drop the `done` and `removed` items and tell the user which ones were skipped.
   If no item is left, report "nothing to run" and end the session (Phase 6).
5. Write the [session entry](../session-resume.md#session-entry) with `queue` (remaining item IDs, in order),
   `index: 0`, and `item: queue[0]`.

## Run the queue

On `--resume`, read the task list first. If an item from `queue[index]` on has no `Checklist` field,
the list has the old format: reconcile it before you run any item.

For a list with `source: natural-language`, skip these three steps: read the list yourself and spawn no Role.

1. Run [Phase 1a](tasklist-checklist.md#phase-1a-tasklist-build) as for
   [`--tasklist`](tasklist-checklist.md#--tasklist) with `source: tasks`, including its
   [path check](tasklist-checklist.md#derived-list-path).
2. Do not select items again: keep `queue`, `index`, and `checklist` of the session entry as they are.
3. If an item from `queue[index]` on is now `needs-split` or `removed`, report it and end the session (Phase 6).

- Phase 0 runs once. For each item, run Phase 1b to Phase 5 as a full pass, with that item's `Handoff` only.
  The exception is `--resume`: see the stop rule below.
  Quality gate, code review, and write-backs belong to the item.
- An item is complete when every Case is `DONE` / `DONE_WITH_CONCERNS` and Phase 4 passed.
  A resumed item that [skipped Phase 3](../session-resume.md#resume) has no status report:
  it is complete when Phase 4 passed ([write-back.md](write-back.md#step-1-completion-per-case)).
  Then advance `index` and `item`, and set `checklist` to `null` in the same write:
  the recorded checklist belongs to the completed item.
  After the last item, set `status: done` and end the session (Phase 6).
- **Fail-fast.** Stop at the first item that does not complete: a `BLOCKED` report, a failed quality gate,
  or an unfinished Case. Do not run the remaining items, and do not offer "skip":
  later Scenarios may depend on the failed one.
- Also stop before the next item when `git status --short` / `git diff --stat` shows files this item should not touch.
- On a stop, keep `status: in-progress`, `queue`, and `index`. Report the stopped item and its cause,
  the completed items, and the items not run. Tell the user to fix the cause and run
  `/bdd-coder:bdd-coder --resume`. `--resume` reuses the recorded checklist of `queue[index]` as is, skipping Phase 1b
  for that item, so its Progress is kept. Phase 1b builds the checklists of the later items only.
  If `queue[index]` has no recorded checklist (`checklist` is `null`), build it in Phase 1b as usual.
- Never commit or push, not even between items. All changes stay in the working tree.
