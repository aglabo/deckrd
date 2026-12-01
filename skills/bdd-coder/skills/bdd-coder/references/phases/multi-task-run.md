<!-- textlint-disable
  ja-technical-writing/sentence-length -->

# Multi-task run

Runs several Scenarios in one invocation, one after another. Each Scenario is still one task and one delegation.

| Form               | Pattern                              | Selects                                                                            |
| ------------------ | ------------------------------------ | ---------------------------------------------------------------------------------- |
| Range              | `^T-?[0-9]{2}-[0-9]{2}\.\.[0-9]{2}$` | Scenarios `YY` to `ZZ` of the Target (`T01-01..03` = `T01-01`, `T01-02`, `T01-03`) |
| All under a Target | `^T-?[0-9]{2}-\*$`                   | Every Scenario of the Target                                                       |

Quote `T01-*` in a shell so that it is not expanded as a glob.

## Resolve the selection (before any code is written)

A stop in steps 1 to 4 ends the session (Phase 6), and nothing runs.

1. Spawn id-manager [`resolve`](../roles/id-manager.md#resolve) with the input
   (a range such as `T01-01..03`, or `T01-*`) as `instruction`, without rewriting it, and `tasks_md`.
   When it returns `invalid-input` ([Invalid input](../roles/id-manager.md#invalid-input)),
   report `DETAIL` and stop. For example:
   - The reverse range `T01-03..01`: report the range error.
   - `T01-01..09` when `tasks.md` has no `T-01-09`: report the ID that `DETAIL` names.
   - `T01-01..03` when `tasks.md` has no `T-01-02`: the same, for a number inside the range.
2. Spawn [tasklist-builder](../roles/tasklist-builder.md) with the same input, the output of `resolve`
   (the `MODULE:` and `TASK:` lines), and `tasks_md`, as in the [Phase 1a Role calls](tasklist-checklist.md#role-calls).
   It returns the task list of the Target, such as `T-01.tasklist.md`. Keep its path as TASKLIST PATH.
   When it returns `STATUS: updated`, show the `CHANGED` line to the user.
3. Build the queue. It replaces the single [Item selection](tasklist-checklist.md#item-selection) of Phase 1a:
   do not ask which item to run, even with several `pending` items.
   Match each `TASK:` line to the item with the same `Task ID` field.
   The orchestrator queues these items in Scenario number order, by Task ID, not by item ID (`L-XX`).
   An item with no `TASK:` line is not queued, such as `T-01-03` in the list when the input is `T01-01..02`.
   A range includes both ends, so `T01-02..02` gives a queue of one item, `T-01-02`.
4. When a selected item is `needs-split` or `removed`, name the item, give its [remedy](#remedies), and stop.
   Selected items are the items that match a `TASK:` line. `T01-*` also selects every `removed` item,
   which has no `TASK:` line
   ([Step 2a](../roles/tasklist-builder.md#step-2a-reconcile-an-existing-task-list) sets that Status).
   A range that names a Scenario gone from `tasks.md` has already stopped at step 1.
5. Drop the `done` items and tell the user which ones were skipped.
   The item's `Status` decides. tasklist-builder has already reopened a `done` item whose `TASK:` line is not `done`.
   If no item is left, report "nothing to run" and end the session (Phase 6).
6. Write the [session entry](../session-resume.md#session-entry) with `tasklist` (TASKLIST PATH),
   `queue` (the remaining item IDs in queue order, such as `["L-01","L-02"]`), `index: 0`, `item: queue[0]`,
   `checklist: null`, and `status: in-progress`.

## Run the queue

- Phase 0 runs once for the whole invocation.
- Run the items one at a time in `queue` order:
  `T01-01..03`, all `pending`, runs `T-01-01`, `T-01-02`, then `T-01-03`.
  `T01-*` runs every `pending` Scenario of the Target in Scenario number order, and no `done` one.
- [Check each item](#check-each-item) before it starts.
- For each item, run Phase 1b to Phase 5 as a full pass.
  Each item has its own checklist, the file recorded in its `Checklist` field.
  In [Phase 1b](tasklist-checklist.md#phase-1b-checklist-build), pass checklist-builder only the item's `Handoff`,
  `Task ID`, and `Checklist`, plus `tasks_md`, `directory`, and the path arguments, as that section defines them.
  Never pass the task list to checklist-builder, however many items it has.
  The `checklist` of the [session entry](../session-resume.md#session-entry) stays `null` until checklist-builder
  returns the path; then save the returned path in it.
  For `INTERRUPTED: <path>`, take `<path>` as the item's checklist path and continue with that file
  without rebuilding it ([Checklist-builder results](tasklist-checklist.md#checklist-builder-results)).
  A stale checklist comes back rebuilt, with `CHECKLIST:` and `REBUILT:` lines.
- Quality gate, code review, and write-backs belong to the item. After its Phase 3, run
  [Phase 4](quality-gate.md) for that item. Only when Phase 4 passes and the
  [unexpected-file check](#unexpected-files) finds nothing, run [Phase 5](write-back.md) for it.
- An item is complete when Phase 4 passed, the unexpected-file check found nothing, and Phase 5 found
  the [invocation complete](write-back.md#complete-invocation).
  While a next item remains, in [Step 4c](write-back.md#step-4c-session-entry) advance `index` and `item`
  and set `checklist: null`. Finish Phase 5, including its Step 5 report, then go on to that item.
  After the last item, set `status: done` in Step 4c, finish the Step 5 report, and end the session (Phase 6).
- Never commit or push, not even between items. All changes stay in the working tree.

### Check each item

Before an item starts, the first one and a resumed one included, read its `Status` in TASKLIST PATH:
the list can change after the queue is built.

| `Status`                   | Action                                                                           |
| -------------------------- | -------------------------------------------------------------------------------- |
| `pending`                  | Run the item                                                                     |
| `done`                     | Skip it and tell the user: advance as in Step 4c, or set `status: done` if last  |
| `needs-split` or `removed` | [Stop](#stop-on-failure) at this item, give its [remedy](#remedies), and keep it |

For a `needs-split` or `removed` item here, tell the user to run the range or `T01-*` again after the remedy,
not `--resume`: only that run reads `tasks.md` again for a recorded checklist and builds a new queue.

### Remedies

- `needs-split`: split the Case in tasks.md, by hand or via `/deckrd tasks`.
- `removed`: restore the Scenario in `tasks.md`, or delete the item from the task list.

### Unexpected files

Just before the first Phase 3 delegation of an item, record each path of
`git -C "<repository root>" status --porcelain=v1 -z --untracked-files=all`, read as
[Phase 0](../workflow.md#phase-0-environment-detection) does, with the value of
`git -C "<repository root>" hash-object -- "<path>"` for each file that exists.
Take this first record after Phase 1b, including its [Gaps](tasklist-checklist.md#gaps) steps,
and also when a resumed item skips Phase 1b. After Phase 4 passes and before Phase 5, record them again.
A path that is new, gone, or has another hash changed after the first record.
When such a path is one that the item should not touch, stop. Changes made before the first record
do not stop the run on their own. They come from the user, earlier items, or `add-gaps` in Phase 1b.
The Phase 5 write-backs come after this check.

## Stop on failure

- **Fail-fast.** Stop at the first item that does not complete: a `BLOCKED` report, a failed quality gate,
  or an unfinished Case. A changed or added [stale Case](write-back.md#stale-cases), a missing
  [`tasks_md` path](write-back.md#condition-for-tasksmd), and an [unexpected file](#unexpected-files) stop the run too.
  For a stale Case, the remedy is to uncheck each changed or added `- [x]` line in `tasks.md`,
  then run the range or `T01-*` again, not `--resume`.
  Do not run the remaining items, and do not offer "skip": later Scenarios may depend on the failed one.
- On a stop, keep `status: in-progress`, `queue`, and `index`. Report the stopped item and its cause,
  the completed items, and the items not run. Tell the user to fix the cause and run
  `/bdd-coder:bdd-coder --resume` ([Resume after a stop](#resume-after-a-stop)).
- For an unexpected file, name it and tell the user to revert or accept it before `--resume`:
  the resumed run records it as already changed.
- For a `BLOCKED` from checklist-builder, report its line and remedy
  ([Checklist-builder results](tasklist-checklist.md#checklist-builder-results)). After the Case is split,
  `--resume` continues the queue; running the Task ID instead starts a single-task run.

## Resume after a stop

`--resume` follows [Resume](../session-resume.md#resume) and runs the item `queue[index]`.

- With a recorded checklist that is not stale ([Resume](../session-resume.md#resume)),
  skip the builders and Phase 1b, and continue from the `## Progress` section of that file
  ([Continue with the recorded checklist](../session-resume.md#continue-with-the-recorded-checklist)).
- With `checklist: null`, run that item through the normal flow from Phase 1, builders included,
  as `--tasklist <tasklist> --item <item>`. When tasklist-builder returns, [check the item](#check-each-item):
  that table replaces the Item selection rule that ends the session on an unselectable item.
- When a recorded checklist or task list file does not exist, report the missing path and end the session
  (Phase 6). Do not rebuild it.

When the work continues, keep `queue` and `index`. After that item completes, go on to the later items
as in [Run the queue](#run-the-queue).
For the [Phase 1b](tasklist-checklist.md#phase-1b-checklist-build) of each later item,
read the item fields from TASKLIST PATH and `tasks_md` from the frontmatter of that list.
