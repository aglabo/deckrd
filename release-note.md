---
title: "deckrd v0.11.0 Release Note"
description: "Release Note: v0.11.0"
version: "0.11.0"
date: "2026-12-06"
summary:
  - "`/deckrd rev` now restores documents from tasks and checks them against the code (breaking change)"
  - bdd-coder unifies checklists and progress tracking, and adds `id-manager` and N- IDs
  - The location of temporary files can be set with `DECKRD_LOCAL_TEMP`
breaking: true
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  -->

## deckrd v0.11.0 - 2026-12-06

In v0.11.0, `/deckrd rev` restores documents from tasks and checks them against the code.
`--to` is now required and the handling of `bdd-coder` checklists has changed, so please read the Migration section.

## Highlights

### `rev` restores documents from tasks and checks them against the code (deckrd) - breaking change

- The reverse chain is now code -> tasks -> impl -> spec -> req
- `--to` is now required. Give one of `--to tasks|impl|spec|req`
  - `--path` can be used only with `--to tasks`, where it is required
  - `impl`, `spec`, and `req` work on the active module
- The code is the truth. When it differs from a checklist or a source document, the difference is reported in Open Questions
- `tasks` now requires `impl` to be completed

### Unified checklists and progress tracking (bdd-coder)

- Progress is now recorded in the Progress section of the checklist
  - `progress_path` and `bdd-todo.md` are removed
  - The checklist path is decided per scope
- A run without `--resume` rebuilds the checklist and discards earlier progress
- A run with `--resume` continues with the recorded checklist
  - When `-R` / `-G` / `-F` are checked in every Case, Phase 3 is skipped and Phase 4 and Phase 5 run

### ID management for natural-language tasks (bdd-coder)

- Added `id-manager` and `N-` IDs for natural-language tasks
- Added `find-n-tasklist.sh` to find the task list of an `N-` ID
- Added `decompose` to `tasklist-builder`
- Natural-language input stops at an `N-` task list
- `add-gaps` files spec gaps under the Target that owns them

### Location of temporary files (deckrd / bdd-coder)

- Applied `DECKRD_LOCAL_TEMP` (`temp_dir`) to the deckrd and bdd-coder roles
  - Outputs such as task lists move from `<local_dir>/temp` to `<temp_dir>`
  - `session.json` and `.project.json` stay under `<local_dir>` as before
- If the `DECKRD_LOCAL_TEMP` directory is deleted, `--resume` can no longer continue

## Other Changes

- `check-test-ids` now also checks tables, `forEach`, and `*.test.*` files (bdd-coder)
- `generate-doc` now accepts multiple contexts and globs (deckrd)
- `SKILL.md` now resolves the document root with `resolve-docs-dir.sh` and defines the rules for the bdd-coder agents
  called by `/deckrd tasks`
- Added two checks to the task list procedure: each Handoff stands alone, and every Target and behavior is covered (bdd-coder)
- Translated the plugin docs to English and condensed the prose
- Described the new `rev` flow in the READMEs and guides
- Dev environment: pinned the pullfrog CI actions, added shfmt to dprint, and updated pnpm to 12.26.0
- Dev environment: moved the outgoing secret scan to `run-betterleaks.sh --outgoing` and allowlisted `.local/deckrd`
  in `.gitignore`

## Migration

- Always give `--to tasks|impl|spec|req` to `/deckrd rev`.
  To create documents from existing code, start with `rev --to tasks --path <path>`.
- Run `/deckrd tasks` after `impl` is completed.
- `bdd-todo.md` and `progress_path` are no longer used. Add `--resume` to continue interrupted work.
  Without it, the checklist is rebuilt and progress is discarded.
- If `DECKRD_LOCAL_TEMP` is set, outputs go under `<temp_dir>`.
  If it points to another directory inside the project, add the ignore setting for that directory.
