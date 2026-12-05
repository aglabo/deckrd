<!-- textlint-disable
  ja-technical-writing/sentence-length -->

# Session entry and resume

How the orchestrator saves and restores the work in progress.

## Session entry

The work in progress is the `bdd_coder` entry of `<local_dir>/session.json`.
Task list and checklist paths that the skill builds start with `<temp_dir>`
(see [checklist-path.md](checklist-path.md)). A path given by `--tasklist` or `--checklist` is stored as is.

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

| Field        | Value                                                                                                          |
| ------------ | -------------------------------------------------------------------------------------------------------------- |
| `tasklist`   | TASKLIST PATH, or `null` when Phase 1 used no task list (`--checklist`)                                        |
| `item`       | Item selected in Phase 1a (in a multi-task run, the item being run), or `null` without a task list             |
| `checklist`  | CHECKLIST PATH, or `null` until Phase 1b returns it                                                            |
| `queue`      | Multi-task run only: the item IDs to run, in order (`["L-01","L-02","L-03"]`). `null` otherwise                |
| `index`      | Multi-task run only: the 0-based position in `queue` of the item being run. `null` otherwise                   |
| `status`     | `in-progress` from Phase 1 on; `done` when Phase 5 completes every case (every queue item in a multi-task run) |
| `updated_at` | UTC timestamp of the last write                                                                                |

Rules:

- Only the orchestrator reads or writes `bdd_coder`.
  id-manager, tasklist-builder, checklist-builder, and the bdd-coder agent never see it.
- A Scenario ID or Case ID run goes through a task list too, so it records `tasklist` and `item`.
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
- If `<local_dir>/session.json` does not exist, do not create it. Warn that the session cannot be
  saved (`/deckrd init` has not run) and continue without it.

| When                                    | Write                                                                                                                                    |
| --------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| Phase 1a: an item is selected           | `tasklist`, `item`, `checklist: null`, `status: in-progress`                                                                             |
| Phase 1b: reopen and gaps are done      | Keep `tasklist` / `item` (or `null`), set `checklist`, `status: in-progress`                                                             |
| Phase 5 Step 4c: every case is complete | `status: done` (single-task run), or move to the next queue item with `checklist: null` (see [multi-task run](phases/multi-task-run.md)) |

A session that ends early (`BLOCKED`, abort) keeps `status: in-progress`, so it can be resumed.

## Resume

`--resume` continues the work recorded in `bdd_coder`:

| `bdd_coder` state                                         | Action                                                                      |
| --------------------------------------------------------- | --------------------------------------------------------------------------- |
| Missing, or `status: done`                                | Report "nothing to resume" and end the session (Phase 6)                    |
| `queue` set                                               | Continue the [multi-task run](phases/multi-task-run.md) from `queue[index]` |
| `checklist` set and the file exists                       | Use it as `--checklist`; restore TASKLIST PATH and the item                 |
| `checklist` is `null`, `tasklist` set and the file exists | Run as `--tasklist <tasklist> --item <item>`                                |
| A recorded file does not exist                            | Report the missing path and end the session. Do not rebuild it              |

Phase 3 is finished only when all of these hold for every Case of the recorded checklist:

- `-R` / `-G` / `-F` are checked
- `### Assertions` under `## Progress` has at least one item of the Case
- every item of the Case there is `state: done` and marked `- [x]`

The checkboxes alone prove nothing: the first assertion of a Case already checks them.
When the Target has a [Target checklist](checklist-path.md#target-checklists), read `## Progress` there.

If Phase 3 is finished, the run was interrupted after it. Skip Phase 3, but never skip
[Phase 4](phases/quality-gate.md): run it, then [Phase 5](phases/write-back.md).
Otherwise run Phase 3. This also applies to the item at `queue[index]` of a multi-task run.

The recorded `checklist` is the task's checklist, never a Target checklist.
Phase 3 finds and reuses the [Target checklists](checklist-path.md#target-checklists) next to it.
[dispatch.md](phases/dispatch.md#one-checklist-per-target) says what to do with a missing or extra one.

With `queue` not set and `checklist` `null`, run the recorded item even when it is `done`: the interrupted run
had already chosen it. Treat it as a requested ID: tell the user, and let Phase 1b reopen it after the build.

When `tasklist` is set, read its frontmatter before you continue, also when the recorded checklist is used.
With `source: natural-language`, as for an `N-` ID run, spawn neither id-manager nor tasklist-builder,
also in a multi-task run. There is no `tasks.md`, so Phase 5 does not write back to one and `add-gaps` does not run.
The one exception is a list in the old format: first
[migrate it](phases/tasklist-checklist.md#migrating-an-old-natural-language-list), which spawns both.
With `source: tasks`, the resumed run is a Task ID input, and its `tasks_md` is the `tasks_md` of the frontmatter.
Tell the user both values. So Phase 5 writes back to that `tasks.md`, and Phase 1b runs `add-gaps` on it
for every checklist it builds, including those of later items in a resumed multi-task run.
Using a recorded checklist as `--checklist` skips only its build, not the write-back.

A Target ID (`T01` or `N-007`) or `--tasklist` also restores the selected item. After Phase 1a (or after reading
the task list of `--tasklist` or `N-007`), select the recorded item without asking, and tell the user,
if all of these hold:

- `bdd_coder.tasklist` equals TASKLIST PATH
- `status` is `in-progress`
- the recorded `item` is still `pending` in the task list
- `--item` is not given, or names the recorded `item` (an explicit `--item` always wins)
- for `N-007`, the recorded `item` is a Scenario of that Target (a list can hold several Targets)

Run Phase 1b for the restored item even when the recorded checklist exists: it rebuilds the checklist,
with every Case unchecked, and discards its progress (see [checklist-path.md](checklist-path.md#rebuild-and-resume)).
Only `--resume` reuses the checklist as is, also in a multi-task run (`queue`); if tasks.md has changed,
run the Target ID instead.
