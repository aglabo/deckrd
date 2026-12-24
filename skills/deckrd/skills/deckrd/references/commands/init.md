---
title: init Command
description: Bootstrap and initialize a DECKRD project
---

## init Command

Bootstrap and initialize a DECKRD project.

## Usage

```bash
/deckrd init <project> <project-type> [OPTIONS]
```

## Arguments

| Argument         | Required | Description                                       |
| ---------------- | -------- | ------------------------------------------------- |
| `<project>`      | Yes      | Project name (e.g. `myapp`)                       |
| `<project-type>` | Yes      | Project type (e.g. `webapp`, `lib`, `cli`, `api`) |

## Options

<!-- markdownlint-disable line-length MD060 -->

| Option                        | Default      | Description                                                                                            |
| ----------------------------- | ------------ | ------------------------------------------------------------------------------------------------------ |
| `--prog <lang>`, `--language` | `typescript` | Language: `typescript`, `go`, `python`, `rust`, `shell` (alias: `bash`)                                |
| `--lang <lang>`               | `system`     | Document language: `system`, `en`, `ja`, or any language name. Saved to `session.json` only when given |
| `--ai-model <model>`          | `sonnet`     | AI model: `claude-*`, `haiku`, `sonnet`, `opus`, `gpt-*`, `o1-*`, `<provider>/<model>`                 |
| `--force`                     | —            | Overwrite all assets, including `.gitignore` and user edits                                            |
| `-h`, `--help`                | —            | Show usage information                                                                                 |

<!-- markdownlint-enable line-length MD060 -->

## Example

```bash
# Minimum (defaults: typescript, sonnet)
/deckrd init myapp webapp

# Language, Japanese documents
/deckrd init myapp lib --prog go --lang ja

# Language and AI model
/deckrd init myapp webapp --prog typescript --ai-model claude-sonnet-4-5

# Reset all deployed assets to bundled versions
/deckrd init myapp webapp --force
```

## Actions

### Phase 0: Bootstrap (always runs)

Copies each asset source directory recursively into the project.
`list_asset_files` (`scripts/libs/asset-diff.lib.sh`) picks files.
`copy_assets` (`scripts/libs/asset-copy.lib.sh`) copies them.
`init` uses `copy_assets --missing-only`. `update` uses the same routines and also refreshes outdated files.

Per source file:

- Drop a `.org` suffix (`.gitignore.org` → `.gitignore`)
- Copy if missing at the destination (`copied:`), keeping the source mtime
- Never overwrite or report an existing file.
  This holds even if it is older, different, user-edited, or a `.gitignore`.

Re-running `init` does not refresh outdated files.
Outdated only: [`/deckrd update --update`](update.md). All: `/deckrd init <project> <project-type> --force`.

`--force` copies every source file (`copied:`), deployed or not.
This includes `.gitignore` and user-edited files.
Only the skipped destinations below are excepted.
`.project.json` is rewritten as usual. An existing `session.json` is still kept.

Skipped in every mode, `--force` included, and not reported:

- A destination inside the source tree.
  Its nearest existing parent is compared by file identity with every source tree directory.
  This catches symlinks at any level (e.g. `docs/.deckrd/rules` linked to `assets/inits/docs/rules`).
  No asset is copied onto itself or into the source tree.
  Missing parent directories may still be created there.
- A destination path that is an existing directory (not a symlink). It stays untouched.

Destinations resolve from the project root.
It is `PROJECT_ROOT` if set, else git top level, else the current directory.

> [!CAUTION]
> Outside git, run `init` from the project root or set `PROJECT_ROOT`.
> deckrd does not search parent directories.
> From a subdirectory, `init` creates a second `docs/.deckrd` and `.local/deckrd` there.

Each target ends with `[init/<label>] done: N copied`.
A missing source directory prints `source not found, skipping` and is not an error.

1. **claude-rules** → `.claude/rules/claude-rules/`

   - The only exception to "no rule bodies under `.claude/rules/`".
     A rule belongs here only if its trigger fires *before* it could be read on demand.
     `claude-rule-command-execute.md` governs slash command dispatch.
   - Keep every file here short: it is injected verbatim into every session.
   - A rule triggered "before writing code" belongs in `docs/.deckrd/rules/`.
   - The subdirectory keeps deckrd's files separate from project rules directly under `.claude/rules/`.

   ```bash
   assets/inits/claude-rules/*  →  .claude/rules/claude-rules/  (missing only)
   ```

