---
title: "Implementation Tasks: #416 Phase 3, forced task addition"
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
> Issue #416, Phase 3: forced task addition. Plan: `implementation-416-deckrd.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                | Scenarios | Cases | Status  |
| ---------------------------------------------------------- | --------- | ----- | ------- |
| T-13: Forced task addition (#416, Phase 3, Commit 1)       | 11        | 27    | pending |
| T-14: Superseded progress record (#416, Phase 3, Commit 2) | 8         | 13    | pending |
| T-15: `--force` description (#416, Phase 3, Commit 3)      | 4         | 16    | pending |

---

## T-13: Forced task addition (#416, Phase 3, Commit 1)

> Commit: `feat(deckrd/tasks): append tasks with --force`

### [Normal] Normal Cases

#### T-13-01: Adding tasks with `--force`

- [ ] **T-13-01-01**: Writes new tasks to a new file
  - Target: `finalize-tasks.sh`
  - Scenario: Given one deckrd task file, When `/deckrd tasks --force` runs
  - Expected: Then the new tasks are in a new deckrd task file with its own file number

- [ ] **T-13-01-02**: Numbers the new tasks after the existing ones
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 4, When tasks are added with `--force`
  - Expected: Then the first new task is `T-04`

- [ ] **T-13-01-03**: Marks the tasks of every deckrd file
  - Target: `finalize-tasks.sh`
  - Scenario: Given two deckrd task files, When tasks are added with `--force`
  - Expected: Then every earlier task in both files has `status: superseded`

- [ ] **T-13-01-04**: Puts the marker under the heading
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier task heading, When the task is marked
  - Expected: Then `status: superseded` is on the line directly under the heading

- [ ] **T-13-01-05**: Changes only the markers in earlier files
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier deckrd task file, When tasks are added with `--force`
  - Expected: Then its only difference is the added marker lines

- [ ] **T-13-01-06**: Appends the new names to the session list
  - Target: `finalize-tasks.sh`
  - Scenario: Given a recorded `documents.tasks`, When `finalize-tasks.sh --force` writes a new file
  - Expected: Then the list holds the earlier names and the new name

#### T-13-02: Existing artifacts

- [ ] **T-13-02-01**: Keeps basic task lists
  - Target: `finalize-tasks.sh`
  - Scenario: Given a basic task list in `tasks/`, When an output is finalized with `--force`
  - Expected: Then the list is unchanged

- [ ] **T-13-02-02**: Keeps detailed task lists
  - Target: `finalize-tasks.sh`
  - Scenario: Given an existing detailed task list, When an output is finalized with `--force`
  - Expected: Then the list is unchanged

- [ ] **T-13-02-03**: Keeps checklists
  - Target: `finalize-tasks.sh`
  - Scenario: Given an existing checklist, When an output is finalized with `--force`
  - Expected: Then the checklist is unchanged

#### T-13-03: Add two units with `--force`

- [ ] **T-13-03-01**: Write one new file per unit
  - Target: `finalize-tasks.sh`
  - Scenario: Given one deckrd task file and new tasks in two units, When `--force` runs
  - Expected: Then two new deckrd task files are written

- [ ] **T-13-03-02**: Leave the new tasks unmarked
  - Target: `finalize-tasks.sh`
  - Scenario: Given one deckrd task file and new tasks in two units, When `--force` runs
  - Expected: Then no task in the new files has `status: superseded`

### [Error] Error Cases

#### T-13-04: The new tasks fail a check

- [ ] **T-13-04-01**: Leaves earlier files unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a check, When `--force` runs
  - Expected: Then no earlier task file is changed and no new file exists

- [ ] **T-13-04-02**: Takes no number
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a check, When `--force` runs
  - Expected: Then both index files keep their values

#### T-13-05: Recording fails midway

- [ ] **T-13-05-01**: Leaves every task file unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given a write that fails before all new tasks are recorded, When `--force` runs
  - Expected: Then no earlier file holds a new superseded marker

- [ ] **T-13-05-02**: Leaves no new file
  - Target: `finalize-tasks.sh`
  - Scenario: Given the same failing write, When `--force` runs
  - Expected: Then no new task file remains

- [ ] **T-13-05-03**: Keeps taken numbers as gaps
  - Target: `finalize-tasks.sh`
  - Scenario: Given a write that fails after numbers were taken, When `--force` runs
  - Expected: Then the index files are not rolled back

- [ ] **T-13-05-04**: Keeps the session list
  - Target: `finalize-tasks.sh`
  - Scenario: Given a recorded `documents.tasks` and a failing write, When the forced addition runs
  - Expected: Then `documents.tasks` is unchanged

#### T-13-06: Marking fails after the first earlier file

- [ ] **T-13-06-01**: Restore the file already marked
  - Target: `finalize-tasks.sh`
  - Scenario: Given two earlier deckrd task files and a write that fails on the second, When `--force` runs
  - Expected: Then the first file is identical to its earlier content

### [Edge] Edge Cases

#### T-13-07: Tasks already superseded

- [ ] **T-13-07-01**: Adds no second marker
  - Target: `finalize-tasks.sh`
  - Scenario: Given a task already marked superseded, When `--force` runs again
  - Expected: Then that task still has exactly one marker

#### T-13-08: A request task file

- [ ] **T-13-08-01**: Is not changed
  - Target: `finalize-tasks.sh`
  - Scenario: Given a deckrd task file and a request task file, When `--force` runs
  - Expected: Then the request task file is unchanged

#### T-13-09: No deckrd task file or a removed reset

- [ ] **T-13-09-01**: Writes a first file with `--force`
  - Target: `finalize-tasks.sh`
  - Scenario: Given only a request task file, When `/deckrd tasks --force` runs
  - Expected: Then a new deckrd task file continues the module's T-xx numbers

- [ ] **T-13-09-02**: Does not reset progress check boxes
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier task with a checked box, When an output is finalized with `--force`
  - Expected: Then the box stays checked

- [ ] **T-13-09-03**: Marks nothing superseded without a deckrd task file
  - Target: `finalize-tasks.sh`
  - Scenario: Given no deckrd task file, When `/deckrd tasks --force` runs
  - Expected: Then no task holds `status: superseded`

#### T-13-10: An old list exists under the temporary directory

- [ ] **T-13-10-01**: Keep the old list on `--force`
  - Target: `finalize-tasks.sh`
  - Scenario: Given a list under `<temp_dir>/tasklist/<ns>/<module>/`, When an output is finalized with `--force`
  - Expected: Then the list exists with unchanged content

### [Edge] Edge Cases

#### T-13-11: Generation with `--force` deletes nothing

- [ ] **T-13-11-01**: Keeps the detailed task lists
  - Target: `generate-doc.sh`
  - Scenario: Given a `T-` detailed task list, When `generate-doc.sh` runs with `--force` and a stubbed AI command
  - Expected: Then the list is unchanged

- [ ] **T-13-11-02**: Keeps the checklists
  - Target: `generate-doc.sh`
  - Scenario: Given a `T-` checklist, When `generate-doc.sh` runs with `--force` and a stubbed AI command
  - Expected: Then the checklist is unchanged

- [ ] **T-13-11-03**: Keeps the progress record
  - Target: `generate-doc.sh`
  - Scenario: Given a `bdd_coder` record in `session.json`, When `generate-doc.sh` runs with `--force` and a stubbed AI command
  - Expected: Then the record is unchanged

---

## T-14: Superseded progress record (#416, Phase 3, Commit 2)

> Commit: `feat(deckrd/tasks): clear superseded bdd-coder progress record`

### [Normal] Normal Cases

#### T-14-01: The record points to a superseded task

- [ ] **T-14-01-01**: Clears the record
  - Target: `clear_superseded_record`
  - Scenario: Given a recorded list whose `tasks_md` and item `Task ID` name a task that is now superseded, When `--force` completes
  - Expected: Then the `bdd_coder` progress record is cleared

- [ ] **T-14-01-02**: Keeps the task list
  - Target: `clear_superseded_record`
  - Scenario: Given the same superseded record, When it is cleared
  - Expected: Then the recorded task list is unchanged

- [ ] **T-14-01-03**: Keeps the checklist
  - Target: `clear_superseded_record`
  - Scenario: Given the same superseded record with a checklist, When it is cleared
  - Expected: Then the checklist is unchanged

- [ ] **T-14-01-04**: Clears a finished superseded record
  - Target: `clear_superseded_record`
  - Scenario: Given a record with `status: done` that points to a superseded task, When the record step runs
  - Expected: Then the record is cleared

#### T-14-02: The record points elsewhere

- [ ] **T-14-02-01**: Keeps the record
  - Target: `clear_superseded_record`
  - Scenario: Given a recorded list whose `tasks_md` names a request task file, When `--force` completes
  - Expected: Then the record is unchanged

#### T-14-03: The command runs the record step

- [ ] **T-14-03-01**: Clear a superseded record through the command
  - Target: `finalize-tasks.sh`
  - Scenario: Given a record whose list items have a parent in the deckrd task file, When `finalize-tasks.sh --force` completes
  - Expected: Then the `bdd_coder` progress record is cleared

### [Error] Error Cases

#### T-14-04: The record cannot be judged

- [ ] **T-14-04-01**: Keeps and warns when the list is missing
  - Target: `clear_superseded_record`
  - Scenario: Given a record that points to a missing task list, When `--force` completes
  - Expected: Then the record is kept and a warning is shown

- [ ] **T-14-04-02**: Keeps and warns when the list has no parent task
  - Target: `clear_superseded_record`
  - Scenario: Given a recorded list whose items identify no parent task, When `--force` completes
  - Expected: Then the record is kept and a warning is shown

#### T-14-05: The record holds no task list

- [ ] **T-14-05-01**: Keep the record and warn
  - Target: `clear_superseded_record`
  - Scenario: Given a record with `tasklist` set to `null`, When `--force` completes
  - Expected: Then the record is kept and a warning is shown

### [Edge] Edge Cases

#### T-14-06: No progress record

- [ ] **T-14-06-01**: Does nothing
  - Target: `clear_superseded_record`
  - Scenario: Given a session without a `bdd_coder` record, When `--force` completes
  - Expected: Then no record is added and no warning is shown

#### T-14-07: Boundaries of the clearing

- [ ] **T-14-07-01**: Keeps the record when the addition fails
  - Target: `clear_superseded_record`
  - Scenario: Given a forced addition that fails before recording all tasks, When it ends
  - Expected: Then the record is unchanged

- [ ] **T-14-07-02**: Keeps the other session entries
  - Target: `clear_superseded_record`
  - Scenario: Given a superseded record and other session entries, When the record is cleared
  - Expected: Then the other entries are unchanged

#### T-14-08: Another module has the same `T-xx`

- [ ] **T-14-08-01**: Keep a record that points to another module
  - Target: `clear_superseded_record`
  - Scenario: Given a recorded list whose `tasks_md` is in another module and `Task ID` is `T-01`, When `--force` supersedes `T-01` of the target module
  - Expected: Then the record is unchanged

---

## T-15: `--force` description (#416, Phase 3, Commit 3)

> Commit: `docs(deckrd): describe --force`
>
> Paths are under `skills/deckrd/skills/deckrd/`.

### [Normal] Normal Cases

#### T-15-01: The command document describes forced task addition

- [ ] **T-15-01-01**: New task files are described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section is read
  - Expected: Then it says that new tasks are written to new task files

- [ ] **T-15-01-02**: The superseded marker is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section is searched for the marker
  - Expected: Then it says that earlier deckrd tasks get `status: superseded`

- [ ] **T-15-01-03**: Preservation is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section is searched for deletion
  - Expected: Then it says that no task, task list, checklist, or task file is deleted

- [ ] **T-15-01-04**: The case without a task file is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section covers a module without a deckrd task file
  - Expected: Then it says that the files are created as without `--force`

- [ ] **T-15-01-05**: Request task files are described as unchanged
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section covers request task files
  - Expected: Then it says that they are not changed

- [ ] **T-15-01-06**: The progress record rule is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section covers the bdd-coder progress record
  - Expected: Then it says that the record is cleared when its parent task is superseded

#### T-15-02: The script describes forced task addition

- [ ] **T-15-02-01**: The usage text says that `--force` adds tasks
  - Target: `scripts/subcommands/generate-doc.sh` (`show_usage`)
  - Scenario: Given the script, When it runs with `--help`
  - Expected: Then the `--force` entry says that it adds tasks

- [ ] **T-15-02-02**: The header says that `--force` adds tasks
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header comment is read
  - Expected: Then it says that `--force` adds new tasks and keeps earlier ones

### [Error] Error Cases

#### T-15-03: No text promises an overwrite or a restart

- [ ] **T-15-03-01**: The command document has no overwrite claim
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for text that `--force` overwrites or regenerates tasks
  - Expected: Then there is no match

- [ ] **T-15-03-02**: The command document has no restart claim
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for text that bdd-coder starts over
  - Expected: Then there is no match

- [ ] **T-15-03-03**: The usage text has no overwrite claim
  - Target: `scripts/subcommands/generate-doc.sh` (`show_usage`)
  - Scenario: Given the script, When it runs with `--help`
  - Expected: Then the output does not say that `--force` overwrites a tasks file

- [ ] **T-15-03-04**: The header has no overwrite claim
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header is searched for a tasks overwrite with `--force`
  - Expected: Then there is no match

- [ ] **T-15-03-05**: The header has no unconditional progress reset claim
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header is searched for a progress reset after `--force`
  - Expected: Then no line says that all bdd-coder progress is cleared

### [Edge] Edge Cases

#### T-15-04: Unrelated behavior and text are kept

- [ ] **T-15-04-01**: Help with `--force` changes no file
  - Target: `scripts/subcommands/generate-doc.sh` (`main`)
  - Scenario: Given a sandbox module with a task file, When the script runs with `--force --help`
  - Expected: Then it exits 0 and every sandbox file is unchanged

- [ ] **T-15-04-02**: The `rev` limit stays in the header
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header text about `rev` is read
  - Expected: Then it still says that `--force` does not override the existing-document stop

- [ ] **T-15-04-03**: The agent is still told not to add `--force`
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for the rule about adding `--force`
  - Expected: Then it says to add `--force` only when the user gave it

---

## Coverage Check

| Source                                                      | Task IDs                                                                   |
| ----------------------------------------------------------- | -------------------------------------------------------------------------- |
| NUM R-010                                                   | T-13-01-02                                                                 |
| NUM R-011                                                   | T-13-01-01, T-13-01-03, T-13-01-04, T-13-08-01                             |
| NUM R-012                                                   | T-13-01-05, T-13-02-01 to T-13-02-03, T-13-09-02, T-15-01-03               |
| NUM R-016                                                   | T-13-05-01 to T-13-05-03, T-13-06-01                                       |
| NUM R-017                                                   | T-14-01-01 to T-14-02-01, T-14-04-01, T-14-04-02, T-14-06-01 to T-14-07-02 |
| NUM R-027                                                   | T-13-09-01, T-13-09-03                                                     |
| Edge row: `--force` with superseded tasks                   | T-13-07-01                                                                 |
| Edge row: deckrd task file absent, other task files present | T-13-09-01                                                                 |
| Edge row: task writing fails after a number was taken       | T-13-05-03                                                                 |
| DR-09 (continuing T-xx)                                     | T-13-01-02                                                                 |
| DR-14                                                       | T-13-05-01, T-14-01-01                                                     |
| DR-42                                                       | T-13-04-01                                                                 |
| DR-43                                                       | T-14-01-01, T-14-04-01, T-14-04-02                                         |
| DR-50                                                       | T-13-01-04                                                                 |
| DR-58                                                       | T-13-01-01, T-13-01-03                                                     |
| DR-59                                                       | T-13-09-01, T-13-09-03                                                     |
| DR-63 rename and session list                               | T-13-01-06                                                                 |
| Plan 416 Phase 3 commit 3 (`--force` description)           | T-15-01-01 to T-15-04-03                                                   |
| NUM R-011, DR-50, DR-58                                     | T-15-01-01, T-15-01-02, T-15-01-05                                         |
| NUM R-027, DR-59                                            | T-15-01-04                                                                 |
| NUM R-017, DR-43                                            | T-14-03-01, T-14-05-01, T-14-08-01, T-15-01-06, T-15-03-05                 |
| NUM R-011, DR-58                                            | T-13-03-01, T-13-03-02                                                     |
| NUM R-012, REQ-F-010                                        | T-13-10-01                                                                 |
| Plan P3C1: nothing is deleted                               | T-13-11-01, T-13-11-02, T-13-11-03                                         |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-13        | 11     | 7     | 9    | [OK]   |
| T-14        | 6      | 3     | 4    | [OK]   |
| T-15        | 8      | 5     | 3    | [OK]   |
