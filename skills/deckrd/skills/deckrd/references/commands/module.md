---
title: module Command
description: Initialize a DECKRD module directory structure and set it as active, or switch to an existing module
---

## module Command

Create a DECKRD module directory structure and set it active.
If the module exists, switch to it and keep its progress.

## Usage

```bash
/deckrd module <namespace>/<module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
/deckrd module <module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
/deckrd module create <namespace>/<module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
/deckrd module create <module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
```

## Subcommands

| Subcommand | Description                                                  |
| ---------- | ------------------------------------------------------------ |
| (none)     | Create dirs and update session, or switch to existing module |
| `create`   | Same as (none); omitted namespace is auto-resolved           |

## Arguments

| Argument               | Required | Description                                             |
| ---------------------- | -------- | ------------------------------------------------------- |
| `<namespace>/<module>` | Yes*     | Module path (e.g. `agt-kind/is-collection`)             |
| `<module>`             | Yes*     | Module name only; namespace auto-resolved (see Actions) |

\* One of the two forms is required.

## Options

| Option                 | Description                             |
| ---------------------- | --------------------------------------- |
| `--force`              | Re-initialize instead of switch         |
| `--test-scope <SCOPE>` | Module test scope                       |
| `--prog <lang>`        | Programming language for `session.json` |
| `--help`               | Show usage                              |

`--force` resets the module's session entry: progress (`current_step` / `completed` / `documents`) is lost.

`--test-scope`:

- 2-4 uppercase letters or digits (e.g. `NOR`).
- Written to `module.md` and the session (`test_scope`).
- Omitted: keep the `module.md` value, or derive one from the module name.
- Errors if it differs from the scope in `module.md`, or conflicts with another module.
- Errors when switching to an existing module (no `--force`).

`--prog`:

- Values: one of the languages `/deckrd project --prog` accepts. `bash` is stored as `shell`.
- An unsupported language exits 1.
- Without it, `prog` comes from `.local/deckrd/.project.json`. With neither, `session.json` keeps its `prog`.
- Errors when switching to an existing module (no `--force`).

Limitation:

- `session.json` holds one session, so `prog` is a single top-level value, not stored per module.
- Switching modules does not restore `prog`.
  Creating another module without `--prog` resets it to the `.project.json` value.
- After switching, set `prog` again with `/deckrd project --prog <lang>`.
- Per-module `prog` would need a `session.json` per module plus a global file for the active module.
  That is out of scope here.

## Naming Rules

| Rule               | Detail                                           |
| ------------------ | ------------------------------------------------ |
| Allowed characters | `a-z`, digits `0-9`, hyphen `-`, underscore `_`  |
| First character    | `a-z` (a name starting with a digit is rejected) |
| Case sensitivity   | Lowercase only — uppercase letters are rejected  |
| Format             | Must contain exactly one `/` separator           |

### Examples

| Input                    | Result                                       |
| ------------------------ | -------------------------------------------- |
| `agt-kind/is-collection` | valid                                        |
| `my-ns/my-mod`           | valid                                        |
| `deckrd/oauth2`          | valid                                        |
| `ns/2fa`                 | error (starts with a digit)                  |
| `my-feature`             | AI infers namespace, confirms before running |
| `AGTKind/isCollection`   | error (uppercase not allowed)                |
| `MyNS/MyMod`             | error (uppercase not allowed)                |

## AI Pre-resolution (when `<module>` only is given)

Given only `<module>` (no `/`), infer the namespace yourself **before** you call the script.
Do NOT let the script silently fall back to its default.

### Inference procedure

1. `ls <docs_dir>/` → collect all `<namespace>/` directories
2. Read `.local/deckrd/.project.json` → check `project` if present
3. Apply the matching rules below
4. Present the inferred path and get approval before executing

### Semantic matching rules

Earlier rows have priority. Use the first row that matches.

| Signal                                                | Action                                      |
| ----------------------------------------------------- | ------------------------------------------- |
| Module name matches domain of an existing namespace   | Use that namespace                          |
| Only one namespace exists in `<docs_dir>/`            | Use it                                      |
| `.project.json` has a `project` field                 | Use that value                              |
| Module name contains a keyword hinting at a subdomain | Infer from keyword (e.g. `auth-*` → `auth`) |
| No signal found                                       | Fall back to the git repository root name   |

If the whole module name does not decide one namespace, split a hyphenated name at its first hyphen:

- `abbr`: the part before the hyphen (`auth` in `auth-login`). It is the clue for the namespace
- `id`: the rest (`login`)

Use `abbr` when you apply the rows about an existing namespace and a keyword.
Keep the module name as it is: the result is `auth/auth-login`.
If two or more namespaces still match, ask the user.

### Example

```bash
User: /deckrd module user-login
AI scans <docs_dir>/ → finds: auth/session, auth/token
AI infers: "auth" namespace (existing auth-related modules)
AI: "Inferred namespace: auth/user-login — proceed? (y/n)"
User: y
AI runs: bash module.sh auth/user-login
```

