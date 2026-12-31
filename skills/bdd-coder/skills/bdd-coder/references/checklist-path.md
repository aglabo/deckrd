# Checklist path and scope

One task has one checklist, holding the task's items and progress.
There is no other progress file, except [Target checklists](#target-checklists) for a multi-Target checklist.

## Path

```text
<temp_dir>/checklist/<scope>/<ID>.checklist.md
```

- `<scope>`: see the table below.
- `<ID>`: One of these:
  - The task's canonical Scenario ID (`T-01-02`).
  - The task's canonical Case ID (`T-01-02-03`).
  - The natural-language `N-` ID (`N-007-01`).

## `<scope>`

| Input                                                         | `<scope>`                                                                |
| ------------------------------------------------------------- | ------------------------------------------------------------------------ |
| Target ID, Scenario ID, Case ID, `--tasklist`, range, `T01-*` | The task list's directory under `<temp_dir>/tasklist/` (`<ns>/<module>`) |
| The same, and the task list has no module                     | The task list file name without `.tasklist.md`                           |
| Natural-language                                              | Same as its task list (the active module, or the task list file name)    |
| `--checklist <path>`                                          | None. The given path is used as is                                       |

tasklist-builder decides `<scope>` and the checklist path of each item.
The caller passes the path to checklist-builder.

## Target checklists

Before dispatch, split a multi-Target checklist.
Make one checklist per Target
([dispatch.md](phases/dispatch.md#one-checklist-per-target) defines how).

- A Target checklist sits next to the task's checklist and ends in `.<Target ID>.checklist.md`.
  `<Target ID>` is the canonical form `T-XX`, never `TXX`.
- It holds its Target's progress. The task's checklist receives only the checkbox marks,
  never `state:` or the Case Log.
- The session records only the task's checklist. Target checklists are found by name.

## Rebuild and resume

- A run without `--resume` always builds the checklist again.
  It uses the same path, with every Case unchecked.
  The old file is overwritten. No state is compared and no progress is carried over.
- An explicitly given Scenario ID or Case ID runs even when its task is done.
  In that case, tell the user first, then build the checklist again.
  A selection from a list cannot pick a `done` item.
- `--resume` is the only way to continue an interrupted task. It uses the recorded checklist as is.
  Never rebuild it.
- A run without `--resume` may find a checklist or Target checklist with progress.
  Progress means a checked item or a `state:` other than `todo`.
  Then tell the user before the run overwrites the file.
  Say that the progress is discarded, and that `--resume` continues it instead.
