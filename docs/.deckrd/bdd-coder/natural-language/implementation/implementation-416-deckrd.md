---
title: "Implementation Plan: bdd-coder natural-language tasks (deckrd plugin, Issue #416)"
based-on: specifications-index.md v1.3.4
status: Draft
version: 2.1.0
created: "2026-12-17"
---

## 1. Overview

### 1.1 Purpose

This plan implements the deckrd plugin part of the natural-language tasks feature (Issue #416):

- Per-module ID numbering backed by git-tracked index files
- Index files and a `temp/` directory at module creation
- The `task-<xx>-<slug>.tasks.md` task file form, and the migration from `tasks.md`
- Forced task addition that deletes nothing

It covers REQ-F-016, 018, 023 and 033.
It also covers REQ-F-036 to 039 and REQ-NF-004.
It also covers the module creation part of REQ-F-015.

This is one of two plans.
`implementation-416-deckrd.md` covers Issue #416 (deckrd).
`implementation-417-bdd-coder.md` covers Issue #417 (bdd-coder).
The two are separate PRs that are released together, so no interim compatibility code is written.

Tests go in the same commit as their implementation.
`scripts/libs` must stay identical in both plugins (`shared-copies.integration.spec.sh`).
Each library commit therefore includes the bdd-coder copy.

Paths that start with `references/`, `assets/` or `scripts/` are under `skills/deckrd/skills/deckrd/`.

Every change to a file or record is made by a function or script, with tests (DR-46).
The agent writes the content and asks the user, but does not edit the files directly.

### 1.2 Reference

- Prior Art / Reference PR: none (no PoC or reference PR)
- Specifications:
  - `specifications/specifications-index.md` v1.3.4
  - `specifications/specifications-numbering.md` v4.1.0 (the rules implemented by this plan)
  - `specifications/specifications-module.md` v2.2.4
  - `specifications/specifications-recording.md` v4.4.1
  - `specifications/specifications-resolution.md` v4.1.4

### 1.3 Risks

- The bdd-coder progress record is `bdd_coder` in `session.json`.
  An unfinished one can point to a list that names `tasks.md`.
  `/deckrd update` warns and keeps the record unchanged.
  The specification forbids changing lists under `<temp_dir>/tasklist/`.
  `--resume` then stops with an error for that run (DR-49).
  Finish unfinished runs before running `/deckrd update`.
- Old N- reservations in `<local_dir>/id-reservations/` do not seed the new index.
  The specification seeds it from tracked lists.
  A number that was reserved but never recorded can therefore be issued again.
- The agent still writes the task content and calls the scripts.
  ShellSpec covers the scripts only, so the calls have no automated test.

---

## 2. Implementation Plan

### Branches

See DR-45.

- The integration branch is `feat-415/bdd-coder/use-natural-language`.
- Work on a `feat-416` branch and open its pull request to the integration branch.

### Phase 0: CI for the integration branch

#### Commit 1: ci(workflows): check pull requests to the integration branch

- Add `feat-415/**` to the `pull_request` branches of these workflows:
  - `ci-test-shellspec.yml`
  - `ci-docs-qa.yml`
  - `ci-workflows-qa.yml`
  - `ci-scan-secrets.yml`
- Commit this on the integration branch before opening the `feat-416` pull request.

### Phase 1: Numbering and module setup

#### Commit 1: feat(deckrd/libs): add per-module numbering library

- Add `skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh`.
- Base it on `_reserve_next` in
  `skills/bdd-coder/skills/bdd-coder/scripts/reserve-n-id.sh`.
- Provide `get_reserved_id <ns>/<module> <kind>` for the kinds `task-file`, `task-id`, and `n-id`.
- Take exclusive access with a noclobber lock file in the module `temp/`.
  Retry within a bounded wait, then fail with status 2 (`specifications-numbering.md` R-004).
  The wait is at most 3 minutes (DR-56). Make it shorter in tests.
  Do not use `mkdir`.
- Rewrite the index with `mktemp` and `mv`.
- Implement `specifications-numbering.md` R-001 to R-008, R-014, and R-015.
- Provide a function that creates a missing index without issuing a number (DR-51).
- Include the identical bdd-coder copy of the library.
- Add the library tests.

#### Commit 2: feat(deckrd/scripts): add get-reserved-id.sh wrapper

- Add `skills/deckrd/skills/deckrd/scripts/get-reserved-id.sh`.
- The wrapper resolves the docs directory and calls the library without further logic.
- Return the output and exit status of the library unchanged.
  See `specifications-numbering.md` Section 3.2 (command entry point).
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
- Create the index files with the library function that issues no number (DR-51).
- Set a new index value as in `specifications-numbering.md` R-005.
- Never reset an existing value (`specifications-numbering.md` R-013).
- Add tests for module creation.

### Phase 2: Task file form and migration

#### Commit 1: feat(deckrd/tasks): write task-<xx>-<slug>.tasks.md

- Write `task-<xx>-<slug>.tasks.md` with `source: deckrd` in the frontmatter.
- Split the tasks into files by module or function unit (DR-58, `specifications-numbering.md` R-018).
  Aim at 100 cases per file at most, and never split a test target.
- Generate each file with its own AI call, and allow the calls to run in parallel.
  When one call fails, generate only that file again.
- Let the agent generate the tasks with provisional numbers.
- Make `generate-doc.sh` write the output to a temporary file first.
- Run every check of the Verification Gate on that temporary file.
  See DR-42 and `specifications-numbering.md` R-021.
- When a check fails, write no task file and take no number.
- Treat provisional numbers as local to each generated file.
- Check ID uniqueness across all files after numbering.
  The user can then run the same command again.
- After every check passes, have a script take the numbers, replace them and write the file:
  - the file number from the `task-file` index
  - each T-xx number from the T-xx index (`specifications-numbering.md` R-010)
- Call this finalizing script separately from the generation.
- Replace every provisional number at once:
  - task headings and `T-xx-yy` items
  - `T-xx-yy-zz` items and the Task Summary
- Test that a new number equal to another provisional number is not replaced twice.
- When any number cannot be taken, write no task file.
- Write each task file with one `mktemp` and `mv`.
  When a write fails, remove the files of this run.
- Build `<slug>` from the name of the module or function unit of the file (DR-53, DR-58).
  Use kebab-case, at most 4 words and 40 characters (DR-57).
  Cut a longer name after the last whole word that fits, and test it.
- Stop when a deckrd task file exists and `--force` is not given (`specifications-numbering.md` R-009).
  Change no file and take no number.
- Add the tests for the script changes.
- Record the new file names in `documents.tasks` of `session.json`, as a list.

#### Commit 2: feat(deckrd/rev): write tasks in the task file form

- Make `rev --to tasks` use the same finalizing script as `/deckrd tasks` (DR-47).
- Replace `--output "tasks/tasks.md"` in `references/commands/rev.md`.
- Make `guard_rev_existing` in `generate-doc.sh` find the deckrd task files by their `source` value.
  Its pattern `tasks/tasks*.md` does not match `task-<xx>-<slug>.tasks.md`.
- When that file exists, stop, change nothing and take no number.
  Do the same with `--force` (DR-55, `specifications-numbering.md` R-026).
- Add the tests for the script changes.

#### Commit 3: feat(deckrd/tasks): drop detailed task list creation

- Remove the detailed task list steps from `references/commands/tasks.md` and `SKILL.md`.
- bdd-coder makes a new detailed task list on each run (`specifications-recording.md` R-009 and R-010).
  A list made in advance would never be used (DR-52).
  See `specifications-numbering.md` R-024.

#### Commit 4: feat(deckrd/update): rename tasks.md

- Rename and rewrite the frontmatter in a script function (DR-46).
- Make `/deckrd update --update` rename `tasks.md` to the new task file form in every module (DR-48).
- Without `--update`, only list what would be renamed (`specifications-numbering.md` R-023).
- Take the file number from the `task-file` index (`specifications-numbering.md` R-019).
- Set `source: deckrd` in the frontmatter while renaming (DR-44).
  The old value `source: specifications.md` would hide the file from `--force`.
- When any module has both files, show every conflict with both paths.
  Rename no module.
  See DR-44 and `specifications-numbering.md` R-022.
  Change no file and take no number.
- Change no T-xx.
- Add tests for the rename, the `source` value and the stop case.
- Update `documents.tasks` in `session.json` from `tasks.md` to the new name.
- When an unfinished bdd-coder progress record uses a list that names `tasks.md`, warn the user.
  Keep the record and leave the list under `<temp_dir>/tasklist/` unchanged.
  The specification forbids changing those existing lists.
  See `specifications-recording.md` Section 3.2 (preservation of old lists).
- In the warning, say that `--resume` stops with an error for this run (DR-49).
  Tell the user to finish unfinished runs before `/deckrd update --update`.
- Include the list path and the new file name in the warning.
  See DR-54 and `specifications-numbering.md` R-025.
- Treat a progress record as unfinished when `bdd_coder.status` is not `done`.
- Add tests for the session update and the warning.

#### Commit 5: feat(deckrd/scripts): stop on leftover tasks.md

- Put the check in one shared function in `scripts/libs`, with the identical bdd-coder copy (DR-46).
- Add the entry script `skills/deckrd/skills/deckrd/scripts/check-tasks-md.sh`.
  - It takes the target module and calls the shared function without further logic.
  - It exits with 0 when the module has no `tasks.md`.
  - It exits with 1 when `tasks.md` exists, and names `/deckrd update --update`.
  - It exits with 2 when the module does not exist, and names the module.
  - It changes no file and takes no number.
- Run this script as the first step of each command, and stop when it fails.
  Add the step to these files under `skills/deckrd/skills/`:
  - `deckrd/references/commands/`: `module.md`, `req.md`, `dr.md`, `spec.md` and `impl.md`
  - `deckrd/references/commands/`: `tasks.md`, `rev.md`, `review.md` and `status.md`
  - `deckrd-review/SKILL.md`
- In `module.md` and `rev.md`, run it only when the module exists.
  Both commands can create a new module.
- Stop every command other than `/deckrd update` on a leftover `tasks.md`.
- Name `/deckrd update --update` in the error (`specifications-numbering.md` R-020).
- Add tests for the stop behavior:
  - a module with `tasks.md`, a module without it, and an unknown module
  - a test that every file listed above calls `check-tasks-md.sh`
- The tests cannot prove that the agent runs the step.
  Check one command without a script, such as `review`, by hand on a module with `tasks.md`.

#### Commit 6: docs(deckrd): update task file references

- Update the references to the new task file form in these files:
  - `skills/deckrd/README.md`
  - `skills/deckrd/skills/deckrd-review/SKILL.md`
  - `skills/deckrd/skills/deckrd/SKILL.md`
  - `references/commands/`: `tasks.md`, `rev.md`, `review.md` and `module.md`
  - `references/workflow.md` and `references/session.md`
  - `assets/prompts/rev.prompt.md`
  - `assets/templates/implementation-checklist.template.md`
- Search the plugin for `tasks.md` again.
  Leave no reference that treats it as the current task file.
  References in the rename, the stop check and their tests remain.

### Phase 3: Forced task addition

#### Commit 1: feat(deckrd/tasks): append tasks with --force

- Append and mark the tasks in a script, not by agent edits (DR-46).
- Write the new tasks to new deckrd task files (DR-58).
- When no deckrd task file exists, create the files as without `--force` (DR-59).
  See `specifications-numbering.md` R-027.
- Keep the earlier files, and change only their superseded markers.
- Check the new tasks before writing, as in Phase 2 Commit 1 (DR-42).
- Take a file number for each new file and a T-xx number for each new task.
- Mark the earlier tasks of every deckrd task file with `status: superseded`.
  See `specifications-numbering.md` R-011.
- Put the marker on the line directly under each task heading (DR-50).
- Delete no task, task list, checklist, or task file (`specifications-numbering.md` R-012).
- Remove the existing deletion in `generate-doc.sh` in this commit:
  `reset_progress_if_forced`, `reset_tasks_progress`, `remove_progress_files` and `clear_bdd_session`.
- Replace `generate-doc-reset-progress.functional.spec.sh` with tests that nothing is deleted.
- When the addition fails before all tasks are recorded, leave every file unchanged.
  Keep no new file.
  Numbers already taken stay as gaps (`specifications-numbering.md` R-016).
- Add the tests for the script changes.

#### Commit 2: feat(deckrd/tasks): clear superseded bdd-coder progress record

- Judge and clear the record in a script function (DR-46).
- Clear the bdd-coder progress record only when it points to a superseded task.
  See `specifications-numbering.md` R-017.
- Judge this by the parent task of the items in the recorded task list (DR-43).
- When that cannot be judged, keep the record and warn the user (DR-43).
- Keep task lists, checklists, and a record that points elsewhere.
- Add tests for the cleared, kept and cannot-be-judged cases.

#### Commit 3: docs(deckrd): describe --force

- Update the `--force` description and usage in these files:
  - `references/commands/tasks.md`
  - the header and usage text of `scripts/subcommands/generate-doc.sh`
- Leave no text that says `--force` overwrites tasks or restarts bdd-coder.

---

## 3. Change History

| Date       | Version | Description                                            |
| ---------- | ------- | ------------------------------------------------------ |
| 2026-12-17 | 1.0.0   | Initial implementation plan                            |
| 2026-12-17 | 1.1.0   | Add T-xx numbering flow; drop early detailed lists     |
| 2026-12-17 | 1.2.0   | Apply DR-42 to DR-44; name the deletion to remove      |
| 2026-12-17 | 1.2.1   | Cite the updated specification rules                   |
| 2026-12-17 | 1.3.0   | Add the branch layout and the CI commit (DR-45)        |
| 2026-12-17 | 1.4.0   | Make every file change in scripts (DR-46)              |
| 2026-12-17 | 1.5.0   | Migrate the session record on rename                   |
| 2026-12-17 | 1.5.1   | State how unfinished records are handled on rename     |
| 2026-12-17 | 1.6.0   | Apply DR-47 to DR-51 and the remaining findings        |
| 2026-12-17 | 1.6.1   | Cite requirements 6.0.0 based specifications           |
| 2026-12-17 | 1.7.0   | Add the entry script for the tasks.md check            |
| 2026-12-17 | 1.7.1   | Apply the fix review findings                          |
| 2026-12-17 | 1.7.2   | Cite the updated specifications and apply DR-55, DR-56 |
| 2026-12-17 | 1.7.3   | Cite the updated specifications                        |
| 2026-12-17 | 1.8.0   | Apply DR-57                                            |
| 2026-12-17 | 1.9.0   | Fail the tasks.md check on an unknown module           |
| 2026-12-17 | 2.0.0   | Apply DR-58                                            |
| 2026-12-17 | 2.1.0   | Create the files on --force when none exists (DR-59)   |
