# Multi-task run

Run several Scenarios sequentially in one invocation.
Each Scenario is one task. Consecutive tasks of the same Target share one delegation
([Groups](#groups)).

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

- Phase 0 runs once. Split the queue into [groups](#groups) and run them in queue order.
- For each group, run [Phase 1b](tasklist-checklist.md#phase-1b-checklist-build) for **every item** (one
  checklist per task). Then spawn **one** bdd-coder agent with all the checklists.
  After that, run the gates of [Phase 4](quality-gate.md) except Tests and the code review.
- After the last group, run the Tests gate (whole suite) **once**.
  Then run the code review **once**, over every file the run changed.
  Then run Phase 5 for all items and end the session (Phase 6).
- A group is complete when every Case is `DONE` / `DONE_WITH_CONCERNS` and its gates passed.
  Then advance `index` and `item` past the group, and set `checklist` to `null` in the same write.
  That write passes [every value of the entry](../session-resume.md#session-entry), including the unchanged ones.
  Items are marked `done` in Phase 5, after the code review passes.
- **Fail-fast.** Stop at the first failure.
  That is an incomplete group, a failed whole suite, or a `BLOCKED` code review.
  That means a `BLOCKED` report, a failed quality gate, or an unfinished Case. Do not run the remaining groups, and
  do not offer "skip".
- Also check `git status --short` / `git diff --stat`.
  Stop before the next group if they show files this group should not touch.
- On a stop, keep `status: in-progress`, `queue`, and `index`. Report the stopped group and its cause,
  the completed groups, and the items not run. Tell the user to fix the cause and run
  `/bdd-coder:bdd-coder --resume`.
- When `index` equals the queue length, `--resume` runs only the steps after the last group.
- `--resume` passes the recorded checklist of the group at `queue[index]` unchanged. This keeps its Progress.
  The other items of the group reuse their recorded checklists. Build only the missing ones.
- Never commit or push, not even between groups. All changes stay in the working tree.

## Groups

A group is a run of consecutive queue items with the same `Target`. It is one delegation.

- Run one checklist-builder per item, each with that item's `Handoff` only. They may run in parallel.
  Name the sibling tasks of the group to each builder, so that the checklists do not repeat Cases.
- Pass the agent all checklists of the group, in queue order, and nothing of other groups.
  Record the checklist of the group's first item in the session entry before the spawn.
- Every Case keeps its own RED → GREEN → REFACTOR cycle. Grouping never merges Cases.
- The agent runs the [task's test files](../roles/implementer.md#test-scope) only. The whole suite runs once per run.
- Split a group of 30 or more Cases as in [dispatch.md](dispatch.md#splitting-a-large-target).
