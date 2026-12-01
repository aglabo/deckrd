<!-- textlint-disable
  ja-technical-writing/sentence-length -->

# Session entry and resume

How the orchestrator saves and restores the work in progress.

## Session entry

The work in progress is the `bdd_coder` entry of `<local_dir>/session.json`.
Stored task list and checklist paths start with `<temp_dir>`.

```json
{
  "bdd_coder": {
    "tasklist": "<temp_dir>/tasklist/deckrd/libs/T-01.tasklist.md",
    "item": "L-02",
    "checklist": "<temp_dir>/checklist/deckrd/libs/T-01-02.checklist.md",
    "queue": null,
    "index": null,
    "status": "in-progress",
    "updated_at": "2026-11-09T00:00:00Z"
  }
}
```

| Field        | Value                                                                                                                          |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------ |
| `tasklist`   | TASKLIST PATH, or `null` when Phase 1 used no task list                                                                        |
| `item`       | Item selected in Phase 1a (in a multi-task run, the item being run), or `null` without a task list                             |
| `checklist`  | CHECKLIST PATH (returned by checklist-builder, or given by `--checklist`), or `null` until it is known                         |
| `queue`      | Multi-task run only: the item IDs to run, in order (`["L-01","L-02","L-03"]`). `null` otherwise                                |
| `index`      | Multi-task run only: the 0-based position in `queue` of the item being run. `null` otherwise                                   |
| `status`     | `in-progress` from Phase 1 on; `done` when Phase 5 finds the invocation complete (in a multi-task run, of the last queue item) |
| `updated_at` | UTC timestamp of the last write                                                                                                |

Rules:

- Only the orchestrator reads or writes `bdd_coder`.
  It passes the entry to no Role: not to id-manager, tasklist-builder, checklist-builder, or the bdd-coder agent.
  The one other reader is [bdd-coder-review](../../bdd-coder-review/SKILL.md): it reads `bdd_coder.checklist`
  to find a task ID, and never writes.
- If `<local_dir>/session.json` does not exist, do not create it. Warn that the session cannot be
  saved (`/deckrd init` has not run) and continue without it.
- Replace the `bdd_coder` value as a whole, leave every other key untouched, and write through a temporary file:

  ```bash
  jq --arg tl "$TASKLIST" --arg item "$ITEM" --arg cl "$CHECKLIST" --arg st "$STATUS" \
     --argjson queue "$QUEUE" --argjson index "$INDEX" \
     --arg now "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
     'def nz: if . == "" then null else . end;
      .bdd_coder = {tasklist: ($tl | nz), item: ($item | nz), checklist: ($cl | nz),
                    queue: $queue, index: $index,
                    status: $st, updated_at: $now}' \
     <local_dir>/session.json > <local_dir>/session.json.tmp &&
    mv <local_dir>/session.json.tmp <local_dir>/session.json
  ```

  Pass an empty string for a `null` string field. Pass `null` for `QUEUE` and `INDEX` in a single-task run,
  and a JSON array (`'["L-01","L-02"]'`) and a number in a multi-task run. Do not use `select(. != "")` instead of `nz`:
  an empty value inside `{...}` makes jq output nothing, and the `mv` then empties `session.json`.
  `jaq` accepts the same filter.

| When                                                                     | Write                                                                                                                                              |
| ------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| Phase 1a: an item is selected                                            | `tasklist`, `item`, `checklist: null`, `status: in-progress`; `queue`, `index`: `null`, or kept on a resumed multi-task run                        |
| [Multi-task run](phases/multi-task-run.md): a new queue is built         | `tasklist`, `queue`, `index: 0`, `item: queue[0]`, `checklist: null`, `status: in-progress`                                                        |
| Phase 1b: checklist-builder returns the path                             | Keep `tasklist`, `item`, `queue`, `index` (each may be `null`), set `checklist`, `status: in-progress`                                             |
| `--checklist <path>` is given                                            | `checklist: <path>`, `tasklist`, `item`, `queue`, `index`: `null`, `status: in-progress`                                                           |
| Phase 5 Step 4c: the invocation is complete, and `queue` has a next item | Keep `tasklist`, `queue`; `index` + 1, `item: queue[index]`, `checklist: null`, `status: in-progress` ([multi-task run](phases/multi-task-run.md)) |
| Phase 5 Step 4c: the invocation is complete, and no item is next         | `status: done` (a single-task run, or the last queue item); keep every other field                                                                 |

