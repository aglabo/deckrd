---
title: "Implementation Tasks: #417 Phase 4, gap tasks and documents"
module: "bdd-coder/natural-language"
status: Active
created: "2026-12-17 00:00:00"
source: specifications-index.md
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> Implementation tasks derived from specifications.
> Each task is one unit test case (`it()` block).
>
> Issue #417, Phase 4: gap tasks and documents. Plan: `implementation-417-bdd-coder.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                            | Scenarios | Cases | Status  |
| ---------------------------------------------------------------------- | --------- | ----- | ------- |
| T-30: gap task append, `id-manager` add-gaps (#417, Phase 4, Commit 4) | 29        | 39    | pending |
| T-31: bdd-coder README and workflow (#417, Phase 4, Commit 5)          | 4         | 25    | pending |

---

## T-30: gap task append, `id-manager` add-gaps (#417, Phase 4, Commit 4)

> Commit: `feat(bdd-coder/id-manager): number gap tasks from the index`
>
> `append-gap-task.sh <ns>/<module>` reads `GAPS:` lines from stdin (DR-67).

### [Normal] Normal Cases

#### T-30-01: Given a gap whose Target is in exactly one task file, When the gap task is added

- [ ] **T-30-01-01**: The task is appended to the file that holds the Target
  - Target: `append-gap-task.sh`
  - Scenario: Given one task file holding the Target of the gap, When the gap task is added
  - Expected: Then the new task is at the end of the tasks in that file

- [ ] **T-30-01-02**: The task takes its number from the task-id index
  - Target: `append-gap-task.sh`
  - Scenario: Given `tasks.t-id.index` holding `4`, When the gap task is added
  - Expected: Then the new task is `T-04`

- [ ] **T-30-01-03**: The task-id index advances
  - Target: `append-gap-task.sh`
  - Scenario: Given `tasks.t-id.index` holding `4`, When the gap task is added
  - Expected: Then the index holds `5`

#### T-30-02: Given several task files with the Target in the second one, When the gap task is added

- [ ] **T-30-02-01**: The destination follows the Target
  - Target: `append-gap-task.sh`
  - Scenario: Given three task files with the Target only in the second, When the gap task is added
  - Expected: Then only the second file changes and no new task file is created

#### T-30-03: Given a destination file with existing tasks, When the gap task is added

- [ ] **T-30-03-01**: Existing content is preserved
  - Target: `append-gap-task.sh`
  - Scenario: Given a destination file with tasks and check box states, When the gap task is added
  - Expected: Then all earlier tasks, IDs, and check box states are unchanged

#### T-30-04: Gap that was already added

- [ ] **T-30-04-01**: Report the reuse
  - Target: `append-gap-task.sh`
  - Scenario: Given a Case with the same origin, category, input, and expected result, When the gap is added again
  - Expected: Then it prints `STATUS: reused` and exits with status 0

- [ ] **T-30-04-02**: Take no number
  - Target: `append-gap-task.sh`
  - Scenario: Given the same Case, When the gap is added again
  - Expected: Then the `task-id` index is unchanged

#### T-30-05: Target of a gap

- [ ] **T-30-05-01**: Use the first `Target:` value
  - Target: `append-gap-task.sh`
  - Scenario: Given an origin task whose Cases name two Targets, When the gap is added
  - Expected: Then the first `Target:` value selects the file

- [ ] **T-30-05-02**: Fall back to the heading name
  - Target: `append-gap-task.sh`
  - Scenario: Given an origin task without a `Target:` line, When the gap is added
  - Expected: Then its heading name selects the file

- [ ] **T-30-05-03**: Ignore spaces and backticks
  - Target: `append-gap-task.sh`
  - Scenario: Given a `Target:` value in backticks with trailing spaces, When the gap is added
  - Expected: Then it matches the bare name

#### T-30-06: The role calls the script

- [ ] **T-30-06-01**: Name the gap script (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When it is read
  - Expected: Then it names `append-gap-task.sh`

#### T-30-07: Gap task form

- [ ] **T-30-07-01**: Write the block and summary row
  - Target: `append-gap-task.sh`
  - Scenario: Given one gap line with a matching Target, When it is added
  - Expected: Then the new task has the block format of the id-manager role and one Task Summary row

#### T-30-08: Gap lines on standard input

- [ ] **T-30-08-01**: Read the existing GAPS form
  - Target: `append-gap-task.sh`
  - Scenario: Given a `GAPS:` line on stdin, When `append-gap-task.sh ns/beta` runs
  - Expected: Then the gap task is added in `ns/beta`

#### T-30-09: Two gaps with Targets in different task files

- [ ] **T-30-09-01**: Append each task beside its Target
  - Target: `append-gap-task.sh`
  - Scenario: Given two gaps whose Targets are in different task files, When the gap tasks are added
  - Expected: Then each new task is in the file that holds its Target

- [ ] **T-30-09-02**: Give each gap task its own number
  - Target: `append-gap-task.sh`
  - Scenario: Given a `task-id` index holding `4` and two gaps in different task files, When the gap tasks are added
  - Expected: Then the new tasks take `T-04` and `T-05`, one each

#### T-30-10: add-gaps instructions

- [ ] **T-30-10-01**: Append by script (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When its write step is read
  - Expected: Then `append-gap-task.sh` appends the task and the role does not edit the file directly

- [ ] **T-30-10-02**: Take the number from the index (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When its numbering step is read
  - Expected: Then the `T-xx` number comes from the `task-id` index

### [Error] Error Cases

#### T-30-11: Given a Target that is in no task file, When the gap task is requested

- [ ] **T-30-11-01**: The absence is reported
  - Target: `append-gap-task.sh`
  - Scenario: Given a gap whose origin task is superseded and no live task holds its Target, When the gap task is requested
  - Expected: Then the output states that no task file matches, with exit status 1

- [ ] **T-30-11-02**: No task is added and no number is taken
  - Target: `append-gap-task.sh`
  - Scenario: Given a gap whose origin task is superseded and no live task holds its Target, When the gap task is requested
  - Expected: Then every task file and `tasks.t-id.index` are unchanged

#### T-30-12: Given a Target that is in two task files, When the gap task is requested

- [ ] **T-30-12-01**: Every matching file is reported
  - Target: `append-gap-task.sh`
  - Scenario: Given a Target held by two task files, When the gap task is requested
  - Expected: Then the output names both files, with exit status 1

- [ ] **T-30-12-02**: No task is added and no number is taken
  - Target: `append-gap-task.sh`
  - Scenario: Given a Target held by two task files, When the gap task is requested
  - Expected: Then both files and `tasks.t-id.index` are unchanged

#### T-30-13: Given a broken task-id index, When the gap task is added

- [ ] **T-30-13-01**: Nothing is appended
  - Target: `append-gap-task.sh`
  - Scenario: Given `tasks.t-id.index` holding non-numeric text, When the gap task is added
  - Expected: Then the script fails with status 2 and the destination file is unchanged

#### T-30-14: Given a stale task-id index, When the gap task is added

- [ ] **T-30-14-01**: No task is appended with a guessed number
  - Target: `append-gap-task.sh`
  - Scenario: Given a task-id index not above the highest existing `T-xx`, When the gap task is added
  - Expected: Then the script fails with status 2 and the destination file is unchanged

#### T-30-15: Given a module that still holds tasks.md, When the gap task is requested

- [ ] **T-30-15-01**: Gap addition stops before any change
  - Target: `append-gap-task.sh`
  - Scenario: Given a module with `tasks.md`, When the gap task is requested
  - Expected: Then it fails with an error naming `/deckrd update --update` and nothing changes, with exit status 1

#### T-30-16: One gap line fails

- [ ] **T-30-16-01**: Add no task at all
  - Target: `append-gap-task.sh`
  - Scenario: Given two gap lines where no live task holds the Target of the second origin, When they are added
  - Expected: Then it exits with status 1 and every file is unchanged

#### T-30-17: Stale `task-id` index

- [ ] **T-30-17-01**: Correct the stale index
  - Target: `append-gap-task.sh`
  - Scenario: Given a `task-id` index holding `3` and a highest task `T-05`, When a gap task is added
  - Expected: Then the index holds `6`

#### T-30-18: Target not in exactly one task file

- [ ] **T-30-18-01**: Report and add nothing (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When the handling of such a Target is read
  - Expected: Then the matching files, or none, are reported and no task is added (fixed string: `no task is added`)

### [Edge] Edge Cases

#### T-30-19: Given a Target that is only in another module, When the gap task is requested

- [ ] **T-30-19-01**: Other modules are not considered
  - Target: `append-gap-task.sh`
  - Scenario: Given an origin ID that only a task file of another module holds, When the gap task is requested for this module
  - Expected: Then it reports no match and changes neither module

#### T-30-20: Given a Target held by several tasks of one file, When the gap task is added

- [ ] **T-30-20-01**: One matching file is enough
  - Target: `append-gap-task.sh`
  - Scenario: Given a Target named by two tasks of a single task file, When the gap task is added
  - Expected: Then exactly one gap task is appended to that file

#### T-30-21: Given a missing task-id index, When the gap task is added

- [ ] **T-30-21-01**: Numbering continues after the highest T-xx of all task files
  - Target: `append-gap-task.sh`
  - Scenario: Given no task-id index, a destination file up to `T-02`, and another file up to `T-05`, When the gap task is added
  - Expected: Then the new task is `T-06`

#### T-30-22: Given a task-id index holding a wide number, When the gap task is added

- [ ] **T-30-22-01**: All digits are kept
  - Target: `append-gap-task.sh`
  - Scenario: Given a task-id index holding `100`, When the gap task is added
  - Expected: Then the new task is `T-100`

#### T-30-23: Given a gap task already added, When a second gap task is added

- [ ] **T-30-23-01**: Gap numbers are not repeated
  - Target: `append-gap-task.sh`
  - Scenario: Given a first gap task numbered `T-04`, When a second gap task is added
  - Expected: Then the second task is `T-05`

#### T-30-24: Given two identical module fixtures, When the same gap input is applied to each

- [ ] **T-30-24-01**: The result is deterministic
  - Target: `append-gap-task.sh`
  - Scenario: Given two identical fixtures with fixed time values, When the same gap task is added to each
  - Expected: Then the resulting files and indexes are identical

#### T-30-25: Target that differs only in case

- [ ] **T-30-25-01**: Match case exactly
  - Target: `append-gap-task.sh`
  - Scenario: Given a superseded origin task naming `Parser` and a live task naming `parser`, When the gap is added
  - Expected: Then it exits with status 1 and adds nothing

#### T-30-27: Line with an `N-` origin

- [ ] **T-30-27-01**: Skip only that line
  - Target: `append-gap-task.sh`
  - Scenario: Given one `N-` line and one `T-` line, When they are added
  - Expected: Then one task is added for the `T-` line

#### T-30-28: Two gaps for one file

- [ ] **T-30-28-01**: Add one task per destination file
  - Target: `append-gap-task.sh`
  - Scenario: Given two gap lines whose Targets are in one task file, When they are added
  - Expected: Then that file gets one new task and one `task-id` number is taken

#### T-30-29: Old numbering rules

- [ ] **T-30-29-01**: Drop the largest-plus-one rule (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When it is searched for `Take the next Target number: the largest`
  - Expected: Then there is no match

- [ ] **T-30-29-02**: Drop the `T-99` stop (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When it is searched for a failure at `T-99`
  - Expected: Then there is no match

### [Error] Error Cases

#### T-30-30: Unknown module

- [ ] **T-30-30-01**: Stop for an unknown module
  - Target: `append-gap-task.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then it exits with status 2 and changes no file

---

## T-31: bdd-coder README and workflow (#417, Phase 4, Commit 5)

> Commit: `docs(bdd-coder): update the README and workflow`
>
> All cases are static checks. They search for the fixed strings that the Expected lines name.
>
> Paths are under `skills/bdd-coder/skills/bdd-coder/`.

### [Normal] Normal Cases

#### T-31-01: The README describes the new behavior

- [ ] **T-31-01-01**: The natural-language flow is described
  - Target: `README.md`
  - Scenario: Given the README, When its natural-language section is read
  - Expected: Then it says that tasks are recorded under `tasks/` and the run stops (fixed string: `tasks/`)

- [ ] **T-31-01-02**: Module selection is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for module selection
  - Expected: Then it names both the active module and the natural-language module (fixed string: `active module` and `natural-language module`)

- [ ] **T-31-01-03**: The switch question is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for module switching
  - Expected: Then it says that the module changes only with the user's consent (fixed string: `consent`)

- [ ] **T-31-01-04**: ID resolution is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for the invocation form
  - Expected: Then it contains `/bdd-coder [<module>] <ID>`

- [ ] **T-31-01-05**: Detailed task lists are described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for detailed task lists
  - Expected: Then it says that each new run makes a new list in the module `temp/` (fixed string: `temp/` and `new list`)

- [ ] **T-31-01-06**: Resume is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for `--resume`
  - Expected: Then it says that the recorded detailed task list is used (fixed string: `--resume` and `recorded`)

- [ ] **T-31-01-07**: The duplicate check is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for the duplicate check
  - Expected: Then it says that duplicate file numbers fail the quality gate (fixed string: `duplicate` and `quality gate`)

- [ ] **T-31-01-08**: Renumbering is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for renumbering
  - Expected: Then it says that named duplicate files take new numbers (fixed string: `renumber`)

#### T-31-02: The workflow reference describes the new behavior

- [ ] **T-31-02-01**: The natural-language flow is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When its natural-language flow is read
  - Expected: Then it says that tasks are recorded under `tasks/` and the run stops (fixed string: `tasks/`)

- [ ] **T-31-02-02**: Module selection is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for module selection
  - Expected: Then it names `module-builder` as the step that settles the module (fixed string: `module-builder`)

- [ ] **T-31-02-03**: The switch question is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for module switching
  - Expected: Then it places the switch question after recording (fixed string: `switch`)

- [ ] **T-31-02-04**: ID resolution is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for ID resolution
  - Expected: Then it names `find-task.sh`

- [ ] **T-31-02-05**: Detailed task lists are described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for detailed task lists
  - Expected: Then it says that each new run makes a new list in the module `temp/` (fixed string: `temp/`)

- [ ] **T-31-02-06**: Resume is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for `--resume`
  - Expected: Then it says that the recorded detailed task list is used (fixed string: `--resume`)

- [ ] **T-31-02-07**: The duplicate check is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for the duplicate check
  - Expected: Then it runs `check-dup-ids.sh` in the quality gate

- [ ] **T-31-02-08**: Renumbering is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for renumbering
  - Expected: Then it says that renumbering follows a user instruction (fixed string: `renumber`)

### [Error] Error Cases

#### T-31-03: Removed behavior is not described

- [ ] **T-31-03-01**: The removed find script is not named
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `find-n-tasklist`
  - Expected: Then there is no match

- [ ] **T-31-03-02**: The removed reservation script is not named
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `reserve-n-id`
  - Expected: Then there is no match

- [ ] **T-31-03-03**: The old task list output path is not described
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `<temp_dir>/tasklist/<active>`
  - Expected: Then there is no match

- [ ] **T-31-03-04**: The old checklist path is not described
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `<temp_dir>/checklist/`
  - Expected: Then there is no match

- [ ] **T-31-03-05**: The old task file is not described as current
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `tasks.md`
  - Expected: Then a bare `tasks.md` stands only on a line with `/deckrd update` or `check-tasks-md`

### [Edge] Edge Cases

#### T-31-04: Limits of the behavior are stated

- [ ] **T-31-04-01**: Renumbering is stated as never automatic
  - Target: `README.md`
  - Scenario: Given the README, When its renumbering text is read
  - Expected: Then it says that renumbering does not start by itself (fixed string: `user instruction`)

- [ ] **T-31-04-02**: The default search scope is stated
  - Target: `README.md`
  - Scenario: Given the README, When its text about an omitted module argument is read
  - Expected: Then it says that only the active module is searched (fixed string: `active module`)

- [ ] **T-31-04-03**: The order of the run-status warning is stated
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When its switch step is read
  - Expected: Then it shows the warning for an unfinished run before the user answers (fixed string: `unfinished`)

- [ ] **T-31-04-04**: A restart without `--resume` is stated as a new run
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When its resume text is read
  - Expected: Then it says that a run without `--resume` makes a new detailed task list (fixed string: `--resume` and `new detailed task list`)

---

## Coverage Check

| Source                                            | Task IDs                                                       |
| ------------------------------------------------- | -------------------------------------------------------------- |
| NUM R-014                                         | T-30-17-01                                                     |
| DR-61 to DR-67                                    | T-30-04-01 to T-30-08-01, T-30-16-01, T-30-25-01 to T-30-28-01 |
| RES 3.2 Scripted changes                          | T-30-24-01                                                     |
| RES R-019 number from the T-xx index              | T-30-01-02, T-30-01-03, T-30-23-01                             |
| RES R-020 appended to the file holding the Target | T-30-01-01, T-30-02-01, T-30-03-01                             |
| RES R-027 Target not in exactly one task file     | T-30-11-01 to T-30-12-02, T-30-19-01                           |
| NUM R-005 missing index                           | T-30-21-01                                                     |
| NUM R-006 invalid index content                   | T-30-13-01                                                     |
| NUM R-014 stale index                             | T-30-14-01                                                     |
| NUM R-020 leftover `tasks.md`                     | T-30-15-01                                                     |
| Edge: number wider than the standard width        | T-30-22-01                                                     |
| DR-04 per-module index numbers                    | T-30-01-02                                                     |
| DR-09 gap task appended to the Target's file      | T-30-02-01                                                     |
| DR-24 add only with exactly one matching file     | T-30-11-02, T-30-12-02, T-30-20-01                             |
| DR-46 changes made by testable scripts            | T-30-01-01, T-30-24-01                                         |
| RES R-034                                         | T-30-11-01, T-30-12-01                                         |
| RES R-039                                         | T-30-04-01                                                     |
| RES R-040                                         | T-30-05-01, T-30-11-01, T-30-25-01                             |
| RES R-041                                         | T-30-16-01, T-30-27-01                                         |
| Plan 417 Phase 4 commit 5 (README and workflow)   | T-31-01-01 to T-31-04-04                                       |
| MOD R-007, R-008, R-009                           | T-31-01-03, T-31-02-03, T-31-04-03                             |
| RES R-003, R-013, R-016                           | T-31-01-07, T-31-01-08, T-31-02-07, T-31-04-02                 |
| REC R-008, R-009                                  | T-31-01-05, T-31-01-06, T-31-04-04                             |
| RES R-019, R-020, R-027                           | T-30-09-01 to T-30-10-02, T-30-18-01, T-30-29-01               |
| REQ-C-005 wide numbers                            | T-30-29-02                                                     |
| DR-64                                             | T-30-30-01                                                     |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-30        | 17     | 11    | 11   | [OK]   |
| T-31        | 16     | 5     | 4    | [OK]   |
