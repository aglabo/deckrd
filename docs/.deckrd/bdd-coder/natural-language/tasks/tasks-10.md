---
title: "Implementation Tasks: #417 Phase 4, duplicate check and renumbering"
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
> Issue #417, Phase 4: duplicate check and renumbering. Plan: `implementation-417-bdd-coder.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                          | Scenarios | Cases | Status  |
| -------------------------------------------------------------------- | --------- | ----- | ------- |
| T-27: `check-dup-ids.sh` (#417, Phase 4, Commit 1)                   | 20        | 24    | pending |
| T-28: duplicate check in `quality-gate.md` (#417, Phase 4, Commit 2) | 5         | 7     | pending |
| T-29: user-directed `renumber-ids.sh` (#417, Phase 4, Commit 3)      | 33        | 50    | pending |

---

## T-27: `check-dup-ids.sh` (#417, Phase 4, Commit 1)

> Commit: `feat(bdd-coder/scripts): add check-dup-ids.sh`

### [Normal] Normal Cases

#### T-27-01: Given modules whose file numbers are all unique, When the check runs

- [ ] **T-27-01-01**: The check passes
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules whose task files and basic task lists all have unique numbers, When the check runs
  - Expected: Then it exits with status 0

- [ ] **T-27-01-02**: No duplicate is reported
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules whose task files and basic task lists all have unique numbers, When the check runs
  - Expected: Then the output names no duplicate number

### [Error] Error Cases

#### T-27-02: Given two task files of one module with the same file number, When the check runs

- [ ] **T-27-02-01**: The check fails
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-alpha.tasks.md` and `task-01-beta.tasks.md` in one module, When the check runs
  - Expected: Then it exits with status 1

- [ ] **T-27-02-02**: The report lists the number with both files
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-alpha.tasks.md` and `task-01-beta.tasks.md` in one module, When the check runs
  - Expected: Then the output names the duplicate number and both file paths

#### T-27-03: Given two basic task lists of one module with the same number, When the check runs

- [ ] **T-27-03-01**: The check fails
  - Target: `check-dup-ids.sh`
  - Scenario: Given `N-002-alpha.tasklist.md` and `N-002-beta.tasklist.md` in one module, When the check runs
  - Expected: Then it exits with status 1

- [ ] **T-27-03-02**: The report lists both basic task lists
  - Target: `check-dup-ids.sh`
  - Scenario: Given `N-002-alpha.tasklist.md` and `N-002-beta.tasklist.md` in one module, When the check runs
  - Expected: Then the output names the duplicate number and both file paths

#### T-27-04: Given three files that carry one number, When the check runs

- [ ] **T-27-04-01**: Every file that carries the number is listed
  - Target: `check-dup-ids.sh`
  - Scenario: Given three task files numbered `01` in one module, When the check runs
  - Expected: Then the output lists all three file paths

#### T-27-05: Given two different duplicated numbers in one module, When the check runs

- [ ] **T-27-05-01**: Each duplicated number is reported
  - Target: `check-dup-ids.sh`
  - Scenario: Given two task files numbered `01` and two task files numbered `02` in one module, When the check runs
  - Expected: Then the output reports both `01` and `02` with their files

#### T-27-06: Given a duplicate only in a natural-language module, When the check runs

- [ ] **T-27-06-01**: The natural-language module is examined
  - Target: `check-dup-ids.sh`
  - Scenario: Given a clean default-namespace module and a natural-language module with a duplicate number, When the check runs
  - Expected: Then it fails and reports the files of the natural-language module

#### T-27-07: Given duplicates in two modules, When the check runs

- [ ] **T-27-07-01**: The duplicates of every module are reported
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules that each hold two task files numbered `01`, When the check runs
  - Expected: Then the output reports one duplicate per module, each with only the files of that module

#### T-27-08: A module cannot be read

- [ ] **T-27-08-01**: Fail with status 2
  - Target: `check-dup-ids.sh`
  - Scenario: Given a listing step stubbed to fail, When the check runs
  - Expected: Then it exits with status 2

#### T-27-09: Duplicate in a third namespace

- [ ] **T-27-09-01**: Examine modules of every namespace
  - Target: `check-dup-ids.sh`
  - Scenario: Given a duplicate only in a module outside the default and natural-language namespaces, When the check runs
  - Expected: Then it fails and reports the files of that module, with exit status 1

#### T-27-10: Leftover `tasks.md`

- [ ] **T-27-10-01**: Stop with the update command
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module holding `tasks.md`, When the check runs
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

### [Edge] Edge Cases

#### T-27-11: Given a task file and a basic task list with the same numeric value, When the check runs

- [ ] **T-27-11-01**: The two kinds are not compared
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-alpha.tasks.md` and `N-001-alpha.tasklist.md` in one module, When the check runs
  - Expected: Then it exits with status 0

#### T-27-12: Given the same file number in two modules, When the check runs

- [ ] **T-27-12-01**: Numbers are compared per module
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules that each hold one task file numbered `01`, When the check runs
  - Expected: Then it exits with status 0

#### T-27-13: Given the same T-xx inside two task files with different file numbers, When the check runs

- [ ] **T-27-13-01**: File contents are not examined
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-a.tasks.md` and `task-02-b.tasks.md` that both hold `T-01`, When the check runs
  - Expected: Then it exits with status 0

#### T-27-14: Given a module with no tracked task records, When the check runs

- [ ] **T-27-14-01**: The module is skipped
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module whose `tasks/` holds no task file and no basic task list, When the check runs
  - Expected: Then it exits with status 0

#### T-27-15: Given file numbers wider than the standard width, When the check runs

- [ ] **T-27-15-01**: Different wide numbers are not treated as equal
  - Target: `check-dup-ids.sh`
  - Scenario: Given `N-100-a.tasklist.md` and `N-1000-b.tasklist.md` in one module, When the check runs
  - Expected: Then it exits with status 0

- [ ] **T-27-15-02**: A duplicated wide number is reported with all its digits
  - Target: `check-dup-ids.sh`
  - Scenario: Given two basic task lists numbered `1000` in one module, When the check runs
  - Expected: Then the output reports the number `1000` without truncation

#### T-27-16: Given a detailed task list file in the module temp/, When the check runs

- [ ] **T-27-16-01**: Files in temp/ are not examined
  - Target: `check-dup-ids.sh`
  - Scenario: Given `tasks/N-001-a.tasklist.md` and a file `temp/N-001-b.tasklist.md`, When the check runs
  - Expected: Then it exits with status 0

#### T-27-17: Given a module with a duplicate, When the check runs

- [ ] **T-27-17-01**: The check changes nothing
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module with two task files numbered `01`, When the check runs
  - Expected: Then every file and index under the module is unchanged and no new file exists

#### T-27-18: No module exists

- [ ] **T-27-18-01**: Pass with no module
  - Target: `check-dup-ids.sh`
  - Scenario: Given a docs directory without modules, When the check runs
  - Expected: Then it exits with status 0

#### T-27-19: Module without `tasks/`

- [ ] **T-27-19-01**: Skip the module
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module that has no `tasks/` directory, When the check runs
  - Expected: Then it exits with status 0

### [Normal] Normal Cases

#### T-27-20: Check every module without arguments

- [ ] **T-27-20-01**: Examine all modules
  - Target: `check-dup-ids.sh`
  - Scenario: Given a duplicate file number in the second of two modules, When `check-dup-ids.sh` runs without arguments
  - Expected: Then the status is 1 and the files of that module are reported

---

## T-28: duplicate check in `quality-gate.md` (#417, Phase 4, Commit 2)

> Commit: `feat(bdd-coder/skill): add the duplicate check to quality-gate.md`
>
> File: `references/phases/quality-gate.md` of the bdd-coder skill. T-27 tests the behavior of `check-dup-ids.sh`. T-28-01-02 checks the file system. The other cases are static checks.

### [Normal] Normal Cases

#### T-28-01: Given the quality gate document, When its duplicate check command is read

- [ ] **T-28-01-01**: Run the duplicate check
  - Target: `quality-gate.md`
  - Scenario: Given `quality-gate.md`, When its command blocks are read
  - Expected: Then one runs `<skill_dir>/scripts/check-dup-ids.sh`

- [ ] **T-28-01-02**: Name an existing script
  - Target: `quality-gate.md`
  - Scenario: Given the script path in that command, When it is resolved against the skill directory
  - Expected: Then the file exists

#### T-28-02: Given the gate table, When it is read

- [ ] **T-28-02-01**: List the duplicate check as a gate
  - Target: `quality-gate.md`
  - Scenario: Given the gate table, When its rows are read
  - Expected: Then a row requires no duplicate file number (fixed string: `No duplicate file number`)

### [Error] Error Cases

#### T-28-03: Given the check reports a duplicate, When the failure text is read

- [ ] **T-28-03-01**: Fail the gate
  - Target: `quality-gate.md`
  - Scenario: Given the duplicate check section, When the result of a non-zero exit is read
  - Expected: Then the gate fails and Phase 5 does not start (fixed string: `Phase 5 does not start`)

- [ ] **T-28-03-02**: Renumber only on user instruction
  - Target: `quality-gate.md`
  - Scenario: Given the duplicate check section, When the repair instruction is read
  - Expected: Then it reports the files and renumbers only when the user instructs it (fixed string: `only when the user instructs`)

### [Edge] Edge Cases

#### T-28-04: Given a duplicate outside this run's files, When the gate rule is read

- [ ] **T-28-04-01**: Do not limit the check to the session scope
  - Target: `quality-gate.md`
  - Scenario: Given the duplicate check section, When its scope is read
  - Expected: Then a duplicate in any module fails the gate, unlike the test ID and abbreviation checks (fixed string: `any module`)

#### T-28-05: Given a resumed run that skipped Phase 3, When the gate rule is read

- [ ] **T-28-05-01**: Still run the check
  - Target: `quality-gate.md`
  - Scenario: Given the session scope section for a resumed run, When the gates that still must pass are read
  - Expected: Then the duplicate check is among them (fixed string: `duplicate check`)

---

## T-29: user-directed `renumber-ids.sh` (#417, Phase 4, Commit 3)

> Commit: `feat(bdd-coder/skill): add user-directed renumbering with parent updates`

### [Normal] Normal Cases

#### T-29-01: Given a task file with a duplicate file number, When the user names it for renumbering

- [ ] **T-29-01-01**: The named file takes a new number from the task-file index
  - Target: `renumber-ids.sh`
  - Scenario: Given two task files numbered `01` and `tasks.index` holding `3`, When one of them is named for renumbering
  - Expected: Then it is renamed to `task-03-<slug>.tasks.md` with the same slug

- [ ] **T-29-01-02**: The file that was not named is unchanged
  - Target: `renumber-ids.sh`
  - Scenario: Given two task files numbered `01`, When one of them is named for renumbering
  - Expected: Then the name and content of the other file are unchanged

- [ ] **T-29-01-03**: The task-file index advances
  - Target: `renumber-ids.sh`
  - Scenario: Given two task files numbered `01` and `tasks.index` holding `3`, When one of them is named for renumbering
  - Expected: Then `tasks.index` holds `4`

#### T-29-02: Given a basic task list with a duplicate number, When the user names it for renumbering

- [ ] **T-29-02-01**: The list takes a new number from the n-id index
  - Target: `renumber-ids.sh`
  - Scenario: Given two basic task lists numbered `001` and `tasks.n-tasklist.index` holding `3`, When one of them is named for renumbering
  - Expected: Then it is renamed to `N-003-<slug>.tasklist.md`

- [ ] **T-29-02-02**: Its Scenario IDs follow the new list number
  - Target: `renumber-ids.sh`
  - Scenario: Given a duplicated list `N-001` with Scenarios `N-001-01` and `N-001-02`, When it is renumbered to `003`
  - Expected: Then its Scenarios are `N-003-01` and `N-003-02`

#### T-29-03: Given a duplicate-numbered task file whose T-xx are each unique, When it is renumbered

- [ ] **T-29-03-01**: Each task takes its own new T-xx from the task-id index
  - Target: `renumber-ids.sh`
  - Scenario: Given a named file holding `T-01` and `T-02` and `tasks.t-id.index` holding `5`, When it is renumbered
  - Expected: Then its tasks are `T-05` and `T-06` and the index holds `7`

- [ ] **T-29-03-02**: The item IDs under a task follow its new number
  - Target: `renumber-ids.sh`
  - Scenario: Given a named file whose task `T-01` holds item `T-01-02`, When `T-01` is renumbered to `T-05`
  - Expected: Then the item is `T-05-02`

- [ ] **T-29-03-03**: Parent references to a unique old T-xx are updated
  - Target: `renumber-ids.sh`
  - Scenario: Given a basic task list with `parent` `T-01` held only by the named file, When the file is renumbered
  - Expected: Then `parent` names the new number of that task

#### T-29-04: Given a named file holding a T-xx that another file also holds, When it is renumbered

- [ ] **T-29-04-01**: Only the named file is renumbered
  - Target: `renumber-ids.sh`
  - Scenario: Given `task-01` and `task-02` files that both hold `T-01` and no list naming it, When the `task-02` file is named for renumbering
  - Expected: Then the named file takes new file and T-xx numbers and the `task-01` file is unchanged

#### T-29-05: Given a duplicated parent T-xx and the user's answer, When renumbering runs

- [ ] **T-29-05-01**: A list named in the answer follows the renumbered task
  - Target: `renumber-ids.sh`
  - Scenario: Given two lists with duplicated parent `T-01` and the line `FOLLOW: T-01 N-001` on stdin, When renumbering runs
  - Expected: Then the `parent` of the named list is the new number

- [ ] **T-29-05-02**: A list not named in the answer keeps its parent
  - Target: `renumber-ids.sh`
  - Scenario: Given two lists with duplicated parent `T-01` and an answer naming one of them, When renumbering runs
  - Expected: Then the `parent` of the other list stays `T-01`

#### T-29-06: Summary rows and `Origin:` lines

- [ ] **T-29-06-01**: Rewrite them in a renamed file
  - Target: `renumber-ids.sh`
  - Scenario: Given a duplicate-numbered task file with a summary row and an `Origin:` line, When it is renumbered
  - Expected: Then both use the new IDs

- [ ] **T-29-06-02**: Change only the later row
  - Target: `renumber-ids.sh`
  - Scenario: Given two summary rows of `T-01` in a file that keeps its name, When it is renumbered
  - Expected: Then only the second row takes the new ID

#### T-29-07: Session record after renumbering

- [ ] **T-29-07-01**: Replace the name in `documents.tasks`
  - Target: `renumber-ids.sh`
  - Scenario: Given `documents.tasks` naming the file, When it is renamed
  - Expected: Then the list holds the new name

- [ ] **T-29-07-02**: Keep the progress record
  - Target: `renumber-ids.sh`
  - Scenario: Given an unfinished `bdd_coder` entry, When its file is renamed
  - Expected: Then the entry is unchanged

- [ ] **T-29-07-03**: Warn about the old reference
  - Target: `renumber-ids.sh`
  - Scenario: Given an unfinished entry that uses a renumbered ID, When renumbering runs
  - Expected: Then the output warns about it

#### T-29-08: Warning for a renamed file

- [ ] **T-29-08-01**: Warn about a renamed file in use
  - Target: `renumber-ids.sh`
  - Scenario: Given an unfinished `bdd_coder` entry that uses the file, When the file is renamed
  - Expected: Then the output warns about it

#### T-29-09: Two duplicate files named in one instruction

- [ ] **T-29-09-01**: Give each named file its own new number
  - Target: `renumber-ids.sh`
  - Scenario: Given two duplicated list numbers and an `n-id` index holding `3`, When one list of each pair is named
  - Expected: Then the two named lists take `N-003` and `N-004`, one each

#### T-29-10: Duplicate-numbered file with shared and unique tasks

- [ ] **T-29-10-01**: Renumber the unique task too
  - Target: `renumber-ids.sh`
  - Scenario: Given a named duplicate-numbered file holding a shared `T-01` and a unique `T-03`, When it is renumbered with a `task-id` index holding `5`
  - Expected: Then neither `T-01` nor `T-03` remains, and its tasks are `T-05` and `T-06`

#### T-29-11: Case IDs in a renumbered file

- [ ] **T-29-11-01**: Move the `T-xx-yy-zz` IDs with their task
  - Target: `renumber-ids.sh`
  - Scenario: Given a named duplicate-numbered file whose task `T-01` holds `T-01-01-01`, When `T-01` is renumbered to `T-05`
  - Expected: Then that case is `T-05-01-01`

#### T-29-12: Same input on identical fixtures

- [ ] **T-29-12-01**: Give identical results
  - Target: `renumber-ids.sh`
  - Scenario: Given two identical module fixtures, When the same instruction is applied to each
  - Expected: Then the resulting files and indexes are identical

#### T-29-13: Skill instructions for renumbering

- [ ] **T-29-13-01**: Ask which lists follow before any change (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a duplicated parent `T-xx` is read
  - Expected: Then the user is asked which lists follow before any file changes (fixed string: `which lists follow`)

- [ ] **T-29-13-02**: Renumber by script (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the renumbering step is read
  - Expected: Then it runs `renumber-ids.sh` and forbids editing the files directly

### [Error] Error Cases

#### T-29-14: Given a file with no reported duplicate, When the user names it for renumbering

- [ ] **T-29-14-01**: No file changes
  - Target: `renumber-ids.sh`
  - Scenario: Given a file whose file number and T-xx are all unique, When it is named for renumbering
  - Expected: Then every file in the module is unchanged, with exit status 1

- [ ] **T-29-14-02**: No number is taken
  - Target: `renumber-ids.sh`
  - Scenario: Given a file whose file number and T-xx are all unique, When it is named for renumbering
  - Expected: Then all three index files are unchanged

#### T-29-15: Given an instruction naming a file that does not exist, When renumbering runs

- [ ] **T-29-15-01**: Nothing changes
  - Target: `renumber-ids.sh`
  - Scenario: Given a file name that is not in the module `tasks/`, When it is named for renumbering
  - Expected: Then no file or index changes, with exit status 1

#### T-29-16: Given a duplicated parent T-xx and no answer, When renumbering runs

- [ ] **T-29-16-01**: The lists that need a decision are reported
  - Target: `renumber-ids.sh`
  - Scenario: Given a duplicated `T-01` that two lists name as parent and no answer input, When renumbering runs
  - Expected: Then it prints `ASK: T-01 N-001 N-002` and exits with status 1

- [ ] **T-29-16-02**: No file changes and no number is taken
  - Target: `renumber-ids.sh`
  - Scenario: Given a duplicated `T-01` that two lists name as parent and no answer input, When renumbering runs
  - Expected: Then every task file, list, and index is unchanged

#### T-29-17: Given a broken task-file index, When renumbering a task file

- [ ] **T-29-17-01**: The failure leaves the named file as it was
  - Target: `renumber-ids.sh`
  - Scenario: Given a duplicate-numbered task file and `tasks.index` holding non-numeric text, When it is renumbered
  - Expected: Then the script fails naming the index and the file keeps its name and content, with exit status 2

#### T-29-18: Given a stale n-id index, When renumbering a basic task list

- [ ] **T-29-18-01**: The list is not renamed
  - Target: `renumber-ids.sh`
  - Scenario: Given duplicate lists and an `n-id` index not above the highest existing number, When one list is renumbered
  - Expected: Then the script fails and both list names are unchanged, with exit status 2

#### T-29-19: Given a module that still holds tasks.md, When renumbering runs

- [ ] **T-29-19-01**: Renumbering stops before any change
  - Target: `renumber-ids.sh`
  - Scenario: Given a module with `tasks.md` and a duplicate file number, When renumbering runs
  - Expected: Then it fails with an error naming `/deckrd update --update` and nothing changes, with exit status 1

#### T-29-20: The second index fails

- [ ] **T-29-20-01**: Change no file
  - Target: `renumber-ids.sh`
  - Scenario: Given a named task file and a broken `task-id` index, When it is renumbered
  - Expected: Then it exits with status 2 and every file is unchanged

#### T-29-21: Stale `n-id` index

- [ ] **T-29-21-01**: Correct the stale index
  - Target: `renumber-ids.sh`
  - Scenario: Given duplicate lists, a list `N-007`, and an `n-id` index holding `3`, When one duplicate is renumbered
  - Expected: Then the index holds `8`

#### T-29-22: The parent question cannot be asked

- [ ] **T-29-22-01**: Change nothing (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the branch for a parent question that cannot be asked is read
  - Expected: Then no file changes (fixed string: `change no file`)

### [Edge] Edge Cases

#### T-29-23: Given one task file that holds the same T-xx twice, When it is named for renumbering

- [ ] **T-29-23-01**: The second task takes a new number
  - Target: `renumber-ids.sh`
  - Scenario: Given a file with two tasks `T-01` and a task-id index holding `5` and a unique file number, When it is renumbered
  - Expected: Then the second task is `T-05`

- [ ] **T-29-23-02**: The first task keeps its number
  - Target: `renumber-ids.sh`
  - Scenario: Given a file with two tasks `T-01` and a unique file number, When it is renumbered
  - Expected: Then the first task and the IDs under it stay under `T-01`

- [ ] **T-29-23-03**: The IDs under the second task follow its new number
  - Target: `renumber-ids.sh`
  - Scenario: Given a second `T-01` task holding item `T-01-01` and a unique file number, When it is renumbered to `T-05`
  - Expected: Then that item is `T-05-01`

- [ ] **T-29-23-04**: The file name does not change
  - Target: `renumber-ids.sh`
  - Scenario: Given a file with two tasks `T-01` and a unique file number, When it is renumbered
  - Expected: Then the file name is unchanged and `tasks.index` is not advanced

#### T-29-24: Given one task file that holds the same T-xx three times, When it is renumbered

- [ ] **T-29-24-01**: Each later duplicate takes its own number
  - Target: `renumber-ids.sh`
  - Scenario: Given a file with three tasks `T-01` and a task-id index holding `5` and a unique file number, When it is renumbered
  - Expected: Then the tasks are `T-01`, `T-05`, and `T-06`

#### T-29-25: Given a T-xx held twice in one file and named as a parent, When renumbering runs without an answer

- [ ] **T-29-25-01**: The user is asked before any change
  - Target: `renumber-ids.sh`
  - Scenario: Given a file with two `T-01` tasks, a list with `parent` `T-01`, and no answer input, When renumbering runs
  - Expected: Then it reports the list and changes no file or index, with exit status 1

#### T-29-26: Given an answer that no list follows the renumbered task, When renumbering runs

- [ ] **T-29-26-01**: Every list keeps its parent
  - Target: `renumber-ids.sh`
  - Scenario: Given a duplicated parent `T-01` and the line `FOLLOW: T-01 -` on stdin, When renumbering runs
  - Expected: Then the task is renumbered and every list keeps `parent` `T-01`

#### T-29-27: Given a number released by renumbering, When the next number of that kind is issued

- [ ] **T-29-27-01**: The released number is not issued again
  - Target: `renumber-ids.sh`
  - Scenario: Given a renumbered file that released a `T-xx`, When the next `task-id` number is requested
  - Expected: Then the returned number is above every number used before and after the renumbering

#### T-29-28: Given a source file that cites a renumbered ID, When renumbering runs

- [ ] **T-29-28-01**: References outside the task records are not rewritten
  - Target: `renumber-ids.sh`
  - Scenario: Given a test file citing the old ID of a renumbered task, When renumbering runs
  - Expected: Then the test file is unchanged

#### T-29-29: Given an index value wider than the standard width, When renumbering runs

- [ ] **T-29-29-01**: All digits are kept in the new ID
  - Target: `renumber-ids.sh`
  - Scenario: Given duplicate lists and an `n-id` index holding `1000`, When one list is renumbered
  - Expected: Then the list and its Scenario IDs use `1000`

#### T-29-30: Given a renumbered task marked as superseded, When renumbering runs

- [ ] **T-29-30-01**: The marker stays directly under its heading
  - Target: `renumber-ids.sh`
  - Scenario: Given a named file whose task has `status: superseded` under its heading, When it is renumbered
  - Expected: Then the marker is on the line directly under the new heading

#### T-29-31: Duplicate file number and a repeated `T-xx`

- [ ] **T-29-31-01**: Rename the file first
  - Target: `renumber-ids.sh`
  - Scenario: Given a duplicate-numbered file that holds `T-01` twice, When it is renumbered
  - Expected: Then the file takes a new number

- [ ] **T-29-31-02**: Renumber every task
  - Target: `renumber-ids.sh`
  - Scenario: Given the same file, When it is renumbered
  - Expected: Then both tasks take their own new numbers

- [ ] **T-29-31-03**: Move the unnamed lists to the first task
  - Target: `renumber-ids.sh`
  - Scenario: Given a list absent from the `FOLLOW:` line, When the file is renumbered
  - Expected: Then its `parent` is the new number of the first task

#### T-29-32: Case IDs under a repeated `T-xx`

- [ ] **T-29-32-01**: Move the case IDs with the later task
  - Target: `renumber-ids.sh`
  - Scenario: Given one file with `T-01` twice where the second holds `T-01-01-01`, When the second takes `T-05`
  - Expected: Then that case is `T-05-01-01`

### [Error] Error Cases

#### T-29-33: Unknown module

- [ ] **T-29-33-01**: Stop for an unknown module
  - Target: `renumber-ids.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then it exits with status 2 and changes no file

---

## Coverage Check

| Source                                                   | Task IDs                                                                               |
| -------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| NUM R-014                                                | T-29-21-01                                                                             |
| DR-61 to DR-67                                           | T-27-08-01, T-27-18-01, T-29-06-01 to T-29-08-01, T-29-20-01, T-29-31-01 to T-29-31-03 |
| RES R-013 every module, separately                       | T-27-06-01, T-27-07-01, T-27-12-01                                                     |
| RES R-014 duplicate reported and check fails             | T-27-02-01 to T-27-07-01                                                               |
| RES R-015 file names only                                | T-27-13-01                                                                             |
| RES 3.2 Duplicate check report                           | T-27-02-02, T-27-03-02, T-27-04-01                                                     |
| RES 3.2 No side effect                                   | T-27-17-01                                                                             |
| RES R-016 only the named file, new number from index     | T-29-01-01 to T-29-01-03, T-29-04-01                                                   |
| RES R-017 each T-xx takes its own number                 | T-29-03-01, T-29-03-02                                                                 |
| RES R-018 parent references updated                      | T-29-03-03                                                                             |
| RES R-024 Scenario IDs follow the list number            | T-29-02-02                                                                             |
| RES R-025 ask before any change                          | T-29-16-01, T-29-16-02, T-29-25-01                                                     |
| RES R-028 unreported file                                | T-29-14-01 to T-29-15-01                                                               |
| RES R-030 later duplicates only                          | T-29-23-01 to T-29-24-01                                                               |
| RES R-031 parents follow the answer                      | T-29-05-01, T-29-05-02, T-29-26-01                                                     |
| RES 3.2 No number reuse                                  | T-29-27-01                                                                             |
| NUM R-006 invalid index content                          | T-29-17-01                                                                             |
| NUM R-014 stale index                                    | T-29-18-01                                                                             |
| NUM R-020 leftover `tasks.md`                            | T-29-19-01                                                                             |
| Edge: task file and basic task list with the same value  | T-27-11-01                                                                             |
| Edge: same file number in two modules                    | T-27-12-01                                                                             |
| Edge: same T-xx in two files with different file numbers | T-27-13-01                                                                             |
| Edge: module with no tracked task records                | T-27-14-01                                                                             |
| Edge: two files share a basic task list number           | T-27-03-01                                                                             |
| Edge: same T-xx twice in one task file                   | T-29-23-01 to T-29-23-04                                                               |
| Edge: renumbered list contains Scenarios                 | T-29-02-02                                                                             |
| Edge: tests or commits citing a renumbered ID            | T-29-28-01                                                                             |
| Edge: number wider than the standard width               | T-27-15-01, T-27-15-02, T-29-29-01                                                     |
| DR-04 per-module index numbers                           | T-29-01-01, T-29-02-01                                                                 |
| DR-11 duplicate check and renumbering                    | T-27-02-01, T-29-01-01                                                                 |
| DR-23 repair without guessing parents                    | T-29-04-01, T-29-16-02                                                                 |
| DR-30 renumber only reported files                       | T-29-14-01                                                                             |
| DR-39 later duplicates only, file name unchanged         | T-29-23-02, T-29-23-04                                                                 |
| DR-46 changes made by testable scripts                   | T-29-05-01                                                                             |
| DR-50 superseded marker position                         | T-29-30-01                                                                             |
| RES R-032                                                | T-27-08-01, T-27-18-01                                                                 |
| RES R-033                                                | T-29-05-01, T-29-16-01, T-29-26-01                                                     |
| RES R-034                                                | T-29-14-01, T-29-15-01                                                                 |
| RES R-035                                                | T-29-20-01                                                                             |
| RES R-036                                                | T-29-31-01                                                                             |
| RES R-037                                                | T-29-06-01                                                                             |
| RES R-038                                                | T-29-07-01                                                                             |
| RES R-013 check in the quality gate                      | T-28-01-01, T-28-02-01, T-28-04-01                                                     |
| RES R-014 check fails                                    | T-28-03-01                                                                             |
| RES R-016 user-named renumbering                         | T-28-03-02                                                                             |
| DR-11 check in the quality gates                         | T-28-01-01                                                                             |
| NUM R-020, REQ-F-036, Plan 417 P3C1 shared check         | T-27-10-01                                                                             |
| DR-46 same input, same result                            | T-29-12-01                                                                             |
| RES R-013, edge case: module without records             | T-27-09-01, T-27-19-01                                                                 |
| RES R-016, R-017                                         | T-29-09-01 to T-29-11-01                                                               |
| RES R-025, DR-46                                         | T-29-13-01, T-29-13-02, T-29-22-01                                                     |
| RES R-030, DR-39                                         | T-29-32-01                                                                             |
| DR-68                                                    | T-27-20-01                                                                             |
| DR-64                                                    | T-29-33-01                                                                             |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-27        | 3      | 11    | 10   | [OK]   |
| T-28        | 3      | 2     | 2    | [OK]   |
| T-29        | 23     | 12    | 15   | [OK]   |
