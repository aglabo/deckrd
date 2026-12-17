---
title: "Implementation Tasks"
module: "bdd-coder/natural-language"
status: Active
created: "2026-12-17 22:06:18"
source: specifications.md
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> Implementation tasks derived from specifications.
> Each task is one unit test case (`it()` block).

---

## Task Summary

| Test Target                                                           | Scenarios | Cases | Status  |
| --------------------------------------------------------------------- | --------- | ----- | ------- |
| T-22: `check-dup-ids.sh` (#417, Phase 4 Commit 1)                     | 14        | 17    | pending |
| T-23: user-directed renumbering script (#417, Phase 4 Commit 3)       | 19        | 27    | pending |
| T-24: gap task append, `id-manager` add-gaps (#417, Phase 4 Commit 4) | 14        | 18    | pending |

---

## T-22: `check-dup-ids.sh` (#417, Phase 4 Commit 1)

### [Normal] Normal Cases

#### T-22-01: Given modules whose file numbers are all unique, When the check runs

- [ ] **T-22-01-01**: The check passes
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules whose task files and basic task lists all have unique numbers, When the check runs
  - Expected: Then it exits with status 0

- [ ] **T-22-01-02**: No duplicate is reported
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules whose task files and basic task lists all have unique numbers, When the check runs
  - Expected: Then the output names no duplicate number

### [Error] Error Cases

#### T-22-02: Given two task files of one module with the same file number, When the check runs

- [ ] **T-22-02-01**: The check fails
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-alpha.tasks.md` and `task-01-beta.tasks.md` in one module, When the check runs
  - Expected: Then it exits with a non-zero status

- [ ] **T-22-02-02**: The report lists the number with both files
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-alpha.tasks.md` and `task-01-beta.tasks.md` in one module, When the check runs
  - Expected: Then the output names the duplicate number and both file paths

#### T-22-03: Given two basic task lists of one module with the same number, When the check runs

- [ ] **T-22-03-01**: The check fails
  - Target: `check-dup-ids.sh`
  - Scenario: Given `N-002-alpha.tasklist.md` and `N-002-beta.tasklist.md` in one module, When the check runs
  - Expected: Then it exits with a non-zero status

- [ ] **T-22-03-02**: The report lists both basic task lists
  - Target: `check-dup-ids.sh`
  - Scenario: Given `N-002-alpha.tasklist.md` and `N-002-beta.tasklist.md` in one module, When the check runs
  - Expected: Then the output names the duplicate number and both file paths

#### T-22-04: Given three files that carry one number, When the check runs

- [ ] **T-22-04-01**: Every file that carries the number is listed
  - Target: `check-dup-ids.sh`
  - Scenario: Given three task files numbered `01` in one module, When the check runs
  - Expected: Then the output lists all three file paths

#### T-22-05: Given two different duplicated numbers in one module, When the check runs

- [ ] **T-22-05-01**: Each duplicated number is reported
  - Target: `check-dup-ids.sh`
  - Scenario: Given two task files numbered `01` and two task files numbered `02` in one module, When the check runs
  - Expected: Then the output reports both `01` and `02` with their files

#### T-22-06: Given a duplicate only in a natural-language module, When the check runs

- [ ] **T-22-06-01**: The natural-language module is examined
  - Target: `check-dup-ids.sh`
  - Scenario: Given a clean default-namespace module and a natural-language module with a duplicate number, When the check runs
  - Expected: Then it fails and reports the files of the natural-language module

#### T-22-07: Given duplicates in two modules, When the check runs

- [ ] **T-22-07-01**: The duplicates of every module are reported
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules that each hold two task files numbered `01`, When the check runs
  - Expected: Then the output reports one duplicate per module, each with only the files of that module

### [Edge] Edge Cases

#### T-22-08: Given a task file and a basic task list with the same numeric value, When the check runs

- [ ] **T-22-08-01**: The two kinds are not compared
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-alpha.tasks.md` and `N-001-alpha.tasklist.md` in one module, When the check runs
  - Expected: Then it exits with status 0

#### T-22-09: Given the same file number in two modules, When the check runs

- [ ] **T-22-09-01**: Numbers are compared per module
  - Target: `check-dup-ids.sh`
  - Scenario: Given two modules that each hold one task file numbered `01`, When the check runs
  - Expected: Then it exits with status 0

#### T-22-10: Given the same T-xx inside two task files with different file numbers, When the check runs

- [ ] **T-22-10-01**: File contents are not examined
  - Target: `check-dup-ids.sh`
  - Scenario: Given `task-01-a.tasks.md` and `task-02-b.tasks.md` that both hold `T-01`, When the check runs
  - Expected: Then it exits with status 0

#### T-22-11: Given a module with no tracked task records, When the check runs

- [ ] **T-22-11-01**: The module is skipped
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module whose `tasks/` holds no task file and no basic task list, When the check runs
  - Expected: Then it exits with status 0

#### T-22-12: Given file numbers wider than the standard width, When the check runs

- [ ] **T-22-12-01**: Different wide numbers are not treated as equal
  - Target: `check-dup-ids.sh`
  - Scenario: Given `N-100-a.tasklist.md` and `N-1000-b.tasklist.md` in one module, When the check runs
  - Expected: Then it exits with status 0

- [ ] **T-22-12-02**: A duplicated wide number is reported with all its digits
  - Target: `check-dup-ids.sh`
  - Scenario: Given two basic task lists numbered `1000` in one module, When the check runs
  - Expected: Then the output reports the number `1000` without truncation

#### T-22-13: Given a detailed task list file in the module temp/, When the check runs

- [ ] **T-22-13-01**: Files in temp/ are not examined
  - Target: `check-dup-ids.sh`
  - Scenario: Given `tasks/N-001-a.tasklist.md` and a file `temp/N-001-b.tasklist.md`, When the check runs
  - Expected: Then it exits with status 0

#### T-22-14: Given a module with a duplicate, When the check runs

- [ ] **T-22-14-01**: The check changes nothing
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module with two task files numbered `01`, When the check runs
  - Expected: Then every file and index under the module is unchanged and no new file exists

---

## T-23: user-directed renumbering script (#417, Phase 4 Commit 3)

### [Normal] Normal Cases

#### T-23-01: Given a task file with a duplicate file number, When the user names it for renumbering

- [ ] **T-23-01-01**: The named file takes a new number from the task-file index
  - Target: `renumbering script`
  - Scenario: Given two task files numbered `01` and `tasks.index` holding `3`, When one of them is named for renumbering
  - Expected: Then it is renamed to `task-03-<slug>.tasks.md` with the same slug

- [ ] **T-23-01-02**: The file that was not named is unchanged
  - Target: `renumbering script`
  - Scenario: Given two task files numbered `01`, When one of them is named for renumbering
  - Expected: Then the name and content of the other file are unchanged

- [ ] **T-23-01-03**: The task-file index advances
  - Target: `renumbering script`
  - Scenario: Given two task files numbered `01` and `tasks.index` holding `3`, When one of them is named for renumbering
  - Expected: Then `tasks.index` holds `4`

#### T-23-02: Given a basic task list with a duplicate number, When the user names it for renumbering

- [ ] **T-23-02-01**: The list takes a new number from the n-id index
  - Target: `renumbering script`
  - Scenario: Given two basic task lists numbered `001` and `tasks.n-tasklist.index` holding `3`, When one of them is named for renumbering
  - Expected: Then it is renamed to `N-003-<slug>.tasklist.md`

- [ ] **T-23-02-02**: Its Scenario IDs follow the new list number
  - Target: `renumbering script`
  - Scenario: Given a duplicated list `N-001` with Scenarios `N-001-01` and `N-001-02`, When it is renumbered to `003`
  - Expected: Then its Scenarios are `N-003-01` and `N-003-02`

#### T-23-03: Given a duplicate-numbered task file whose T-xx are each unique, When it is renumbered

- [ ] **T-23-03-01**: Each task takes its own new T-xx from the task-id index
  - Target: `renumbering script`
  - Scenario: Given a named file holding `T-01` and `T-02` and `tasks.t-id.index` holding `5`, When it is renumbered
  - Expected: Then its tasks are `T-05` and `T-06` and the index holds `7`

- [ ] **T-23-03-02**: The item IDs under a task follow its new number
  - Target: `renumbering script`
  - Scenario: Given a named file whose task `T-01` holds item `T-01-02`, When `T-01` is renumbered to `T-05`
  - Expected: Then the item is `T-05-02`

- [ ] **T-23-03-03**: Parent references to a unique old T-xx are updated
  - Target: `renumbering script`
  - Scenario: Given a basic task list with `parent` `T-01` held only by the named file, When the file is renumbered
  - Expected: Then `parent` names the new number of that task

#### T-23-04: Given a named file holding a T-xx that another file also holds, When it is renumbered

- [ ] **T-23-04-01**: Only the named file is renumbered
  - Target: `renumbering script`
  - Scenario: Given `task-01` and `task-02` files that both hold `T-01` and no list naming it, When the `task-02` file is named for renumbering
  - Expected: Then the named file takes new file and T-xx numbers and the `task-01` file is unchanged

#### T-23-05: Given a duplicated parent T-xx and the user's answer, When renumbering runs

- [ ] **T-23-05-01**: A list named in the answer follows the renumbered task
  - Target: `renumbering script`
  - Scenario: Given two lists with duplicated parent `T-01` and an answer naming one of them, When renumbering runs
  - Expected: Then the `parent` of the named list is the new number

- [ ] **T-23-05-02**: A list not named in the answer keeps its parent
  - Target: `renumbering script`
  - Scenario: Given two lists with duplicated parent `T-01` and an answer naming one of them, When renumbering runs
  - Expected: Then the `parent` of the other list stays `T-01`

### [Error] Error Cases

#### T-23-06: Given a file with no reported duplicate, When the user names it for renumbering

- [ ] **T-23-06-01**: No file changes
  - Target: `renumbering script`
  - Scenario: Given a file whose file number and T-xx are all unique, When it is named for renumbering
  - Expected: Then every file in the module is unchanged

- [ ] **T-23-06-02**: No number is taken
  - Target: `renumbering script`
  - Scenario: Given a file whose file number and T-xx are all unique, When it is named for renumbering
  - Expected: Then all three index files are unchanged

#### T-23-07: Given an instruction naming a file that does not exist, When renumbering runs

- [ ] **T-23-07-01**: Nothing changes
  - Target: `renumbering script`
  - Scenario: Given a file name that is not in the module `tasks/`, When it is named for renumbering
  - Expected: Then no file or index changes

#### T-23-08: Given a duplicated parent T-xx and no answer, When renumbering runs

- [ ] **T-23-08-01**: The lists that need a decision are reported
  - Target: `renumbering script`
  - Scenario: Given a duplicated `T-01` that two lists name as parent and no answer input, When renumbering runs
  - Expected: Then the output names both lists

- [ ] **T-23-08-02**: No file changes and no number is taken
  - Target: `renumbering script`
  - Scenario: Given a duplicated `T-01` that two lists name as parent and no answer input, When renumbering runs
  - Expected: Then every task file, list, and index is unchanged

#### T-23-09: Given a broken task-file index, When renumbering a task file

- [ ] **T-23-09-01**: The failure leaves the named file as it was
  - Target: `renumbering script`
  - Scenario: Given a duplicate-numbered task file and `tasks.index` holding non-numeric text, When it is renumbered
  - Expected: Then the script fails naming the index and the file keeps its name and content

#### T-23-10: Given a stale n-id index, When renumbering a basic task list

- [ ] **T-23-10-01**: The list is not renamed
  - Target: `renumbering script`
  - Scenario: Given duplicate lists and an `n-id` index not above the highest existing number, When one list is renumbered
  - Expected: Then the script fails and both list names are unchanged

#### T-23-11: Given a module that still holds tasks.md, When renumbering runs

- [ ] **T-23-11-01**: Renumbering stops before any change
  - Target: `renumbering script`
  - Scenario: Given a module with `tasks.md` and a duplicate file number, When renumbering runs
  - Expected: Then it fails with an error naming `/deckrd update --update` and nothing changes

### [Edge] Edge Cases

#### T-23-12: Given one task file that holds the same T-xx twice, When it is named for renumbering

- [ ] **T-23-12-01**: The second task takes a new number
  - Target: `renumbering script`
  - Scenario: Given a file with two tasks `T-01` and a task-id index holding `5`, When it is renumbered
  - Expected: Then the second task is `T-05`

- [ ] **T-23-12-02**: The first task keeps its number
  - Target: `renumbering script`
  - Scenario: Given a file with two tasks `T-01`, When it is renumbered
  - Expected: Then the first task and the IDs under it stay under `T-01`

- [ ] **T-23-12-03**: The IDs under the second task follow its new number
  - Target: `renumbering script`
  - Scenario: Given a second `T-01` task holding item `T-01-01`, When it is renumbered to `T-05`
  - Expected: Then that item is `T-05-01`

- [ ] **T-23-12-04**: The file name does not change
  - Target: `renumbering script`
  - Scenario: Given a file with two tasks `T-01`, When it is renumbered
  - Expected: Then the file name is unchanged and `tasks.index` is not advanced

#### T-23-13: Given one task file that holds the same T-xx three times, When it is renumbered

- [ ] **T-23-13-01**: Each later duplicate takes its own number
  - Target: `renumbering script`
  - Scenario: Given a file with three tasks `T-01` and a task-id index holding `5`, When it is renumbered
  - Expected: Then the tasks are `T-01`, `T-05`, and `T-06`

#### T-23-14: Given a T-xx held twice in one file and named as a parent, When renumbering runs without an answer

- [ ] **T-23-14-01**: The user is asked before any change
  - Target: `renumbering script`
  - Scenario: Given a file with two `T-01` tasks, a list with `parent` `T-01`, and no answer input, When renumbering runs
  - Expected: Then it reports the list and changes no file or index

#### T-23-15: Given an answer that no list follows the renumbered task, When renumbering runs

- [ ] **T-23-15-01**: Every list keeps its parent
  - Target: `renumbering script`
  - Scenario: Given a duplicated parent `T-01` and an answer selecting no list, When renumbering runs
  - Expected: Then the task is renumbered and every list keeps `parent` `T-01`

#### T-23-16: Given a number released by renumbering, When the next number of that kind is issued

- [ ] **T-23-16-01**: The released number is not issued again
  - Target: `renumbering script`
  - Scenario: Given a renumbered file that released a `T-xx`, When the next `task-id` number is requested
  - Expected: Then the returned number is above every number used before and after the renumbering

#### T-23-17: Given a source file that cites a renumbered ID, When renumbering runs

- [ ] **T-23-17-01**: References outside the task records are not rewritten
  - Target: `renumbering script`
  - Scenario: Given a test file citing the old ID of a renumbered task, When renumbering runs
  - Expected: Then the test file is unchanged

#### T-23-18: Given an index value wider than the standard width, When renumbering runs

- [ ] **T-23-18-01**: All digits are kept in the new ID
  - Target: `renumbering script`
  - Scenario: Given duplicate lists and an `n-id` index holding `1000`, When one list is renumbered
  - Expected: Then the list and its Scenario IDs use `1000`

#### T-23-19: Given a renumbered task marked as superseded, When renumbering runs

- [ ] **T-23-19-01**: The marker stays directly under its heading
  - Target: `renumbering script`
  - Scenario: Given a named file whose task has `status: superseded` under its heading, When it is renumbered
  - Expected: Then the marker is on the line directly under the new heading

---

## T-24: gap task append, `id-manager` add-gaps (#417, Phase 4 Commit 4)

### [Normal] Normal Cases

#### T-24-01: Given a gap whose Target is in exactly one task file, When the gap task is added

- [ ] **T-24-01-01**: The task is appended to the file that holds the Target
  - Target: `id-manager add-gaps script`
  - Scenario: Given one task file holding the Target of the gap, When the gap task is added
  - Expected: Then the new task is at the end of the tasks in that file

- [ ] **T-24-01-02**: The task takes its number from the task-id index
  - Target: `id-manager add-gaps script`
  - Scenario: Given `tasks.t-id.index` holding `4`, When the gap task is added
  - Expected: Then the new task is `T-04`

- [ ] **T-24-01-03**: The task-id index advances
  - Target: `id-manager add-gaps script`
  - Scenario: Given `tasks.t-id.index` holding `4`, When the gap task is added
  - Expected: Then the index holds `5`

#### T-24-02: Given several task files with the Target in the second one, When the gap task is added

- [ ] **T-24-02-01**: The destination follows the Target
  - Target: `id-manager add-gaps script`
  - Scenario: Given three task files with the Target only in the second, When the gap task is added
  - Expected: Then only the second file changes and no new task file is created

#### T-24-03: Given a destination file with existing tasks, When the gap task is added

- [ ] **T-24-03-01**: Existing content is preserved
  - Target: `id-manager add-gaps script`
  - Scenario: Given a destination file with tasks and check box states, When the gap task is added
  - Expected: Then all earlier tasks, IDs, and check box states are unchanged

### [Error] Error Cases

#### T-24-04: Given a Target that is in no task file, When the gap task is requested

- [ ] **T-24-04-01**: The absence is reported
  - Target: `id-manager add-gaps script`
  - Scenario: Given a Target that no task file holds, When the gap task is requested
  - Expected: Then the output states that no task file matches

- [ ] **T-24-04-02**: No task is added and no number is taken
  - Target: `id-manager add-gaps script`
  - Scenario: Given a Target that no task file holds, When the gap task is requested
  - Expected: Then every task file and `tasks.t-id.index` are unchanged

#### T-24-05: Given a Target that is in two task files, When the gap task is requested

- [ ] **T-24-05-01**: Every matching file is reported
  - Target: `id-manager add-gaps script`
  - Scenario: Given a Target held by two task files, When the gap task is requested
  - Expected: Then the output names both files

- [ ] **T-24-05-02**: No task is added and no number is taken
  - Target: `id-manager add-gaps script`
  - Scenario: Given a Target held by two task files, When the gap task is requested
  - Expected: Then both files and `tasks.t-id.index` are unchanged

#### T-24-06: Given a broken task-id index, When the gap task is added

- [ ] **T-24-06-01**: Nothing is appended
  - Target: `id-manager add-gaps script`
  - Scenario: Given `tasks.t-id.index` holding non-numeric text, When the gap task is added
  - Expected: Then the script fails with status 2 and the destination file is unchanged

#### T-24-07: Given a stale task-id index, When the gap task is added

- [ ] **T-24-07-01**: No task is appended with a guessed number
  - Target: `id-manager add-gaps script`
  - Scenario: Given a task-id index not above the highest existing `T-xx`, When the gap task is added
  - Expected: Then the script fails with status 2 and the destination file is unchanged

#### T-24-08: Given a module that still holds tasks.md, When the gap task is requested

- [ ] **T-24-08-01**: Gap addition stops before any change
  - Target: `id-manager add-gaps script`
  - Scenario: Given a module with `tasks.md`, When the gap task is requested
  - Expected: Then it fails with an error naming `/deckrd update --update` and nothing changes

### [Edge] Edge Cases

#### T-24-09: Given a Target that is only in another module, When the gap task is requested

- [ ] **T-24-09-01**: Other modules are not considered
  - Target: `id-manager add-gaps script`
  - Scenario: Given a Target held only by a task file of another module, When the gap task is requested for this module
  - Expected: Then it reports no match and changes neither module

#### T-24-10: Given a Target held by several tasks of one file, When the gap task is added

- [ ] **T-24-10-01**: One matching file is enough
  - Target: `id-manager add-gaps script`
  - Scenario: Given a Target named by two tasks of a single task file, When the gap task is added
  - Expected: Then exactly one gap task is appended to that file

#### T-24-11: Given a missing task-id index, When the gap task is added

- [ ] **T-24-11-01**: Numbering continues after the highest T-xx of all task files
  - Target: `id-manager add-gaps script`
  - Scenario: Given no task-id index, a destination file up to `T-02`, and another file up to `T-05`, When the gap task is added
  - Expected: Then the new task is `T-06`

#### T-24-12: Given a task-id index holding a wide number, When the gap task is added

- [ ] **T-24-12-01**: All digits are kept
  - Target: `id-manager add-gaps script`
  - Scenario: Given a task-id index holding `100`, When the gap task is added
  - Expected: Then the new task is `T-100`

#### T-24-13: Given a gap task already added, When a second gap task is added

- [ ] **T-24-13-01**: Gap numbers are not repeated
  - Target: `id-manager add-gaps script`
  - Scenario: Given a first gap task numbered `T-04`, When a second gap task is added
  - Expected: Then the second task is `T-05`

#### T-24-14: Given two identical module fixtures, When the same gap input is applied to each

- [ ] **T-24-14-01**: The result is deterministic
  - Target: `id-manager add-gaps script`
  - Scenario: Given two identical fixtures with fixed time values, When the same gap task is added to each
  - Expected: Then the resulting files and indexes are identical

---

## Coverage Check

Rule IDs prefixed `RES` are in `specifications-resolution.md`, and `NUM` in `specifications-numbering.md`.

| Source                                                   | Covered by                                     |
| -------------------------------------------------------- | ---------------------------------------------- |
| RES R-013 every module, separately                       | T-22-06-01, T-22-07-01, T-22-09-01             |
| RES R-014 duplicate reported and check fails             | T-22-02-01 to T-22-07-01                       |
| RES R-015 file names only                                | T-22-10-01                                     |
| RES 3.2 Duplicate check report                           | T-22-02-02, T-22-03-02, T-22-04-01             |
| RES 3.2 No side effect                                   | T-22-14-01                                     |
| RES 3.2 Scripted changes                                 | T-24-14-01                                     |
| RES R-016 only the named file, new number from index     | T-23-01-01 to T-23-01-03, T-23-04-01           |
| RES R-017 each T-xx takes its own number                 | T-23-03-01, T-23-03-02                         |
| RES R-018 parent references updated                      | T-23-03-03                                     |
| RES R-024 Scenario IDs follow the list number            | T-23-02-02                                     |
| RES R-025 ask before any change                          | T-23-08-01, T-23-08-02, T-23-14-01             |
| RES R-028 unreported file                                | T-23-06-01, T-23-06-02, T-23-07-01             |
| RES R-030 later duplicates only                          | T-23-12-01 to T-23-13-01                       |
| RES R-031 parents follow the answer                      | T-23-05-01, T-23-05-02, T-23-15-01             |
| RES 3.2 No number reuse                                  | T-23-16-01                                     |
| RES R-019 number from the T-xx index                     | T-24-01-02, T-24-01-03, T-24-13-01             |
| RES R-020 appended to the file holding the Target        | T-24-01-01, T-24-02-01, T-24-03-01             |
| RES R-027 Target not in exactly one task file            | T-24-04-01 to T-24-05-02, T-24-09-01           |
| NUM R-005 missing index                                  | T-24-11-01                                     |
| NUM R-006 invalid index content                          | T-23-09-01, T-24-06-01                         |
| NUM R-014 stale index                                    | T-23-10-01, T-24-07-01                         |
| NUM R-020 leftover `tasks.md`                            | T-23-11-01, T-24-08-01                         |
| Edge: task file and basic task list with the same value  | T-22-08-01                                     |
| Edge: same file number in two modules                    | T-22-09-01                                     |
| Edge: same T-xx in two files with different file numbers | T-22-10-01                                     |
| Edge: module with no tracked task records                | T-22-11-01                                     |
| Edge: two files share a basic task list number           | T-22-03-01                                     |
| Edge: same T-xx twice in one task file                   | T-23-12-01 to T-23-12-04                       |
| Edge: renumbered list contains Scenarios                 | T-23-02-02                                     |
| Edge: tests or commits citing a renumbered ID            | T-23-17-01                                     |
| Edge: number wider than the standard width               | T-22-12-01, T-22-12-02, T-23-18-01, T-24-12-01 |
| DR-04 per-module index numbers                           | T-23-01-01, T-23-02-01, T-24-01-02             |
| DR-09 gap task appended to the Target's file             | T-24-02-01                                     |
| DR-11 duplicate check and renumbering                    | T-22-02-01, T-23-01-01                         |
| DR-23 repair without guessing parents                    | T-23-04-01, T-23-08-02                         |
| DR-24 add only with exactly one matching file            | T-24-04-02, T-24-05-02, T-24-10-01             |
| DR-30 renumber only reported files                       | T-23-06-01                                     |
| DR-39 later duplicates only, file name unchanged         | T-23-12-02, T-23-12-04                         |
| DR-46 changes made by testable scripts                   | T-23-05-01, T-24-01-01, T-24-14-01             |
| DR-50 superseded marker position                         | T-23-19-01                                     |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-22        | 2      | 7     | 8    | [OK]   |
| T-23        | 11     | 8     | 12   | [OK]   |
| T-24        | 5      | 7     | 6    | [OK]   |
