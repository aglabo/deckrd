---
title: "Implementation Plan: bdd-coder natural-language tasks (deckrd plugin, Issue #416)"
based-on: specifications-index.md v1.2.1
status: Draft
version: 1.0.0
created: "2026-12-17"
---

## 1. Overview

### 1.1 Purpose

This plan implements the deckrd plugin part of the natural-language tasks feature (Issue #416):

- Per-module ID numbering backed by git-tracked index files
- Index files and a `temp/` directory at module creation
- The `task-<xx>-<slug>.tasks.md` task file form, and the migration from `tasks.md`
- Forced task addition that deletes nothing

It covers REQ-F-016, 018, 023, 033 and 036.
It also covers the module creation part of REQ-F-015.

This is one of two plans.
`implementation-1.md` covers Issue #416 (deckrd).
`implementation-2.md` covers Issue #417 (bdd-coder).
The two are separate PRs that are released together, so no interim compatibility code is written.

Tests go in the same commit as their implementation.
`scripts/libs` must stay identical in both plugins (`shared-copies.integration.spec.sh`).
Each library commit therefore includes the bdd-coder copy.

### 1.2 Reference

- Prior Art / Reference PR: none (no PoC or reference PR)
- Specifications:
  - `specifications/specifications-index.md` v1.2.1
  - `specifications/specifications-numbering.md` v3.1.0 (the rules implemented by this plan)
  - `specifications/specifications-module.md` v2.1.1
  - `specifications/specifications-recording.md` v4.0.0
  - `specifications/specifications-resolution.md` v4.0.0

### 1.3 Risks

- Old N- reservations in `<local_dir>/id-reservations/` do not seed the new index.
  The specification seeds it from tracked lists.
  A number that was reserved but never recorded can therefore be issued again.
- Forced task addition and renumbering are partly agent instructions.
  ShellSpec covers the scripts only, so the instruction part has no automated test.

---

## 2. Implementation Plan

### Phase 1: Numbering and module setup

#### Commit 1: feat(deckrd/libs): add per-module numbering library

- Add `skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh`.
- Base it on `_reserve_next` in
  `skills/bdd-coder/skills/bdd-coder/scripts/reserve-n-id.sh`.
- Provide `get_reserved_id <ns>/<module> <kind>` for the kinds `task-file`, `task-id`, and `n-id`.
- Take exclusive access with a noclobber lock file in the module `temp/`.
  Retry a bounded number of times, and do not use `mkdir`.
- Rewrite the index with `mktemp` and `mv`.
- Implement `specifications-numbering.md` R-001 to R-008, R-014, and R-015.
- Include the identical bdd-coder copy of the library.
- Add the library tests.

#### Commit 2: feat(deckrd/scripts): add get-reserved-id.sh wrapper

- Add `skills/deckrd/skills/deckrd/scripts/get-reserved-id.sh`.
- The wrapper resolves the docs directory and calls the library without further logic.
- Return the output and exit status of the library unchanged.
  See `specifications-numbering.md` Section 3.2 (command entry point).
  (`specifications-numbering.md` Section 3.2, command entry point).
- Add the wrapper tests, including a concurrency test for `specifications-numbering.md` R-003 and R-004.

#### Commit 3: chore(gitignore): track docs index files

- Change the root `.gitignore` so that `docs/**/*.index` is tracked.
  The `*` pattern on line 12 currently ignores these files.
- Satisfy the tracking item of `specifications-numbering.md` Section 3.2 (REQ-C-004).

#### Commit 4: refactor(deckrd/libs): extract module-setup.lib.sh

- Extract `skills/deckrd/skills/deckrd/scripts/libs/module-setup.lib.sh`.
  The source is `skills/deckrd/skills/deckrd/scripts/module.sh`.
- Keep the behavior unchanged.
- Include the identical bdd-coder copy of the library.
- Cover the extracted library with tests.

#### Commit 5: feat(deckrd/module): create index files and temp directory

- Make `/deckrd module` create `temp/` and these index files:
  - `tasks/tasks.index`
  - `tasks/tasks.t-id.index`
  - `tasks/tasks.n-tasklist.index`
- Set a new index value as in `specifications-numbering.md` R-005.
- Never reset an existing value (`specifications-numbering.md` R-013).
- Add tests for module creation.

### Phase 2: Task file form and migration

#### Commit 1: feat(deckrd/tasks): write task-<xx>-<slug>.tasks.md

- Write `task-<xx>-<slug>.tasks.md` with `source: deckrd` in the frontmatter.
- Keep at most one such file per module (`specifications-numbering.md` R-018).
- Take each T-xx number from the T-xx index (`specifications-numbering.md` R-010).
- Stop when the deckrd task file exists and `--force` is not given (`specifications-numbering.md` R-009).
  Change no file and take no number.
- Add the tests for the script changes.

#### Commit 2: feat(deckrd/update): rename tasks.md

- Make `/deckrd update` rename `tasks.md` to the new task file form.
- Take the file number from the `task-file` index (`specifications-numbering.md` R-019).
- Change no T-xx.
- Add the rename tests.

#### Commit 3: feat(deckrd/scripts): stop on leftover tasks.md

- Stop every command other than `/deckrd update` on a leftover `tasks.md`.
- Name `/deckrd update` in the error (`specifications-numbering.md` R-020).
- Add tests for the stop behavior.

#### Commit 4: docs(deckrd): update task file references

- Update these references to the new task file form: rev, review, module, workflow and session.

### Phase 3: Forced task addition

#### Commit 1: feat(deckrd/tasks): append tasks with --force

- Append the new tasks to the existing deckrd task file.
- Mark its earlier tasks with `status: superseded` (`specifications-numbering.md` R-011).
- Delete no task, task list, checklist, or task file (`specifications-numbering.md` R-012).
- Leave the deckrd task file unchanged when the addition fails before all new tasks are recorded.
  Numbers already taken stay as gaps (`specifications-numbering.md` R-016).
- Add the tests for the script changes.

#### Commit 2: feat(deckrd/tasks): clear superseded bdd-coder progress record

- Clear the bdd-coder progress record only when it points to a superseded task.
  See `specifications-numbering.md` R-017.
- Keep task lists, checklists, and a record that points elsewhere.
- Add tests for both the cleared case and the kept case.

#### Commit 3: docs(deckrd): describe --force

- Update the `--force` description and usage.

---

## 3. Change History

| Date       | Version | Description                 |
| ---------- | ------- | --------------------------- |
| 2026-12-17 | 1.0.0   | Initial implementation plan |