## Actions

### Without `create` subcommand

1. If `<module>` only: infer namespace ([AI Pre-resolution](#ai-pre-resolution-when-module-only-is-given)) and confirm
2. Validate module path:
   - `<namespace>/<module>`: validate both parts
   - `<module>`: namespace from `.local/deckrd/.project.json` (`project`), else git root directory name
3. Both parts must match `a-z`, `0-9`, `-`, `_` (starting `a-z`). Reject uppercase; do not convert
4. If the directory exists without `--force`, switch to it and stop
   ([Switching to an existing module](#switching-to-an-existing-module))
5. Without `--force`, stop if `session.json` already registers the module.
   ([Registered module without a directory](#registered-module-without-a-directory))
6. Create the directory structure under `<docs_dir>/`
7. Update `.local/deckrd/session.json`

### With `create` subcommand

1. Do steps 1-3 above
2. Create under `<docs_dir>/`:

   ```bash
   <docs_dir>/<namespace>/<module>/
   ├── requirements/
   ├── specifications/
   ├── implementation/
   ├── tasks/
   └── workspaces/
       └── module/
           └── module.md   # test_scope / owns declaration
   ```

   - Without `--force`: an existing directory means switch (below)
   - Without `--force`: stop if the directory is missing but `session.json` registers the module.
     ([Registered module without a directory](#registered-module-without-a-directory))
   - With `--force`: recreate directories; preserve existing files; an existing `module.md` keeps `test_scope`
   - A legacy `<module>/module.md` directly under the module directory is not read.
     Move it to `workspaces/module/module.md`

3. Update `.local/deckrd/session.json`:
   - `active`: the validated module path
   - `current_step`: `"module"`; `completed`: `["module"]`; `documents`: `{}`
   - `test_scope`: the resolved scope
   - `prog`: `--prog`, else `prog` of `.project.json` (it overwrites the stored `prog`). Unset if neither exists

### Switching to an existing module

When the module directory exists without `--force`:

- Write only `active` and `updated_at` in `.local/deckrd/session.json`.
  Keep the module's progress (`current_step` / `completed` / `documents`) and `test_scope`.
  Keep all other entries.
- Do not touch the module directory or `module.md`.
- Print `Switched active module: <namespace>/<module>`; exit 0.
- With `--test-scope`: exit 1.
- No `session.json`, or no entry for the module: exit 1. Register with `--force` (resets progress).

### Registered module without a directory

When all hold (e.g. `DECKRD_DOCS` points elsewhere):

- No module directory under `<docs_dir>/`.
- `session.json` has an entry for the module.
- No `--force`.

Then:

- Create and change nothing (directory, `module.md`, `session.json`).
- Exit 1 and print the searched directory.
- Also exit 1, creating nothing, if `session.json` exists but cannot be read.
- Check `DECKRD_DOCS`, or re-initialize with `--force` (resets progress).

## Session Schema (after module)

```json
{
  "active": "<namespace>/<module>",
  "prog": "<language>",
  "ai_model": "<model>",
  "modules": {
    "<namespace>/<module>": {
      "current_step": "module",
      "completed": ["module"],
      "documents": {},
      "test_scope": "<SCOPE>"
    }
  },
  "created_at": "<ISO8601>",
  "updated_at": "<ISO8601>"
}
```

## Error Messages

<!-- markdownlint-disable line-length -->

| Error                                         | Cause                                    | Solution                                   |
| --------------------------------------------- | ---------------------------------------- | ------------------------------------------ |
| `namespace '...' contains invalid characters` | Invalid chars in namespace               | `a-z`, `0-9`, `-`, `_`; start with `a-z`   |
| `module '...' contains invalid characters`    | Invalid chars in module                  | `a-z`, `0-9`, `-`, `_`; start with `a-z`   |
| `no module entry for ... (use --force ...)`   | Directory exists, no session entry       | Add `--force` to register the module       |
| `session not found ... (use --force ...)`     | Directory exists, no `session.json`      | Run `init`, or add `--force`               |
| `... is registered ... has no directory`      | Session entry exists, directory missing  | Check `DECKRD_DOCS`, or add `--force`      |
| `cannot read session`                         | `session.json` cannot be read or parsed  | Fix `session.json`, or add `--force`       |
| `--test-scope cannot be changed ...`          | `--test-scope` given when switching      | Drop `--test-scope`, or add `--force`      |
| `Cannot resolve default namespace`            | No `.project.json` and not in a git repo | Run `init`, or pass `<namespace>/<module>` |
| `Cannot extract repository name`              | Git root directory name is empty         | Pass `<namespace>/<module>` explicitly     |

<!-- markdownlint-enable -->

## Script

Execute: [scripts/module.sh](../../scripts/module.sh)

```bash
bash "<DECKRD_SKILL_DIR>/scripts/module.sh" <namespace>/<module> [--force]
bash "<DECKRD_SKILL_DIR>/scripts/module.sh" <module> [--force]
```

## Next Step

Run `/deckrd req`.
