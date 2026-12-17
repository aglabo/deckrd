---
title: "Implementation Tasks: #416 Phase 2, task file writing"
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
> Issue #416, Phase 2: task file writing. Plan: `implementation-416-deckrd.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.
> Paths are under `skills/deckrd/skills/deckrd/`.

---

## Task Summary

| Test Target                                                              | Scenarios | Cases | Status  |
| ------------------------------------------------------------------------ | --------- | ----- | ------- |
| T-07: Task file writing (#416, Phase 2, Commit 1)                        | 28        | 67    | pending |
| T-08: `rev --to tasks` in the task file form (#416, Phase 2, Commit 2)   | 8         | 14    | pending |
| T-09: No detailed task list in `/deckrd tasks` (#416, Phase 2, Commit 3) | 4         | 5     | pending |

---

## T-07: Task file writing (#416, Phase 2, Commit 1)

> Commit: `feat(deckrd/tasks): write task-<xx>-<slug>.tasks.md`

### [Normal] Normal Cases

#### T-07-01: Writing the tasks of one unit

- [ ] **T-07-01-01**: Uses the task file name form
  - Target: `finalize-tasks.sh`
  - Scenario: Given a `task-file` index of 3 and one checked output for unit `module-setup`, When it is finalized
  - Expected: Then `tasks/task-03-module-setup.tasks.md` is written

- [ ] **T-07-01-02**: Marks the file as a deckrd task file
  - Target: `finalize-tasks.sh`
  - Scenario: Given one checked output, When it is finalized
  - Expected: Then the frontmatter has `source: deckrd`

- [ ] **T-07-01-03**: Records the file name in the session
  - Target: `finalize-tasks.sh`
  - Scenario: Given one checked output, When it is finalized
  - Expected: Then `documents.tasks` in `session.json` is a list that holds the new file name

- [ ] **T-07-01-04**: Writes the output to a temporary file first
  - Target: `generate-doc.sh`
  - Scenario: Given a module without a deckrd task file, When the tasks are generated
  - Expected: Then the output is in the retry directory of the module and `tasks/` holds no new task file

- [ ] **T-07-01-05**: Keeps the meaning in the summary
  - Target: `finalize-tasks.sh`
  - Scenario: Given a renamed unit whose output holds `summary: API key rotation`, When it is finalized
  - Expected: Then the written frontmatter holds `summary: API key rotation`

#### T-07-02: Replacing provisional numbers

- [ ] **T-07-02-01**: Numbers the task headings from the index
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and a task heading `T-01`, When the output is finalized
  - Expected: Then the heading is `T-06`

- [ ] **T-07-02-02**: Replaces the number in `T-xx-yy` items
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and an item `T-01-02`, When the output is finalized
  - Expected: Then the item is `T-06-02`

- [ ] **T-07-02-03**: Replaces the number in `T-xx-yy-zz` items
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and an item `T-01-02-03`, When the output is finalized
  - Expected: Then the item is `T-06-02-03`

- [ ] **T-07-02-04**: Replaces the number in the Task Summary
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and a Task Summary row for a defined `T-01`, When the output is finalized
  - Expected: Then the row names `T-06`

- [ ] **T-07-02-05**: Produces the same result for the same input
  - Target: `finalize-tasks.sh`
  - Scenario: Given two identical module fixtures, When the same checked output is finalized in each
  - Expected: Then the written files are identical

- [ ] **T-07-02-06**: Keeps an ID that the file does not define
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that cites `T-40` and defines no `T-40`, When it is finalized
  - Expected: Then the text still says `T-40`

#### T-07-03: Splitting tasks into several files

- [ ] **T-07-03-01**: Writes one file per unit
  - Target: `finalize-tasks.sh`
  - Scenario: Given outputs for two module or function units, When they are finalized
  - Expected: Then two deckrd task files are written

- [ ] **T-07-03-02**: Takes one file number per file
  - Target: `finalize-tasks.sh`
  - Scenario: Given a `task-file` index of 1 and two checked outputs, When they are finalized
  - Expected: Then the files are numbered `01` and `02`

- [ ] **T-07-03-03**: Keeps T-xx numbers unique across the files
  - Target: `finalize-tasks.sh`
  - Scenario: Given two outputs that both use provisional `T-01`, When they are finalized
  - Expected: Then the two targets get different T-xx numbers

- [ ] **T-07-03-04**: Calls the AI once per file
  - Target: `generate-doc.sh`
  - Scenario: Given two units and a stubbed AI command, When the tasks are generated
  - Expected: Then the stub is called once for each unit

- [ ] **T-07-03-05**: Keeps a file within 100 cases
  - Target: `assets/prompts/tasks.prompt.md`
  - Scenario: Given targets that total more than 100 cases and no target exceeds 100 cases, When the generation prompt is read
  - Expected: Then it limits each file to at most 100 cases

#### T-07-04: Numbering after existing tasks

- [ ] **T-07-04-01**: Continues the T-xx numbers of the module
  - Target: `finalize-tasks.sh`
  - Scenario: Given only a request task file up to `T-05` and a T-xx index of 6, When a checked output is finalized
  - Expected: Then the first new task is `T-06`

#### T-07-05: Retrying a failed run

- [ ] **T-07-05-01**: Generates only the failed units
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run with one passed unit and one failed unit, When `--retry` runs
  - Expected: Then only the failed unit is called

- [ ] **T-07-05-02**: Keeps the checked outputs
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run whose failed unit now passes, When `--retry` runs
  - Expected: Then `<temp_dir>/deckrd-work/<ns>/<module>/retry/` holds the checked outputs of both units

- [ ] **T-07-05-03**: Discards kept outputs without `--retry`
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run, When the command runs without `--retry`
  - Expected: Then every unit is generated again

#### T-07-06: The prompt limits ID references

- [ ] **T-07-06-01**: Forbid citing existing tasks
  - Target: `assets/prompts/tasks.prompt.md`
  - Scenario: Given the generation prompt, When it is read
  - Expected: Then it forbids citing existing tasks by ID

#### T-07-07: Record several files

- [ ] **T-07-07-01**: Record every new file name
  - Target: `finalize-tasks.sh`
  - Scenario: Given two checked outputs, When they are finalized
  - Expected: Then `documents.tasks` lists both new file names

#### T-07-08: Replace provisional numbers outside the task list

- [ ] **T-07-08-01**: Replace numbers in the Coverage Check
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and a Coverage Check row naming a defined `T-01-01-01`, When the output is finalized
  - Expected: Then the row names `T-06-01-01`

- [ ] **T-07-08-02**: Replace both ends of an ID range
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and the text `T-01-01-01 to T-01-01-03` for defined Cases, When the output is finalized
  - Expected: Then the text is `T-06-01-01 to T-06-01-03`

#### T-07-09: The command calls `finalize-tasks.sh`

- [ ] **T-07-09-01**: Call `finalize-tasks.sh` after the generation
  - Target: `references/commands/tasks.md`
  - Scenario: Given the updated command file, When its steps are read
  - Expected: Then a step after the generation calls `finalize-tasks.sh`

### [Error] Error Cases

#### T-07-10: A check of the generated output fails

- [ ] **T-07-10-01**: Writes no task file
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a Verification Gate check, When it is finalized
  - Expected: Then `tasks/` holds no new task file, with status 1

- [ ] **T-07-10-02**: Takes no number
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output that fails a Verification Gate check, When it is finalized
  - Expected: Then both index files keep their values, with status 1

- [ ] **T-07-10-03**: Allows the same command to run again
  - Target: `finalize-tasks.sh`
  - Scenario: Given an earlier output that failed a check, When a valid output is finalized
  - Expected: Then the task file is written

- [ ] **T-07-10-04**: Writes no file on a duplicate Case ID
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with two Cases of the same ID, When it is finalized
  - Expected: Then no task file is written and no number is taken, with status 1

- [ ] **T-07-10-05**: Rejects a Case without Expected
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Case that lacks `Expected`, When it is finalized
  - Expected: Then no task file is written, with status 1

- [ ] **T-07-10-06**: Rejects a Scenario without a category
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Scenario outside every category heading, When it is finalized
  - Expected: Then no task file is written, with status 1

- [ ] **T-07-10-07**: Rejects a missing category
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output without any Edge Case, When it is finalized
  - Expected: Then no task file is written, with status 1

- [ ] **T-07-10-08**: Rejects a target over 40 Scenarios
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with 41 Scenarios in one Test Target, When it is finalized
  - Expected: Then no task file is written, with status 1

#### T-07-11: One AI call fails

- [ ] **T-07-11-01**: Ends with an error without a retry
  - Target: `generate-doc.sh`
  - Scenario: Given two units where the call for the second fails, When the tasks are generated
  - Expected: Then the command fails and each unit was called once

- [ ] **T-07-11-02**: Writes nothing after a failed call
  - Target: `generate-doc.sh`
  - Scenario: Given a run where one AI call failed, When the command ends
  - Expected: Then `tasks/` is unchanged and both index files keep their values

- [ ] **T-07-11-03**: Keeps the passed outputs
  - Target: `generate-doc.sh`
  - Scenario: Given a run where one of two calls failed, When the command ends
  - Expected: Then `<temp_dir>` holds the passed output and the list of failed units

- [ ] **T-07-11-04**: Reports the failed unit
  - Target: `generate-doc.sh`
  - Scenario: Given a run where one AI call failed, When the command ends
  - Expected: Then the report names the unit, the reason, and `/deckrd tasks --retry`

#### T-07-12: A number cannot be taken

- [ ] **T-07-12-01**: Writes no file when the `task-file` index is broken
  - Target: `finalize-tasks.sh`
  - Scenario: Given a non-numeric `task-file` index, When a checked output is finalized
  - Expected: Then the status is 2 and no task file is written

- [ ] **T-07-12-02**: Writes no file when the T-xx index is broken
  - Target: `finalize-tasks.sh`
  - Scenario: Given a non-numeric T-xx index, When a checked output is finalized
  - Expected: Then the status is 2 and no task file is written

#### T-07-13: A file write fails

- [ ] **T-07-13-01**: Removes the files of the run
  - Target: `finalize-tasks.sh`
  - Scenario: Given two checked outputs where writing the second fails, When they are finalized
  - Expected: Then the status is 2 and the first file of this run is removed

- [ ] **T-07-13-02**: Keeps the session list after a failed write
  - Target: `finalize-tasks.sh`
  - Scenario: Given a recorded `documents.tasks` and a failing file write, When it is finalized
  - Expected: Then `documents.tasks` is unchanged

#### T-07-14: A deckrd task file exists without `--force`

- [ ] **T-07-14-01**: Stops without changing files
  - Target: `generate-doc.sh`
  - Scenario: Given an existing deckrd task file, When `/deckrd tasks` runs without `--force`
  - Expected: Then it fails and every file is unchanged

- [ ] **T-07-14-02**: Takes no number
  - Target: `generate-doc.sh`
  - Scenario: Given an existing deckrd task file, When `/deckrd tasks` runs without `--force`
  - Expected: Then both index files keep their values

#### T-07-15: Retrying after the inputs changed

- [ ] **T-07-15-01**: Fails after a specification change
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run and a specification changed afterwards, When `--retry` runs
  - Expected: Then the command fails and writes nothing

- [ ] **T-07-15-02**: Fails after a plan change
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run and an implementation plan changed afterwards, When `--retry` runs
  - Expected: Then the command fails and writes nothing

#### T-07-16: A name that gives no usable file name

- [ ] **T-07-16-01**: Fails on an empty slug
  - Target: `make_slug`
  - Scenario: Given the text `!!!`, When the slug is built
  - Expected: Then the status is 1

- [ ] **T-07-16-02**: Writes nothing for an ignored file name
  - Target: `finalize-tasks.sh`
  - Scenario: Given a sandbox whose `.gitignore` holds `**/*api-key*` and an output for the unit `api-key`, When it is finalized
  - Expected: Then the status is 1 and no file is written

#### T-07-17: A Case lacks a field

- [ ] **T-07-17-01**: Reject a Case without Target
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Case that lacks `Target`, When it is finalized
  - Expected: Then no task file is written

- [ ] **T-07-17-02**: Reject a Case without Scenario
  - Target: `finalize-tasks.sh`
  - Scenario: Given an output with a Case that lacks `Scenario`, When it is finalized
  - Expected: Then no task file is written

#### T-07-18: One of two outputs fails a check

- [ ] **T-07-18-01**: Write neither file
  - Target: `finalize-tasks.sh`
  - Scenario: Given two outputs where only the second fails a check, When they are finalized
  - Expected: Then `tasks/` holds no new task file

- [ ] **T-07-18-02**: Take no number for the passing file
  - Target: `finalize-tasks.sh`
  - Scenario: Given two outputs where only the second fails a check, When they are finalized
  - Expected: Then `tasks.index` and `tasks.t-id.index` keep their values

### [Edge] Edge Cases

#### T-07-19: A provisional number collides with a new number

- [ ] **T-07-19-01**: Replaces each number only once
  - Target: `finalize-tasks.sh`
  - Scenario: Given provisional `T-01` and `T-02` and a T-xx index of 2, When the output is finalized
  - Expected: Then the tasks are `T-02` and `T-03`

#### T-07-20: A test target exceeds the file size

- [ ] **T-07-20-01**: Never splits a test target
  - Target: `assets/prompts/tasks.prompt.md`
  - Scenario: Given one test target with more than 100 cases, When the generation prompt is read
  - Expected: Then it forbids splitting one test target across files

#### T-07-21: A long unit name

- [ ] **T-07-21-01**: Limits the slug to 4 words
  - Target: `make_slug`
  - Scenario: Given a unit name of 5 short words, When `make_slug` runs
  - Expected: Then it is the first 4 words in kebab-case

- [ ] **T-07-21-02**: Cuts at the last whole word within 40 characters
  - Target: `make_slug`
  - Scenario: Given a unit name of 4 words longer than 40 characters, When `make_slug` runs
  - Expected: Then it ends at the last whole word that fits in 40 characters

- [ ] **T-07-21-03**: Returns snake_case on request
  - Target: `make_slug`
  - Scenario: Given the text `log viewer` and the separator `_`, When the slug is built
  - Expected: Then it is `log_viewer`

- [ ] **T-07-21-04**: Cuts a first word over 40 characters
  - Target: `make_slug`
  - Scenario: Given a first word of 41 letters, When the slug is built
  - Expected: Then it is the first 40 letters

#### T-07-22: A target at the Scenario limit

- [ ] **T-07-22-01**: Accept 40 Scenarios
  - Target: `finalize-tasks.sh`
  - Scenario: Given a valid output with 40 Scenarios in one Test Target, When it is finalized
  - Expected: Then a task file is written

#### T-07-23: Only a request task file exists

- [ ] **T-07-23-01**: Do not stop without `--force`
  - Target: `generate-doc.sh`
  - Scenario: Given only a task file with `source: natural-language`, When `/deckrd tasks` runs without `--force`
  - Expected: Then it does not stop and writes a temporary output

#### T-07-24: A deckrd task file with a later file number

- [ ] **T-07-24-01**: Find the file by its `source` value
  - Target: `generate-doc.sh`
  - Scenario: Given only `task-07-bar.tasks.md` with `source: deckrd`, When `/deckrd tasks` runs without `--force`
  - Expected: Then it fails and every file is unchanged

#### T-07-25: A name with underscores

- [ ] **T-07-25-01**: Build a kebab-case slug
  - Target: `make_slug`
  - Scenario: Given the unit name `my_new_feature_for_task_lists`, When `make_slug` runs
  - Expected: Then it is `my-new-feature-for`

### [Normal] Normal Cases

#### T-07-26: Call form and retry files

- [ ] **T-07-26-01**: Read the outputs by unit
  - Target: `finalize-tasks.sh`
  - Scenario: Given two outputs on stdin, each after a `=== <unit name>` line, When `finalize-tasks.sh <ns>/<module>` runs
  - Expected: Then one task file per unit is written

- [ ] **T-07-26-02**: Keep a passed output for retry
  - Target: `generate-doc.sh`
  - Scenario: Given two units where the AI call of one fails, When the run ends
  - Expected: Then `<temp_dir>/deckrd-work/<ns>/<module>/retry/` holds `<unit name>.md` of the passed unit

- [ ] **T-07-26-03**: List the failed unit
  - Target: `generate-doc.sh`
  - Scenario: Given two units where the AI call of one fails, When `failed.txt` in the retry directory is read
  - Expected: Then one line holds the failed unit name, a tab, and a reason

### [Normal] Normal Cases

#### T-07-27: Units and retry directory of a generation

- [ ] **T-07-27-01**: Takes one `--unit` per unit
  - Target: `generate-doc.sh`
  - Scenario: Given a stubbed AI command, When `generate-doc.sh` runs with `--unit a --unit b`
  - Expected: Then the stub is called once for each unit

- [ ] **T-07-27-02**: Puts the outputs in the retry directory
  - Target: `generate-doc.sh`
  - Scenario: Given a stubbed AI command, When `generate-doc.sh` runs with `--unit a --unit b`
  - Expected: Then `<temp_dir>/deckrd-work/<ns>/<module>/retry/` holds `a.md` and `b.md`

### [Error] Error Cases

#### T-07-28: A retry that fails again

- [ ] **T-07-28-01**: Writes nothing when the retry fails
  - Target: `generate-doc.sh`
  - Scenario: Given a kept run whose failed unit fails again, When `--retry` runs
  - Expected: Then `tasks/` is unchanged and both index files keep their values

---

## T-08: `rev --to tasks` in the task file form (#416, Phase 2, Commit 2)

> Commit: `feat(deckrd/rev): write tasks in the task file form`

### [Normal] Normal Cases

#### T-08-01: A module without a deckrd task file

- [ ] **T-08-01-01**: Writes the task file form
  - Target: `finalize-tasks.sh`
  - Scenario: Given no deckrd task file, When a reverse engineered output is finalized
  - Expected: Then a `task-<xx>-<slug>.tasks.md` file with `source: deckrd` is written

- [ ] **T-08-01-02**: Takes T-xx numbers from the index
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 4, When `rev --to tasks` finalizes its output
  - Expected: Then the first new task is `T-04`

- [ ] **T-08-01-03**: Removes the old output path from the command
  - Target: `references/commands/rev.md`
  - Scenario: Given the updated command file, When its `rev --to tasks` call is read
  - Expected: Then it does not pass `--output "tasks/tasks.md"`

#### T-08-02: Reverse engineer two units

- [ ] **T-08-02-01**: Write one file per unit
  - Target: `finalize-tasks.sh`
  - Scenario: Given reverse engineered outputs for two units, When they are finalized
  - Expected: Then two deckrd task files are written

- [ ] **T-08-02-02**: Record the file names
  - Target: `finalize-tasks.sh`
  - Scenario: Given reverse engineered outputs for two units, When finalizing completes
  - Expected: Then `documents.tasks` lists both new file names

#### T-08-03: The command calls `finalize-tasks.sh`

- [ ] **T-08-03-01**: Use the same `finalize-tasks.sh` as `/deckrd tasks`
  - Target: `references/commands/rev.md`
  - Scenario: Given the updated command file, When its `rev --to tasks` steps are read
  - Expected: Then they call `finalize-tasks.sh` that `tasks.md` calls

### [Error] Error Cases

#### T-08-04: A deckrd task file exists

- [ ] **T-08-04-01**: Stops without `--force`
  - Target: `guard_rev_existing`
  - Scenario: Given `task-01-foo.tasks.md` with `source: deckrd`, When `rev --to tasks` runs without `--force`
  - Expected: Then it fails and every file is unchanged

- [ ] **T-08-04-02**: Stops with `--force`
  - Target: `guard_rev_existing`
  - Scenario: Given a deckrd task file, When `rev --to tasks --force` runs
  - Expected: Then it fails and every file is unchanged

- [ ] **T-08-04-03**: Takes no number without `--force`
  - Target: `generate-doc.sh`
  - Scenario: Given a deckrd task file, When `rev --to tasks` runs without `--force`
  - Expected: Then both index files keep their values

- [ ] **T-08-04-04**: Takes no number with `--force`
  - Target: `generate-doc.sh`
  - Scenario: Given a deckrd task file, When `rev --to tasks --force` runs
  - Expected: Then both index files keep their values

#### T-08-05: The reverse engineered output fails a check

- [ ] **T-08-05-01**: Leaves no file and takes no number
  - Target: `finalize-tasks.sh`
  - Scenario: Given a reverse engineered output that fails a check, When it is finalized
  - Expected: Then `tasks/` is unchanged, including the index files

### [Edge] Edge Cases

#### T-08-06: Only a request task file exists

- [ ] **T-08-06-01**: Does not treat it as the deckrd task file
  - Target: `guard_rev_existing`
  - Scenario: Given only a task file with `source: natural-language`, When `rev --to tasks` runs
  - Expected: Then it does not stop

#### T-08-07: A deckrd task file with a later file number

- [ ] **T-08-07-01**: Finds the file by its `source` value
  - Target: `guard_rev_existing`
  - Scenario: Given only `task-07-bar.tasks.md` with `source: deckrd`, When `rev --to tasks` runs
  - Expected: Then it stops

#### T-08-08: More cases than one file holds

- [ ] **T-08-08-01**: Keep each file within 100 cases
  - Target: `assets/prompts/rev.prompt.md`
  - Scenario: Given targets that total more than 100 cases, When the reverse engineering prompt is read
  - Expected: Then it limits each file to at most 100 cases

---

## T-09: No detailed task list in `/deckrd tasks` (#416, Phase 2, Commit 3)

> Commit: `feat(deckrd/tasks): drop detailed task list creation`

### [Normal] Normal Cases

#### T-09-01: The updated documents

- [ ] **T-09-01-01**: Removes the steps from the command file
  - Target: `references/commands/tasks.md`
  - Scenario: Given the updated command file, When its steps are read
  - Expected: Then no step creates a detailed task list

- [ ] **T-09-01-02**: Removes the steps from the skill
  - Target: `SKILL.md`
  - Scenario: Given the updated deckrd skill file, When its `tasks` flow is read
  - Expected: Then no step creates a detailed task list

### [Error] Error Cases

#### T-09-02: A leftover agent call

- [ ] **T-09-02-01**: Does not call `tasklist-builder`
  - Target: `references/commands/tasks.md`
  - Scenario: Given the updated command file, When it is searched for `tasklist-builder`
  - Expected: Then there is no match

### [Edge] Edge Cases

#### T-09-03: A detailed task list already exists

- [ ] **T-09-03-01**: Leaves the existing list unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given an existing detailed task list in the module `temp/`, When `/deckrd tasks` writes its tasks
  - Expected: Then the list is unchanged and no other list is created

#### T-09-04: An old list exists under the temporary directory

- [ ] **T-09-04-01**: Leave the old list unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given a list under `<temp_dir>/tasklist/<ns>/<module>/`, When an output is finalized
  - Expected: Then the list is unchanged

---

## Coverage Check

| Source                                                      | Task IDs                                                                   |
| ----------------------------------------------------------- | -------------------------------------------------------------------------- |
| DR-46                                                       | T-07-02-05                                                                 |
| NUM R-009                                                   | T-07-14-01, T-07-14-02, T-08-04-01, T-08-04-03                             |
| NUM R-010                                                   | T-07-02-01, T-07-04-01, T-08-01-02                                         |
| NUM R-018                                                   | T-07-01-01 to T-07-01-03, T-07-03-01, T-07-03-05, T-07-20-01, T-07-21-01   |
| NUM R-021                                                   | T-07-01-04, T-07-10-01, T-07-10-02, T-07-12-01, T-07-12-02, T-08-05-01     |
| NUM R-024                                                   | T-09-01-01 to T-09-03-01                                                   |
| NUM R-026                                                   | T-08-04-02, T-08-04-04                                                     |
| Edge row: deckrd task file absent, other task files present | T-07-04-01                                                                 |
| Edge row: generated tasks fail a check                      | T-07-10-01 to T-07-10-03                                                   |
| DR-09 (continuing T-xx)                                     | T-07-04-01                                                                 |
| DR-29                                                       | T-07-01-01                                                                 |
| DR-42                                                       | T-07-10-01, T-07-10-02                                                     |
| DR-44                                                       | T-08-06-01                                                                 |
| DR-47                                                       | T-08-01-01, T-08-07-01                                                     |
| DR-52                                                       | T-09-01-01, T-09-02-01                                                     |
| DR-55                                                       | T-08-04-02                                                                 |
| DR-57                                                       | T-07-21-01, T-07-21-02                                                     |
| DR-58                                                       | T-07-03-01 to T-07-03-05                                                   |
| DR-61 slugs and ignored names                               | T-07-01-05, T-07-16-01, T-07-16-02, T-07-21-03, T-07-21-04                 |
| DR-63 checks and retry                                      | T-07-05-01 to T-07-05-03, T-07-10-04 to T-07-11-04, T-07-15-01, T-07-15-02 |
| NUM R-032 output check boundaries                           | T-07-17-01, T-07-17-02, T-07-22-01                                         |
| NUM R-009, DR-44, DR-47                                     | T-07-23-01, T-07-24-01                                                     |
| NUM R-012, REQ-F-010                                        | T-09-04-01                                                                 |
| NUM R-018, REQ-F-036                                        | T-07-07-01, T-08-02-01, T-08-02-02, T-08-08-01                             |
| NUM R-021, REQ-F-037, DR-58                                 | T-07-08-01, T-07-08-02, T-07-18-01, T-07-18-02                             |
| REQ-C-006, AC-038, DR-57                                    | T-07-25-01                                                                 |
| Plan 416 Phase 2 Commits 1 and 2 (script calls)             | T-07-09-01, T-08-03-01                                                     |
| DR-68                                                       | T-07-26-01, T-07-26-02, T-07-26-03                                         |
| DR-69                                                       | T-07-27-01, T-07-27-02, T-07-28-01, T-07-10-01, T-07-12-01                 |
| NUM R-037                                                   | T-07-02-06, T-07-06-01                                                     |
| NUM R-042                                                   | T-07-16-02                                                                 |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-07        | 30     | 27    | 10   | [OK]   |
| T-08        | 6      | 5     | 3    | [OK]   |
| T-09        | 2      | 1     | 2    | [OK]   |
