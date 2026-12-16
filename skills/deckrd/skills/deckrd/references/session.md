---
title: Session Management
description: Session file location, schema, and state transition rules
---

## Session Management

## Session File Location

```bash
.local/deckrd/session.json
```

The `DECKRD_LOCAL_DATA` environment variable overrides it. Default: `<repo-root>/.local/deckrd`

## Session Schema

```json
{
  "active": "<namespace>/<module>",
  "lang": "ja",
  "prog": "typescript",
  "ai_model": "sonnet",
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-01T00:00:00Z",
  "modules": {
    "<namespace>/<module>": {
      "current_step": "spec",
      "completed": ["module", "req"],
      "documents": {
        "requirements": "requirements.md",
        "specifications": "specifications.md"
      },
      "test_scope": "NOR"
    }
  }
}
```

## Fields

| Field                    | Type   | Description                                    |
| ------------------------ | ------ | ---------------------------------------------- |
| `active`                 | string | Currently active module path                   |
| `prog`                   | string | Programming language (e.g. `typescript`, `go`) |
| `lang`                   | string | Document language (optional, default `system`) |
| `ai_model`               | string | AI model identifier (e.g. `sonnet`)            |
| `modules`                | object | Per-module session states                      |
| `modules.*.current_step` | string | Last completed step                            |
| `modules.*.completed`    | array  | All completed steps                            |
| `modules.*.documents`    | object | Generated document paths                       |
| `modules.*.test_scope`   | string | Test scope set by `module` (2-4 `A-Z0-9`)      |
| `bdd_coder`              | object | bdd-coder work in progress (optional)          |

### `prog` and `lang`

- `prog`: programming language from `init --prog` (alias `--language`). bdd-coder reads it to choose language rules.
- `lang`: document language from `init --lang`. Absent: `system`.
  `generate-doc.sh` passes it to the AI as `LANG:` unless the command gives `--lang`.
- In every deckrd command and script, `--lang` means the document language only.

Older session files stored the programming language in `lang`.
`init` (when the session already exists) and `update` move it to `prog`.
`project --prog` and `module` (when it sets a prog) drop it and store the given language as `prog`.
They do so only when `prog` is absent (missing, null or empty).
The `lang` value must also be a language `init --prog` supports (`bash` included).
A document language such as `ja` stays in `lang`. Every other key is kept.
An existing `prog` always wins over the old `lang`, and a given `--prog` wins over both.

The old `language` key is also moved to `prog` by `init` and `project`.
An existing `prog` wins over `language`, and a given `--prog` wins over both.

### `bdd_coder` (written by bdd-coder)

bdd-coder adds this entry when it selects an item to run or builds a checklist.
A natural-language input, which only prints its task list, writes no entry.
`/bdd-coder:bdd-coder --resume` reads it to restore an interrupted session.
deckrd commands do not read or write it. They MUST keep it when they rewrite `session.json`.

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

| Field                  | Type           | Description                                                                    |
| ---------------------- | -------------- | ------------------------------------------------------------------------------ |
| `bdd_coder.tasklist`   | string \| null | Task list in use (starts with `<temp_dir>`)                                    |
| `bdd_coder.item`       | string \| null | Selected task list item (`L-XX`)                                               |
| `bdd_coder.checklist`  | string \| null | Checklist in use (starts with `<temp_dir>`)                                    |
| `bdd_coder.queue`      | array \| null  | Item IDs to run, in order (multi-task run); `null` in a single-task run        |
| `bdd_coder.index`      | number \| null | 0-based position in `queue` of the item being run; `null` in a single-task run |
| `bdd_coder.status`     | string         | `in-progress` or `done`                                                        |
| `bdd_coder.updated_at` | string         | UTC timestamp of the last write                                                |

Write rules and the resume procedure: bdd-coder `references/session-resume.md`.

## State Transitions

```bash
# init is a prerequisite (not a tracked step)
(none) ──module──> module ──req──> req ──spec──> spec ──impl──> impl ──tasks──> tasks
                                    │            │            │            │
                                    └────────────┴─────dr─────┴────────────┘
                                         (stays in the current step, append-only DRs)
```

`dr` does NOT advance the step.
`dr --add` appends Decision Records while staying in the current step (`req`, `spec`, `impl` or `tasks`).

## Session Operations

### Create Session (init command)

```json
{
  "active": null,
  "prog": "typescript",
  "ai_model": "sonnet",
  "modules": {},
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-01T00:00:00Z"
}
```

### After module command

`active` becomes the module, and `modules` gains:

```json
"agt-kind/is-collection": {
  "current_step": "module",
  "completed": ["module"],
  "documents": {},
  "test_scope": "IC"
}
```

### Update Session (after each command)

After `req`, that entry has:

```json
"current_step": "req",
"completed": ["module", "req"],
"documents": { "requirements": "requirements.md" }
```

### Switch Active Module

```bash
/deckrd module <other-namespace>/<other-module>
```

If the module directory does not exist, `module` creates it and makes it active.
If it exists, `module` only switches `active`:

- `active` and `updated_at` are the only fields written
- the module's `current_step`, `completed`, `documents` and `test_scope` are kept
- other modules' entries, the module directory and `module.md` are not touched
- `--test-scope` cannot be given: switching cannot change an existing module's scope

Switching fails with exit 1 if `session.json` does not exist.
It also fails without an entry for the module (e.g. a directory created by hand).
Register it with `/deckrd module <namespace>/<module> --force`.

`module --force` is not a way to switch.
It re-initializes the module's session entry, so recorded progress is lost:

- `current_step` becomes `"module"`
- `completed` becomes `["module"]`
- `documents` becomes `{}`

Existing files and `module.md` are kept.

## Document Path Resolution

Active module documents:

```bash
<docs_dir>/<namespace>/<module>/<document-type>/<filename>
```

`bootstrap.lib.sh` exports `DECKRD_DOCS_DIR`.
For `<docs_dir>`, see [Document Root](../SKILL.md#document-root-docs_dir).

Default (`DECKRD_DOCS_DIR` = `<repo-root>/docs/.deckrd`):

```bash
docs/.deckrd/agt-kind/is-collection/requirements/requirements.md
docs/.deckrd/agt-kind/is-collection/specifications/specifications.md
```

## Error Handling

| Condition                   | Action                                    |
| --------------------------- | ----------------------------------------- |
| No session file             | Prompt to run `init` first                |
| No active module            | Prompt to run `module`                    |
| Module has no session entry | Prompt to run `module <ns>/<mod> --force` |
| Step out of order           | Warn and suggest correct next step        |
| dr --add outside req-tasks  | Error, do NOT modify files                |
