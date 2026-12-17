---
title: "Implementation Tasks: #417 Phase 2, recording"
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
> Issue #417, Phase 2: recording. Plan: `implementation-417-bdd-coder.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                                 | Scenarios | Cases | Status  |
| --------------------------------------------------------------------------- | --------- | ----- | ------- |
| T-20: `write-tasks.sh` (#417, Phase 2, Commit 2)                            | 20        | 40    | pending |
| T-21: recording outcomes and stop after recording (#417, Phase 2, Commit 3) | 11        | 20    | pending |

---

## T-20: `write-tasks.sh` (#417, Phase 2, Commit 2)

> Commit: `feat(bdd-coder/tasklist-builder): write the task file and basic task lists to tasks/`
>
> `write-tasks.sh <ns>/<module>` reads one `=== <file name>` section per file from stdin (DR-67).
> It writes each section unchanged. The caller builds each slug with `make_slug` (DR-69).

### [Normal] Normal Cases

#### T-20-01: Write the task file of a request

- [ ] **T-20-01-01**: Put all tasks in one new file
  - Target: `write-tasks.sh`
  - Scenario: Given content with one task file section that holds two tasks, When the records are written
  - Expected: Then one new `task-<xx>-<slug>.tasks.md` holds both tasks

- [ ] **T-20-01-02**: Mark the request source (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `source: natural-language`)

- [ ] **T-20-01-03**: Keep earlier task files
  - Target: `write-tasks.sh`
  - Scenario: Given a module with an earlier task file, When a new request is written
  - Expected: Then the earlier file is unchanged

- [ ] **T-20-01-04**: Use the same scheme for the active module
  - Target: `write-tasks.sh`
  - Scenario: Given the active module as target, When the records are written
  - Expected: Then the files are in that module's `tasks/`

#### T-20-02: Write the basic task lists

- [ ] **T-20-02-01**: Write one file per list
  - Target: `write-tasks.sh`
  - Scenario: Given content with two basic task list sections, When the records are written
  - Expected: Then two `N-<xx>-<slug>.tasklist.md` files exist in `tasks/`

- [ ] **T-20-02-02**: Name the parent task (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `parent: T-`)

- [ ] **T-20-02-03**: Give Scenario IDs (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `N-<xx>-<yy>`)

- [ ] **T-20-02-04**: Set the Scope (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `Scope: <module>`)

- [ ] **T-20-02-05**: Write the list frontmatter (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `title, module, and parent`)

- [ ] **T-20-02-06**: Write the item fields (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `Scope, Handoff, and Depends-on`)

#### T-20-03: Side effects

- [ ] **T-20-03-01**: Keep old temporary lists
  - Target: `write-tasks.sh`
  - Scenario: Given lists under `<temp_dir>/tasklist/`, When the records are written
  - Expected: Then those lists are unchanged

- [ ] **T-20-03-02**: Take no number
  - Target: `write-tasks.sh`
  - Scenario: Given content with assigned IDs, When the records are written
  - Expected: Then all index files are unchanged

- [ ] **T-20-03-03**: Keep records trackable
  - Target: `write-tasks.sh`
  - Scenario: Given the repository ignore rules, When the written files are checked with `git check-ignore --no-index`
  - Expected: Then the status is 1 for every written file

- [ ] **T-20-03-04**: Produce a reproducible result
  - Target: `write-tasks.sh`
  - Scenario: Given identical content and identical empty modules, When the script runs on each
  - Expected: Then the written files are byte-identical

#### T-20-04: Build slugs

- [ ] **T-20-04-01**: Make a kebab-case slug
  - Target: `make_slug`
  - Scenario: Given the summary `Add Login Form`, When the slug is made
  - Expected: Then it is `add-login-form`

- [ ] **T-20-04-02**: Keep at most 4 words
  - Target: `make_slug`
  - Scenario: Given the summary `add a new login form page`, When the slug is made
  - Expected: Then it is `add-a-new-login`

- [ ] **T-20-04-03**: Use snake_case where required
  - Target: `make_slug`
  - Scenario: Given the text `add login form`, When `make_slug <text> _` runs
  - Expected: Then it is `add_login_form`

- [ ] **T-20-04-04**: Build list names with the slug function (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it builds each file name with the slug function (fixed string: `make_slug`)

#### T-20-05: Summary in the frontmatter

- [ ] **T-20-05-01**: Keep the meaning of the request (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `summary:`)

#### T-20-06: The role calls the script

- [ ] **T-20-06-01**: Name the writing script (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it names `write-tasks.sh`

#### T-20-07: Item field forms

- [ ] **T-20-07-01**: Quote the hand-off and list dependencies (static check)
  - Target: `tasklist-builder` role
  - Scenario: Given the write step, When it is read
  - Expected: Then it states this part of the content (fixed string: `Depends-on: N-`)

#### T-20-08: Content on standard input

- [ ] **T-20-08-01**: Take the module as an argument
  - Target: `write-tasks.sh`
  - Scenario: Given content on stdin, When `write-tasks.sh ns/beta` runs
  - Expected: Then the records are written in `ns/beta`

- [ ] **T-20-08-02**: Write one file per section
  - Target: `write-tasks.sh`
  - Scenario: Given stdin with two `=== <file name>` sections, When the script runs
  - Expected: Then two files with those names exist

#### T-20-09: One shared slug function

- [ ] **T-20-09-01**: Define the slug function once (static check)
  - Target: `make_slug`
  - Scenario: Given the bdd-coder scripts without tests, When they are searched for definitions of the slug function
  - Expected: Then there is exactly one definition

### [Error] Error Cases

#### T-20-10: Unknown target module

- [ ] **T-20-10-01**: Write nothing for an unknown module
  - Target: `write-tasks.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then it exits with status 2 and creates no file

#### T-20-11: Missing content

- [ ] **T-20-11-01**: Reject a call without content
  - Target: `write-tasks.sh`
  - Scenario: Given an existing module, When the script runs with empty content
  - Expected: Then it exits with status 1 and writes no record

#### T-20-12: Content fails the input check

- [ ] **T-20-12-01**: Reject an item without an ID
  - Target: `write-tasks.sh`
  - Scenario: Given content with an item that has no ID, When the script runs
  - Expected: Then it exits with status 1 and writes no file

- [ ] **T-20-12-02**: Reject a repeated ID
  - Target: `write-tasks.sh`
  - Scenario: Given content that holds `N-007-01` twice, When the script runs
  - Expected: Then it exits with status 1 and writes no file

- [ ] **T-20-12-03**: Reject an ID of the module records
  - Target: `write-tasks.sh`
  - Scenario: Given content whose `T-01` already exists in the module, When the script runs
  - Expected: Then it exits with status 1 and writes no file

- [ ] **T-20-12-04**: Reject a parent outside the content
  - Target: `write-tasks.sh`
  - Scenario: Given a list whose `parent` is not a task of the content, When the script runs
  - Expected: Then it exits with status 1 and writes no file

- [ ] **T-20-12-05**: Keep an existing target file
  - Target: `write-tasks.sh`
  - Scenario: Given a file that already exists at a target name, When the script runs
  - Expected: Then it exits with status 1 and writes no file

#### T-20-13: No slug character remains

- [ ] **T-20-13-01**: Reject an empty slug
  - Target: `make_slug`
  - Scenario: Given the summary `!!!`, When `make_slug` runs
  - Expected: Then it exits with status 1 and prints no slug

### [Edge] Edge Cases

#### T-20-14: Long slug source

- [ ] **T-20-14-01**: Cut after a whole word
  - Target: `make_slug`
  - Scenario: Given four words whose slug exceeds 40 characters, When the slug is made
  - Expected: Then it ends at the last whole word within 40 characters

#### T-20-15: Slug at the limit

- [ ] **T-20-15-01**: Keep a 40-character slug
  - Target: `make_slug`
  - Scenario: Given four words that form exactly 40 characters, When the slug is made
  - Expected: Then all four words are kept

#### T-20-16: Wide number

- [ ] **T-20-16-01**: Keep all digits
  - Target: `write-tasks.sh`
  - Scenario: Given a section `=== N-1000-a.tasklist.md`, When the records are written
  - Expected: Then a file of that name exists

#### T-20-17: Missing target directory

- [ ] **T-20-17-01**: Prepare the areas before writing
  - Target: `write-tasks.sh`
  - Scenario: Given a module without `tasks/`, When the records are written
  - Expected: Then `tasks/` is created and holds the records

#### T-20-18: First word over 40 characters

- [ ] **T-20-18-01**: Cut the word at 40
  - Target: `make_slug`
  - Scenario: Given a summary that is one word of 50 characters, When the slug is made
  - Expected: Then it is the first 40 characters

#### T-20-19: Slug that matches a secret-file ignore pattern

- [ ] **T-20-19-01**: Write nothing for an ignored name
  - Target: `write-tasks.sh`
  - Scenario: Given the repository ignore rules and a section `=== task-01-add-api-key-check.tasks.md`, When `write-tasks.sh` runs
  - Expected: Then it exits with status 1 and writes no file

- [ ] **T-20-19-02**: Leave the ignore rules unchanged
  - Target: `write-tasks.sh`
  - Scenario: Given the same ignored name, When the script ends
  - Expected: Then `.gitignore` is unchanged

### [Error] Error Cases

#### T-20-20: Leftover `tasks.md`

- [ ] **T-20-20-01**: Stop before writing
  - Target: `write-tasks.sh`
  - Scenario: Given a module with `tasks.md`, When the script runs
  - Expected: Then it exits with status 1, names `/deckrd update --update`, and writes no file

---

## T-21: recording outcomes and stop after recording (#417, Phase 2, Commit 3)

> Commit: `feat(bdd-coder/skill): report recording outcomes and stop after recording`
>
> The R-018 cases run `write-tasks.sh` (DR-60) with real files. To force a write failure portably, replace the move step with a stub that fails on a chosen file. The other cases are static checks.

### [Normal] Normal Cases

#### T-21-01: Given decomposition returns questions, When the flow is read

- [ ] **T-21-01-01**: Pass the questions to the user
  - Target: natural-language flow
  - Scenario: Given the questions branch, When it is read
  - Expected: Then the questions go to the user and decomposition runs again with the answers (fixed string: `run decomposition again with the answers`)

- [ ] **T-21-01-02**: Assign nothing before the answers
  - Target: natural-language flow
  - Scenario: Given the questions branch, When its side effects are read
  - Expected: Then no ID is assigned and nothing is written before the answers (fixed string: `before the answers`)

#### T-21-02: Given the records are written, When the flow ends

- [ ] **T-21-02-01**: Write no specification
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then it says to write no specification (fixed string: `write no specification`)

- [ ] **T-21-02-02**: Make no checklist
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then it does not spawn `checklist-builder`

- [ ] **T-21-02-03**: Run no RGR cycle
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then Phases 2 to 5 are skipped (fixed string: `skip Phases 2 to 5`)

#### T-21-03: Given every write succeeds, When `write-tasks.sh` runs

- [ ] **T-21-03-01**: Report success with the written files
  - Target: `write-tasks.sh`
  - Scenario: Given content with one task and two lists, When the script runs and every write succeeds
  - Expected: Then it exits with status 0 and the output names all three files

### [Error] Error Cases

#### T-21-04: Given a list write fails after earlier writes, When `write-tasks.sh` runs

- [ ] **T-21-04-01**: Do not report success
  - Target: `write-tasks.sh`
  - Scenario: Given content with two lists and a move stub that fails on the second list, When the script runs
  - Expected: Then it exits with status 2

- [ ] **T-21-04-02**: Keep the written records
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the second list, When the script ends
  - Expected: Then the task file and the first list remain with their full content

- [ ] **T-21-04-03**: List the written files
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the second list, When the output is read
  - Expected: Then it names the task file and the first list as written

- [ ] **T-21-04-04**: List the unwritten items
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the second list, When the output is read
  - Expected: Then it names the second list as not written

#### T-21-05: Given the task file write fails, When `write-tasks.sh` runs

- [ ] **T-21-05-01**: Stop before the lists
  - Target: `write-tasks.sh`
  - Scenario: Given content with two lists and a move stub that fails on the task file, When the script runs
  - Expected: Then no basic task list is written, with exit status 2

- [ ] **T-21-05-02**: Report every item as unwritten
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the task file, When the output is read
  - Expected: Then it names the task file and both lists as not written

#### T-21-06: Given the script reports a write failure, When the flow is read

- [ ] **T-21-06-01**: Relay the report and stop
  - Target: natural-language flow
  - Scenario: Given the write-failure branch, When it is read
  - Expected: Then it reports the written files and unwritten items, stops, and does not report success (fixed string: `do not report success`)

- [ ] **T-21-06-02**: Leave the repair to the user
  - Target: natural-language flow
  - Scenario: Given the write-failure branch, When its recovery instruction is read
  - Expected: Then it keeps the records and tells the user to repair them by hand (fixed string: `repair them by hand`)

### [Edge] Edge Cases

#### T-21-07: Given decomposition yields no task, When the flow is read

- [ ] **T-21-07-01**: End normally with a report
  - Target: natural-language flow
  - Scenario: Given the no-task branch, When it is read
  - Expected: Then it says that nothing was recorded and ends without an error (fixed string: `nothing was recorded`)

- [ ] **T-21-07-02**: Call no ID assignment
  - Target: natural-language flow
  - Scenario: Given the no-task branch, When its next step is read
  - Expected: Then `id-manager` is not spawned and nothing is written

#### T-21-08: Given questions that cannot be asked, When the flow is read

- [ ] **T-21-08-01**: Output the questions and end normally
  - Target: natural-language flow
  - Scenario: Given the cannot-ask branch of the questions step, When it is read
  - Expected: Then it outputs the questions, records nothing, and ends without an error (fixed string: `output the questions`)

#### T-21-09: Given the last list write fails, When `write-tasks.sh` runs

- [ ] **T-21-09-01**: Keep all earlier records
  - Target: `write-tasks.sh`
  - Scenario: Given content with three lists and a move stub that fails on the third, When the script runs
  - Expected: Then the task file and the first two lists remain

#### T-21-10: Given a partial record, When the index files are compared

- [ ] **T-21-10-01**: Leave the assigned numbers as gaps
  - Target: `write-tasks.sh`
  - Scenario: Given advanced indexes and a move stub that fails on a list, When the script fails
  - Expected: Then every index file is unchanged by the failure handling

#### T-21-11: Given an earlier record in the module, When a new write fails

- [ ] **T-21-11-01**: Leave earlier records untouched
  - Target: `write-tasks.sh`
  - Scenario: Given a module with records of an earlier request and a failing move stub, When the script runs
  - Expected: Then the earlier files are unchanged

---

## Manual Checks

These checks are run by hand and are not `it()` cases (DR-66).

- M-03: Take all three kinds of number.
  Given a decomposed request with one task and one list, When IDs are assigned. Then it returns one `task-<xx>`, one `T-xx` and one `N-xx` number.
- M-04: Write no record during assignment.
  Given a decomposed request, When IDs are assigned. Then no task file or basic task list exists yet.
- M-05: Give each task its own number.
  Given a request with two basic requirement tasks, When IDs are assigned. Then the two `T-xx` numbers are consecutive.
- M-06: Give each list its own number.
  Given a task with two basic task lists, When IDs are assigned. Then the two `N-xx` numbers are consecutive.
- M-07: Follow the module's `T-xx`.
  Given an active module whose tasks end at `T-05`, When one task is assigned. Then it gets `T-06`.
- M-08: Write no record.
  Given a broken `n-id` index, When IDs are assigned. Then no task file or basic task list is written.
- M-09: Report the failure.
  Given a broken `n-id` index, When IDs are assigned. Then the output reports the numbering failure with the index path.
- M-10: Stop with the update command.
  Given a module holding `tasks.md`, When IDs are assigned. Then it stops with an error naming `/deckrd update --update`.
- M-11: Take no number.
  Given a module holding `tasks.md`, When IDs are assigned. Then all index files are unchanged.
- M-12: Stop before the `N-xx` numbers.
  Given a broken `task-id` index, When IDs are assigned. Then the `task-file` index is advanced and the `n-id` index is unchanged.
- M-13: Start numbering on demand.
  Given a new natural-language module, When IDs are assigned. Then the IDs start at `task-01`, `T-01` and `N-001`.
- M-14: Keep taken numbers as gaps.
  Given a broken `n-id` index, When assignment fails after a `T-xx` was taken. Then the `task-id` index stays advanced.
- M-15: Do not reissue a skipped number.
  Given a failed run that took `T-01`, When the next run assigns a task after the index repair. Then the task gets `T-02`.
- M-16: Keep no separate reservation.
  Given an empty local data directory, When IDs are assigned. Then no `id-reservations/` entry is created.
- M-17: Number from the target module.
  Given a target `n-id` index holding `4` and an active module `n-id` index holding `9`, When one list is assigned. Then it gets `N-004`.
- M-18: Leave the active module's numbers.
  Given a target module that is not the active module, When IDs are assigned. Then the index files of the active module are unchanged.

---

## Coverage Check

| Source                                           | Task IDs                                                                                           |
| ------------------------------------------------ | -------------------------------------------------------------------------------------------------- |
| DR-46                                            | T-20-03-04                                                                                         |
| NUM R-010                                        | M-07                                                                                               |
| NUM R-020                                        | M-10, M-11, T-20-20-01                                                                             |
| DR-44                                            | T-20-01-02                                                                                         |
| DR-57                                            | T-20-04-01 to T-20-04-04, T-20-14-01                                                               |
| REC R-003                                        | M-03, M-04                                                                                         |
| REC R-004, R-024 (task file)                     | T-20-01-01, T-20-01-02                                                                             |
| REC R-005, R-006 (lists and Scope)               | T-20-02-01 to T-20-02-04                                                                           |
| REC R-021                                        | M-08, M-09, M-14                                                                                   |
| REC Edge: several tasks in one request           | T-20-01-01                                                                                         |
| REC Edge: module already holds task files        | T-20-01-03                                                                                         |
| REC Edge: target is the active module            | T-20-01-04                                                                                         |
| REC Edge: old temporary lists                    | T-20-03-01                                                                                         |
| REC Edge: recording fails after assignment       | M-14, M-15                                                                                         |
| DR-02                                            | T-20-01-04                                                                                         |
| DR-06                                            | T-20-02-01, T-20-02-02                                                                             |
| DR-34                                            | M-04                                                                                               |
| REC R-027                                        | M-12                                                                                               |
| REC R-028                                        | T-20-02-05, T-20-02-06                                                                             |
| REC R-029                                        | T-20-12-01 to T-20-12-05                                                                           |
| REC R-030                                        | T-20-13-01, T-20-18-01, T-20-19-01, T-20-19-02                                                     |
| DR-61 to DR-67                                   | T-20-02-05, T-20-02-06, T-20-05-01 to T-20-08-02, T-20-12-01 to T-20-13-01, T-20-18-01, T-20-19-02 |
| REC R-001 questions                              | T-21-01-01, T-21-01-02, T-21-08-01                                                                 |
| REC R-002 no task                                | T-21-07-01, T-21-07-02                                                                             |
| REC R-007 stop after recording                   | T-21-02-01 to T-21-02-03                                                                           |
| REC R-018 write failure                          | T-21-04-01 to T-21-06-02, T-21-09-01                                                               |
| REC 3.2 gap tolerance                            | T-21-10-01                                                                                         |
| REC Edge: a write fails after some records       | T-21-04-02 to T-21-04-04                                                                           |
| REC Edge: recording fails after IDs are assigned | T-21-10-01                                                                                         |
| DR-21 report and keep partial records            | T-21-04-02 to T-21-04-04, T-21-07-01                                                               |
| DR-31 questions that cannot be asked             | T-21-08-01                                                                                         |
| DR-37 repair by hand                             | T-21-06-02                                                                                         |
| NUM 2.1, module independence                     | M-17, M-18                                                                                         |
| Plan 417 P2C2 shared slug function, DR-57        | T-20-09-01                                                                                         |
| REQ-C-004 git tracking                           | T-20-19-01                                                                                         |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-20        | 24     | 9     | 7    | [OK]   |
| T-21        | 6      | 8     | 6    | [OK]   |
