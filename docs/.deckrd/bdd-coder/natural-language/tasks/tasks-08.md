---
title: "Implementation Tasks: #417 Phase 3, ID resolution and multiple task files"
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
> Issue #417, Phase 3: ID resolution and multiple task files. Plan: `implementation-417-bdd-coder.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                              | Scenarios | Cases | Status  |
| ------------------------------------------------------------------------ | --------- | ----- | ------- |
| T-22: `find-task.sh` (#417, Phase 3, Commit 1)                           | 39        | 50    | pending |
| T-23: bdd-coder skill switch to `find-task.sh` (#417, Phase 3, Commit 2) | 5         | 5     | pending |
| T-24: bdd-coder multiple task files (#417, Phase 3, Commit 3)            | 10        | 11    | pending |

---

## T-22: `find-task.sh` (#417, Phase 3, Commit 1)

> Commit: `feat(bdd-coder/scripts): add find-task.sh`

### [Normal] Normal Cases

#### T-22-01: Module argument in `<namespace>/<module>` form

- [ ] **T-22-01-01**: Resolves the ID in the named module
  - Target: `find-task.sh`
  - Scenario: Given module `ns/alpha` holds `T-01`, When `find-task.sh T-01 ns/alpha` runs
  - Expected: Then it returns the `T-01` task of `ns/alpha`

#### T-22-02: Bare module name in the default namespace

- [ ] **T-22-02-01**: Selects the default namespace module
  - Target: `find-task.sh`
  - Scenario: Given `alpha` exists only in the default namespace, When `find-task.sh T-01 alpha` runs
  - Expected: Then it returns the `T-01` task of the default namespace module

#### T-22-03: Bare module name of a natural-language module

- [ ] **T-22-03-01**: Selects the natural-language module
  - Target: `find-task.sh`
  - Scenario: Given `alpha` exists only as a natural-language module, When `find-task.sh T-01 alpha` runs
  - Expected: Then it returns the `T-01` task of the natural-language module

#### T-22-04: No module argument with an active module

- [ ] **T-22-04-01**: Searches only the active module
  - Target: `find-task.sh`
  - Scenario: Given the active module and another module both hold `N-001`, When `find-task.sh N-001` runs
  - Expected: Then it returns only the `N-001` list of the active module

#### T-22-05: `T-xx` across task files

- [ ] **T-22-05-01**: Resolves a task in the first task file
  - Target: `find-task.sh`
  - Scenario: Given two task files with `T-01` in the first, When `T-01` is resolved
  - Expected: Then it returns the task with the path of the first file

- [ ] **T-22-05-02**: Resolves a task in a later task file
  - Target: `find-task.sh`
  - Scenario: Given two task files with `T-02` in the second, When `T-02` is resolved
  - Expected: Then it returns the task with the path of the second file

#### T-22-06: `T-xx-yy` item forms

- [ ] **T-22-06-01**: Resolves the compact form
  - Target: `find-task.sh`
  - Scenario: Given a task file holds item `T-01-02`, When `T01-02` is resolved
  - Expected: Then it returns that one item

- [ ] **T-22-06-02**: Resolves the hyphenated form
  - Target: `find-task.sh`
  - Scenario: Given a task file holds item `T-01-02`, When `T-01-02` is resolved
  - Expected: Then it returns that one item

#### T-22-07: `N-` IDs

- [ ] **T-22-07-01**: Resolves `N-xx` to its basic task list
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` with a valid parent, When `N-007` is resolved
  - Expected: Then it returns that basic task list

- [ ] **T-22-07-02**: Resolves `N-xx-yy` to its Scenario
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` holds `N-007-02`, When `N-007-02` is resolved
  - Expected: Then it returns that Scenario only

#### T-22-08: Existing range and wildcard forms

- [ ] **T-22-08-01**: Expands a `T` range
  - Target: `find-task.sh`
  - Scenario: Given items `T-01-01` to `T-01-04`, When `T01-01..03` is resolved
  - Expected: Then it returns items `01`, `02`, and `03` only

- [ ] **T-22-08-02**: Expands a `T` wildcard
  - Target: `find-task.sh`
  - Scenario: Given `T-01` holds four items, When `T01-*` is resolved
  - Expected: Then it returns all four items

- [ ] **T-22-08-03**: Expands an `N` range
  - Target: `find-task.sh`
  - Scenario: Given `N-007` holds four Scenarios, When `N-007-01..03` is resolved
  - Expected: Then it returns Scenarios `01`, `02`, and `03` only

- [ ] **T-22-08-04**: Expands an `N` wildcard
  - Target: `find-task.sh`
  - Scenario: Given `N-007` holds four Scenarios, When `N-007-*` is resolved
  - Expected: Then it returns all four Scenarios

#### T-22-09: Output form

- [ ] **T-22-09-01**: Print one line per item
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` of `ns/alpha` with a valid parent, When `N-007` is resolved
  - Expected: Then stdout is `TASK: N-007 | ns/alpha | <path>` and the status is 0

#### T-22-10: Named module and active module hold the same ID

- [ ] **T-22-10-01**: Resolve from the named module
  - Target: `find-task.sh`
  - Scenario: Given the active module and `ns/beta` both hold `N-001`, When `find-task.sh N-001 ns/beta` runs
  - Expected: Then it returns only the `N-001` list of `ns/beta`

### [Error] Error Cases

#### T-22-11: No module can be selected

- [ ] **T-22-11-01**: Asks for a module argument
  - Target: `find-task.sh`
  - Scenario: Given the session records no active module, When `find-task.sh T-01` runs
  - Expected: Then it fails with an error that asks for a module argument, with exit status 1

#### T-22-12: Recorded active module does not exist

- [ ] **T-22-12-01**: Reports an unknown module
  - Target: `find-task.sh`
  - Scenario: Given the session names a missing active module, When `find-task.sh T-01` runs
  - Expected: Then it fails with an unknown module error, with exit status 2

#### T-22-13: Unknown `<namespace>/<module>`

- [ ] **T-22-13-01**: Reports an unknown module
  - Target: `find-task.sh`
  - Scenario: Given `ns/none` does not exist, When `find-task.sh T-01 ns/none` runs
  - Expected: Then it fails with an error that the module does not exist, with exit status 2

- [ ] **T-22-13-02**: Creates no module
  - Target: `find-task.sh`
  - Scenario: Given `ns/none` does not exist, When `find-task.sh T-01 ns/none` runs
  - Expected: Then no directory or file is created

#### T-22-14: Unknown bare name

- [ ] **T-22-14-01**: Reports an unknown module
  - Target: `find-task.sh`
  - Scenario: Given `none` exists in neither searched namespace, When `find-task.sh T-01 none` runs
  - Expected: Then it fails with an unknown module error, with exit status 2

#### T-22-15: Ambiguous bare name

- [ ] **T-22-15-01**: Lists both candidates and resolves nothing
  - Target: `find-task.sh`
  - Scenario: Given `alpha` exists in both searched namespaces, When `find-task.sh T-01 alpha` runs
  - Expected: Then it fails listing both modules and outputs no resolved item, with exit status 1

#### T-22-16: ID absent from the selected module

- [ ] **T-22-16-01**: Reports no match
  - Target: `find-task.sh`
  - Scenario: Given no module holds `T-99`, When `T-99` is resolved
  - Expected: Then it fails stating that the ID is not found in the searched module, with exit status 1

#### T-22-17: ID only in a non-active module

- [ ] **T-22-17-01**: Does not search other modules
  - Target: `find-task.sh`
  - Scenario: Given `N-005` exists only in a non-active module, When `find-task.sh N-005` runs
  - Expected: Then it fails with a no match error, with exit status 1

#### T-22-18: Two basic task lists with one number

- [ ] **T-22-18-01**: Lists every matching list
  - Target: `find-task.sh`
  - Scenario: Given two list files carry `N-007`, When `N-007` is resolved
  - Expected: Then it fails with a duplicate ID error naming both files, with exit status 1

#### T-22-19: One `T-xx` in two task files

- [ ] **T-22-19-01**: Reports a duplicate across files with different file numbers
  - Target: `find-task.sh`
  - Scenario: Given `task-01` and `task-02` both hold `T-03`, When `T-03` is resolved
  - Expected: Then it fails with a duplicate ID error naming both matches, with exit status 1

#### T-22-20: One `T-xx` twice in one file

- [ ] **T-22-20-01**: Reports a duplicate inside a file
  - Target: `find-task.sh`
  - Scenario: Given one task file holds `T-03` twice, When `T-03` is resolved
  - Expected: Then it fails with a duplicate ID error listing both tasks, with exit status 1

#### T-22-21: Duplicate with one superseded match

- [ ] **T-22-21-01**: Picks no match
  - Target: `find-task.sh`
  - Scenario: Given two `T-03` tasks with one superseded, When `T-03` is resolved
  - Expected: Then it fails with a duplicate ID error, not a superseded error, with exit status 1

#### T-22-22: Duplicated parent

- [ ] **T-22-22-01**: Reports the duplicated parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` matches two tasks, When `N-007` is resolved
  - Expected: Then it fails with a duplicate ID error, with exit status 1

#### T-22-23: Missing parent

- [ ] **T-22-23-01**: Names the missing parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` is `T-09` and no `T-09` exists, When `N-007` is resolved
  - Expected: Then it fails with a no match error naming `T-09`, with exit status 1

#### T-22-24: Superseded work

- [ ] **T-22-24-01**: Rejects a superseded task
  - Target: `find-task.sh`
  - Scenario: Given `T-01` carries the superseded marker, When `T-01` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

- [ ] **T-22-24-02**: Rejects an item of a superseded task
  - Target: `find-task.sh`
  - Scenario: Given `T-01` is superseded, When `T-01-02` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

- [ ] **T-22-24-03**: Rejects a list under a superseded parent
  - Target: `find-task.sh`
  - Scenario: Given the parent of `N-007` is superseded, When `N-007` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

- [ ] **T-22-24-04**: Rejects a Scenario under a superseded parent
  - Target: `find-task.sh`
  - Scenario: Given the parent of `N-007` is superseded, When `N-007-01` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

#### T-22-25: Partly or wholly unresolved multi-ID input

- [ ] **T-22-25-01**: Returns nothing when one ID of a range fails
  - Target: `find-task.sh`
  - Scenario: Given `N-007` lacks `N-007-03`, When `N-007-01..03` is resolved
  - Expected: Then it reports the error and returns no item, with exit status 1

- [ ] **T-22-25-02**: Fails when a wildcard matches nothing
  - Target: `find-task.sh`
  - Scenario: Given no `N-099` list exists, When `N-099-*` is resolved
  - Expected: Then it fails with an error and returns no item, with exit status 1

#### T-22-26: Leftover `tasks.md`

- [ ] **T-22-26-01**: Stops and names the update command
  - Target: `find-task.sh`
  - Scenario: Given the selected module holds `tasks.md`, When `T-01` is resolved
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

#### T-22-27: ID absent from the named module but present in the active module

- [ ] **T-22-27-01**: Search no other module
  - Target: `find-task.sh`
  - Scenario: Given only the active module holds `N-001`, When `find-task.sh N-001 ns/beta` runs
  - Expected: Then it fails with a no match error, with exit status 1

#### T-22-28: Missing `T-xx-yy` item

- [ ] **T-22-28-01**: Report no match for the item
  - Target: `find-task.sh`
  - Scenario: Given `T-01` holds no item `09`, When `T-01-09` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-22-29: Missing Scenario

- [ ] **T-22-29-01**: Report no match for the Scenario
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` holds no `N-007-09`, When `N-007-09` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-22-30: Scenario ID twice in one list

- [ ] **T-22-30-01**: List both matches
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` holds `N-007-02` twice, When `N-007-02` is resolved
  - Expected: Then it fails with a duplicate ID error listing both matches, with exit status 1

#### T-22-31: Scenario under a duplicated parent

- [ ] **T-22-31-01**: Report the duplicated parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` matches two tasks, When `N-007-01` is resolved
  - Expected: Then it fails with a duplicate ID error, with exit status 1

#### T-22-32: Scenario under a missing parent

- [ ] **T-22-32-01**: Name the missing parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` is `T-09` and no `T-09` exists, When `N-007-01` is resolved
  - Expected: Then it fails with a no match error naming `T-09`, with exit status 1

### [Edge] Edge Cases

#### T-22-33: ID present only in a detailed task list

- [ ] **T-22-33-01**: Never searches detailed task lists
  - Target: `find-task.sh`
  - Scenario: Given `N-008-01` appears only in a list under the module `temp/`, When it is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-22-34: ID present only in the old temporary location

- [ ] **T-22-34-01**: Never searches `<temp_dir>/tasklist/`
  - Target: `find-task.sh`
  - Scenario: Given `N-008` exists only under `<temp_dir>/tasklist/`, When `N-008` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-22-35: Marker text away from the heading

- [ ] **T-22-35-01**: Reads the marker only directly under the heading
  - Target: `find-task.sh`
  - Scenario: Given `status: superseded` appears lower in the body of `T-01`, When `T-01` is resolved
  - Expected: Then `T-01` is resolved

#### T-22-36: Marker on a neighboring task

- [ ] **T-22-36-01**: Applies the marker to its own task only
  - Target: `find-task.sh`
  - Scenario: Given `T-01` is superseded and `T-02` follows in the same file, When `T-02` is resolved
  - Expected: Then `T-02` is resolved

#### T-22-37: Number wider than the standard width

- [ ] **T-22-37-01**: Keeps all digits
  - Target: `find-task.sh`
  - Scenario: Given lists `N-100` and `N-1000` exist, When `N-1000` is resolved
  - Expected: Then it returns only the `N-1000` list with all digits

#### T-22-38: Successful resolution

- [ ] **T-22-38-01**: Has no side effect
  - Target: `find-task.sh`
  - Scenario: Given a snapshot of the module files, When an existing ID is resolved
  - Expected: Then no file is created or changed

#### T-22-39: `N-` ID mentioned only in a task file

- [ ] **T-22-39-01**: Searches only basic task lists for `N-` IDs
  - Target: `find-task.sh`
  - Scenario: Given `N-009` is mentioned only in a task file, When `N-009` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

---

## T-23: bdd-coder skill switch to `find-task.sh` (#417, Phase 3, Commit 2)

> Commit: `refactor(bdd-coder/skill): switch to find-task.sh`

### [Normal] Normal Cases

#### T-23-01: Invocation with an ID only

- [ ] **T-23-01-01**: Resolves the ID through `find-task.sh`
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the `/bdd-coder <ID>` instructions are inspected
  - Expected: Then they call `find-task.sh <ID>`

#### T-23-02: Invocation with a module argument

- [ ] **T-23-02-01**: Passes the module to `find-task.sh`
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the `/bdd-coder <module> <ID>` instructions are inspected
  - Expected: Then they call `find-task.sh <ID> <module>`

### [Error] Error Cases

#### T-23-03: Resolution failure

- [ ] **T-23-03-01**: Stops on a failed resolution
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a failed `find-task.sh` is inspected
  - Expected: Then they report the error and implement nothing (fixed string: `implement nothing`)

### [Edge] Edge Cases

#### T-23-04: Removed script

- [ ] **T-23-04-01**: Deletes `find-n-tasklist.sh`
  - Target: `find-n-tasklist.sh`
  - Scenario: Given the bdd-coder scripts directory, When it is listed
  - Expected: Then `find-n-tasklist.sh` does not exist

#### T-23-05: Stale references

- [ ] **T-23-05-01**: Leaves no reference to the removed script
  - Target: `bdd-coder` skill
  - Scenario: Given all bdd-coder plugin files outside `__tests__/`, When they are searched for `find-n-tasklist`
  - Expected: Then there is no match

---

## T-24: bdd-coder multiple task files (#417, Phase 3, Commit 3)

> Commit: `feat(bdd-coder/skill): support multiple task files`

### [Normal] Normal Cases

#### T-24-01: Resolved task file is handed on

- [ ] **T-24-01-01**: Passes the resolved file as `tasks_md`
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handoff after `find-task.sh` is inspected
  - Expected: Then later roles receive the resolved task file as `tasks_md`

#### T-24-02: Files listed in the plan commit

- [ ] **T-24-02-01**: Drops the single `tasks.md` assumption
  - Target: agents, roles, phases, references, and `tasklist.tpl.md` listed in the commit
  - Scenario: Given all listed files, When they are searched for a fixed `tasks.md` task file
  - Expected: Then a bare `tasks.md` stands only on a line with `/deckrd update` or `check-tasks-md`

#### T-24-03: Completed `source: deckrd` task without a list

- [ ] **T-24-03-01**: Updates the check box in its task file
  - Target: `mark-done.sh`
  - Scenario: Given a completed task without a basic task list, When the script runs
  - Expected: Then its check box is checked in that task file

- [ ] **T-24-03-02**: Updates the Task Summary
  - Target: `mark-done.sh`
  - Scenario: Given the last open case of a target, When the script records its completion
  - Expected: Then the Task Summary row of that target is `done`

#### T-24-04: Module with several task files

- [ ] **T-24-04-01**: Changes only the resolved file
  - Target: `mark-done.sh`
  - Scenario: Given two task files, When progress is written to the first
  - Expected: Then the second file is unchanged

### [Error] Error Cases

#### T-24-05: Missing task file

- [ ] **T-24-05-01**: Fails without creating a file
  - Target: `mark-done.sh`
  - Scenario: Given the passed task file does not exist, When the script runs
  - Expected: Then it fails and creates no file, with exit status 2

#### T-24-06: Task ID not in the file

- [ ] **T-24-06-01**: Fails and keeps the file
  - Target: `mark-done.sh`
  - Scenario: Given the passed ID is not in the task file, When the script runs
  - Expected: Then it fails and the file is unchanged, with exit status 1

#### T-24-07: Leftover `tasks.md`

- [ ] **T-24-07-01**: Stops the write-back
  - Target: `mark-done.sh`
  - Scenario: Given the module holds `tasks.md`, When the script runs
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

### [Edge] Edge Cases

#### T-24-08: Repeated write-back

- [ ] **T-24-08-01**: Gives the same result
  - Target: `mark-done.sh`
  - Scenario: Given a completion already recorded, When the same input is written again
  - Expected: Then the file content is unchanged

#### T-24-09: Unfinished neighboring task

- [ ] **T-24-09-01**: Keeps other check boxes
  - Target: `mark-done.sh`
  - Scenario: Given two open tasks in one file, When one is recorded as complete
  - Expected: Then the other stays unchecked

#### T-24-10: Partly completed target

- [ ] **T-24-10-01**: Report the target as in progress
  - Target: `mark-done.sh`
  - Scenario: Given a target with two open cases, When one is recorded as complete
  - Expected: Then its Task Summary status is `in progress`

---

## Coverage Check

| Source                                           | Task IDs                                       |
| ------------------------------------------------ | ---------------------------------------------- |
| DR-46                                            | T-24-08-01                                     |
| NUM R-020                                        | T-22-26-01, T-24-07-01                         |
| DR-29                                            | T-22-26-01                                     |
| DR-50                                            | T-22-35-01, T-22-36-01                         |
| DR-06                                            | T-22-07-01, T-22-23-01                         |
| DR-61 to DR-67                                   | T-22-09-01                                     |
| RES R-001                                        | T-22-01-01                                     |
| RES R-002                                        | T-22-02-01, T-22-03-01                         |
| RES R-003                                        | T-22-04-01                                     |
| RES R-004                                        | T-22-13-01 to T-22-14-01                       |
| RES R-005                                        | T-22-15-01                                     |
| RES R-006                                        | T-22-04-01, T-22-17-01                         |
| RES R-007                                        | T-22-05-01 to T-22-06-02                       |
| RES R-008                                        | T-22-07-01, T-22-07-02, T-22-39-01             |
| RES R-009                                        | T-22-16-01, T-22-28-01, T-22-29-01             |
| RES R-010                                        | T-22-18-01 to T-22-21-01, T-22-30-01           |
| RES R-011                                        | T-22-24-01 to T-22-24-04                       |
| RES R-012                                        | T-22-05-01, T-22-07-01                         |
| RES R-021                                        | T-22-11-01, T-22-12-01                         |
| RES R-022                                        | T-22-08-01 to T-22-08-04, T-22-34-01           |
| RES R-023                                        | T-22-22-01, T-22-23-01, T-22-31-01, T-22-32-01 |
| RES R-029                                        | T-22-25-01, T-22-25-02                         |
| RES 3.1 invocation form                          | T-23-01-01, T-23-02-01                         |
| RES 3.2 no side effect                           | T-22-13-02, T-22-38-01                         |
| REC R-014                                        | T-24-03-01                                     |
| REC R-032                                        | T-24-10-01                                     |
| RES: same `N-xx` in active and another module    | T-22-04-01                                     |
| RES: ID only in a non-active module              | T-22-17-01                                     |
| RES: argument names an unknown module            | T-22-13-01, T-22-13-02                         |
| RES: bare name only as a natural-language module | T-22-03-01                                     |
| RES: bare name in both namespaces                | T-22-15-01                                     |
| RES: `T-xx` in a later task file                 | T-22-05-02                                     |
| RES: two files share a list number               | T-22-18-01                                     |
| RES: same `T-xx` in two files, resolution        | T-22-19-01                                     |
| RES: same `T-xx` twice in one file, resolution   | T-22-20-01                                     |
| RES: two matches, one superseded                 | T-22-21-01                                     |
| RES: `N-` ID with a superseded parent            | T-22-24-03, T-22-24-04                         |
| RES: number wider than the standard width        | T-22-37-01                                     |
| DR-08                                            | T-22-01-01, T-22-04-01                         |
| DR-09                                            | T-22-05-02                                     |
| DR-11                                            | T-22-18-01                                     |
| DR-12                                            | T-22-33-01                                     |
| DR-19                                            | T-24-03-01                                     |
| DR-22                                            | T-22-11-01                                     |
| DR-25                                            | T-22-22-01, T-22-24-01, T-22-24-03             |
| DR-28                                            | T-22-08-01 to T-22-08-04, T-22-34-01           |
| DR-30                                            | T-22-08-01 to T-22-08-04                       |
| RES R-001, R-006, AC-010                         | T-22-10-01, T-22-27-01                         |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-22        | 16     | 27    | 7    | [OK]   |
| T-23        | 2      | 1     | 2    | [OK]   |
| T-24        | 5      | 3     | 3    | [OK]   |
