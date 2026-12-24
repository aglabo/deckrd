---
title: "Implementation Plan: bdd-coder natural-language tasks (bdd-coder plugin, Issue #417)"
based-on: specifications-index.md v1.4.1
status: Draft
version: 1.11.0
created: "2026-12-17"
---

## 1. Overview

### 1.1 Purpose

This plan implements the bdd-coder plugin part of the natural-language tasks feature (Issue #417).

The bdd-coder plugin will:

- select or create the target module for a natural-language request
- record its tasks in tracked files
- resolve task IDs per module
- create detailed task lists per run
- detect and repair duplicate numbers
- number gap tasks from the `T-xx` index

This is one of two plans:

| File                              | Issue | Plugin    |
| --------------------------------- | ----- | --------- |
| `implementation-416-deckrd.md`    | #416  | deckrd    |
| `implementation-417-bdd-coder.md` | #417  | bdd-coder |

Issue #417 depends on #416. The two have separate PRs and are released together.
No interim compatibility code is written, including for the removal of `tasks.md`.

Tests go in the same commit as their implementation (REQ-C-002).

`scripts/libs` must stay identical in both plugins (`shared-copies.integration.spec.sh`).
A commit that adds or changes a library therefore changes both copies.

Paths in this plan use `<B>` for `skills/bdd-coder/skills/bdd-coder`.

Every change to a file or record is made by a function or script, with tests (DR-46).
The agent writes the content and asks the user, but does not edit the files directly.

### 1.2 Reference

- Prior Art / Reference PR: none (no PoC or reference PR)
- Specifications:
  - index: `specifications/specifications-index.md` v1.4.0
  - numbering: `specifications/specifications-numbering.md` v4.3.0
  - module: `specifications/specifications-module.md` v2.3.0
  - recording: `specifications/specifications-recording.md` v4.5.0
  - resolution: `specifications/specifications-resolution.md` v4.2.0

Rule IDs are local to each specification file, so this plan names the file with each rule ID.

### 1.3 Risks

- Old N- reservations in `<local_dir>/id-reservations/` do not seed the new index.
  The index is seeded from tracked lists.
  A reserved but unrecorded number can therefore be issued again.
- The agent still writes the task content and calls the scripts.
  ShellSpec covers the scripts only, so the calls have no automated test.

---

## 2. Implementation Plan

### Branches

See DR-45.

- Create the `feat-417` branch after `feat-416` is merged into the integration branch.
- Open its pull request to `feat-415/bdd-coder/use-natural-language`.
- The pull request from the integration branch to main closes #415, #416 and #417.

### Phase 1: Shared wrapper and module selection

#### Commit 1: feat(bdd-coder/scripts): replace `reserve-n-id.sh` with `get-reserved-id.sh`

- Add `get-reserved-id.sh`, which uses the `reserved-id.lib.sh` copy added in #416.
- Treat the deckrd plugin as the source of truth (numbering: Section 2.2).
- Keep the numbering behavior and exit statuses the same as in the deckrd plugin.
  See numbering: R-001 to R-008, R-014 and R-015.
- Remove `reserve-n-id.sh`.
- Add `get-reserved-id.sh` to the checks in `shared-copies.integration.spec.sh`.
- Update id-manager to take numbers through `get-reserved-id.sh`.
- Cover the script behavior with ShellSpec.

#### Commit 2: feat(bdd-coder/scripts): add `setup-module.sh`

- Normalize and validate the module name (module: R-001, R-002).
- Create a new module, or reuse an existing one (module: R-005, R-006).
- Give a new module only `tasks/`, `temp/` and the module declaration.
- Resolve a test scope collision, then record and show the scope (module: R-013, R-014).
- Register and activate the module in the session record only with `--activate` (module: R-009).
- Keep existing entries and progress.
- Cover the script behavior with ShellSpec.
- Add `module_normalize` to `libs/module.lib.sh` in both plugins (DR-60).
  Keep `validate_and_normalize` unchanged.
- Exit with 0 on success, 1 on a name error and 2 on other failures (DR-61).
- Print `MODULE: naturallanguage/<name>` and `TEST_SCOPE: <SCOPE>` (DR-61).
- With `--activate`, create a missing session record.
  A broken one gives status 2 and stays unchanged (DR-61).

#### Commit 3: feat(bdd-coder/agents): add the `module-builder` agent and role

- Infer the module name from the request (module: R-001).
- Normalize it, create or reuse the module, and return (module: R-005, R-006).
- Return an error when no valid name results, so that the skill can ask the user (module: R-002).
- Keep the agent free of user dialogue and of calls to other roles (module: Section 2.2).
- Pass the name after `--` (DR-61).

#### Commit 4: feat(bdd-coder/skill): add module selection and the switch question to the natural-language flow

- Select the active module or a natural-language module (module: R-003 to R-006).
- Compare the names without the namespace.
- Ask for a name while it is invalid (module: R-011).
- End with an error when no name can be obtained (module: R-012).
- After recording, report the target module name and ask whether to switch (module: R-007).
- Show the run-status warning before the answer (module: R-008).
- Switch only on consent (module: R-009, R-010).

### Phase 2: Recording only

Detailed task list creation is in Phase 3, because it depends on ID resolution.

#### Commit 1: feat(bdd-coder/id-manager): assign all IDs before writing

- Assign every number of a request before any record is written (recording: R-003).
- This covers `task-<xx>`, `T-xx` and `N-xx`.
- Take `T-xx` numbers from the `T-xx` index, after the existing numbers (numbering: R-010).
- Stop before writing and report the failure when a number cannot be issued (recording: R-021).
- Stop with an error that names `/deckrd update --update` when `tasks.md` exists (numbering: R-020).
- Take the `task-<xx>` number first, then every `T-xx` and every `N-xx` (DR-61).
- Add no script for ID assignment. Check the role by running it on a fixture (DR-66).

#### Commit 2: feat(bdd-coder/tasklist-builder): write the task file and basic task lists to `tasks/`

- Write the files with a script that takes the content from the agent (DR-46).
- Write all basic requirement tasks of one request to one new file (recording: R-004).
- Name the file `task-<xx>-<slug>.tasks.md`.
- Make every slug with one shared function: kebab-case, at most 4 words and 40 characters (DR-57).
  Use snake_case where kebab-case is not permitted.
- Set `source: natural-language` and summarize the request in the slug (recording: R-024).
- Write one or more `N-<xx>-<slug>.tasklist.md` files per task (recording: R-005).
- Name the parent task in the `parent` field of each list.
- Give each item an `N-xx-yy` ID and set its Scope to the module name (recording: Section 3.2, R-006).
- Leave existing lists under `<temp_dir>/tasklist/` unchanged (recording: Section 3.2).
- Name the script `write-tasks.sh` (DR-60).
- Give `write-tasks.sh` the module as an argument and `=== <file name>` sections on stdin (DR-67).
- Write each list item as a check box line followed by `Scope`, `Handoff` and `Depends-on` (DR-61).
- Check all content before the first write. Bad content exits 1.
  An unknown module or a failed write exits 2 (DR-61).
- Write nothing and exit 1 when the ignore rules match a record file name (DR-61).
  The caller gives another name. The frontmatter `summary` keeps the meaning.
- Change no ignore rule.

#### Commit 3: feat(bdd-coder/skill): report recording outcomes and stop after recording

- Pass decomposition questions to the user (recording: R-001).
- When they cannot be asked, output them and end normally.
- Report that nothing was recorded when decomposition yields no task (recording: R-002).
- On a write failure, keep the written records (recording: R-018).
- Report the written files and the unwritten items.
- Stop after recording, with no specification, checklist, or RGR cycle (recording: R-007).

### Phase 3: ID resolution and detailed task lists

#### Commit 1: feat(bdd-coder/scripts): add `find-task.sh`

- Select the module from the argument or the active module (resolution: R-001 to R-006, R-021).
- Resolve `T-` and `N-` IDs in the selected module (resolution: R-007, R-008).
- Accept the existing range and wildcard forms (resolution: R-022).
- Report no match, duplicate, parent and superseded errors (resolution: R-009 to R-012, R-023).
- Run nothing when any part of an input fails (resolution: R-029).
- Stop with an error that names `/deckrd update --update` when `tasks.md` exists (numbering: R-020).
- Use the shared check from #416 in every entry point that reads a module.
  See DR-46 and numbering: R-020.
  - ID resolution and ID assignment
  - renumbering, gap addition and `--resume`
- Read the superseded marker on the line directly under the task heading (DR-50).
- Cover the resolution rules with ShellSpec.
- Print `TASK: <ID> | <ns>/<module> | <path>` per item (DR-64).
- Exit with 1 for a rejected input and 2 for an unknown or unreadable module (DR-64).

#### Commit 2: refactor(bdd-coder/skill): switch to `find-task.sh`

- Resolve IDs through `find-task.sh` for the form `/bdd-coder [<module>] <ID>` (resolution: Section 3.1).
- Remove `find-n-tasklist.sh` and the references to it.
- Check statically that the skill names each script and `<ns>/<module>/temp/` (DR-64).

#### Commit 3: feat(bdd-coder/skill): support multiple task files

- Pass the task file that `find-task.sh` resolves to later roles as `tasks_md`.
- Replace the single `tasks.md` assumption in these files:
  - in `skills/bdd-coder/agents/`: `id-manager`, `tasklist-builder`, `checklist-builder`, `bdd-coder`
  - in `<B>/references/roles/`: `id-manager`, `tasklist-builder`, `checklist-builder`, `implementer`
  - in `<B>/references/phases/`: `tasklist-checklist`, `write-back`, `multi-task-run`, `quality-gate`
  - in `<B>/references/`: `session-resume.md` and `workflow.md`
  - in `<B>/assets/templates/`: `tasklist.tpl.md`
- Keep the progress of a `source: deckrd` task without a list in its task file (recording: R-014).
- Update the check boxes and the Task Summary of the task file with a script (DR-46).
- Cover that write-back with ShellSpec.
- Name the write-back script `mark-done.sh` (DR-60).
- Exit with 2 for a missing file and 1 for an unknown ID, and change nothing (DR-64).
- Set the Task Summary status of a partly completed target to `in progress` (DR-64).

#### Commit 4: feat(bdd-coder/tasklist-builder): create a new detailed task list per run in the module `temp/`

- Name and create the list with a script, with fixed random values in tests (DR-46).
- Create a new list for every new run in the module that holds the target (recording: R-009).
- Never reuse or replace an earlier list (recording: R-010).
- Name the list `<slug>-<adjective>-<hash>.tasklist.md` (recording: R-019).
- Keep it after the run (recording: R-020).
- Cover the specified task, list or single Scenario (recording: R-014, R-015).
- Skip finished Scenarios in a run of a task or a basic task list (recording: R-011).
- Cover a single named Scenario even when it is finished (recording: R-015).
- When all are finished and no single Scenario is named, report it (recording: R-022).
- In that case, end without an error and make no list.
- Stop on a request task without a basic task list (recording: R-023).
- Name the script `create-tasklist.sh` (DR-60).
- Make one list per invocation, and print `TASKLIST: <path>` or `STATUS: complete` (DR-64).
- Give each item `Target`, `Record` and `Task file` (DR-64).
- Replace `bdd_coder` with the list path and `in-progress`. Warn without a session record (DR-64).

#### Commit 5: feat(bdd-coder/skill): record completion, move checklists, and support `--resume`

- Mark completion and create checklist files with scripts (DR-46).
- Mark a Scenario finished in its basic task list (recording: R-013).
  This applies when every Case reports `DONE` or `DONE_WITH_CONCERNS`.
- Build a new checklist under the module `temp/` for each new run (recording: R-012).
- On `--resume`, use the recorded detailed task list (recording: R-008).
- Stop with an error when that list is missing (recording: R-016).
- On `--resume`, check the parent task first, and stop when it is superseded (recording: R-025).
- On `--resume`, stop when `tasks.md` remains or the target task file is missing.
  Change nothing in that case (recording: R-026, DR-49).
- Do not automatically delete the list of a session that is not `done` (recording: R-017).
- Change the checklist output path to the module `temp/` in these files (REQ-F-029):
  - `<B>/references/checklist-path.md`
  - `<B>/references/roles/checklist-builder.md`
  - `<B>/references/phases/tasklist-checklist.md`
- Test that two modules with the same base name do not share a checklist.
- Name the scripts `mark-done.sh`, `create-checklist.sh` and `check-resume.sh` (DR-60).
- Print `CHECKLIST:` from `create-checklist.sh`, which writes the content unchanged (DR-64).
- Set `bdd_coder.status` to `done` with `mark-done.sh --run-done` (DR-64).
- Check every file in the `Task file` fields on `--resume` (DR-64).
- Keep a failed Scenario or checklist in the progress record, and do not retry it.
  `--resume` restarts it (DR-63).

### Phase 4: Duplicates and gaps

#### Commit 1: feat(bdd-coder/scripts): add `check-dup-ids.sh`

- Examine each module separately (resolution: R-013).
- Find duplicate file numbers in task files and basic task lists (resolution: R-014).
- Judge duplicates by file names only, and change nothing (resolution: R-015, Section 3.2).
- Report every file that carries a duplicate number and fail the check (resolution: R-014).
- Cover the check with ShellSpec.
- Exit with 0 without a duplicate, 1 with one, and 2 on a read failure (DR-65).

#### Commit 2: feat(bdd-coder/skill): add the duplicate check to `quality-gate.md`

- Run `check-dup-ids.sh` in the bdd-coder quality gate (resolution: R-013).

#### Commit 3: feat(bdd-coder/skill): add user-directed renumbering with parent updates

- Rename files and rewrite references with a script (DR-46).
- Renumber only user-named files that carry a reported duplicate (resolution: R-016, R-028).
- Take each new number from the index of its kind (resolution: R-017).
- Ask which lists follow a duplicated `T-xx` before changing any file (resolution: R-025, R-031).
- Update parent references and Scenario IDs to the new numbers (resolution: R-018, R-024).
- Renumber only the later duplicates when one task file holds the same `T-xx` twice (resolution: R-030).
- Name the script `renumber-ids.sh` (DR-60).
- Read `FOLLOW:` lines from stdin, and print `ASK:` for a missing one (DR-65).
- Take every number before changing a file (DR-65).
- Let a duplicate file number take precedence over a repeated `T-xx` (DR-65).
- Update summary rows, `Origin:` lines and `documents.tasks`. Keep `bdd_coder` and warn (DR-65).

#### Commit 4: feat(bdd-coder/id-manager): number gap tasks from the index

- Append the gap task with a script (DR-46).
- Require the Target of the gap to be in exactly one task file (resolution: R-027).
- Otherwise add no task and take no number.
- Take the new `T-xx` from the `T-xx` index (resolution: R-019).
- Append the task to the task file that holds the Target (resolution: R-020).
- Name the script `append-gap-task.sh` (DR-60).
- Give `append-gap-task.sh` the module as an argument and `GAPS:` lines on stdin (DR-67).
- Match the Target by exact name, and ignore superseded tasks (DR-65).
- Add nothing when one gap line fails. Skip lines with an `N-` origin (DR-65).
- Report `STATUS: reused` for a gap that was already added (DR-65).

#### Commit 5: docs(bdd-coder): update the README and workflow

- Describe the natural-language flow, module selection, and the switch question.
- Describe ID resolution, detailed task lists and `--resume`.
- Describe the duplicate check and renumbering.

---

## 3. Interfaces

The contracts below apply to the commits in Section 2. Scripts are under `<B>/scripts/`.

### 3.1 Common Rules

- Exit status 0 is success.
- Status 1 means the input or a record rule rejects the call.
- Status 2 means a module or file cannot be read or written.
- Errors go to stderr.
- A leftover `tasks.md` gives status 1.
  `get-reserved-id.sh` is exempt, and its callers run the `tasks.md` check.
- An unknown module gives status 2. `get-reserved-id.sh` gives status 1 for it (numbering: R-001).

### 3.2 Command Line

| Script                | Arguments                             | Standard input       |
| --------------------- | ------------------------------------- | -------------------- |
| `get-reserved-id.sh`  | `<ns>/<module> <kind>`                | none                 |
| `setup-module.sh`     | `[--activate] -- <name>`              | none                 |
| `write-tasks.sh`      | `<ns>/<module>`                       | `===` sections       |
| `find-task.sh`        | `<ID> [<module>]`                     | none                 |
| `create-tasklist.sh`  | `<ID> <ns>/<module> <summary>`        | none                 |
| `create-checklist.sh` | `<tasklist> <ID>`                     | checklist content    |
| `mark-done.sh`        | `<record> <Scenario ID> [--run-done]` | `<Case ID> <status>` |
| `renumber-ids.sh`     | `<ns>/<module> <file>...`             | `FOLLOW:` lines      |
| `append-gap-task.sh`  | `<ns>/<module>`                       | `GAPS:` lines        |

`check-resume.sh` takes no argument and reads the progress record.
`check-dup-ids.sh` takes no argument and examines every module.
`DECKRD_LOCK_WAIT` shortens the lock wait, and a lock file is `<index file name>.lock`.
The kinds of `get-reserved-id.sh` are `task-file`, `task-id` and `n-id`.

### 3.3 Output

| Script                | Standard output                                            |
| --------------------- | ---------------------------------------------------------- |
| `get-reserved-id.sh`  | the number: 2 digits, or 3 for `n-id`; wider numbers stay  |
| `setup-module.sh`     | `MODULE: naturallanguage/<name>` and `TEST_SCOPE: <SCOPE>` |
| `write-tasks.sh`      | the names of the written files                             |
| `find-task.sh`        | `TASK: <ID> \| <ns>/<module> \| <path>` per item           |
| `create-tasklist.sh`  | `TASKLIST: <path>` or `STATUS: complete`                   |
| `create-checklist.sh` | `CHECKLIST: <path>`                                        |
| `check-resume.sh`     | `TASKLIST:` and `CHECKLIST:` lines, or `STATUS: nothing`   |
| `renumber-ids.sh`     | `ASK: <T-xx> <N-xxx>...` for a missing answer              |
| `append-gap-task.sh`  | `STATUS: reused` for a gap that was already added          |

### 3.4 Module Functions

`module_normalize` in `libs/module.lib.sh`:

- lowercases the name
- turns spaces and other invalid characters into `-`
- merges repeated `-` and trims them at both ends
- keeps `_`

For example, `api.v2` becomes `api-v2`.
Digits are kept (DR-70).

The test scope is the initials of the words, at most 4, for a name with `-` or `_`.
Otherwise it is the first 3 characters. It is uppercase.
A used scope takes a numeric suffix, from 2. A long base is shortened, as in `OTT2` or `LO10`.

`make_slug <text> [_]` returns at most 4 words and 40 characters, in kebab-case.
With `_` it returns snake_case. An empty result gives status 1.

### 3.5 Record Files

`write-tasks.sh` reads one section per file. A line `=== <file name>` starts each section.
It writes each section unchanged under that name (DR-69).
The `tasklist-builder` role builds the content and each slug with `make_slug`.

- A task file is `task-<xx>-<slug>.tasks.md`, with `source: natural-language` and `summary`.
- A basic task list is `N-<xx>-<slug>.tasklist.md`, with `title`, `module` and `parent`.
- Each list item is a check box line with its ID, followed by `Scope`, `Handoff` and `Depends-on`.
- `Handoff` is a quoted block. `Depends-on` holds `N-xx-yy` IDs or `-`.
- A missing or repeated ID, an unknown parent, or an existing file name gives status 1.
- An ignored file name or an empty slug gives status 1. `.gitignore` stays unchanged.
- A missing `tasks/` is created. A failed write gives status 2.

A detailed task list is `<ns>/<module>/temp/<slug>-<adjective>-<hash>.tasklist.md`.

- Each item holds `Target`, `Record` and `Task file`.
- `Target` is the parent `T-xx`. `Record` is the basic task list path, or `-`.
- A missing `temp/` is created.
- A range skips finished items. One named item is kept even when finished.

### 3.6 Completion and Resume

- The Case statuses are `DONE`, `DONE_WITH_CONCERNS`, `SKIPPED` and `BLOCKED`.
- A Scenario is finished only when every Case is `DONE` or `DONE_WITH_CONCERNS`.
- A partly completed target has the Task Summary status `in progress`.
- `mark-done.sh` and `create-checklist.sh` exit 2 for a missing file and 1 for an unknown ID.
- `check-resume.sh` exits 2 for a missing list or task file.
- It exits 1 for a superseded parent. With no record it exits 0.

### 3.7 Session Record

| Writer                    | Fields of `bdd_coder`                            |
| ------------------------- | ------------------------------------------------ |
| `create-tasklist.sh`      | list path and `in-progress`; other fields `null` |
| `mark-done.sh --run-done` | `status: done`                                   |
| orchestrator              | calls both scripts; it stays the only writer     |

Without `session.json`, both scripts warn and continue.
`setup-module.sh --activate` creates a missing record. A broken one gives status 2.

### 3.8 Renumbering and Gaps

- `FOLLOW: T-01 N-001 N-002` names the lists that follow. `FOLLOW: T-01 -` means none.
- A gap line has the form `GAPS: <origin ID> [<category>] <Input> -> <Expected>`.
- The Target of a gap is the first `Target:` value of the origin task, or else its heading name.
- A task file matches on that exact name, without spaces and backticks around it.

### 3.9 Test Method

- Skill, role and document checks are static. They search for fixed strings.
- A search for a removed name excludes `__tests__/`.
- Ignore rule checks run `git check-ignore --no-index`.
- A test of the list name stubs `adjective_random`.
- A write failure test replaces the move step with a stub that fails on a chosen file.
- ID assignment by the `id-manager` role is a manual check on a fixture module.

Fixed strings of the module selection checks:

- `without the namespace`, `not normalized`, `active module`
- `no switch question`
- `natural-language module`, `asks whether to switch`, `error`
- `report the target module`, `ask for another module name`
- `nothing is written`, `warning`, `do not switch`
- `keep the records in the target module`

Fixed strings of the README and workflow checks:

- `tasks/`, `active module`, `natural-language module`, `consent`
- `temp/`, `new list`, `--resume`, `recorded`
- `new detailed task list`
- `duplicate`, `quality gate`, `renumber`, `user instruction`
- `module-builder`, `switch`, `unfinished`

Fixed strings of the `module-builder` checks:

- `infer the module name`, `return the module name`, `return an error status`
- `do not create or edit module files`, `do not ask the user`, `do not call other roles`
- `do not create requirements`

Fixed strings of the recording checks:

- `source: natural-language`, `parent: T-`, `N-<xx>-<yy>`
- `Scope: <module>`, `title, module, and parent`, `Scope, Handoff, and Depends-on`
- `summary:`, `Depends-on: N-`, `make_slug`
- `run decomposition again with the answers`, `before the answers`, `write no specification`
- `skip Phases 2 to 5`, `do not report success`, `repair them by hand`
- `nothing was recorded`, `output the questions`

Fixed strings of the run, repair, and gap checks:

- `implement nothing`, `stays in-progress`, `No duplicate file number`
- `Phase 5 does not start`, `only when the user instructs`, `any module`
- `duplicate check`, `which lists follow`, `change no file`
- `no task is added`

The gap checks also require this role sentence to be gone:

- `Take the next Target number: the largest`

---

## 4. Change History

| Date       | Version | Description                                       |
| ---------- | ------- | ------------------------------------------------- |
| 2026-12-17 | 1.0.0   | Initial implementation plan                       |
| 2026-12-17 | 1.1.0   | Add multiple task file support and missing checks |
| 2026-12-17 | 1.2.0   | Check superseded tasks on resume (DR-43)          |
| 2026-12-17 | 1.2.1   | Cite the updated specification rules              |
| 2026-12-17 | 1.3.0   | Add the branch layout (DR-45)                     |
| 2026-12-17 | 1.4.0   | Make every file change in scripts (DR-46)         |
| 2026-12-17 | 1.5.0   | Name the checklist output path changes            |
| 2026-12-17 | 1.6.0   | Apply DR-48 to DR-50 and the remaining findings   |
| 2026-12-17 | 1.6.1   | Cite requirements 6.0.0 based specifications      |
| 2026-12-17 | 1.6.2   | Apply the fix review findings                     |
| 2026-12-17 | 1.6.3   | Cite the updated specifications                   |
| 2026-12-17 | 1.6.4   | Cite the updated specifications                   |
| 2026-12-17 | 1.7.0   | Apply DR-57                                       |
| 2026-12-17 | 1.7.1   | Cite the updated specifications                   |
| 2026-12-17 | 1.7.2   | Cite the updated specifications                   |
| 2026-12-17 | 1.8.0   | Name the scripts and apply DR-61 to DR-66         |
| 2026-12-17 | 1.9.0   | Add the interfaces fixed during task planning     |
| 2026-12-18 | 1.10.0  | Apply DR-69 and the second fix review findings    |
| 2026-12-18 | 1.11.0  | Apply DR-70: keep digits in module names          |
