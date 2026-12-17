---
title: "Implementation Tasks"
module: "bdd-coder/natural-language"
status: Active
created: "2026-12-17 00:00:00"
source: specifications-index.md
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> Implementation tasks derived from specifications (T-17 to T-21, Issue #417, Phase 3).
> Each task is one unit test case (`it()` block).
> Rule prefixes: NUM = numbering, REC = recording, RES = resolution.
> Script and function names follow DR-60.
> Cases on skill and role Markdown are static content checks. They do not prove that the agent follows the instructions.

---

## Task Summary

| Test Target                                                | Scenarios | Cases | Status  |
| ---------------------------------------------------------- | --------- | ----- | ------- |
| T-17: `find-task.sh` (#417 P3C1)                           | 32        | 43    | pending |
| T-18: bdd-coder skill switch to `find-task.sh` (#417 P3C2) | 5         | 5     | pending |
| T-19: bdd-coder multiple task files (#417 P3C3)            | 10        | 11    | pending |
| T-20: `tasklist-builder` detailed task list (#417 P3C4)    | 24        | 32    | pending |
| T-21: completion, checklists, `--resume` (#417 P3C5)       | 26        | 37    | pending |

---

## T-17: `find-task.sh`

> Issue #417, Phase 3, Commit 1: `feat(bdd-coder/scripts): add find-task.sh`

### [Normal] Normal Cases

#### T-17-01: Module argument in `<namespace>/<module>` form

- [ ] **T-17-01-01**: Resolves the ID in the named module
  - Target: `find-task.sh`
  - Scenario: Given module `ns/alpha` holds `T-01`, When `find-task.sh T-01 ns/alpha` runs
  - Expected: Then it returns the `T-01` task of `ns/alpha`

#### T-17-02: Bare module name in the default namespace

- [ ] **T-17-02-01**: Selects the default namespace module
  - Target: `find-task.sh`
  - Scenario: Given `alpha` exists only in the default namespace, When `find-task.sh T-01 alpha` runs
  - Expected: Then it returns the `T-01` task of the default namespace module

#### T-17-03: Bare module name of a natural-language module

- [ ] **T-17-03-01**: Selects the natural-language module
  - Target: `find-task.sh`
  - Scenario: Given `alpha` exists only as a natural-language module, When `find-task.sh T-01 alpha` runs
  - Expected: Then it returns the `T-01` task of the natural-language module

#### T-17-04: No module argument with an active module

- [ ] **T-17-04-01**: Searches only the active module
  - Target: `find-task.sh`
  - Scenario: Given the active module and another module both hold `N-001`, When `find-task.sh N-001` runs
  - Expected: Then it returns only the `N-001` list of the active module

#### T-17-05: `T-xx` across task files

- [ ] **T-17-05-01**: Resolves a task in the first task file
  - Target: `find-task.sh`
  - Scenario: Given two task files with `T-01` in the first, When `T-01` is resolved
  - Expected: Then it returns the task with the path of the first file

- [ ] **T-17-05-02**: Resolves a task in a later task file
  - Target: `find-task.sh`
  - Scenario: Given two task files with `T-02` in the second, When `T-02` is resolved
  - Expected: Then it returns the task with the path of the second file

#### T-17-06: `T-xx-yy` item forms

- [ ] **T-17-06-01**: Resolves the compact form
  - Target: `find-task.sh`
  - Scenario: Given a task file holds item `T-01-02`, When `T01-02` is resolved
  - Expected: Then it returns that one item

- [ ] **T-17-06-02**: Resolves the hyphenated form
  - Target: `find-task.sh`
  - Scenario: Given a task file holds item `T-01-02`, When `T-01-02` is resolved
  - Expected: Then it returns that one item

#### T-17-07: `N-` IDs

- [ ] **T-17-07-01**: Resolves `N-xx` to its basic task list
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` with a valid parent, When `N-007` is resolved
  - Expected: Then it returns that basic task list

- [ ] **T-17-07-02**: Resolves `N-xx-yy` to its Scenario
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` holds `N-007-02`, When `N-007-02` is resolved
  - Expected: Then it returns that Scenario only

#### T-17-08: Existing range and wildcard forms

- [ ] **T-17-08-01**: Expands a `T` range
  - Target: `find-task.sh`
  - Scenario: Given items `T-01-01` to `T-01-04`, When `T01-01..03` is resolved
  - Expected: Then it returns items `01`, `02`, and `03` only

- [ ] **T-17-08-02**: Expands a `T` wildcard
  - Target: `find-task.sh`
  - Scenario: Given `T-01` holds four items, When `T01-*` is resolved
  - Expected: Then it returns all four items

- [ ] **T-17-08-03**: Expands an `N` range
  - Target: `find-task.sh`
  - Scenario: Given `N-007` holds four Scenarios, When `N-007-01..03` is resolved
  - Expected: Then it returns Scenarios `01`, `02`, and `03` only

- [ ] **T-17-08-04**: Expands an `N` wildcard
  - Target: `find-task.sh`
  - Scenario: Given `N-007` holds four Scenarios, When `N-007-*` is resolved
  - Expected: Then it returns all four Scenarios

#### T-17-32: Output form

- [ ] **T-17-32-01**: Print one line per item
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` of `ns/alpha` with a valid parent, When `N-007` is resolved
  - Expected: Then stdout is `TASK: N-007 | ns/alpha | <path>` and the status is 0

### [Error] Error Cases

#### T-17-09: No module can be selected

- [ ] **T-17-09-01**: Asks for a module argument
  - Target: `find-task.sh`
  - Scenario: Given the session records no active module, When `find-task.sh T-01` runs
  - Expected: Then it fails with an error that asks for a module argument, with exit status 1

#### T-17-10: Recorded active module does not exist

- [ ] **T-17-10-01**: Reports an unknown module
  - Target: `find-task.sh`
  - Scenario: Given the session names a missing active module, When `find-task.sh T-01` runs
  - Expected: Then it fails with an unknown module error, with exit status 2

#### T-17-11: Unknown `<namespace>/<module>`

- [ ] **T-17-11-01**: Reports an unknown module
  - Target: `find-task.sh`
  - Scenario: Given `ns/none` does not exist, When `find-task.sh T-01 ns/none` runs
  - Expected: Then it fails with an error that the module does not exist, with exit status 2

- [ ] **T-17-11-02**: Creates no module
  - Target: `find-task.sh`
  - Scenario: Given `ns/none` does not exist, When `find-task.sh T-01 ns/none` runs
  - Expected: Then no directory or file is created

#### T-17-12: Unknown bare name

- [ ] **T-17-12-01**: Reports an unknown module
  - Target: `find-task.sh`
  - Scenario: Given `none` exists in neither searched namespace, When `find-task.sh T-01 none` runs
  - Expected: Then it fails with an unknown module error, with exit status 2

#### T-17-13: Ambiguous bare name

- [ ] **T-17-13-01**: Lists both candidates and resolves nothing
  - Target: `find-task.sh`
  - Scenario: Given `alpha` exists in both searched namespaces, When `find-task.sh T-01 alpha` runs
  - Expected: Then it fails listing both modules and outputs no resolved item, with exit status 1

#### T-17-14: ID absent from the selected module

- [ ] **T-17-14-01**: Reports no match
  - Target: `find-task.sh`
  - Scenario: Given no module holds `T-99`, When `T-99` is resolved
  - Expected: Then it fails stating that the ID is not found in the searched module, with exit status 1

#### T-17-15: ID only in a non-active module

- [ ] **T-17-15-01**: Does not search other modules
  - Target: `find-task.sh`
  - Scenario: Given `N-005` exists only in a non-active module, When `find-task.sh N-005` runs
  - Expected: Then it fails with a no match error, with exit status 1

#### T-17-16: Two basic task lists with one number

- [ ] **T-17-16-01**: Lists every matching list
  - Target: `find-task.sh`
  - Scenario: Given two list files carry `N-007`, When `N-007` is resolved
  - Expected: Then it fails with a duplicate ID error naming both files, with exit status 1

#### T-17-17: One `T-xx` in two task files

- [ ] **T-17-17-01**: Reports a duplicate across files with different file numbers
  - Target: `find-task.sh`
  - Scenario: Given `task-01` and `task-02` both hold `T-03`, When `T-03` is resolved
  - Expected: Then it fails with a duplicate ID error naming both matches, with exit status 1

#### T-17-18: One `T-xx` twice in one file

- [ ] **T-17-18-01**: Reports a duplicate inside a file
  - Target: `find-task.sh`
  - Scenario: Given one task file holds `T-03` twice, When `T-03` is resolved
  - Expected: Then it fails with a duplicate ID error listing both tasks, with exit status 1

#### T-17-19: Duplicate with one superseded match

- [ ] **T-17-19-01**: Picks no match
  - Target: `find-task.sh`
  - Scenario: Given two `T-03` tasks with one superseded, When `T-03` is resolved
  - Expected: Then it fails with a duplicate ID error, not a superseded error, with exit status 1

#### T-17-20: Duplicated parent

- [ ] **T-17-20-01**: Reports the duplicated parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` matches two tasks, When `N-007` is resolved
  - Expected: Then it fails with a duplicate ID error, with exit status 1

#### T-17-21: Missing parent

- [ ] **T-17-21-01**: Names the missing parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` is `T-09` and no `T-09` exists, When `N-007` is resolved
  - Expected: Then it fails with a no match error naming `T-09`, with exit status 1

#### T-17-22: Superseded work

- [ ] **T-17-22-01**: Rejects a superseded task
  - Target: `find-task.sh`
  - Scenario: Given `T-01` carries the superseded marker, When `T-01` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

- [ ] **T-17-22-02**: Rejects an item of a superseded task
  - Target: `find-task.sh`
  - Scenario: Given `T-01` is superseded, When `T-01-02` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

- [ ] **T-17-22-03**: Rejects a list under a superseded parent
  - Target: `find-task.sh`
  - Scenario: Given the parent of `N-007` is superseded, When `N-007` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

- [ ] **T-17-22-04**: Rejects a Scenario under a superseded parent
  - Target: `find-task.sh`
  - Scenario: Given the parent of `N-007` is superseded, When `N-007-01` is resolved
  - Expected: Then it fails with a superseded error, with exit status 1

#### T-17-23: Partly or wholly unresolved multi-ID input

- [ ] **T-17-23-01**: Returns nothing when one ID of a range fails
  - Target: `find-task.sh`
  - Scenario: Given `N-007` lacks `N-007-03`, When `N-007-01..03` is resolved
  - Expected: Then it reports the error and returns no item, with exit status 1

- [ ] **T-17-23-02**: Fails when a wildcard matches nothing
  - Target: `find-task.sh`
  - Scenario: Given no `N-099` list exists, When `N-099-*` is resolved
  - Expected: Then it fails with an error and returns no item, with exit status 1

#### T-17-24: Leftover `tasks.md`

- [ ] **T-17-24-01**: Stops and names the update command
  - Target: `find-task.sh`
  - Scenario: Given the selected module holds `tasks.md`, When `T-01` is resolved
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

### [Edge] Edge Cases

#### T-17-25: ID present only in a detailed task list

- [ ] **T-17-25-01**: Never searches detailed task lists
  - Target: `find-task.sh`
  - Scenario: Given `N-008-01` appears only in a list under the module `temp/`, When it is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-17-26: ID present only in the old temporary location

- [ ] **T-17-26-01**: Never searches `<temp_dir>/tasklist/`
  - Target: `find-task.sh`
  - Scenario: Given `N-008` exists only under `<temp_dir>/tasklist/`, When `N-008` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-17-27: Marker text away from the heading

- [ ] **T-17-27-01**: Reads the marker only directly under the heading
  - Target: `find-task.sh`
  - Scenario: Given `status: superseded` appears lower in the body of `T-01`, When `T-01` is resolved
  - Expected: Then `T-01` is resolved

#### T-17-28: Marker on a neighboring task

- [ ] **T-17-28-01**: Applies the marker to its own task only
  - Target: `find-task.sh`
  - Scenario: Given `T-01` is superseded and `T-02` follows in the same file, When `T-02` is resolved
  - Expected: Then `T-02` is resolved

#### T-17-29: Number wider than the standard width

- [ ] **T-17-29-01**: Keeps all digits
  - Target: `find-task.sh`
  - Scenario: Given lists `N-100` and `N-1000` exist, When `N-1000` is resolved
  - Expected: Then it returns only the `N-1000` list with all digits

#### T-17-30: Successful resolution

- [ ] **T-17-30-01**: Has no side effect
  - Target: `find-task.sh`
  - Scenario: Given a snapshot of the module files, When an existing ID is resolved
  - Expected: Then no file is created or changed

#### T-17-31: `N-` ID mentioned only in a task file

- [ ] **T-17-31-01**: Searches only basic task lists for `N-` IDs
  - Target: `find-task.sh`
  - Scenario: Given `N-009` is mentioned only in a task file, When `N-009` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

---

## T-18: bdd-coder skill switch to `find-task.sh`

> Issue #417, Phase 3, Commit 2: `refactor(bdd-coder/skill): switch to find-task.sh`

### [Normal] Normal Cases

#### T-18-01: Invocation with an ID only

- [ ] **T-18-01-01**: Resolves the ID through `find-task.sh`
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the `/bdd-coder <ID>` instructions are inspected
  - Expected: Then they call `find-task.sh <ID>`

#### T-18-02: Invocation with a module argument

- [ ] **T-18-02-01**: Passes the module to `find-task.sh`
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the `/bdd-coder <module> <ID>` instructions are inspected
  - Expected: Then they call `find-task.sh <ID> <module>`

### [Error] Error Cases

#### T-18-03: Resolution failure

- [ ] **T-18-03-01**: Stops on a failed resolution
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a failed `find-task.sh` is inspected
  - Expected: Then they report the error and implement nothing

### [Edge] Edge Cases

#### T-18-04: Removed script

- [ ] **T-18-04-01**: Deletes `find-n-tasklist.sh`
  - Target: `find-n-tasklist.sh`
  - Scenario: Given the bdd-coder scripts directory, When it is listed
  - Expected: Then `find-n-tasklist.sh` does not exist

#### T-18-05: Stale references

- [ ] **T-18-05-01**: Leaves no reference to the removed script
  - Target: `bdd-coder` skill
  - Scenario: Given all bdd-coder plugin files outside `__tests__/`, When they are searched for `find-n-tasklist`
  - Expected: Then there is no match

---

## T-19: bdd-coder multiple task files

> Issue #417, Phase 3, Commit 3: `feat(bdd-coder/skill): support multiple task files`

### [Normal] Normal Cases

#### T-19-01: Resolved task file is handed on

- [ ] **T-19-01-01**: Passes the resolved file as `tasks_md`
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handoff after `find-task.sh` is inspected
  - Expected: Then later roles receive the resolved task file as `tasks_md`

#### T-19-02: Files listed in the plan commit

- [ ] **T-19-02-01**: Drops the single `tasks.md` assumption
  - Target: agents, roles, phases, references, and `tasklist.tpl.md` listed in the commit
  - Scenario: Given all listed files, When they are searched for a fixed `tasks.md` task file
  - Expected: Then a bare `tasks.md` stands only on a line with `/deckrd update` or `check-tasks-md`

#### T-19-03: Completed `source: deckrd` task without a list

- [ ] **T-19-03-01**: Updates the check box in its task file
  - Target: `mark-done.sh`
  - Scenario: Given a completed task without a basic task list, When the script runs
  - Expected: Then its check box is checked in that task file

- [ ] **T-19-03-02**: Updates the Task Summary
  - Target: `mark-done.sh`
  - Scenario: Given the last open case of a target, When the script records its completion
  - Expected: Then the Task Summary row of that target is `done`

#### T-19-04: Module with several task files

- [ ] **T-19-04-01**: Changes only the resolved file
  - Target: `mark-done.sh`
  - Scenario: Given two task files, When progress is written to the first
  - Expected: Then the second file is unchanged

### [Error] Error Cases

#### T-19-05: Missing task file

- [ ] **T-19-05-01**: Fails without creating a file
  - Target: `mark-done.sh`
  - Scenario: Given the passed task file does not exist, When the script runs
  - Expected: Then it fails and creates no file, with exit status 2

#### T-19-06: Task ID not in the file

- [ ] **T-19-06-01**: Fails and keeps the file
  - Target: `mark-done.sh`
  - Scenario: Given the passed ID is not in the task file, When the script runs
  - Expected: Then it fails and the file is unchanged, with exit status 1

#### T-19-07: Leftover `tasks.md`

- [ ] **T-19-07-01**: Stops the write-back
  - Target: `mark-done.sh`
  - Scenario: Given the module holds `tasks.md`, When the script runs
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

### [Edge] Edge Cases

#### T-19-08: Repeated write-back

- [ ] **T-19-08-01**: Gives the same result
  - Target: `mark-done.sh`
  - Scenario: Given a completion already recorded, When the same input is written again
  - Expected: Then the file content is unchanged

#### T-19-09: Unfinished neighboring task

- [ ] **T-19-09-01**: Keeps other check boxes
  - Target: `mark-done.sh`
  - Scenario: Given two open tasks in one file, When one is recorded as complete
  - Expected: Then the other stays unchecked

#### T-19-10: Partly completed target

- [ ] **T-19-10-01**: Report the target as in progress
  - Target: `mark-done.sh`
  - Scenario: Given a target with two open cases, When one is recorded as complete
  - Expected: Then its Task Summary status is `in progress`

---

## T-20: `tasklist-builder` detailed task list

> Issue #417, Phase 3, Commit 4: `feat(bdd-coder/tasklist-builder): create a new detailed task list per run in the module temp/`

### [Normal] Normal Cases

#### T-20-01: Run of a basic requirement task

- [ ] **T-20-01-01**: Creates the list in the module `temp/`
  - Target: `create-tasklist.sh`
  - Scenario: Given `T-01` with an unfinished list, When a new run specifies `T-01`
  - Expected: Then a detailed task list is created in the `temp/` of its module

#### T-20-02: Run of a basic task list

- [ ] **T-20-02-01**: Creates the list in the module `temp/`
  - Target: `create-tasklist.sh`
  - Scenario: Given unfinished list `N-007`, When a new run specifies `N-007`
  - Expected: Then a detailed task list is created in the `temp/` of its module

#### T-20-03: Item of a non-active module

- [ ] **T-20-03-01**: Uses the module that holds the item
  - Target: `create-tasklist.sh`
  - Scenario: Given the specified list is in a non-active module, When a new run starts
  - Expected: Then the detailed list is in that module's `temp/`

#### T-20-04: Scope of list items

- [ ] **T-20-04-01**: Sets the Scope to the module name
  - Target: `create-tasklist.sh`
  - Scenario: Given a list in module `alpha`, When the detailed list is created
  - Expected: Then every item has Scope `alpha`, never `-`

#### T-20-05: Detailed list file name

- [ ] **T-20-05-01**: Builds the name from slug, adjective, and hash
  - Target: `create-tasklist.sh`
  - Scenario: Given fixed adjective and hash values, When the list is created
  - Expected: Then the name is `<slug>-<adjective>-<hash>.tasklist.md` with no task or list ID

- [ ] **T-20-05-02**: Makes a 4-character hash
  - Target: `create-tasklist.sh`
  - Scenario: Given no fixed values, When the list is created
  - Expected: Then the hash part is 4 hexadecimal characters

#### T-20-06: Long slug source

- [ ] **T-20-06-01**: Limits the slug
  - Target: `create-tasklist.sh`
  - Scenario: Given a six-word summary, When the list is named
  - Expected: Then the slug is kebab-case, at most 4 whole words and 40 characters

#### T-20-07: Task with several basic task lists

- [ ] **T-20-07-01**: Covers every child list
  - Target: `create-tasklist.sh`
  - Scenario: Given two lists name `T-01` as `parent`, When a new run specifies `T-01`
  - Expected: Then the detailed list holds the unfinished Scenarios of both

#### T-20-08: `source: deckrd` task without a list

- [ ] **T-20-08-01**: Builds the list from the task file
  - Target: `create-tasklist.sh`
  - Scenario: Given a deckrd task with no basic task list, When a new run specifies it
  - Expected: Then a detailed list is created from its task file items

#### T-20-09: Finished Scenarios in a task run

- [ ] **T-20-09-01**: Skips finished Scenarios
  - Target: `create-tasklist.sh`
  - Scenario: Given a child list of `T-01` has one finished Scenario, When `T-01` is run
  - Expected: Then the detailed list omits that Scenario

#### T-20-10: Finished Scenarios in a list run

- [ ] **T-20-10-01**: Skips finished Scenarios
  - Target: `create-tasklist.sh`
  - Scenario: Given `N-007` has one finished Scenario, When `N-007` is run
  - Expected: Then the detailed list omits that Scenario

#### T-20-11: Run of one Scenario

- [ ] **T-20-11-01**: Covers only the named Scenario
  - Target: `create-tasklist.sh`
  - Scenario: Given `N-007` has three unfinished Scenarios, When `N-007-02` is run
  - Expected: Then the detailed list covers `N-007-02` only

#### T-20-19: Output of a created list

- [ ] **T-20-19-01**: Print the list path
  - Target: `create-tasklist.sh`
  - Scenario: Given unfinished list `N-007`, When the script runs
  - Expected: Then stdout is `TASKLIST: <path>` and the status is 0

#### T-20-20: Range input

- [ ] **T-20-20-01**: Make one list for all items
  - Target: `create-tasklist.sh`
  - Scenario: Given two unfinished Scenarios, When `N-007-01..02` is run
  - Expected: Then one detailed list holds both in order

- [ ] **T-20-20-02**: Skip a finished item of a range
  - Target: `create-tasklist.sh`
  - Scenario: Given a finished `N-007-01`, When `N-007-01..02` is run
  - Expected: Then the detailed list omits `N-007-01`

#### T-20-21: Fields of an item

- [ ] **T-20-21-01**: Name the parent as Target
  - Target: `create-tasklist.sh`
  - Scenario: Given a list under `T-01`, When the detailed list is created
  - Expected: Then every item has Target `T-01`

- [ ] **T-20-21-02**: Name the basic task list
  - Target: `create-tasklist.sh`
  - Scenario: Given a run of `N-007`, When the detailed list is created
  - Expected: Then every item `Record` holds the path of `N-007`

- [ ] **T-20-21-03**: Mark an item without a list
  - Target: `create-tasklist.sh`
  - Scenario: Given a deckrd task with no basic task list, When the detailed list is created
  - Expected: Then every item `Record` is `-`

- [ ] **T-20-21-04**: Name the task file
  - Target: `create-tasklist.sh`
  - Scenario: Given a parent held by `task-02`, When the detailed list is created
  - Expected: Then every item `Task file` holds the path of `task-02`

#### T-20-22: Session record

- [ ] **T-20-22-01**: Replace the `bdd_coder` entry
  - Target: `create-tasklist.sh`
  - Scenario: Given an old `bdd_coder` entry, When a new list is created
  - Expected: Then it holds the list path, `in-progress`, and `null` in the other fields

#### T-20-24: The skill calls the list script

- [ ] **T-20-24-01**: Name the list script (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the detailed task list step, When it is read
  - Expected: Then it names `create-tasklist.sh`

- [ ] **T-20-24-02**: Name the module temporary area (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the detailed task list step, When its paths are read
  - Expected: Then they are under `<ns>/<module>/temp/`

### [Error] Error Cases

#### T-20-12: Request task without a basic task list

- [ ] **T-20-12-01**: Stops and names the task
  - Target: `create-tasklist.sh`
  - Scenario: Given a `source: natural-language` task has no list, When a run specifies it
  - Expected: Then it fails naming the task and creates no list, with exit status 1

#### T-20-13: Leftover `tasks.md`

- [ ] **T-20-13-01**: Stops before creating a list
  - Target: `create-tasklist.sh`
  - Scenario: Given the module holds `tasks.md`, When a new run starts
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

### [Edge] Edge Cases

#### T-20-14: Earlier detailed list exists

- [ ] **T-20-14-01**: Creates a new list for the same Scenario IDs
  - Target: `create-tasklist.sh`
  - Scenario: Given an earlier list for `N-007`, When `N-007` is run again
  - Expected: Then a second list file is created

- [ ] **T-20-14-02**: Leaves an interrupted list untouched
  - Target: `create-tasklist.sh`
  - Scenario: Given an interrupted run's list, When a run without `--resume` starts
  - Expected: Then the interrupted list is unchanged

#### T-20-15: File name collision

- [ ] **T-20-15-01**: Never overwrites a list
  - Target: `create-tasklist.sh`
  - Scenario: Given the first generated name already exists, When the list is created
  - Expected: Then a new name is used and the existing file is unchanged

#### T-20-16: Every Scenario is finished

- [ ] **T-20-16-01**: Reports completion without an error
  - Target: `create-tasklist.sh`
  - Scenario: Given all Scenarios of `N-007` are finished, When `N-007` is run
  - Expected: Then it prints `STATUS: complete` and exits with status 0

- [ ] **T-20-16-02**: Creates no list
  - Target: `create-tasklist.sh`
  - Scenario: Given all Scenarios of `N-007` are finished, When `N-007` is run
  - Expected: Then no detailed task list is created

#### T-20-17: Finished Scenario named directly

- [ ] **T-20-17-01**: Covers the finished Scenario again
  - Target: `create-tasklist.sh`
  - Scenario: Given `N-007-01` is finished, When `N-007-01` is run
  - Expected: Then a detailed list covering `N-007-01` is created

#### T-20-18: Module without `temp/`

- [ ] **T-20-18-01**: Prepares the directory before writing
  - Target: `create-tasklist.sh`
  - Scenario: Given the module has no `temp/`, such as after a clone, When a new run starts
  - Expected: Then `temp/` is created and the list is written in it

#### T-20-23: No session record

- [ ] **T-20-23-01**: Warn and continue
  - Target: `create-tasklist.sh`
  - Scenario: Given no `session.json`, When the script runs
  - Expected: Then it warns, creates the list, and exits with status 0

---

## T-21: completion, checklists, and `--resume`

> Issue #417, Phase 3, Commit 5: `feat(bdd-coder/skill): record completion, move checklists, and support --resume`

### [Normal] Normal Cases

#### T-21-01: All Cases report `DONE`

- [ ] **T-21-01-01**: Marks the Scenario finished
  - Target: `mark-done.sh`
  - Scenario: Given every Case of `N-007-01` reports `DONE`, When completion is recorded
  - Expected: Then `N-007-01` is marked finished in its basic task list

#### T-21-02: All Cases report `DONE_WITH_CONCERNS`

- [ ] **T-21-02-01**: Marks the Scenario finished
  - Target: `mark-done.sh`
  - Scenario: Given every Case reports `DONE_WITH_CONCERNS`, When completion is recorded
  - Expected: Then the Scenario is marked finished

#### T-21-03: Checklist of a new run

- [ ] **T-21-03-01**: Writes the checklist under the module `temp/`
  - Target: `create-checklist.sh`
  - Scenario: Given a new detailed task list, When the checklist is created
  - Expected: Then it is written under `<ns>/<module>/temp/`

- [ ] **T-21-03-02**: Write the content unchanged
  - Target: `create-checklist.sh`
  - Scenario: Given checklist content on stdin, When `create-checklist.sh` runs
  - Expected: Then the checklist holds that content byte for byte

#### T-21-04: `--resume` with the recorded list

- [ ] **T-21-04-01**: Uses the recorded list
  - Target: `check-resume.sh`
  - Scenario: Given a session records a detailed list, When `--resume` runs
  - Expected: Then that list is selected

- [ ] **T-21-04-02**: Makes no new list
  - Target: `check-resume.sh`
  - Scenario: Given a session records a detailed list, When `--resume` runs
  - Expected: Then no detailed task list is created

#### T-21-05: Checklist path instructions

- [ ] **T-21-05-01**: Names the module `temp/` as the output path
  - Target: `checklist-path.md`, `checklist-builder.md`, `tasklist-checklist.md`
  - Scenario: Given the three files, When their checklist output paths are inspected
  - Expected: Then all use the module `temp/`

#### T-21-17: Output of a created checklist

- [ ] **T-21-17-01**: Print the checklist path
  - Target: `create-checklist.sh`
  - Scenario: Given a detailed list and content on stdin, When the script runs
  - Expected: Then stdout is `CHECKLIST: <path>` and the status is 0

#### T-21-20: Run completion in the session record

- [ ] **T-21-20-01**: Set the status to `done`
  - Target: `mark-done.sh`
  - Scenario: Given an `in-progress` entry, When the script runs with `--run-done`
  - Expected: Then `bdd_coder.status` is `done`

#### T-21-22: Output of the resume check

- [ ] **T-21-22-01**: Print the recorded paths
  - Target: `check-resume.sh`
  - Scenario: Given a recorded detailed list and checklist, When the script runs
  - Expected: Then it prints `TASKLIST:` and `CHECKLIST:` lines

#### T-21-26: The skill calls the completion scripts

- [ ] **T-21-26-01**: Name `mark-done.sh` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When their commands are read
  - Expected: Then it names `mark-done.sh`

- [ ] **T-21-26-02**: Name `create-checklist.sh` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When their commands are read
  - Expected: Then it names `create-checklist.sh`

- [ ] **T-21-26-03**: Name `check-resume.sh` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When their commands are read
  - Expected: Then it names `check-resume.sh`

- [ ] **T-21-26-04**: Mark the run as done (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the last-scenario step, When its command is read
  - Expected: Then it runs `mark-done.sh` with `--run-done`

### [Error] Error Cases

#### T-21-06: Recorded detailed list is missing

- [ ] **T-21-06-01**: Stops and names the file
  - Target: `check-resume.sh`
  - Scenario: Given the recorded list was removed, When `--resume` runs
  - Expected: Then it fails with an error naming that file, with exit status 2

- [ ] **T-21-06-02**: Makes no replacement
  - Target: `check-resume.sh`
  - Scenario: Given the recorded list was removed, When `--resume` runs
  - Expected: Then no detailed task list is created

#### T-21-07: Superseded parent on resume

- [ ] **T-21-07-01**: Stops before implementing
  - Target: `check-resume.sh`
  - Scenario: Given the parent of the recorded items is superseded, When `--resume` runs
  - Expected: Then it fails and allows no implementation, with exit status 1

#### T-21-08: `tasks.md` remains on resume

- [ ] **T-21-08-01**: Stops with an error
  - Target: `check-resume.sh`
  - Scenario: Given the module holds `tasks.md`, When `--resume` runs
  - Expected: Then it fails with an error, with exit status 1

- [ ] **T-21-08-02**: Changes nothing
  - Target: `check-resume.sh`
  - Scenario: Given the module holds `tasks.md`, When `--resume` runs
  - Expected: Then no file or session record changes

#### T-21-09: Target task file is missing on resume

- [ ] **T-21-09-01**: Stops with an error
  - Target: `check-resume.sh`
  - Scenario: Given the task file named by the recorded list is missing, When `--resume` runs
  - Expected: Then it fails with an error, with exit status 2

- [ ] **T-21-09-02**: Changes nothing
  - Target: `check-resume.sh`
  - Scenario: Given the task file named by the recorded list is missing, When `--resume` runs
  - Expected: Then no file or session record changes

#### T-21-18: Checklist for a missing list or ID

- [ ] **T-21-18-01**: Fail for a missing list file
  - Target: `create-checklist.sh`
  - Scenario: Given no detailed list at the path, When the script runs
  - Expected: Then it exits with status 2 and creates no file

- [ ] **T-21-18-02**: Fail for an unknown ID
  - Target: `create-checklist.sh`
  - Scenario: Given an ID that the list does not hold, When the script runs
  - Expected: Then it exits with status 1 and creates no file

#### T-21-19: Completion for a missing record or ID

- [ ] **T-21-19-01**: Fail for a missing record file
  - Target: `mark-done.sh`
  - Scenario: Given no record at the path, When the script runs
  - Expected: Then it exits with status 2 and creates no file

- [ ] **T-21-19-02**: Fail for an unknown ID
  - Target: `mark-done.sh`
  - Scenario: Given a Scenario ID that the record does not hold, When the script runs
  - Expected: Then it exits with status 1 and the file is unchanged

#### T-21-24: One of several task files is missing

- [ ] **T-21-24-01**: Check every `Task file` field
  - Target: `check-resume.sh`
  - Scenario: Given a list naming two task files with the second missing, When the script runs
  - Expected: Then it exits with status 2

#### T-21-25: Failed Scenario or checklist

- [ ] **T-21-25-01**: Keep it in the progress record (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a failed Scenario is read
  - Expected: Then `bdd_coder` stays `in-progress` with that item

- [ ] **T-21-25-02**: Restart it with `--resume` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a failed checklist is read
  - Expected: Then `--resume` restarts it and nothing retries automatically

### [Edge] Edge Cases

#### T-21-10: One Case is not done

- [ ] **T-21-10-01**: Keeps the Scenario unfinished
  - Target: `mark-done.sh`
  - Scenario: Given one Case reports `BLOCKED` and the rest `DONE`, When completion is recorded
  - Expected: Then the Scenario is not marked finished

#### T-21-11: One Case has no result

- [ ] **T-21-11-01**: Keeps the Scenario unfinished
  - Target: `mark-done.sh`
  - Scenario: Given one Case has no result, When completion is recorded
  - Expected: Then the Scenario is not marked finished

#### T-21-12: Other Scenarios in the list

- [ ] **T-21-12-01**: Marks only the completed Scenario
  - Target: `mark-done.sh`
  - Scenario: Given a list with two Scenarios, When only the first completes
  - Expected: Then the second is unchanged

#### T-21-13: Earlier checklist exists

- [ ] **T-21-13-01**: Does not reuse it
  - Target: `create-checklist.sh`
  - Scenario: Given a checklist of an earlier run with checked items, When a new run makes its checklist
  - Expected: Then the new checklist carries over none of those check marks

#### T-21-14: Same base name in two namespaces

- [ ] **T-21-14-01**: Keeps checklists apart
  - Target: `create-checklist.sh`
  - Scenario: Given `ns1/alpha` and `ns2/alpha`, When each creates a checklist
  - Expected: Then each is under its own module `temp/` and neither is overwritten

#### T-21-15: List of an unfinished session

- [ ] **T-21-15-01**: Keeps the list
  - Target: `mark-done.sh`
  - Scenario: Given the session status is not `done`, When completion of one Scenario is recorded
  - Expected: Then the recorded detailed task list still exists

#### T-21-16: List of a finished session

- [ ] **T-21-16-01**: Keeps the list after the run
  - Target: `mark-done.sh`
  - Scenario: Given the last Scenario of a run, When its completion is recorded
  - Expected: Then the detailed task list still exists

#### T-21-21: Completion without a session record

- [ ] **T-21-21-01**: Warn and continue
  - Target: `mark-done.sh`
  - Scenario: Given no `session.json`, When the script runs with `--run-done`
  - Expected: Then it warns and marks the record

#### T-21-23: Nothing to resume

- [ ] **T-21-23-01**: Report nothing
  - Target: `check-resume.sh`
  - Scenario: Given no recorded `bdd_coder` entry, When the script runs
  - Expected: Then it prints `STATUS: nothing` and exits with status 0

---

## Coverage Check

No Active DD rows apply. All DD rows in the specifications are promoted to Decision Records.
No `Class = Extension` rows exist.

### Specification Rules

| Source                   | Task ID(s)                                                                                                                                                                                     |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| RES R-001                | T-17-01-01                                                                                                                                                                                     |
| RES R-002                | T-17-02-01, T-17-03-01                                                                                                                                                                         |
| RES R-003                | T-17-04-01                                                                                                                                                                                     |
| RES R-004                | T-17-11-01, T-17-11-02, T-17-12-01                                                                                                                                                             |
| RES R-005                | T-17-13-01                                                                                                                                                                                     |
| RES R-006                | T-17-04-01, T-17-15-01                                                                                                                                                                         |
| RES R-007                | T-17-05-01, T-17-05-02, T-17-06-01, T-17-06-02                                                                                                                                                 |
| RES R-008                | T-17-07-01, T-17-07-02, T-17-31-01                                                                                                                                                             |
| RES R-009                | T-17-14-01                                                                                                                                                                                     |
| RES R-010                | T-17-16-01, T-17-17-01, T-17-18-01, T-17-19-01                                                                                                                                                 |
| RES R-011                | T-17-22-01 to T-17-22-04                                                                                                                                                                       |
| RES R-012                | T-17-05-01, T-17-07-01                                                                                                                                                                         |
| RES R-021                | T-17-09-01, T-17-10-01                                                                                                                                                                         |
| RES R-022                | T-17-08-01 to T-17-08-04, T-17-26-01                                                                                                                                                           |
| RES R-023                | T-17-20-01, T-17-21-01                                                                                                                                                                         |
| RES R-029                | T-17-23-01, T-17-23-02                                                                                                                                                                         |
| RES 3.1 invocation form  | T-18-01-01, T-18-02-01                                                                                                                                                                         |
| RES 3.2 no side effect   | T-17-11-02, T-17-30-01                                                                                                                                                                         |
| NUM R-020                | T-17-24-01, T-19-07-01, T-20-13-01, T-21-08-01                                                                                                                                                 |
| REC R-008                | T-21-04-01, T-21-04-02                                                                                                                                                                         |
| REC R-009                | T-20-01-01, T-20-02-01, T-20-03-01, T-20-04-01                                                                                                                                                 |
| REC R-010                | T-20-14-01, T-20-14-02                                                                                                                                                                         |
| REC R-011                | T-20-09-01, T-20-10-01                                                                                                                                                                         |
| REC R-012                | T-21-03-01, T-21-03-02, T-21-13-01                                                                                                                                                             |
| REC R-013                | T-21-01-01, T-21-02-01, T-21-10-01, T-21-11-01                                                                                                                                                 |
| REC R-014                | T-19-03-01, T-20-07-01, T-20-08-01                                                                                                                                                             |
| REC R-015                | T-20-11-01, T-20-17-01                                                                                                                                                                         |
| REC R-016                | T-21-06-01, T-21-06-02                                                                                                                                                                         |
| REC R-017                | T-21-15-01                                                                                                                                                                                     |
| REC R-019                | T-20-05-01, T-20-05-02, T-20-06-01                                                                                                                                                             |
| REC R-020                | T-21-16-01                                                                                                                                                                                     |
| REC R-022                | T-20-16-01, T-20-16-02                                                                                                                                                                         |
| REC R-023                | T-20-12-01                                                                                                                                                                                     |
| REC R-025                | T-21-07-01                                                                                                                                                                                     |
| REC R-026                | T-21-08-01, T-21-08-02, T-21-09-01, T-21-09-02                                                                                                                                                 |
| REC 3.2 no overwrite     | T-20-15-01                                                                                                                                                                                     |
| REC 3.1 module readiness | T-20-18-01                                                                                                                                                                                     |
| REC R-031                | T-20-20-01                                                                                                                                                                                     |
| REC R-032                | T-19-10-01                                                                                                                                                                                     |
| REC R-033                | T-21-24-01                                                                                                                                                                                     |
| REC R-034                | T-20-22-01, T-20-23-01, T-21-20-01, T-21-21-01                                                                                                                                                 |
| REC R-035                | T-20-21-01                                                                                                                                                                                     |
| REC R-036                | T-21-18-01, T-21-19-01                                                                                                                                                                         |
| REC R-037                | T-21-25-01                                                                                                                                                                                     |
| DR-61 to DR-67 (T-17)    | T-17-32-01                                                                                                                                                                                     |
| DR-61 to DR-67 (T-20)    | T-20-19-01, T-20-20-01, T-20-20-02, T-20-21-01, T-20-21-02, T-20-21-03, T-20-21-04, T-20-22-01, T-20-24-01, T-20-24-02, T-20-23-01                                                             |
| DR-61 to DR-67 (T-21)    | T-21-17-01, T-21-20-01, T-21-22-01, T-21-26-01, T-21-26-02, T-21-26-03, T-21-26-04, T-21-18-01, T-21-18-02, T-21-19-01, T-21-19-02, T-21-24-01, T-21-25-01, T-21-25-02, T-21-21-01, T-21-23-01 |

### Edge Case Rows

| Edge Case row                                    | Task ID(s)             |
| ------------------------------------------------ | ---------------------- |
| RES: same `N-xx` in active and another module    | T-17-04-01             |
| RES: ID only in a non-active module              | T-17-15-01             |
| RES: argument names an unknown module            | T-17-11-01, T-17-11-02 |
| RES: bare name only as a natural-language module | T-17-03-01             |
| RES: bare name in both namespaces                | T-17-13-01             |
| RES: `T-xx` in a later task file                 | T-17-05-02             |
| RES: two files share a list number               | T-17-16-01             |
| RES: same `T-xx` in two files, resolution        | T-17-17-01             |
| RES: same `T-xx` twice in one file, resolution   | T-17-18-01             |
| RES: two matches, one superseded                 | T-17-19-01             |
| RES: `N-` ID with a superseded parent            | T-17-22-03, T-17-22-04 |
| RES: number wider than the standard width        | T-17-29-01             |
| REC: item in a non-active module                 | T-20-03-01             |
| REC: same Scenario IDs run again                 | T-20-14-01             |
| REC: interrupted run without `--resume`          | T-20-14-02             |
| REC: `--resume` with the recorded list removed   | T-21-06-01, T-21-06-02 |
| REC: every Scenario finished                     | T-20-16-01, T-20-16-02 |
| REC: request task without a list                 | T-20-12-01             |
| REC: `--resume` with a superseded parent         | T-21-07-01             |
| REC: `--resume` with a renamed task file         | T-21-09-01, T-21-09-02 |

The duplicate check, renumbering, gap addition, and recording rows belong to other plan commits. They are outside this part.

### Decision Records

| DR    | Task ID(s)                                                 |
| ----- | ---------------------------------------------------------- |
| DR-06 | T-17-07-01, T-17-21-01                                     |
| DR-07 | T-20-01-01, T-20-04-01                                     |
| DR-08 | T-17-01-01, T-17-04-01                                     |
| DR-09 | T-17-05-02                                                 |
| DR-11 | T-17-16-01                                                 |
| DR-12 | T-17-25-01, T-20-05-01, T-20-14-01                         |
| DR-19 | T-19-03-01, T-20-07-01, T-20-09-01, T-20-17-01, T-21-01-01 |
| DR-20 | T-21-06-01, T-21-15-01                                     |
| DR-22 | T-17-09-01                                                 |
| DR-25 | T-17-20-01, T-17-22-01, T-17-22-03                         |
| DR-27 | T-21-03-01, T-21-14-01                                     |
| DR-28 | T-17-08-01 to T-17-08-04, T-17-26-01                       |
| DR-29 | T-17-24-01                                                 |
| DR-30 | T-17-08-01 to T-17-08-04                                   |
| DR-31 | Outside this part (recording)                              |
| DR-32 | T-21-01-01, T-21-02-01, T-21-15-01                         |
| DR-35 | T-20-05-02, T-20-06-01, T-20-15-01, T-21-16-01             |
| DR-40 | T-20-16-01                                                 |
| DR-41 | T-20-08-01, T-20-12-01                                     |
| DR-43 | T-21-07-01                                                 |
| DR-44 | T-20-08-01, T-20-12-01                                     |
| DR-46 | T-19-08-01, T-20-05-01                                     |
| DR-49 | T-21-08-01, T-21-09-01                                     |
| DR-50 | T-17-27-01, T-17-28-01                                     |
| DR-57 | T-20-06-01                                                 |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | -----: | ----: | ---: | ------ |
| T-17        |     15 |    21 |    7 | [OK]   |
| T-18        |      2 |     1 |    2 | [OK]   |
| T-19        |      5 |     3 |    3 | [OK]   |
| T-20        |     22 |     2 |    8 | [OK]   |
| T-21        |     14 |    14 |    9 | [OK]   |
