<!-- textlint-disable
  ja-technical-writing/sentence-length -->

# Checklist path and scope

One task has one checklist. The checklist holds the items and the progress of the task.
There is no other progress file.

## Path

```text
<temp_dir>/checklist/<scope>/<ID>.checklist.md
```

| Part      | Value                                                                                                     |
| --------- | --------------------------------------------------------------------------------------------------------- |
| `<scope>` | See the table below                                                                                       |
| `<ID>`    | The canonical Scenario ID of the task (`T-01-02`), or `<slug>-<adjective>` for a natural-language request |

## `<scope>`

| Input                                     | `<scope>`                                                                     |
| ----------------------------------------- | ----------------------------------------------------------------------------- |
| Target ID, `--tasklist`, range, `T01-*`   | The directory of the task list under `<temp_dir>/tasklist/` (`<ns>/<module>`) |
| The same, and the task list has no module | The file name of the task list without `.tasklist.md`                         |
| Scenario ID (`T01-02`)                    | The `module:` value in the frontmatter of `tasks.md` (`<ns>/<module>`)        |
| Natural-language                          | Same as its task list (the active module, or the task list file name)         |
| `--checklist <path>`                      | None. The given path is used as is                                            |

`T-01` of one module never meets `T-01` of another because the scope is part of the path.
The orchestrator decides `<scope>` and passes it to checklist-builder.

## Rebuild and resume

- A run without `--resume` always builds the checklist again at the same path, with every Case unchecked.
  The old file is overwritten. No state is compared and no progress is carried over.
- `--resume` is the only way to continue an interrupted task. It uses the recorded checklist as is.
  Never rebuild it.
- When a run without `--resume` finds a checklist that already has a checked item or a `state:` other than `todo`,
  tell the user before it overwrites the file: the progress is discarded, and `--resume` continues it instead.
