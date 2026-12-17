---
title: "Implementation Plan: bdd-coder natural-language tasks (bdd-coder plugin, Issue #417)"
based-on: specifications-index.md v1.2.1
status: Draft
version: 1.0.0
created: "2026-12-17"
---

## 1. Overview

### 1.1 Purpose

This plan implements the bdd-coder plugin part of the natural-language task feature (Issue #417).

The bdd-coder plugin will:

- select or create the target module for a natural-language request
- record its tasks in tracked files
- resolve task IDs per module
- create detailed task lists per run
- detect and repair duplicate numbers
- number gap tasks from the module index

This is one of two plans:

| File                  | Issue | Plugin    |
| --------------------- | ----- | --------- |
| `implementation-1.md` | #416  | deckrd    |
| `implementation-2.md` | #417  | bdd-coder |

Issue #417 depends on #416. The two have separate PRs and are released together.
No interim compatibility code is written, including for the removal of `tasks.md`.

Paths in this plan use `<B>` for `skills/bdd-coder/skills/bdd-coder`.

### 1.2 Reference

- Prior Art / Reference PR: none (no PoC or reference PR)
- Specifications:
  - index: `specifications/specifications-index.md` v1.2.1
  - numbering: `specifications/specifications-numbering.md` v3.1.0
  - module: `specifications/specifications-module.md` v2.1.1
  - recording: `specifications/specifications-recording.md` v4.0.0
  - resolution: `specifications/specifications-resolution.md` v4.0.0

Rule IDs are local to each specification file, so this plan names the file with each rule ID.

### 1.3 Risks

- Old N- reservations in `<local_dir>/id-reservations/` do not seed the new index.
  The index is seeded from tracked lists.
  A reserved but unrecorded number can therefore be issued again.
- Forced task addition and renumbering are partly agent instructions.
  shellspec covers the scripts only.

---

## 2. Implementation Plan

### Phase 1: Shared wrapper and module selection

#### Commit 1: feat(bdd-coder/scripts): replace `reserve-n-id.sh` with `get-reserved-id.sh`

- Add `get-reserved-id.sh`, which uses the `reserved-id.lib.sh` copy added in #416
- Treat the deckrd plugin as the source of truth (numbering: Section 2.2)
- Keep the numbering behavior and exit statuses the same as in the deckrd plugin.
  See numbering: R-001 to R-008, R-014 and R-015.
- Remove `reserve-n-id.sh`
- Update id-manager to take numbers through `get-reserved-id.sh`
- Cover the script behavior with shellspec

#### Commit 2: feat(bdd-coder/scripts): add `setup-module.sh`

- Normalize and validate the module name (module: R-001, R-002)
- Create a new module, or reuse an existing one (module: R-005, R-006)
- Give a new module only `tasks/`, `temp/` and the module declaration
- Resolve a test scope collision, then record and show the scope (module: R-013, R-014)
- Register and activate the module in the session record only with `--activate` (module: R-009)
- Keep existing entries and progress
- Cover the script behavior with shellspec

#### Commit 3: feat(bdd-coder/agents): add the `module-builder` agent and role

- Infer the module name from the request (module: R-001)
- Normalize it, create or reuse the module, and return (module: R-005, R-006)
- Return an error when no valid name results, so that the skill can ask the user (module: R-002)
- Keep the agent free of user dialogue and of calls to other roles (module: Section 2.2)

#### Commit 4: feat(bdd-coder/skill): add module selection and the switch question to the natural-language flow

- Select the active module or a natural-language module (module: R-003 to R-006)
- Compare the names without the namespace
- Ask for a name while it is invalid (module: R-011)
- End with an error when no name can be obtained (module: R-012)
- After recording, report the target module name and ask whether to switch (module: R-007)
- Show the run-status warning before the answer (module: R-008)
- Switch only on consent (module: R-009, R-010)

### Phase 2: Recording only

Detailed task list creation is in Phase 3, because it depends on ID resolution.

#### Commit 1: feat(bdd-coder/id-manager): assign all IDs before writing

- Assign every number of a request before any record is written (recording: R-003)
- This covers `task-<xx>`, `T-xx` and `N-xx`
- Take `T-xx` numbers from the module index, after the existing numbers (numbering: R-010)
- Stop before writing and report the failure when a number cannot be issued (recording: R-021)
- Stop with an error that names `/deckrd update` when `tasks.md` exists (numbering: R-020)

#### Commit 2: feat(bdd-coder/tasklist-builder): write the task file and basic task lists to `tasks/`

- Write all basic requirement tasks of one request to one new file (recording: R-004)
- Name the file `task-<xx>-<slug>.tasks.md`
- Write one or more `N-<xx>-<slug>.tasklist.md` files per task (recording: R-005)
- Name the parent task in the `parent` field of each list
- Give each item an `N-xx-yy` ID and set its Scope to the module name (recording: Section 3.2, R-006)
- Leave existing lists under `<temp_dir>/tasklist/` unchanged (recording: Section 3.2)

#### Commit 3: feat(bdd-coder/skill): report recording outcomes and stop after recording

- Pass decomposition questions to the user (recording: R-001)
- When they cannot be asked, output them and end normally
- Report that nothing was recorded when decomposition yields no task (recording: R-002)
- On a write failure, keep the written records (recording: R-018)
- Report the written files and the unwritten items
- Stop after recording, with no specification, checklist, or RGR cycle (recording: R-007)

### Phase 3: ID resolution and detailed task lists

#### Commit 1: feat(bdd-coder/scripts): add `find-task.sh`

- Select the module from the argument or the active module (resolution: R-001 to R-006, R-021)
- Resolve `T-` and `N-` IDs in the selected module (resolution: R-007, R-008)
- Accept the existing range and wildcard forms (resolution: R-022)
- Report no match, duplicate, parent and superseded errors (resolution: R-009 to R-012, R-023)
- Run nothing when any part of an input fails (resolution: R-029)
- Cover the resolution rules with shellspec

#### Commit 2: refactor(bdd-coder/skill): switch to `find-task.sh`

- Resolve IDs through `find-task.sh` for the form `/bdd-coder [<module>] <ID>` (resolution: Section 3.1)
- Remove `find-n-tasklist.sh` and the references to it

#### Commit 3: feat(bdd-coder/tasklist-builder): create a new detailed task list per run in the module `temp/`

- Create a new list for every new run in the module that holds the target (recording: R-009)
- Never reuse or replace an earlier list (recording: R-010)
- Name the list `<slug>-<adjective>-<hash>.tasklist.md` (recording: R-019)
- Keep it after the run (recording: R-020)
- Cover the specified task, list or single Scenario (recording: R-014, R-015)
- Skip finished Scenarios where the rules require it (recording: R-011)
- Report completed work (recording: R-022)
- Stop on a request task without a basic task list (recording: R-023)

#### Commit 4: feat(bdd-coder/skill): record completion, move checklists, and support `--resume`

- Mark a Scenario finished in its basic task list (recording: R-013).
  This applies when every Case reports `DONE` or `DONE_WITH_CONCERNS`.
- Build a new checklist under the module `temp/` for each new run (recording: R-012)
- On `--resume`, use the recorded detailed task list (recording: R-008)
- Stop with an error when that list is missing (recording: R-016)
- Do not automatically delete the list of a session that is not `done` (recording: R-017)

### Phase 4: Duplicates and gaps

#### Commit 1: feat(bdd-coder/scripts): add `check-dup-ids.sh`

- Examine each module separately (resolution: R-013)
- Find duplicate file numbers in task files and basic task lists (resolution: R-014)
- Judge duplicates by file names only, and change nothing (resolution: R-015, Section 3.2)
- Report every file that carries a duplicate number and fail the check (resolution: R-014)
- Cover the check with shellspec

#### Commit 2: feat(bdd-coder/skill): add the duplicate check to `quality-gate.md`

- Run `check-dup-ids.sh` in the bdd-coder quality gate (resolution: R-013)

#### Commit 3: feat(bdd-coder/skill): add user-directed renumbering with parent updates

- Renumber only user-named files that carry a reported duplicate (resolution: R-016, R-028)
- Take the new numbers from the index (resolution: R-017)
- Ask which lists follow a duplicated `T-xx` before changing any file (resolution: R-025, R-031)
- Update parent references and Scenario IDs to the new numbers (resolution: R-018, R-024)
- Renumber only the later duplicates when one task file holds the same `T-xx` twice (resolution: R-030)

#### Commit 4: feat(bdd-coder/id-manager): number gap tasks from the index

- Require the Target of the gap to be in exactly one task file (resolution: R-027)
- Otherwise add no task and take no number
- Take the new `T-xx` from the module index (resolution: R-019)
- Append the task to the task file that holds the Target (resolution: R-020)

#### Commit 5: docs(bdd-coder): update the README and workflow

- Describe the natural-language flow, module selection, and the switch question
- Describe ID resolution, detailed task lists and `--resume`
- Describe the duplicate check and renumbering

---

## 3. Change History

<!-- SemVer: MAJOR = approach discarded, MINOR = decision criterion added,
     PATCH = clarification only. Keep frontmatter `version` equal to the newest row.
     `based-on` must cite a three-part version that exists in specifications.md.
     See docs/.deckrd/rules/deckrd-rule-document-versioning.md -->

| Date       | Version | Description                 |
| ---------- | ------- | --------------------------- |
| 2026-12-17 | 1.0.0   | Initial implementation plan |
