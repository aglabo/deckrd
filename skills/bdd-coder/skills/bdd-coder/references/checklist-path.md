<!-- textlint-disable
  ja-technical-writing/sentence-length -->

# Checklist path and scope

One task has one checklist. The checklist holds the items and the progress of the task.
There is no other progress file, except for the [Target checklists](#target-checklists) of a checklist with several Targets.

## Path

```text
<temp_dir>/checklist/<scope>/<ID>.checklist.md
```

| Part      | Value                                                                                                                                   |
| --------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `<scope>` | See the table below                                                                                                                     |
| `<ID>`    | The canonical Scenario ID (`T-01-02`) or Case ID (`T-01-02-03`) of the task, or the `N-` ID (`N-007-01`) for a natural-language request |

## `<scope>`

| Input                                                         | `<scope>`                                                                     |
| ------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| Target ID, Scenario ID, Case ID, `--tasklist`, range, `T01-*` | The directory of the task list under `<temp_dir>/tasklist/` (`<ns>/<module>`) |
| The same, and the task list has no module                     | The file name of the task list without `.tasklist.md`                         |
| Natural-language                                              | Same as its task list (the active module, or the task list file name)         |
| `--checklist <path>`                                          | None. The given path is used as is                                            |

`T-01` of one module never meets `T-01` of another because the scope is part of the path.
tasklist-builder decides `<scope>` and the checklist path of each item.
The caller passes the path to checklist-builder.

## Target checklists

A checklist with several Targets is split into one Target checklist per Target before dispatch
([dispatch.md](phases/dispatch.md#one-checklist-per-target) defines how).

- A Target checklist sits next to the task's checklist and ends in `.<Target ID>.checklist.md`.
  `<Target ID>` is the canonical form `T-XX`, never `TXX`.
- It holds the progress of its Target. The task's checklist receives only the checkbox marks,
  never `state:` or the Case Log.
- The session records the task's checklist only. Target checklists are found by their names.

## Rebuild and resume

- A run without `--resume` always builds the checklist again at the same path, with every Case unchecked.
  The old file is overwritten. No state is compared and no progress is carried over.
- A Scenario ID or Case ID that the user gives explicitly runs even when its task is done:
  tell the user first, then build the checklist again.
  A selection from a list cannot pick a `done` item.
- `--resume` is the only way to continue an interrupted task. It uses the recorded checklist as is.
  Never rebuild it.
- When a run without `--resume` finds a checklist or one of its Target checklists
  that already has a checked item or a `state:` other than `todo`, tell the user before it overwrites the file:
  the progress is discarded, and `--resume` continues it instead.
