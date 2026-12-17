---
title: "Implementation Tasks (part 2 of 7): deckrd task file form, migration, and forced addition"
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
> This part covers Issue #416, `implementation-416-deckrd.md` Phase 2 Commits 1 to 5 and Phase 3 Commits 1 and 2.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                            | Scenarios | Cases | Status  |
| ---------------------------------------------------------------------- | --------- | ----- | ------- |
| T-06: Task file writing (#416 Phase 2 Commit 1)                        | 18        | 52    | pending |
| T-07: `rev --to tasks` in the task file form (#416 Phase 2 Commit 2)   | 5         | 10    | pending |
| T-08: No detailed task list in `/deckrd tasks` (#416 Phase 2 Commit 3) | 3         | 4     | pending |
| T-09: `tasks.md` rename by `/deckrd update` (#416 Phase 2 Commit 4)    | 11        | 32    | pending |
| T-10: `check-tasks-md.sh` (#416 Phase 2 Commit 5)                      | 7         | 27    | pending |
| T-11: Forced task addition (#416 Phase 3 Commit 1)                     | 7         | 20    | pending |
| T-12: Superseded progress record (#416 Phase 3 Commit 2)               | 5         | 10    | pending |

---

## T-06: Task file writing (#416 Phase 2 Commit 1)

### [Normal] Normal Cases

#### T-06-01: Writing the tasks of one unit

- [ ] **T-06-01-01**: Uses the task file name form
  - Target: `finalize-tasks.sh`
  - Scenario: Given a `task-file` index of 3 and one checked output for unit `module-setup`, When it is finalized
  - Expected: Then `tasks/task-03-module-setup.tasks.md` is written

- [ ] **T-06-01-02**: Marks the file as a deckrd task file
  - Target: `finalize-tasks.sh`
  - Scenario: Given one checked output, When it is finalized
  - Expected: Then the frontmatter has `source: deckrd`

- [ ] **T-06-01-03**: Records the file name in the session
  - Target: `finalize-tasks.sh`
  - Scenario: Given one checked output, When it is finalized
  - Expected: Then `documents.tasks` in `session.json` is a list that holds the new file name

- [ ] **T-06-01-04**: Writes the output to a temporary file first
  - Target: `generate-doc.sh`
  - Scenario: Given a module without a deckrd task file, When the tasks are generated
  - Expected: Then the output is in a temporary file and `tasks/` holds no new task file

- [ ] **T-06-01-05**: Keeps the meaning in the summary
  - Target: `finalize-tasks.sh`
  - Scenario: Given a renamed unit whose output holds `summary: API key rotation`, When it is finalized
  - Expected: Then the written frontmatter holds `summary: API key rotation`

#### T-06-02: Replacing provisional numbers

- [ ] **T-06-02-01**: Numbers the task headings from the index
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and a task heading `T-01`, When the output is finalized
  - Expected: Then the heading is `T-06`

- [ ] **T-06-02-02**: Replaces the number in `T-xx-yy` items
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and an item `T-01-02`, When the output is finalized
  - Expected: Then the item is `T-06-02`

- [ ] **T-06-02-03**: Replaces the number in `T-xx-yy-zz` items
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and an item `T-01-02-03`, When the output is finalized
  - Expected: Then the item is `T-06-02-03`

- [ ] **T-06-02-04**: Replaces the number in the Task Summary
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and a Task Summary row for a defined `T-01`, When the output is finalized
  - Expected: Then the row names `T-06`

- [ ] **T-06-02-05**: Produces the same result for the same input
  - Target: `finalize-tasks.sh`
  - Scenario: Given two identical module fixtures, When the same checked output is finalized in each
  - Expected: Then the written files are identical

- [ ] **T-06-02-06**: Keeps an ID that the file does not define
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that cites `T-40` and defines no `T-40`, When it is finalized
  - Expected: Then the text still says `T-40`

#### T-06-03: Splitting tasks into several files

- [ ] **T-06-03-01**: Writes one file per unit
  - Target: `finalize-tasks.sh`
  - Scenario: Given outputs for two module or function units, When they are finalized
  - Expected: Then two deckrd task files are written

- [ ] **T-06-03-02**: Takes one file number per file
  - Target: `finalize-tasks.sh`
  - Scenario: Given a `task-file` index of 1 and two checked outputs, When they are finalized
  - Expected: Then the files are numbered `01` and `02`

- [ ] **T-06-03-03**: Keeps T-xx numbers unique across the files
  - Target: `finalize-tasks.sh`
  - Scenario: Given two outputs that both use provisional `T-01`, When they are finalized
  - Expected: Then the two targets get different T-xx numbers

- [ ] **T-06-03-04**: Calls the AI once per file
  - Target: `generate-doc.sh`
  - Scenario: Given two units and a stubbed AI command, When the tasks are generated
  - Expected: Then the stub is called once for each unit

- [ ] **T-06-03-05**: Keeps a file within 100 cases
  - Target: `skills/deckrd/assets/prompts/tasks.prompt.md`
  - Scenario: Given targets that total more than 100 cases and no target exceeds 100 cases, When the generation prompt is read
  - Expected: Then it limits each file to at most 100 cases

#### T-06-04: Numbering after existing tasks

- [ ] **T-06-04-01**: Continues the T-xx numbers of the module
  - Target: `finalize-tasks.sh`
  - Scenario: Given only a request task file up to `T-05` and a T-xx index of 6, When a checked output is finalized
  - Expected: Then the first new task is `T-06`

#### T-06-13: Retrying a failed run

- [ ] **T-06-13-01**: Generates only the failed units
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run with one passed unit and one failed unit, When `--retry` runs
  - Expected: Then only the failed unit is called

- [ ] **T-06-13-02**: Writes after all outputs pass
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run whose failed unit now passes, When `--retry` runs
  - Expected: Then the checked outputs of both units are in `<temp_dir>`

- [ ] **T-06-13-03**: Discards kept outputs without `--retry`
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run, When the command runs without `--retry`
  - Expected: Then every unit is generated again

#### T-06-16: The prompt limits ID references

- [ ] **T-06-16-01**: Forbid citing existing tasks
  - Target: `skills/deckrd/assets/prompts/tasks.prompt.md`
  - Scenario: Given the generation prompt, When it is read
  - Expected: Then it forbids citing existing tasks by ID

### [Error] Error Cases

#### T-06-05: A check of the generated output fails

- [ ] **T-06-05-01**: Writes no task file
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a Verification Gate check, When it is finalized
  - Expected: Then `tasks/` holds no new task file

- [ ] **T-06-05-02**: Takes no number
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a Verification Gate check, When it is finalized
  - Expected: Then both index files keep their values

- [ ] **T-06-05-03**: Allows the same command to run again
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier output that failed a check, When a valid output is finalized
  - Expected: Then the task file is written

- [ ] **T-06-05-04**: Writes no file on a duplicate Case ID
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with two Cases of the same ID, When it is finalized
  - Expected: Then no task file is written and no number is taken

- [ ] **T-06-05-05**: Rejects a Case without Expected
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Case that lacks `Expected`, When it is finalized
  - Expected: Then no task file is written

- [ ] **T-06-05-06**: Rejects a Scenario without a category
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Scenario outside every category heading, When it is finalized
  - Expected: Then no task file is written

- [ ] **T-06-05-07**: Rejects a missing category
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output without any Edge Case, When it is finalized
  - Expected: Then no task file is written

- [ ] **T-06-05-08**: Rejects a target over 40 Scenarios
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with 41 Scenarios in one Test Target, When it is finalized
  - Expected: Then no task file is written

#### T-06-06: One AI call fails

- [ ] **T-06-06-01**: Ends with an error without a retry
  - Target: `generate-doc.sh`
  - Scenario: Given two units where the call for the second fails, When the tasks are generated
  - Expected: Then the command fails and each unit was called once

- [ ] **T-06-06-02**: Writes nothing after a failed call
  - Target: `generate-doc.sh`
  - Scenario: Given a run where one AI call failed, When the command ends
  - Expected: Then `tasks/` is unchanged and both index files keep their values

- [ ] **T-06-06-03**: Keeps the passed outputs
  - Target: `generate-doc.sh`
  - Scenario: Given a run where one of two calls failed, When the command ends
  - Expected: Then `<temp_dir>` holds the passed output and the list of failed units

- [ ] **T-06-06-04**: Reports the failed unit
  - Target: `generate-doc.sh`
  - Scenario: Given a run where one AI call failed, When the command ends
  - Expected: Then the report names the unit, the reason, and `/deckrd tasks --retry`

#### T-06-07: A number cannot be taken

- [ ] **T-06-07-01**: Writes no file when the `task-file` index is broken
  - Target: `finalize-tasks.sh`
  - Scenario: Given a non-numeric `task-file` index, When a checked output is finalized
  - Expected: Then it fails and no task file is written

- [ ] **T-06-07-02**: Writes no file when the T-xx index is broken
  - Target: `finalize-tasks.sh`
  - Scenario: Given a non-numeric T-xx index, When a checked output is finalized
  - Expected: Then it fails and no task file is written

#### T-06-08: A file write fails

- [ ] **T-06-08-01**: Removes the files of the run
  - Target: `finalize-tasks.sh`
  - Scenario: Given two checked outputs where writing the second fails, When they are finalized
  - Expected: Then the first file of this run is removed

- [ ] **T-06-08-02**: Keeps the session list after a failed write
  - Target: `finalize-tasks.sh`
  - Scenario: Given a recorded `documents.tasks` and a failing file write, When it is finalized
  - Expected: Then `documents.tasks` is unchanged

#### T-06-09: A deckrd task file exists without `--force`

- [ ] **T-06-09-01**: Stops without changing files
  - Target: `generate-doc.sh`
  - Scenario: Given an existing deckrd task file, When `/deckrd tasks` runs without `--force`
  - Expected: Then it fails and every file is unchanged

- [ ] **T-06-09-02**: Takes no number
  - Target: `generate-doc.sh`
  - Scenario: Given an existing deckrd task file, When `/deckrd tasks` runs without `--force`
  - Expected: Then both index files keep their values

#### T-06-14: Retrying after the inputs changed

- [ ] **T-06-14-01**: Fails after a specification change
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run and a specification changed afterwards, When `--retry` runs
  - Expected: Then the command fails and writes nothing

- [ ] **T-06-14-02**: Fails after a plan change
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run and an implementation plan changed afterwards, When `--retry` runs
  - Expected: Then the command fails and writes nothing

#### T-06-15: A name that gives no usable file name

- [ ] **T-06-15-01**: Fails on an empty slug
  - Target: `make_slug`
  - Scenario: Given the text `!!!`, When the slug is built
  - Expected: Then the status is 1

- [ ] **T-06-15-02**: Writes nothing for an ignored file name
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output for the unit `api-key`, When it is finalized
  - Expected: Then the status is 1 and no file is written

#### T-06-17: A Case lacks a field

- [ ] **T-06-17-01**: Reject a Case without Target
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Case that lacks `Target`, When it is finalized
  - Expected: Then no task file is written

- [ ] **T-06-17-02**: Reject a Case without Scenario
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Case that lacks `Scenario`, When it is finalized
  - Expected: Then no task file is written

### [Edge] Edge Cases

#### T-06-10: A provisional number collides with a new number

- [ ] **T-06-10-01**: Replaces each number only once
  - Target: `finalize-tasks.sh`
  - Scenario: Given provisional `T-01` and `T-02` and a T-xx index of 2, When the output is finalized
  - Expected: Then the tasks are `T-02` and `T-03`

#### T-06-11: A test target exceeds the file size

- [ ] **T-06-11-01**: Never splits a test target
  - Target: `skills/deckrd/assets/prompts/tasks.prompt.md`
  - Scenario: Given one test target with more than 100 cases, When the generation prompt is read
  - Expected: Then it forbids splitting one test target across files

#### T-06-12: A long unit name

- [ ] **T-06-12-01**: Limits the slug to 4 words
  - Target: `make_slug`
  - Scenario: Given a unit name of 5 short words, When `make_slug` runs
  - Expected: Then it is the first 4 words in kebab-case

- [ ] **T-06-12-02**: Cuts at the last whole word within 40 characters
  - Target: `make_slug`
  - Scenario: Given a unit name of 4 words longer than 40 characters, When `make_slug` runs
  - Expected: Then it ends at the last whole word that fits in 40 characters

- [ ] **T-06-12-03**: Returns snake_case on request
  - Target: `make_slug`
  - Scenario: Given the text `log viewer` and the separator `_`, When the slug is built
  - Expected: Then it is `log_viewer`

- [ ] **T-06-12-04**: Cuts a first word over 40 characters
  - Target: `make_slug`
  - Scenario: Given a first word of 41 letters, When the slug is built
  - Expected: Then it is the first 40 letters

#### T-06-18: A target at the Scenario limit

- [ ] **T-06-18-01**: Accept 40 Scenarios
  - Target: `finalize-tasks.sh`
  - Scenario: Given a valid output with 40 Scenarios in one Test Target, When it is finalized
  - Expected: Then a task file is written

---

## T-07: `rev --to tasks` in the task file form (#416 Phase 2 Commit 2)

### [Normal] Normal Cases

#### T-07-01: A module without a deckrd task file

- [ ] **T-07-01-01**: Writes the task file form
  - Target: `finalize-tasks.sh`
  - Scenario: Given no deckrd task file, When a reverse engineered output is finalized
  - Expected: Then a `task-<xx>-<slug>.tasks.md` file with `source: deckrd` is written

- [ ] **T-07-01-02**: Takes T-xx numbers from the index
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 4, When `rev --to tasks` finalizes its output
  - Expected: Then the first new task is `T-04`

- [ ] **T-07-01-03**: Removes the old output path from the command
  - Target: `references/commands/rev.md`
  - Scenario: Given the updated command file, When its `rev --to tasks` call is read
  - Expected: Then it does not pass `--output "tasks/tasks.md"`

### [Error] Error Cases

#### T-07-02: A deckrd task file exists

- [ ] **T-07-02-01**: Stops without `--force`
  - Target: `guard_rev_existing`
  - Scenario: Given `task-01-foo.tasks.md` with `source: deckrd`, When `rev --to tasks` runs without `--force`
  - Expected: Then it fails and every file is unchanged

- [ ] **T-07-02-02**: Stops with `--force`
  - Target: `guard_rev_existing`
  - Scenario: Given a deckrd task file, When `rev --to tasks --force` runs
  - Expected: Then it fails and every file is unchanged

- [ ] **T-07-02-03**: Takes no number without `--force`
  - Target: `generate-doc.sh`
  - Scenario: Given a deckrd task file, When `rev --to tasks` runs without `--force`
  - Expected: Then both index files keep their values

- [ ] **T-07-02-04**: Takes no number with `--force`
  - Target: `generate-doc.sh`
  - Scenario: Given a deckrd task file, When `rev --to tasks --force` runs
  - Expected: Then both index files keep their values

#### T-07-03: The reverse engineered output fails a check

- [ ] **T-07-03-01**: Leaves no file and takes no number
  - Target: `finalize-tasks.sh`
  - Scenario: Given a reverse engineered output that fails a check, When it is finalized
  - Expected: Then `tasks/` is unchanged, including the index files

### [Edge] Edge Cases

#### T-07-04: Only a request task file exists

- [ ] **T-07-04-01**: Does not treat it as the deckrd task file
  - Target: `guard_rev_existing`
  - Scenario: Given only a task file with `source: natural-language`, When `rev --to tasks` runs
  - Expected: Then it does not stop

#### T-07-05: A deckrd task file with a later file number

- [ ] **T-07-05-01**: Finds the file by its `source` value
  - Target: `guard_rev_existing`
  - Scenario: Given only `task-07-bar.tasks.md` with `source: deckrd`, When `rev --to tasks` runs
  - Expected: Then it stops

---

## T-08: No detailed task list in `/deckrd tasks` (#416 Phase 2 Commit 3)

### [Normal] Normal Cases

#### T-08-01: The updated documents

- [ ] **T-08-01-01**: Removes the steps from the command file
  - Target: `references/commands/tasks.md`
  - Scenario: Given the updated command file, When its steps are read
  - Expected: Then no step creates a detailed task list

- [ ] **T-08-01-02**: Removes the steps from the skill
  - Target: `SKILL.md`
  - Scenario: Given the updated deckrd skill file, When its `tasks` flow is read
  - Expected: Then no step creates a detailed task list

### [Error] Error Cases

#### T-08-02: A leftover agent call

- [ ] **T-08-02-01**: Does not call `tasklist-builder`
  - Target: `references/commands/tasks.md`
  - Scenario: Given the updated command file, When it is searched for `tasklist-builder`
  - Expected: Then there is no match

### [Edge] Edge Cases

#### T-08-03: A detailed task list already exists

- [ ] **T-08-03-01**: Leaves the existing list unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given an existing detailed task list in the module `temp/`, When `/deckrd tasks` writes its tasks
  - Expected: Then the list is unchanged and no other list is created

---

## T-09: `tasks.md` rename by `/deckrd update` (#416 Phase 2 Commit 4)

### [Normal] Normal Cases

#### T-09-01: Running with `--update`

- [ ] **T-09-01-01**: Renames to the task file form
  - Target: `rename_tasks_md`
  - Scenario: Given `tasks.md` and a `task-file` index of 2, When `update --update` runs
  - Expected: Then it becomes `task-02-<module-slug>.tasks.md`

- [ ] **T-09-01-02**: Sets the `source` value
  - Target: `rename_tasks_md`
  - Scenario: Given `tasks.md` with `source: specifications.md`, When `update --update` runs
  - Expected: Then the renamed file has `source: deckrd`

- [ ] **T-09-01-03**: Keeps every `T-xx`
  - Target: `rename_tasks_md`
  - Scenario: Given `tasks.md` with tasks `T-01` and `T-02`, When `update --update` runs
  - Expected: Then the renamed file holds the same IDs

- [ ] **T-09-01-04**: Advances the `task-file` index
  - Target: `rename_tasks_md`
  - Scenario: Given a `task-file` index of 2, When one `tasks.md` is renamed
  - Expected: Then the index holds 3

- [ ] **T-09-01-05**: Renames in every module
  - Target: `update.sh`
  - Scenario: Given two modules that each hold `tasks.md`, When `update --update` runs
  - Expected: Then both files are renamed

- [ ] **T-09-01-06**: Updates the session record
  - Target: `rename_tasks_md`
  - Scenario: Given `documents.tasks` naming `tasks.md`, When `update --update` runs
  - Expected: Then `documents.tasks` is a list that holds the new file name

- [ ] **T-09-01-07**: Keeps the body byte-identical
  - Target: `rename_tasks_md`
  - Scenario: Given a `tasks.md` with a body, When `update --update` runs
  - Expected: Then only the `source:` value differs in the new file

- [ ] **T-09-01-08**: Adds a missing `source` value
  - Target: `rename_tasks_md`
  - Scenario: Given a `tasks.md` without `source:`, When `update --update` runs
  - Expected: Then the new file holds `source: deckrd`

#### T-09-02: Running without `--update`

- [ ] **T-09-02-01**: Lists the rename targets
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md`, When `update` runs without `--update`
  - Expected: Then the output lists that file as a rename target

- [ ] **T-09-02-02**: Changes no file
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md`, When `update` runs without `--update`
  - Expected: Then task files, index files, and `session.json` are unchanged by the rename step

#### T-09-03: An unfinished record names `tasks.md`

- [ ] **T-09-03-01**: Warns with the list path
  - Target: `update.sh`
  - Scenario: Given a status other than `done` and a recorded list that names `tasks.md`, When `update --update` runs
  - Expected: Then the warning holds the list path

- [ ] **T-09-03-02**: Warns with the new file name
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the warning holds the new task file name

- [ ] **T-09-03-03**: Explains the effect on `--resume`
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the warning says `--resume` stops with an error and to finish unfinished runs first

- [ ] **T-09-03-04**: Keeps the progress record
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the `bdd_coder` entry is unchanged

- [ ] **T-09-03-05**: Keeps the recorded list
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the list under `<temp_dir>/tasklist/` is unchanged

### [Error] Error Cases

#### T-09-04: One module holds both file forms

- [ ] **T-09-04-01**: Shows both paths
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md` and a deckrd task file, When `update --update` runs
  - Expected: Then the output shows both paths

- [ ] **T-09-04-02**: Renames no module
  - Target: `update.sh`
  - Scenario: Given one conflicting module and one module with only `tasks.md`, When `update --update` runs
  - Expected: Then both `tasks.md` files remain

- [ ] **T-09-04-03**: Takes no number
  - Target: `update.sh`
  - Scenario: Given one conflicting module and one module with only `tasks.md`, When `update --update` runs
  - Expected: Then every `task-file` index keeps its value

- [ ] **T-09-04-04**: Exits with 1 on a conflict
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md` and a deckrd task file, When `update --update` runs
  - Expected: Then the exit status is 1

#### T-09-05: Several modules conflict

- [ ] **T-09-05-01**: Shows every conflict
  - Target: `update.sh`
  - Scenario: Given two conflicting modules, When `update --update` runs
  - Expected: Then the output shows the paths of both conflicts

#### T-09-06: The file number cannot be taken

- [ ] **T-09-06-01**: Keeps `tasks.md`
  - Target: `rename_tasks_md`
  - Scenario: Given a non-numeric `task-file` index, When `update --update` renames that module
  - Expected: Then it reports the failure and `tasks.md` is unchanged

- [ ] **T-09-06-02**: Keeps earlier renames
  - Target: `update.sh`
  - Scenario: Given two modules where the second rename fails, When `update --update` runs
  - Expected: Then the first module stays renamed and the status is 1

- [ ] **T-09-06-03**: Reports both groups
  - Target: `update.sh`
  - Scenario: Given two modules where the second rename fails, When `update --update` runs
  - Expected: Then the output names the renamed module and the remaining module

- [ ] **T-09-06-04**: Renames the rest on a rerun
  - Target: `update.sh`
  - Scenario: Given one renamed module and one remaining module, When `update --update` runs again
  - Expected: Then the remaining module is renamed

#### T-09-11: The new file name is ignored

- [ ] **T-09-11-01**: Keep `tasks.md` for an ignored name
  - Target: `rename_tasks_md`
  - Scenario: Given `tasks.md` in the module `ns/api-key`, When `update --update` runs
  - Expected: Then the status is 1 and `tasks.md` is unchanged

### [Edge] Edge Cases

#### T-09-07: A request task file beside `tasks.md`

- [ ] **T-09-07-01**: Is not a conflict
  - Target: `update.sh`
  - Scenario: Given `tasks.md` and a task file with `source: natural-language`, When `update --update` runs
  - Expected: Then `tasks.md` is renamed

#### T-09-08: Nothing to rename

- [ ] **T-09-08-01**: A second run changes nothing
  - Target: `update.sh`
  - Scenario: Given modules already renamed, When `update --update` runs again
  - Expected: Then task files and index files are unchanged

#### T-09-09: A long module name

- [ ] **T-09-09-01**: Shortens the slug
  - Target: `rename_tasks_md`
  - Scenario: Given a module name of 5 words, When its `tasks.md` is renamed
  - Expected: Then the slug holds the first 4 words

#### T-09-10: Boundaries of the unfinished record

- [ ] **T-09-10-01**: No warning for a finished run
  - Target: `update.sh`
  - Scenario: Given `bdd_coder.status` of `done` and a list that names `tasks.md`, When `update --update` runs
  - Expected: Then no warning is shown

- [ ] **T-09-10-02**: An absent status counts as unfinished
  - Target: `update.sh`
  - Scenario: Given a record without `status` and a list that names `tasks.md`, When `update --update` runs
  - Expected: Then the warning is shown

- [ ] **T-09-10-03**: No warning for a list that names another file
  - Target: `update.sh`
  - Scenario: Given an unfinished record whose list does not name `tasks.md`, When `update --update` runs
  - Expected: Then no warning is shown

- [ ] **T-09-10-04**: Reads the `tasks_md` value of the list
  - Target: `rename_tasks_md`
  - Scenario: Given an unfinished record whose list has `tasks_md` ending in `tasks.md`, When `update --update` runs
  - Expected: Then it warns

---

## T-10: `check-tasks-md.sh` (#416 Phase 2 Commit 5)

### [Normal] Normal Cases

#### T-10-01: A module without `tasks.md`

- [ ] **T-10-01-01**: Exits with 0
  - Target: `check-tasks-md.sh`
  - Scenario: Given an existing module without `tasks.md`, When the script runs
  - Expected: Then the exit status is 0

- [ ] **T-10-01-02**: Checks the active module without an argument
  - Target: `check-tasks-md.sh`
  - Scenario: Given an active module without `tasks.md`, When the script runs without arguments
  - Expected: Then the exit status is 0

- [ ] **T-10-01-03**: Succeeds silently with no active module
  - Target: `check-tasks-md.sh`
  - Scenario: Given no active module, When the script runs without arguments
  - Expected: Then the exit status is 0 and nothing is printed

#### T-10-02: Every listed command file

- [ ] **T-10-02-01**: `module.md` runs the check first
  - Target: `references/commands/module.md`
  - Scenario: Given the command file, When its steps for an existing module are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-02**: `req.md` runs the check first
  - Target: `references/commands/req.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-03**: `dr.md` runs the check first
  - Target: `references/commands/dr.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-04**: `spec.md` runs the check first
  - Target: `references/commands/spec.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-05**: `impl.md` runs the check first
  - Target: `references/commands/impl.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-06**: `tasks.md` runs the check first
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-07**: `rev.md` runs the check first
  - Target: `references/commands/rev.md`
  - Scenario: Given the command file, When its steps for an existing module are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-08**: `review.md` runs the check first
  - Target: `references/commands/review.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-09**: `status.md` runs the check first
  - Target: `references/commands/status.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-10**: `deckrd-review` runs the check first
  - Target: `deckrd-review/SKILL.md`
  - Scenario: Given the skill file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-10-02-11**: Every listed file stops on failure
  - Target: `command files that call check-tasks-md.sh`
  - Scenario: Given the ten listed files, When their check steps are read
  - Expected: Then each step says to stop when the script fails

- [ ] **T-10-02-12**: `init.md` does not run the check
  - Target: `references/commands/init.md`
  - Scenario: Given the updated `init.md`, When it is read
  - Expected: Then it does not call `check-tasks-md.sh`

- [ ] **T-10-02-13**: `project.md` does not run the check
  - Target: `references/commands/project.md`
  - Scenario: Given the updated `project.md`, When it is read
  - Expected: Then it does not call `check-tasks-md.sh`

#### T-10-03: The shared check function

- [ ] **T-10-03-01**: Is identical in both plugins
  - Target: `libs/tasks-md.lib.sh`
  - Scenario: Given both `scripts/libs` directories, When they are compared
  - Expected: Then the library with the check is identical

### [Error] Error Cases

#### T-10-04: A leftover `tasks.md`

- [ ] **T-10-04-01**: Exits with 1
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module with `tasks.md`, When the script runs
  - Expected: Then the exit status is 1

- [ ] **T-10-04-02**: Names the migration command
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module with `tasks.md`, When the script runs
  - Expected: Then the message names `/deckrd update --update`

- [ ] **T-10-04-03**: Changes no file
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module with `tasks.md`, When the script runs
  - Expected: Then every file, including the index files, is unchanged

- [ ] **T-10-04-04**: Stops for the active module
  - Target: `check-tasks-md.sh`
  - Scenario: Given an active module with `tasks.md`, When the script runs without arguments
  - Expected: Then the exit status is 1

#### T-10-05: An unknown module

- [ ] **T-10-05-01**: Exits with 2
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then the exit status is 2

- [ ] **T-10-05-02**: Names the module
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then the message names that module

- [ ] **T-10-05-03**: Creates nothing
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then no directory or file is created

### [Edge] Edge Cases

#### T-10-06: Commands that can create a module

- [ ] **T-10-06-01**: `module.md` skips the check for a new module
  - Target: `references/commands/module.md`
  - Scenario: Given a module that does not exist, When the steps of `module.md` are read
  - Expected: Then the check is skipped

- [ ] **T-10-06-02**: `rev.md` skips the check for a new module
  - Target: `references/commands/rev.md`
  - Scenario: Given a module that does not exist, When the steps of `rev.md` are read
  - Expected: Then the check is skipped

#### T-10-07: The update command

- [ ] **T-10-07-01**: Does not stop on `tasks.md`
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md`, When `/deckrd update` runs
  - Expected: Then it does not stop with the leftover `tasks.md` error

---

## T-11: Forced task addition (#416 Phase 3 Commit 1)

### [Normal] Normal Cases

#### T-11-01: Adding tasks with `--force`

- [ ] **T-11-01-01**: Writes new tasks to a new file
  - Target: `finalize-tasks.sh`
  - Scenario: Given one deckrd task file, When `/deckrd tasks --force` runs
  - Expected: Then the new tasks are in a new deckrd task file with its own file number

- [ ] **T-11-01-02**: Numbers the new tasks after the existing ones
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 4, When tasks are added with `--force`
  - Expected: Then the first new task is `T-04`

- [ ] **T-11-01-03**: Marks the tasks of every deckrd file
  - Target: `finalize-tasks.sh`
  - Scenario: Given two deckrd task files, When tasks are added with `--force`
  - Expected: Then every earlier task in both files has `status: superseded`

- [ ] **T-11-01-04**: Puts the marker under the heading
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier task heading, When the task is marked
  - Expected: Then `status: superseded` is on the line directly under the heading

- [ ] **T-11-01-05**: Changes only the markers in earlier files
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier deckrd task file, When tasks are added with `--force`
  - Expected: Then its only difference is the added marker lines

- [ ] **T-11-01-06**: Appends the new names to the session list
  - Target: `finalize-tasks.sh`
  - Scenario: Given a recorded `documents.tasks`, When `finalize-tasks.sh --force` writes a new file
  - Expected: Then the list holds the earlier names and the new name

#### T-11-02: Existing artifacts

- [ ] **T-11-02-01**: Keeps basic task lists
  - Target: `finalize-tasks.sh`
  - Scenario: Given a basic task list in `tasks/`, When an output is finalized with `--force`
  - Expected: Then the list is unchanged

- [ ] **T-11-02-02**: Keeps detailed task lists
  - Target: `finalize-tasks.sh`
  - Scenario: Given an existing detailed task list, When an output is finalized with `--force`
  - Expected: Then the list is unchanged

- [ ] **T-11-02-03**: Keeps checklists
  - Target: `finalize-tasks.sh`
  - Scenario: Given an existing checklist, When an output is finalized with `--force`
  - Expected: Then the checklist is unchanged

### [Error] Error Cases

#### T-11-03: The new tasks fail a check

- [ ] **T-11-03-01**: Leaves earlier files unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a check, When `--force` runs
  - Expected: Then no earlier task file is changed and no new file exists

- [ ] **T-11-03-02**: Takes no number
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a check, When `--force` runs
  - Expected: Then both index files keep their values

#### T-11-04: Recording fails midway

- [ ] **T-11-04-01**: Leaves every task file unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given a write that fails before all new tasks are recorded, When `--force` runs
  - Expected: Then no earlier file holds a new superseded marker

- [ ] **T-11-04-02**: Leaves no new file
  - Target: `finalize-tasks.sh`
  - Scenario: Given the same failing write, When `--force` runs
  - Expected: Then no new task file remains

- [ ] **T-11-04-03**: Keeps taken numbers as gaps
  - Target: `finalize-tasks.sh`
  - Scenario: Given a write that fails after numbers were taken, When `--force` runs
  - Expected: Then the index files are not rolled back

- [ ] **T-11-04-04**: Keeps the session list
  - Target: `finalize-tasks.sh`
  - Scenario: Given a recorded `documents.tasks` and a failing write, When the forced addition runs
  - Expected: Then `documents.tasks` is unchanged

### [Edge] Edge Cases

#### T-11-05: Tasks already superseded

- [ ] **T-11-05-01**: Adds no second marker
  - Target: `finalize-tasks.sh`
  - Scenario: Given a task already marked superseded, When `--force` runs again
  - Expected: Then that task still has exactly one marker

#### T-11-06: A request task file

- [ ] **T-11-06-01**: Is not changed
  - Target: `finalize-tasks.sh`
  - Scenario: Given a deckrd task file and a request task file, When `--force` runs
  - Expected: Then the request task file is unchanged

#### T-11-07: No deckrd task file or a removed reset

- [ ] **T-11-07-01**: Writes a first file with `--force`
  - Target: `finalize-tasks.sh`
  - Scenario: Given only a request task file, When `/deckrd tasks --force` runs
  - Expected: Then a new deckrd task file continues the module's T-xx numbers

- [ ] **T-11-07-02**: Does not reset progress check boxes
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier task with a checked box, When an output is finalized with `--force`
  - Expected: Then the box stays checked

- [ ] **T-11-07-03**: Marks nothing superseded without a deckrd task file
  - Target: `finalize-tasks.sh`
  - Scenario: Given no deckrd task file, When `/deckrd tasks --force` runs
  - Expected: Then no task holds `status: superseded`

---

## T-12: Superseded progress record (#416 Phase 3 Commit 2)

### [Normal] Normal Cases

#### T-12-01: The record points to a superseded task

- [ ] **T-12-01-01**: Clears the record
  - Target: `clear_superseded_record`
  - Scenario: Given a record whose list items have a parent task that is now superseded, When `--force` completes
  - Expected: Then the `bdd_coder` progress record is cleared

- [ ] **T-12-01-02**: Keeps the task list
  - Target: `clear_superseded_record`
  - Scenario: Given the same superseded record, When it is cleared
  - Expected: Then the recorded task list is unchanged

- [ ] **T-12-01-03**: Keeps the checklist
  - Target: `clear_superseded_record`
  - Scenario: Given the same superseded record with a checklist, When it is cleared
  - Expected: Then the checklist is unchanged

- [ ] **T-12-01-04**: Clears a finished superseded record
  - Target: `clear_superseded_record`
  - Scenario: Given a record with `status: done` that points to a superseded task, When the record step runs
  - Expected: Then the record is cleared

#### T-12-02: The record points elsewhere

- [ ] **T-12-02-01**: Keeps the record
  - Target: `clear_superseded_record`
  - Scenario: Given a record whose parent task is in a request task file, When `--force` completes
  - Expected: Then the record is unchanged

### [Error] Error Cases

#### T-12-03: The record cannot be judged

- [ ] **T-12-03-01**: Keeps and warns when the list is missing
  - Target: `clear_superseded_record`
  - Scenario: Given a record that points to a missing task list, When `--force` completes
  - Expected: Then the record is kept and a warning is shown

- [ ] **T-12-03-02**: Keeps and warns when the list has no parent task
  - Target: `clear_superseded_record`
  - Scenario: Given a recorded list whose items identify no parent task, When `--force` completes
  - Expected: Then the record is kept and a warning is shown

### [Edge] Edge Cases

#### T-12-04: No progress record

- [ ] **T-12-04-01**: Does nothing
  - Target: `clear_superseded_record`
  - Scenario: Given a session without a `bdd_coder` record, When `--force` completes
  - Expected: Then no record is added and no warning is shown

#### T-12-05: Boundaries of the clearing

- [ ] **T-12-05-01**: Keeps the record when the addition fails
  - Target: `clear_superseded_record`
  - Scenario: Given a forced addition that fails before recording all tasks, When it ends
  - Expected: Then the record is unchanged

- [ ] **T-12-05-02**: Keeps the other session entries
  - Target: `clear_superseded_record`
  - Scenario: Given a superseded record and other session entries, When the record is cleared
  - Expected: Then the other entries are unchanged

---

## Manual Checks

These checks are run by hand and are not `it()` cases (DR-66).

- T-10-08-01 is the check that `review` stops on a leftover `tasks.md`.
  Run `/deckrd review` on a module with `tasks.md`.
  It stops and names `/deckrd update --update`.

---

## Coverage Check

Rule and edge case rows refer to `specifications-numbering.md`.

| Source                                                      | Task ID(s)                                                                   |
| ----------------------------------------------------------- | ---------------------------------------------------------------------------- |
| R-009                                                       | T-06-09-01, T-06-09-02, T-07-02-01, T-07-02-03                               |
| R-010                                                       | T-06-02-01, T-06-04-01, T-07-01-02, T-11-01-02                               |
| R-011                                                       | T-11-01-01, T-11-01-03, T-11-01-04, T-11-06-01                               |
| R-012                                                       | T-11-01-05, T-11-02-01 to T-11-02-03, T-11-07-02                             |
| R-016                                                       | T-11-04-01 to T-11-04-03                                                     |
| R-017                                                       | T-12-01-01 to T-12-05-02                                                     |
| R-018                                                       | T-06-01-01 to T-06-01-03, T-06-03-01, T-06-03-05, T-06-11-01, T-06-12-01     |
| R-019                                                       | T-09-01-01 to T-09-01-06                                                     |
| R-020                                                       | T-10-02-01 to T-10-02-11, T-10-04-01, T-10-04-02, T-10-07-01                 |
| R-021                                                       | T-06-01-04, T-06-05-01, T-06-05-02, T-06-07-01, T-06-07-02, T-07-03-01       |
| R-022                                                       | T-09-04-01 to T-09-05-01                                                     |
| R-023                                                       | T-09-02-01, T-09-02-02                                                       |
| R-024                                                       | T-08-01-01 to T-08-03-01                                                     |
| R-025                                                       | T-09-03-01 to T-09-03-05, T-09-10-01 to T-09-10-03                           |
| R-026                                                       | T-07-02-02, T-07-02-04                                                       |
| R-027                                                       | T-11-07-01, T-11-07-03                                                       |
| Edge row: `--force` with superseded tasks                   | T-11-05-01                                                                   |
| Edge row: deckrd task file absent, other task files present | T-06-04-01, T-11-07-01                                                       |
| Edge row: task writing fails after a number was taken       | T-11-04-03                                                                   |
| Edge row: module still holds `tasks.md`                     | T-10-04-02                                                                   |
| Edge row: generated tasks fail a check                      | T-06-05-01 to T-06-05-03                                                     |
| Edge row: `tasks.md` and a deckrd task file both exist      | T-09-04-01                                                                   |
| DD-01 to DD-03                                              | No Active DD (all promoted)                                                  |
| DR-09 (continuing T-xx)                                     | T-06-04-01, T-11-01-02                                                       |
| DR-14                                                       | T-11-04-01, T-12-01-01                                                       |
| DR-29                                                       | T-06-01-01, T-09-01-01, T-10-04-01                                           |
| DR-42                                                       | T-06-05-01, T-06-05-02, T-11-03-01                                           |
| DR-43                                                       | T-12-01-01, T-12-03-01, T-12-03-02                                           |
| DR-44                                                       | T-07-04-01, T-09-01-02, T-09-07-01                                           |
| DR-46                                                       | T-06-02-05, T-10-03-01                                                       |
| DR-47                                                       | T-07-01-01, T-07-05-01                                                       |
| DR-48                                                       | T-09-01-05, T-09-02-02, T-09-04-02                                           |
| DR-49                                                       | T-09-03-03                                                                   |
| DR-50                                                       | T-11-01-04                                                                   |
| DR-52                                                       | T-08-01-01, T-08-02-01                                                       |
| DR-53                                                       | T-09-01-01                                                                   |
| DR-54                                                       | T-09-03-01, T-09-03-02, T-09-03-04                                           |
| DR-55                                                       | T-07-02-02                                                                   |
| DR-57                                                       | T-06-12-01, T-06-12-02, T-09-09-01                                           |
| DR-58                                                       | T-06-03-01 to T-06-03-05, T-11-01-01, T-11-01-03                             |
| DR-59                                                       | T-11-07-01, T-11-07-03                                                       |
| DR-61 slugs and ignored names                               | T-06-01-05, T-06-12-03, T-06-12-04, T-06-15-01, T-06-15-02                   |
| DR-62 `tasks.md` check                                      | T-10-01-02, T-10-01-03, T-10-02-12, T-10-02-13, T-10-04-04                   |
| DR-63 checks and retry                                      | T-06-05-04 to T-06-05-08, T-06-06-01 to T-06-06-04, T-06-13-01 to T-06-14-02 |
| DR-63 rename and session list                               | T-09-01-07, T-09-01-08, T-09-04-04, T-09-06-02 to T-09-06-04, T-11-01-06     |
| NUM R-032 output check boundaries                           | T-06-17-01, T-06-17-02, T-06-18-01                                           |
| NUM R-037 and R-042 (prompt, ignored rename)                | T-06-16-01, T-09-11-01                                                       |

Rules, edge case rows, and DRs on numbering, module setup, and the plan commits outside this part belong to the other parts.

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-06        | 21     | 24    | 7    | [OK]   |
| T-07        | 3      | 5     | 2    | [OK]   |
| T-08        | 2      | 1     | 1    | [OK]   |
| T-09        | 15     | 10    | 7    | [OK]   |
| T-10        | 17     | 7     | 3    | [OK]   |
| T-11        | 9      | 6     | 5    | [OK]   |
| T-12        | 5      | 2     | 3    | [OK]   |
