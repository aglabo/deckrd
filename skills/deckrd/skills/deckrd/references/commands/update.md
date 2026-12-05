---
title: update Command
description: List or refresh deployed deckrd assets that are missing or older than the bundled source
---

## update Command

List deckrd assets missing from the project or older than the plugin's bundled source.
With `--update`, copy or overwrite them. Without it, change nothing.

`update` shares routines with `init`.
The file picker is `list_asset_files` (`scripts/libs/asset-diff.lib.sh`).
`copy_assets` (`scripts/libs/asset-copy.lib.sh`) copies them.

## Usage

```bash
/deckrd update [--update]
```

## Options

| Option         | Description                                    |
| -------------- | ---------------------------------------------- |
| (none)         | List missing or outdated files; modify nothing |
| `--update`     | Apply listed changes and report                |
| `-h`, `--help` | Show usage information                         |

## Targets

Same source/destination pairs as `init` Phase 0, in this order.
Both read `init_asset_dirs`.
It is in `scripts/libs/asset-diff.lib.sh`.
Source directories are checked recursively.
Subdirectory files are reported by relative path, e.g. `[docs] rules/a.md`.

| Label                | Source (`assets/inits/`) | Destination                   |
| -------------------- | ------------------------ | ----------------------------- |
| `claude-rules`       | `claude-rules/`          | `.claude/rules/claude-rules/` |
| `deckrd-rules-index` | `deckrd-rules-index/`    | `.claude/rules/deckrd-rules/` |
| `docs`               | `docs/` (not `rules/`)   | docs directory (see below)    |
| `docs`               | `docs/rules/`            | `docs/.deckrd/rules/`         |
| `local-deckrd`       | `local-deckrd/`          | `.local/deckrd/`              |

`local-deckrd/` includes `workspaces/README.md`.

The docs directory is `DECKRD_DOCS` or `DECKRD_DOCS_DIR` (default `docs/.deckrd/`).
Rules always go to `docs/.deckrd/rules/` under the project root.

## Detection Rule

First drop a `.org` suffix from the source name (`.gitignore.org` → `.gitignore`).
Report (and, with `--update`, copy) a file when either holds:

- It is missing at the destination
- The source is newer (mtime) and the contents differ

Other behavior:

- A deployed file newer than its source counts as user-edited.
  It is not reported or overwritten, even with `--update`.
- Copies keep the source mtime.
- A deployed file older than its source with identical contents is not reported;
  `--update` only sets its mtime to the source's.
- Deployed rules are plugin-managed; do not edit them. Put customizations in separate files.
  `--update` may overwrite a rule edited before a plugin upgrade.
- `.local/deckrd/workspaces/README.md` (explains the shared notes layer) is also plugin-managed.
  Do not edit it.
  `--update` overwrites it like a rule. Put your notes in separate files under `workspaces/`.
- An existing `.gitignore` at any depth is never overwritten (users edit it). A missing one is deployed.
- An existing entry that is not a regular file (directory, dangling symlink) is left untouched.

Older projects:

- `.local/deckrd/.gitignore` lacking the workspaces rule (`!/workspaces/`).
  It is reported as `[local-deckrd] .gitignore (workspaces rule)`.
  `--update` appends the template's workspaces rule block, keeping existing lines.
- No `.local/deckrd/workspaces/README.md`: reported as `[local-deckrd] workspaces/README.md`.
  `--update` creates the directory and copies it.
  The path is fixed to where `init` deploys it; overriding `DECKRD_LOCAL_WORKSPACES` does not move it.
- `session.json` storing the language in `lang` instead of `prog`.
  It is reported as `[session] session.json (lang -> prog)`.
  `--update` moves the value to `prog`, deletes `lang`, and keeps other keys
  ([Session Management](../session.md)).

## Output Example

```bash
$ /deckrd update
[deckrd-rules-index] deckrd-rules-index.md
[docs] rules/deckrd-rule-workflow.md
[local-deckrd] workspaces/README.md
[local-deckrd] .gitignore (workspaces rule)
[session] session.json (lang -> prog)

$ /deckrd update --update
Updated: [deckrd-rules-index] deckrd-rules-index.md
Updated: [docs] rules/deckrd-rule-workflow.md
Updated: [local-deckrd] workspaces/README.md
Updated: [local-deckrd] .gitignore (workspaces rule)
Updated: [session] session.json (lang -> prog)

$ /deckrd update
Assets are up to date.
```

## Error Messages

| Error               | Cause                                                                                   | Solution                                                                   |
| ------------------- | --------------------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| session not found   | `init` has not been run, or (outside git) the current directory is not the project root | Run `deckrd init <project> <project-type>`, or rerun from the project root |
| Unknown option      | Unsupported option passed                                                               | Run `deckrd update --help`                                                 |
| failed to update    | A destination path cannot be written                                                    | Fix the path or its permissions and rerun                                  |
| failed to copy file | An asset cannot be copied to its destination                                            | Fix the path or its permissions and rerun                                  |

## Script

Execute: [scripts/update.sh](../../scripts/update.sh)

```bash
bash "<DECKRD_SKILL_DIR>/scripts/update.sh" [--update]
```