2. **deckrd-rules index** → `.claude/rules/deckrd-rules/`

   - Only the index goes here. Claude Code injects every `.md` here, recursively, verbatim.
   - Rule bodies stay out; read them on demand from `docs/.deckrd/rules/`.

   ```bash
   assets/inits/deckrd-rules-index/deckrd-rules-index.md
     →  .claude/rules/deckrd-rules/  (missing only)
   ```

   This asset dir intentionally has no `.gitignore.org` (unlike `docs/rules/`).
   The target project should track the index.

3. **docs templates and deckrd-rules (bodies)** → docs directory and `docs/.deckrd/rules/`

   - Rule bodies (`docs/rules/`) always go to `docs/.deckrd/rules/`.
   - Other docs assets go to the docs directory: `DECKRD_DOCS` or `DECKRD_DOCS_DIR`, default `docs/.deckrd/`.

   ```bash
   assets/inits/docs/** (except rules/)  →  docs directory       (recursive, missing only)
   assets/inits/docs/rules/**            →  docs/.deckrd/rules/  (recursive, missing only)
   ```

4. **local data and workspaces README** → `.local/deckrd/`

   - `local-deckrd/workspaces/` README goes to `.local/deckrd/workspaces/README.md`.
   - The path is fixed: `DECKRD_LOCAL_WORKSPACES` is always `${DECKRD_LOCAL_DATA}/workspaces`.
     An environment value is ignored.

   ```bash
   assets/inits/local-deckrd/**  →  .local/deckrd/  (recursive, missing only)
   ```

#### Migrating a project initialized before the rule consolidation

Re-running `init` only adds missing files.
Refresh outdated bundled files with [`/deckrd update --update`](update.md).
`/deckrd init <project> <project-type> --force` also works but overwrites user edits.
Neither handles files removed from the bundle. Delete these first, then re-run `/deckrd init`:

- `docs/.deckrd/rules/deckrd-rule-traceability.md`
- `docs/.deckrd/rules/deckrd-rule-id-system.md`
- `docs/.deckrd/rules/deckrd-rule-document-naming.md`
- `docs/.deckrd/rules/deckrd-rule-file-structure.md`
- `docs/.deckrd/rules/deckrd-rule-commit-linkage.md`
- `.claude/rules/deckrd-rules/deckrd-rules-index.md`

The index must go too: the old copy is injected into the session.
It points at the five deleted files and never mentions `deckrd-rule-document-model.md`.

### Phase 1: Create base directory structure

```bash
docs/.deckrd/
├── notes/
└── temp/
```

### Phase 2: Write .project.json

Creates or updates `.local/deckrd/.project.json`:

```json
{
  "project": "<project>",
  "project_type": "<project-type>",
  "prog": "<prog>",
  "ai_model": "<ai-model>",
  "created_at": "<ISO8601>",
  "updated_at": "<ISO8601>"
}
```

- Existing file: preserve `created_at`, update all other fields.
  Without `--prog` or `--ai-model`, keep the stored `prog` or `ai_model` (it is not reset to the default).
- Language is stored in `prog`. A rewrite drops an older `language` key.

### Phase 3: Initialize session.json

Creates `.local/deckrd/session.json` if missing:

```json
{
  "active": null,
  "prog": "<prog>",
  "lang": "<lang>",
  "ai_model": "<ai-model>",
  "modules": {},
  "created_at": "<ISO8601>",
  "updated_at": "<ISO8601>"
}
```

- No active module is set; run `module` next.
- `lang` is written only with `--lang`. Otherwise the key is omitted and generation uses `system`.
- An existing session file is preserved.
  An old `lang` holding a programming language moves to `prog` ([Session Management](../session.md)).
  With `--prog`, `prog` is set to it. With `--ai-model`, `ai_model` is set to it.
  With `--lang`, `lang` is set to it. Other keys are kept.

## Script

Execute: [scripts/init.sh](../../scripts/init.sh)

```bash
bash "<DECKRD_SKILL_DIR>/scripts/init.sh" <project> <project-type> [OPTIONS]
```

## Next Step

Run `/deckrd module <namespace>/<module>` to create a module.
