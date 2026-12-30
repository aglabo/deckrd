# Session entry and resume

How the orchestrator saves and restores work in progress.

## Session entry

Work in progress is the `bdd_coder` entry of `<local_dir>/session.json`.
Task list and checklist paths the skill builds start with `<temp_dir>`
(see [checklist-path.md](checklist-path.md)). Store a `--tasklist` or `--checklist` path as is.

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

- `tasklist`: TASKLIST PATH, or `null` when Phase 1 used no task list (`--checklist`).
- `item`: Item selected in Phase 1a (multi-task run: the item running), or `null` without a task list.
- `checklist`: CHECKLIST PATH, or `null` until Phase 1b returns it.
- `queue`: Multi-task run only: item IDs to run, in order (`["L-01","L-02","L-03"]`). `null` otherwise.
- `index`: Multi-task run only: 0-based position in `queue` of the running item. `null` otherwise.
- `status`: `in-progress` from Phase 1 on; `done` when Phase 5 completes every case (and every queue item).
- `updated_at`: UTC timestamp of the last write.

Rules:

- Only the orchestrator reads or writes `bdd_coder`.
  id-manager, tasklist-builder, checklist-builder, and the bdd-coder agent never see it.
- Scenario ID and Case ID runs go through a task list too, so they record `tasklist` and `item`.
- Write the entry only with `set`, which leaves every other key untouched:

  ```bash
  DECKRD_LOCAL_DATA="<local_dir>" bash "<skill_dir>/scripts/bdd-session.sh" set \
    --tasklist "<tasklist>" --item "<item>" --checklist "<checklist>" --status "<status>" \
    --queue '<queue>' --index "<index>"
  ```

  Replace every `<...>` with the value itself, in the command you run.
  Do not use shell variables: they do not carry over between commands.
  An unset one is stored as `null`.
  `--status` is never empty.

  `set` replaces the whole `bdd_coder` entry, and `updated_at` is added by the script.
  An empty or omitted option is stored as `null`.
  So every write passes every value, including those that do not change.
  To change some values only, read the entry with `get` first ([Resume](#resume)).
  Then pass each kept value again: `queue` as its JSON array, `null` as an empty string.
  `--queue` (a JSON array such as `'["L-01","L-02"]'`) and `--index` (a number) are for a multi-task run only.
  A single-task run leaves them empty.
  An argument error or a bad file makes `set` exit 1 and change nothing.

- `set` creates no file.
  Without a session file (`/deckrd init` has not run), it exits 0 and prints a warning.
  Warn that the session cannot be saved and continue without saving it.

- Phase 1a: an item is selected: `tasklist`, `item`, `checklist: null`, `status: in-progress`.
- Phase 1b: reopen and gaps are done:
  - Keep `tasklist` / `item` (or `null`).
  - Set `checklist` and `status: in-progress`.
- Phase 5 Step 4c: every case is complete:
  - Single-task run: `status: done`.
  - Otherwise: move to the next queue item with `checklist: null`.
    See [multi-task run](phases/multi-task-run.md).

A session that ends early (`BLOCKED`, abort) keeps `status: in-progress`, so it can be resumed.

## Resume

`--resume` continues the work recorded in `bdd_coder`.
Read the entry with:

```bash
DECKRD_LOCAL_DATA="<local_dir>" bash "<skill_dir>/scripts/bdd-session.sh" get
```

The script finds `session.json` through `DECKRD_LOCAL_DATA`.
A bad file makes `get` exit 1: report the error, and do not treat it as a missing entry.

- `get` prints nothing, or `status: done`: Report "nothing to resume" and end (Phase 6).
- `queue` set: Continue the [multi-task run](phases/multi-task-run.md) from `queue[index]`.
- `checklist` set and the file exists: Use it as `--checklist`; restore TASKLIST PATH and the item.
- `checklist` is `null`, `tasklist` set and the file exists: Run as `--tasklist <tasklist> --item <item>`.
- A recorded file does not exist: Report the missing path and end the session. Do not rebuild it.

Phase 3 is finished only when all of these hold for every Case of the recorded checklist:

- `-R` / `-G` / `-F` are checked
- `### Assertions` under `## Progress` has at least one item of the Case
- every item of the Case there is `state: done` and marked `- [x]`

Checkboxes alone prove nothing: a Case's first assertion already checks them.
When the Target has a [Target checklist](checklist-path.md#target-checklists), read `## Progress` there.

If Phase 3 is finished, the run was interrupted after it. Skip Phase 3, but never skip
[Phase 4](phases/quality-gate.md): run it, then [Phase 5](phases/write-back.md).
Otherwise run Phase 3. This also applies to the item at `queue[index]` of a multi-task run.

The recorded `checklist` is the task's checklist, never a Target checklist.
Phase 3 finds and reuses the [Target checklists](checklist-path.md#target-checklists) next to it.
[dispatch.md](phases/dispatch.md#one-checklist-per-target) says what to do with a missing or extra one.

With `queue` not set and `checklist` `null`, run the recorded item even when it is `done`.
Treat it as a requested ID: tell the user, and let Phase 1b reopen it after the build.

When `tasklist` is set, read its frontmatter before you continue.
Do this also when the recorded checklist is used.

- `source: natural-language`: spawn neither id-manager nor tasklist-builder, as for an `N-` ID run.
  This applies also in a multi-task run. There is no `tasks.md`, so Phase 5 does not write back to one and
  `add-gaps` does not run.
  The one exception is a list in the old format: first
  [migrate it](phases/tasklist-checklist.md#migrating-an-old-natural-language-list), which spawns both.
- `source: tasks`: the resumed run is a Task ID input, and its `tasks_md` is the frontmatter `tasks_md`. Tell the
  user both values.
  So Phase 5 writes back to that `tasks.md`.
  Phase 1b runs `add-gaps` there for every checklist it builds.
  This includes later items of a resumed multi-task run.
- Using a recorded checklist as `--checklist` skips only its build, not the write-back.

A Target ID (`T01` or `N-007`) or `--tasklist` also restores the selected item.
Act after Phase 1a, or after reading the task list of `--tasklist` or `N-007`.
If all of these hold, select the recorded item without asking, and tell the user:

- `bdd_coder.tasklist` equals TASKLIST PATH
- `status` is `in-progress`
- the recorded `item` is still `pending` in the task list
- `--item` is not given, or names the recorded `item` (an explicit `--item` always wins)
- for `N-007`, the recorded `item` is a Scenario of that Target (a list can hold several Targets)

Run Phase 1b for the restored item even when the recorded checklist exists.
It rebuilds the checklist with every Case unchecked.
It discards its progress ([checklist-path.md](checklist-path.md#rebuild-and-resume)).
Only `--resume` reuses the checklist as is, also in a multi-task run (`queue`).
If tasks.md has changed, run the Target ID instead.
