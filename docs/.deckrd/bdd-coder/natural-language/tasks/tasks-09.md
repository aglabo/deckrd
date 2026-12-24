---
title: "Implementation Tasks: #417 Phase 3, detailed task lists and completion"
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
> Issue #417, Phase 3: detailed task lists and completion. Plan: `implementation-417-bdd-coder.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                            | Scenarios | Cases | Status  |
| ---------------------------------------------------------------------- | --------- | ----- | ------- |
| T-25: `tasklist-builder` detailed task list (#417, Phase 3, Commit 4)  | 28        | 37    | pending |
| T-26: completion, checklists, and `--resume` (#417, Phase 3, Commit 5) | 34        | 46    | pending |

---

## T-25: `tasklist-builder` detailed task list (#417, Phase 3, Commit 4)

> Commit: `feat(bdd-coder/tasklist-builder): create a new detailed task list per run in the module temp/`

### [Normal] Normal Cases

#### T-25-01: Run of a basic requirement task

- [ ] **T-25-01-01**: Creates the list in the module `temp/`
  - Target: `create-tasklist.sh`
  - Scenario: Given `T-01` with an unfinished list, When a new run specifies `T-01`
  - Expected: Then a detailed task list is created in the `temp/` of its module

#### T-25-02: Run of a basic task list

- [ ] **T-25-02-01**: Creates the list in the module `temp/`
  - Target: `create-tasklist.sh`
  - Scenario: Given unfinished list `N-007`, When a new run specifies `N-007`
  - Expected: Then a detailed task list is created in the `temp/` of its module

#### T-25-03: Item of a non-active module

- [ ] **T-25-03-01**: Uses the module that holds the item
  - Target: `create-tasklist.sh`
  - Scenario: Given the specified list is in a non-active module, When a new run starts
  - Expected: Then the detailed list is in that module's `temp/`

#### T-25-04: Scope of list items

- [ ] **T-25-04-01**: Sets the Scope to the module name
  - Target: `create-tasklist.sh`
  - Scenario: Given a list in module `alpha`, When the detailed list is created
  - Expected: Then every item has Scope `alpha`, never `-`

#### T-25-05: Detailed list file name

- [ ] **T-25-05-01**: Builds the name from slug, adjective, and hash
  - Target: `create-tasklist.sh`
  - Scenario: Given fixed adjective and hash values, When the list is created
  - Expected: Then the name is `<slug>-<adjective>-<hash>.tasklist.md` with no task or list ID

- [ ] **T-25-05-02**: Makes a 4-character hash
  - Target: `create-tasklist.sh`
  - Scenario: Given no fixed values, When the list is created
  - Expected: Then the hash part is 4 hexadecimal characters

#### T-25-06: Long slug source

- [ ] **T-25-06-01**: Limits the slug
  - Target: `create-tasklist.sh`
  - Scenario: Given a six-word summary, When the list is named
  - Expected: Then the slug is kebab-case, at most 4 whole words and 40 characters

#### T-25-07: Task with several basic task lists

- [ ] **T-25-07-01**: Covers every child list
  - Target: `create-tasklist.sh`
  - Scenario: Given two lists name `T-01` as `parent`, When a new run specifies `T-01`
  - Expected: Then the detailed list holds the unfinished Scenarios of both

#### T-25-08: `source: deckrd` task without a list

- [ ] **T-25-08-01**: Builds the list from the task file
  - Target: `create-tasklist.sh`
  - Scenario: Given a deckrd task with no basic task list, When a new run specifies it
  - Expected: Then a detailed list is created from its task file items

#### T-25-09: Finished Scenarios in a task run

- [ ] **T-25-09-01**: Skips finished Scenarios
  - Target: `create-tasklist.sh`
  - Scenario: Given a child list of `T-01` has one finished Scenario, When `T-01` is run
  - Expected: Then the detailed list omits that Scenario

#### T-25-10: Finished Scenarios in a list run

- [ ] **T-25-10-01**: Skips finished Scenarios
  - Target: `create-tasklist.sh`
  - Scenario: Given `N-007` has one finished Scenario, When `N-007` is run
  - Expected: Then the detailed list omits that Scenario

#### T-25-11: Run of one Scenario

- [ ] **T-25-11-01**: Covers only the named Scenario
  - Target: `create-tasklist.sh`
  - Scenario: Given `N-007` has three unfinished Scenarios, When `N-007-02` is run
  - Expected: Then the detailed list covers `N-007-02` only

#### T-25-12: Output of a created list

- [ ] **T-25-12-01**: Print the list path
  - Target: `create-tasklist.sh`
  - Scenario: Given unfinished list `N-007`, When the script runs
  - Expected: Then stdout is `TASKLIST: <path>` and the status is 0

#### T-25-13: Range input

- [ ] **T-25-13-01**: Make one list for all items
  - Target: `create-tasklist.sh`
  - Scenario: Given two unfinished Scenarios, When `N-007-01..02` is run
  - Expected: Then one detailed list holds both in order

- [ ] **T-25-13-02**: Skip a finished item of a range
  - Target: `create-tasklist.sh`
  - Scenario: Given a finished `N-007-01`, When `N-007-01..02` is run
  - Expected: Then the detailed list omits `N-007-01`

#### T-25-14: Fields of an item

- [ ] **T-25-14-01**: Name the parent as Target
  - Target: `create-tasklist.sh`
  - Scenario: Given a list under `T-01`, When the detailed list is created
  - Expected: Then every item has Target `T-01`

- [ ] **T-25-14-02**: Name the basic task list
  - Target: `create-tasklist.sh`
  - Scenario: Given a run of `N-007`, When the detailed list is created
  - Expected: Then every item `Record` holds the path of `N-007`

- [ ] **T-25-14-03**: Mark an item without a list
  - Target: `create-tasklist.sh`
  - Scenario: Given a deckrd task with no basic task list, When the detailed list is created
  - Expected: Then every item `Record` is `-`

- [ ] **T-25-14-04**: Name the task file
  - Target: `create-tasklist.sh`
  - Scenario: Given a parent held by `task-02`, When the detailed list is created
  - Expected: Then every item `Task file` holds the path of `task-02`

#### T-25-15: Session record

- [ ] **T-25-15-01**: Replace the `bdd_coder` entry
  - Target: `create-tasklist.sh`
  - Scenario: Given an old `bdd_coder` entry, When a new list is created
  - Expected: Then it holds the list path, `in-progress`, and `null` in the other fields

#### T-25-16: The skill calls the list script

- [ ] **T-25-16-01**: Name the list script (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the detailed task list step, When it is read
  - Expected: Then it names `create-tasklist.sh`

- [ ] **T-25-16-02**: Name the module temporary area (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the detailed task list step, When its paths are read
  - Expected: Then they are under `<ns>/<module>/temp/`

#### T-25-17: Source of the adjective

- [ ] **T-25-17-01**: Take the adjective from `adjective_random`
  - Target: `create-tasklist.sh`
  - Scenario: Given `adjective_random` stubbed to return `calm`, When the list is named
  - Expected: Then the adjective part of the name is `calm`

### [Error] Error Cases

#### T-25-18: Request task without a basic task list

- [ ] **T-25-18-01**: Stops and names the task
  - Target: `create-tasklist.sh`
  - Scenario: Given a `source: natural-language` task has no list, When a run specifies it
  - Expected: Then it fails naming the task and creates no list, with exit status 1

#### T-25-19: Leftover `tasks.md`

- [ ] **T-25-19-01**: Stops before creating a list
  - Target: `create-tasklist.sh`
  - Scenario: Given the module holds `tasks.md`, When a new run starts
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

### [Edge] Edge Cases

#### T-25-20: Earlier detailed list exists

- [ ] **T-25-20-01**: Creates a new list for the same Scenario IDs
  - Target: `create-tasklist.sh`
  - Scenario: Given an earlier list for `N-007`, When `N-007` is run again
  - Expected: Then a second list file is created

- [ ] **T-25-20-02**: Leaves an interrupted list untouched
  - Target: `create-tasklist.sh`
  - Scenario: Given an interrupted run's list, When a run without `--resume` starts
  - Expected: Then the interrupted list is unchanged

#### T-25-21: File name collision

- [ ] **T-25-21-01**: Never overwrites a list
  - Target: `create-tasklist.sh`
  - Scenario: Given the first generated name already exists, When the list is created
  - Expected: Then a new name is used and the existing file is unchanged

#### T-25-22: Every Scenario is finished

- [ ] **T-25-22-01**: Reports completion without an error
  - Target: `create-tasklist.sh`
  - Scenario: Given all Scenarios of `N-007` are finished, When `N-007` is run
  - Expected: Then it prints `STATUS: complete` and exits with status 0

- [ ] **T-25-22-02**: Creates no list
  - Target: `create-tasklist.sh`
  - Scenario: Given all Scenarios of `N-007` are finished, When `N-007` is run
  - Expected: Then no detailed task list is created

#### T-25-23: Finished Scenario named directly

- [ ] **T-25-23-01**: Covers the finished Scenario again
  - Target: `create-tasklist.sh`
  - Scenario: Given `N-007-01` is finished, When `N-007-01` is run
  - Expected: Then a detailed list covering `N-007-01` is created

#### T-25-24: Module without `temp/`

- [ ] **T-25-24-01**: Prepares the directory before writing
  - Target: `create-tasklist.sh`
  - Scenario: Given the module has no `temp/`, such as after a clone, When a new run starts
  - Expected: Then `temp/` is created and the list is written in it

#### T-25-25: No session record

- [ ] **T-25-25-01**: Warn and continue
  - Target: `create-tasklist.sh`
  - Scenario: Given no `session.json`, When the script runs
  - Expected: Then it warns, creates the list, and exits with status 0

#### T-25-26: Every child list of a task is finished

- [ ] **T-25-26-01**: Report completion for the task
  - Target: `create-tasklist.sh`
  - Scenario: Given every Scenario in both child lists of `T-01` is finished, When `T-01` is run
  - Expected: Then it reports that the work is complete and exits 0

- [ ] **T-25-26-02**: Create no list for the task
  - Target: `create-tasklist.sh`
  - Scenario: Given every Scenario in both child lists of `T-01` is finished, When `T-01` is run
  - Expected: Then no detailed task list is created

#### T-25-27: Character limit of the slug

- [ ] **T-25-27-01**: Cut after the last whole word that fits
  - Target: `create-tasklist.sh`
  - Scenario: Given a four-word summary whose slug exceeds 40 characters, When the list is named
  - Expected: Then the slug ends at the last whole word within 40 characters

### [Error] Error Cases

#### T-25-28: Unknown module

- [ ] **T-25-28-01**: Stop for an unknown module
  - Target: `create-tasklist.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then it exits with status 2 and creates no file

---

## T-26: completion, checklists, and `--resume` (#417, Phase 3, Commit 5)

> Commit: `feat(bdd-coder/skill): record completion, move checklists, and support --resume`

### [Normal] Normal Cases

#### T-26-01: All Cases report `DONE`

- [ ] **T-26-01-01**: Marks the Scenario finished
  - Target: `mark-done.sh`
  - Scenario: Given every Case of `N-007-01` reports `DONE`, When completion is recorded
  - Expected: Then `N-007-01` is marked finished in its basic task list

#### T-26-02: All Cases report `DONE_WITH_CONCERNS`

- [ ] **T-26-02-01**: Marks the Scenario finished
  - Target: `mark-done.sh`
  - Scenario: Given every Case reports `DONE_WITH_CONCERNS`, When completion is recorded
  - Expected: Then the Scenario is marked finished

#### T-26-03: Checklist of a new run

- [ ] **T-26-03-01**: Writes the checklist under the module `temp/`
  - Target: `create-checklist.sh`
  - Scenario: Given a new detailed task list, When the checklist is created
  - Expected: Then it is written under `<ns>/<module>/temp/`

- [ ] **T-26-03-02**: Write the content unchanged
  - Target: `create-checklist.sh`
  - Scenario: Given checklist content on stdin, When `create-checklist.sh` runs
  - Expected: Then the checklist holds that content byte for byte

#### T-26-04: `--resume` with the recorded list

- [ ] **T-26-04-01**: Uses the recorded list
  - Target: `check-resume.sh`
  - Scenario: Given a session records a detailed list, When `--resume` runs
  - Expected: Then that list is selected

- [ ] **T-26-04-02**: Makes no new list
  - Target: `check-resume.sh`
  - Scenario: Given a session records a detailed list, When `--resume` runs
  - Expected: Then no detailed task list is created

#### T-26-05: Checklist path instructions

- [ ] **T-26-05-01**: Names the module `temp/` as the output path
  - Target: `checklist-path.md`, `checklist-builder.md`, `tasklist-checklist.md`
  - Scenario: Given the three files, When their checklist output paths are inspected
  - Expected: Then all use the module `temp/`

#### T-26-06: Output of a created checklist

- [ ] **T-26-06-01**: Print the checklist path
  - Target: `create-checklist.sh`
  - Scenario: Given a detailed list and content on stdin, When the script runs
  - Expected: Then stdout is `CHECKLIST: <path>` and the status is 0

#### T-26-07: Run completion in the session record

- [ ] **T-26-07-01**: Set the status to `done`
  - Target: `mark-done.sh`
  - Scenario: Given an `in-progress` entry, When the script runs with `--run-done`
  - Expected: Then `bdd_coder.status` is `done`

#### T-26-08: Output of the resume check

- [ ] **T-26-08-01**: Print the recorded paths
  - Target: `check-resume.sh`
  - Scenario: Given a recorded detailed list and checklist, When `check-resume.sh` runs without arguments
  - Expected: Then it prints `TASKLIST:` and `CHECKLIST:` lines

#### T-26-09: The skill calls the completion scripts

- [ ] **T-26-09-01**: Name `mark-done.sh` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When their commands are read
  - Expected: Then it names `mark-done.sh`

- [ ] **T-26-09-02**: Name `create-checklist.sh` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When their commands are read
  - Expected: Then it names `create-checklist.sh`

- [ ] **T-26-09-03**: Name `check-resume.sh` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When their commands are read
  - Expected: Then it names `check-resume.sh`

- [ ] **T-26-09-04**: Mark the run as done (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the last-scenario step, When its command is read
  - Expected: Then it runs `mark-done.sh` with `--run-done`

#### T-26-10: Mixed completion results

- [ ] **T-26-10-01**: Mark the Scenario finished
  - Target: `mark-done.sh`
  - Scenario: Given the Cases of one Scenario report a mix of `DONE` and `DONE_WITH_CONCERNS`, When completion is recorded
  - Expected: Then the Scenario is marked finished

#### T-26-11: New run after recorded completion

- [ ] **T-26-11-01**: Read the finished mark that was written
  - Target: `mark-done.sh` and `create-tasklist.sh`
  - Scenario: Given `N-007-01` was marked finished by `mark-done.sh`, When a new run of `N-007` creates its list
  - Expected: Then the list omits `N-007-01`

#### T-26-12: Resume of an interrupted new run

- [ ] **T-26-12-01**: Select the list that the run created
  - Target: `create-tasklist.sh` and `check-resume.sh`
  - Scenario: Given an interrupted new run created a detailed task list, When `--resume` runs
  - Expected: Then that list is selected

### [Error] Error Cases

#### T-26-13: Recorded detailed list is missing

- [ ] **T-26-13-01**: Stops and names the file
  - Target: `check-resume.sh`
  - Scenario: Given the recorded list was removed, When `--resume` runs
  - Expected: Then it fails with an error naming that file, with exit status 2

- [ ] **T-26-13-02**: Makes no replacement
  - Target: `check-resume.sh`
  - Scenario: Given the recorded list was removed, When `--resume` runs
  - Expected: Then no detailed task list is created

#### T-26-14: Superseded parent on resume

- [ ] **T-26-14-01**: Stops before implementing
  - Target: `check-resume.sh`
  - Scenario: Given the parent of the recorded items is superseded, When `--resume` runs
  - Expected: Then it fails and allows no implementation, with exit status 1

#### T-26-15: `tasks.md` remains on resume

- [ ] **T-26-15-01**: Stops with an error
  - Target: `check-resume.sh`
  - Scenario: Given the module holds `tasks.md`, When `--resume` runs
  - Expected: Then it fails with an error, with exit status 1

- [ ] **T-26-15-02**: Changes nothing
  - Target: `check-resume.sh`
  - Scenario: Given the module holds `tasks.md`, When `--resume` runs
  - Expected: Then no file or session record changes

#### T-26-16: Target task file is missing on resume

- [ ] **T-26-16-01**: Stops with an error
  - Target: `check-resume.sh`
  - Scenario: Given the task file named by the recorded list is missing, When `--resume` runs
  - Expected: Then it fails with an error, with exit status 2

- [ ] **T-26-16-02**: Changes nothing
  - Target: `check-resume.sh`
  - Scenario: Given the task file named by the recorded list is missing, When `--resume` runs
  - Expected: Then no file or session record changes

#### T-26-17: Checklist for a missing list or ID

- [ ] **T-26-17-01**: Fail for a missing list file
  - Target: `create-checklist.sh`
  - Scenario: Given no detailed list at the path, When the script runs
  - Expected: Then it exits with status 2 and creates no file

- [ ] **T-26-17-02**: Fail for an unknown ID
  - Target: `create-checklist.sh`
  - Scenario: Given an ID that the list does not hold, When the script runs
  - Expected: Then it exits with status 1 and creates no file

#### T-26-18: Completion for a missing record or ID

- [ ] **T-26-18-01**: Fail for a missing record file
  - Target: `mark-done.sh`
  - Scenario: Given no record at the path, When the script runs
  - Expected: Then it exits with status 2 and creates no file

- [ ] **T-26-18-02**: Fail for an unknown ID
  - Target: `mark-done.sh`
  - Scenario: Given a Scenario ID that the record does not hold, When the script runs
  - Expected: Then it exits with status 1 and the file is unchanged

#### T-26-19: One of several task files is missing

- [ ] **T-26-19-01**: Check every `Task file` field
  - Target: `check-resume.sh`
  - Scenario: Given a list naming two task files with the second missing, When the script runs
  - Expected: Then it exits with status 2

#### T-26-20: Failed Scenario or checklist

- [ ] **T-26-20-01**: Keep it in the progress record (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a failed Scenario is read
  - Expected: Then `bdd_coder` stays `in-progress` with that item (fixed string: `stays in-progress`)

- [ ] **T-26-20-02**: Restart it with `--resume` (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a failed checklist is read
  - Expected: Then `--resume` restarts it and nothing retries automatically

#### T-26-21: Parent superseded after the list was created

- [ ] **T-26-21-01**: Judge the parent from a created list
  - Target: `create-tasklist.sh` and `check-resume.sh`
  - Scenario: Given a list created by the script whose parent task was superseded afterwards, When `--resume` runs
  - Expected: Then it fails and allows no implementation, with exit status 1

#### T-26-22: Completion with a leftover `tasks.md`

- [ ] **T-26-22-01**: Change no record
  - Target: `mark-done.sh`
  - Scenario: Given the module holds `tasks.md`, When completion is recorded
  - Expected: Then every file in the module is unchanged

#### T-26-23: Checklist creation with a leftover `tasks.md`

- [ ] **T-26-23-01**: Name the update command
  - Target: `create-checklist.sh`
  - Scenario: Given the module holds `tasks.md`, When a checklist is requested
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

- [ ] **T-26-23-02**: Create no checklist
  - Target: `create-checklist.sh`
  - Scenario: Given the module holds `tasks.md`, When a checklist is requested
  - Expected: Then no checklist file is created

### [Edge] Edge Cases

#### T-26-24: One Case is not done

- [ ] **T-26-24-01**: Keeps the Scenario unfinished
  - Target: `mark-done.sh`
  - Scenario: Given one Case reports `BLOCKED` and the rest `DONE`, When completion is recorded
  - Expected: Then the Scenario is not marked finished

#### T-26-25: One Case has no result

- [ ] **T-26-25-01**: Keeps the Scenario unfinished
  - Target: `mark-done.sh`
  - Scenario: Given one Case has no result, When completion is recorded
  - Expected: Then the Scenario is not marked finished

#### T-26-26: Other Scenarios in the list

- [ ] **T-26-26-01**: Marks only the completed Scenario
  - Target: `mark-done.sh`
  - Scenario: Given a list with two Scenarios, When only the first completes
  - Expected: Then the second is unchanged

#### T-26-27: Earlier checklist exists

- [ ] **T-26-27-01**: Does not reuse it
  - Target: `create-checklist.sh`
  - Scenario: Given a checklist of an earlier run with checked items, When a new run makes its checklist
  - Expected: Then the new checklist carries over none of those check marks

#### T-26-28: Same base name in two namespaces

- [ ] **T-26-28-01**: Keeps checklists apart
  - Target: `create-checklist.sh`
  - Scenario: Given `ns1/alpha` and `ns2/alpha`, When each creates a checklist
  - Expected: Then each is under its own module `temp/` and neither is overwritten

#### T-26-29: List of an unfinished session

- [ ] **T-26-29-01**: Keeps the list
  - Target: `mark-done.sh`
  - Scenario: Given the session status is not `done`, When completion of one Scenario is recorded
  - Expected: Then the recorded detailed task list still exists

#### T-26-30: List of a finished session

- [ ] **T-26-30-01**: Keeps the list after the run
  - Target: `mark-done.sh`
  - Scenario: Given the last Scenario of a run, When its completion is recorded
  - Expected: Then the detailed task list still exists

#### T-26-31: Completion without a session record

- [ ] **T-26-31-01**: Warn and continue
  - Target: `mark-done.sh`
  - Scenario: Given no `session.json`, When the script runs with `--run-done`
  - Expected: Then it warns and marks the record

#### T-26-32: Nothing to resume

- [ ] **T-26-32-01**: Report nothing
  - Target: `check-resume.sh`
  - Scenario: Given no recorded `bdd_coder` entry, When the script runs
  - Expected: Then it prints `STATUS: nothing` and exits with status 0

#### T-26-33: A Case reports `SKIPPED`

- [ ] **T-26-33-01**: Keep the Scenario unfinished
  - Target: `mark-done.sh`
  - Scenario: Given one Case reports `SKIPPED` and the rest `DONE`, When completion is recorded
  - Expected: Then the Scenario is not marked finished

#### T-26-34: Completion recorded twice

- [ ] **T-26-34-01**: Give the same result
  - Target: `mark-done.sh`
  - Scenario: Given a completion already recorded, When the same input is recorded again
  - Expected: Then the basic task list is unchanged

### [Normal] Normal Cases

---

## Coverage Check

| Source                                           | Task IDs                                                                                                         |
| ------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------- |
| DR-46                                            | T-25-05-01                                                                                                       |
| NUM R-020                                        | T-25-19-01, T-26-15-01                                                                                           |
| DR-43                                            | T-26-14-01                                                                                                       |
| DR-44                                            | T-25-08-01, T-25-18-01                                                                                           |
| DR-49                                            | T-26-15-01, T-26-16-01                                                                                           |
| DR-57                                            | T-25-06-01                                                                                                       |
| DR-61 to DR-67                                   | T-25-12-01 to T-25-16-02, T-25-25-01, T-26-06-01 to T-26-09-04, T-26-17-01 to T-26-20-02, T-26-31-01, T-26-32-01 |
| REC R-008                                        | T-26-04-01, T-26-04-02                                                                                           |
| REC R-009                                        | T-25-01-01 to T-25-04-01                                                                                         |
| REC R-010                                        | T-25-20-01, T-25-20-02                                                                                           |
| REC R-011                                        | T-25-09-01, T-25-10-01                                                                                           |
| REC R-012                                        | T-26-03-01, T-26-03-02, T-26-27-01                                                                               |
| REC R-013                                        | T-26-01-01, T-26-02-01, T-26-24-01, T-26-25-01                                                                   |
| REC R-014                                        | T-25-07-01, T-25-08-01                                                                                           |
| REC R-015                                        | T-25-11-01, T-25-23-01                                                                                           |
| REC R-016                                        | T-26-13-01, T-26-13-02                                                                                           |
| REC R-017                                        | T-26-29-01                                                                                                       |
| REC R-019                                        | T-25-05-01 to T-25-06-01                                                                                         |
| REC R-020                                        | T-26-30-01                                                                                                       |
| REC R-022                                        | T-25-22-01, T-25-22-02                                                                                           |
| REC R-023                                        | T-25-18-01                                                                                                       |
| REC R-025                                        | T-26-14-01                                                                                                       |
| REC R-026                                        | T-26-15-01 to T-26-16-02                                                                                         |
| REC 3.2 no overwrite                             | T-25-21-01                                                                                                       |
| REC 3.1 module readiness                         | T-25-24-01                                                                                                       |
| REC R-031                                        | T-25-13-01                                                                                                       |
| REC R-033                                        | T-26-19-01                                                                                                       |
| REC R-034                                        | T-25-15-01, T-25-25-01, T-26-07-01, T-26-31-01                                                                   |
| REC R-035                                        | T-25-14-01                                                                                                       |
| REC R-036                                        | T-26-17-01, T-26-18-01                                                                                           |
| REC R-037                                        | T-26-20-01                                                                                                       |
| REC: item in a non-active module                 | T-25-03-01                                                                                                       |
| REC: same Scenario IDs run again                 | T-25-20-01                                                                                                       |
| REC: interrupted run without `--resume`          | T-25-20-02                                                                                                       |
| REC: `--resume` with the recorded list removed   | T-26-13-01, T-26-13-02                                                                                           |
| REC: every Scenario finished                     | T-25-22-01, T-25-22-02                                                                                           |
| REC: request task without a list                 | T-25-18-01                                                                                                       |
| REC: `--resume` with a superseded parent         | T-26-14-01                                                                                                       |
| REC: `--resume` with a renamed task file         | T-26-16-01, T-26-16-02                                                                                           |
| DR-07                                            | T-25-01-01, T-25-04-01                                                                                           |
| DR-12                                            | T-25-05-01, T-25-20-01                                                                                           |
| DR-19                                            | T-25-07-01, T-25-09-01, T-25-23-01, T-26-01-01                                                                   |
| DR-20                                            | T-26-13-01, T-26-29-01                                                                                           |
| DR-27                                            | T-26-03-01, T-26-28-01                                                                                           |
| DR-32                                            | T-26-01-01, T-26-02-01, T-26-29-01                                                                               |
| DR-35                                            | T-25-05-02, T-25-06-01, T-25-21-01, T-26-30-01                                                                   |
| DR-40                                            | T-25-22-01                                                                                                       |
| DR-41                                            | T-25-08-01, T-25-18-01                                                                                           |
| REC R-019, DR-35, DR-57                          | T-25-17-01, T-25-27-01                                                                                           |
| REC R-022, DR-40                                 | T-25-26-01, T-25-26-02                                                                                           |
| REC R-013, DR-32                                 | T-26-10-01, T-26-33-01                                                                                           |
| REC R-011, R-013                                 | T-26-11-01                                                                                                       |
| REC R-008, R-025, DR-43                          | T-26-12-01, T-26-21-01                                                                                           |
| NUM R-020, REQ-F-036, Plan 417 P3C1 shared check | T-26-22-01 to T-26-23-02                                                                                         |
| DR-46 same input, same result                    | T-26-34-01                                                                                                       |
| DR-68                                            | T-26-08-01                                                                                                       |
| DR-64                                            | T-25-28-01                                                                                                       |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-25        | 23     | 3     | 11   | [OK]   |
| T-26        | 17     | 18    | 11   | [OK]   |