A multi-task run that [skips a `done` item](phases/multi-task-run.md#check-each-item) writes the same
as the two Step 4c rows.
[Complete invocation](phases/write-back.md#complete-invocation) defines when an invocation is complete.

A session that ends early (`BLOCKED`, abort) keeps `status: in-progress`, so it can be resumed.

## Resume

`--resume` continues the work recorded in `bdd_coder`. Check the first row before the others:
they apply only to `status: in-progress`.

| `bdd_coder` state                                          | Action                                                                           |
| ---------------------------------------------------------- | -------------------------------------------------------------------------------- |
| No `bdd_coder` key, or `status: done`                      | Report "nothing to resume" and end the session (Phase 6)                         |
| `checklist` set and every recorded file exists             | [Continue with the recorded checklist](#continue-with-the-recorded-checklist)    |
| `checklist` is `null`, `tasklist` set, and the file exists | Run the normal flow, builders included, as `--tasklist <tasklist> --item <item>` |
| A recorded `tasklist` or `checklist` file does not exist   | Report the missing path and end the session (Phase 6). Do not rebuild it         |
| `checklist` and `tasklist` are both `null`                 | Report "nothing to resume" and end the session (Phase 6)                         |

Before you continue with a recorded checklist, check whether it is
[stale](checklist-paths.md#stale-checklist). For a stale one, first tell the user to change each changed or added
`- [x]` line in `tasks.md` to `- [ ]`, and wait: a task whose lines are all checked cannot be selected. Then:

- With a recorded `tasklist` whose file exists, follow the `checklist` is `null` row: the builders run,
  and checklist-builder rebuilds the file. Tell the user.
- Without one (a `--checklist` run), report each Case that is changed, added, or removed.
  Tell the user to run the Task ID. Then end the session (Phase 6).
- A checklist without a `## Source` table follows the first rule when a `tasklist` is recorded.
  Otherwise warn the user and continue with it.

`queue` does not change which row applies. When it is set and the row continues the work, it runs the item
`queue[index]` (the recorded `item`): keep `queue` and `index`, and after that item continue the
[multi-task run](phases/multi-task-run.md).

With or without `--resume`, an interrupted checklist is not created again, unless it is stale
([One task, one checklist](checklist-paths.md#one-task-one-checklist)).

### Continue with the recorded checklist

- Use `checklist` as CHECKLIST PATH, and restore TASKLIST PATH and the item.
- Skip id-manager, tasklist-builder, and checklist-builder
  (see [input flow](checklist-paths.md#input-flow-and-responsibilities)).
  Without id-manager, no `T-` or `N-` ID is renumbered.
- Do not run Phase 1b. Continue from the first row of the `## Progress` section of the checklist
  that is not `state: done`, in order. A `red` or `green` row resumes from that state.
  For a Case that is already `- [x]` in `tasks.md`, the bdd-coder agent follows
  [Phase 3 of the implementer](roles/implementer.md), which does not require a failing RED.
- When every row is `done` and `status` is still `in-progress` (for example, Phase 4 failed),
  still run Phase 3: the bdd-coder agent confirms the rows and reports, and Phases 4 and 5 use that report.
  Pass it the findings that are still open, when you know them.
- Phase 4 takes the files of earlier runs from the checklist ([session scope](phases/quality-gate.md#session-scope)).

### Run again without `--resume`

A Task ID or `--tasklist` run without `--resume` runs the builders, even when a checklist is recorded.
For an interrupted checklist, checklist-builder returns `INTERRUPTED: <path>`, and the run continues with that file.
For a stale one, it rebuilds the file and returns `CHECKLIST:` and `REBUILT:` lines.

Such a run also restores the selected item, for `--tasklist` and for every Task ID (Target, Scenario, or Case).
A range or `T01-*` restores no item: it builds a new queue.
After Phase 1a (or after reading `--tasklist`), select the recorded item without asking, and tell the user,
if all of these hold:

- `bdd_coder.tasklist` equals TASKLIST PATH
- `status` is `in-progress`
- the recorded `item` is still `pending` in the task list
- `--item` is not given, or names the recorded `item` (an explicit `--item` always wins)

Then run Phase 1b for the restored item, even when its checklist exists: that is where a change in tasks.md
reaches the checklist.
