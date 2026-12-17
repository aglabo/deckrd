---
title: "Implementation Tasks: #416 Phase 2, tasks.md migration"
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
> Issue #416, Phase 2: tasks.md migration. Plan: `implementation-416-deckrd.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                           | Scenarios | Cases | Status  |
| --------------------------------------------------------------------- | --------- | ----- | ------- |
| T-10: `tasks.md` rename by `/deckrd update` (#416, Phase 2, Commit 4) | 12        | 33    | pending |
| T-11: `check-tasks-md.sh` (#416, Phase 2, Commit 5)                   | 7         | 27    | pending |
| T-12: Task file references (#416, Phase 2, Commit 6)                  | 3         | 18    | pending |

---

## T-10: `tasks.md` rename by `/deckrd update` (#416, Phase 2, Commit 4)

> Commit: `feat(deckrd/update): rename tasks.md`

### [Normal] Normal Cases

#### T-10-01: Running with `--update`

- [ ] **T-10-01-01**: Renames to the task file form
  - Target: `rename_tasks_md`
  - Scenario: Given `tasks.md` and a `task-file` index of 2, When `update --update` runs
  - Expected: Then it becomes `task-02-<module-slug>.tasks.md`

- [ ] **T-10-01-02**: Sets the `source` value
  - Target: `rename_tasks_md`
  - Scenario: Given `tasks.md` with `source: specifications.md`, When `update --update` runs
  - Expected: Then the renamed file has `source: deckrd`

- [ ] **T-10-01-03**: Keeps every `T-xx`
  - Target: `rename_tasks_md`
  - Scenario: Given `tasks.md` with tasks `T-01` and `T-02`, When `update --update` runs
  - Expected: Then the renamed file holds the same IDs

- [ ] **T-10-01-04**: Advances the `task-file` index
  - Target: `rename_tasks_md`
  - Scenario: Given a `task-file` index of 2, When one `tasks.md` is renamed
  - Expected: Then the index holds 3

- [ ] **T-10-01-05**: Renames in every module
  - Target: `update.sh`
  - Scenario: Given two modules that each hold `tasks.md`, When `update --update` runs
  - Expected: Then both files are renamed

- [ ] **T-10-01-06**: Updates the session record
  - Target: `rename_tasks_md`
  - Scenario: Given `documents.tasks` naming `tasks.md`, When `update --update` runs
  - Expected: Then `documents.tasks` is a list that holds the new file name

- [ ] **T-10-01-07**: Keeps the body byte-identical
  - Target: `rename_tasks_md`
  - Scenario: Given a `tasks.md` with a body, When `update --update` runs
  - Expected: Then only the `source:` value differs in the new file

- [ ] **T-10-01-08**: Adds a missing `source` value
  - Target: `rename_tasks_md`
  - Scenario: Given a `tasks.md` without `source:`, When `update --update` runs
  - Expected: Then the new file holds `source: deckrd`

#### T-10-02: Running without `--update`

- [ ] **T-10-02-01**: Lists the rename targets
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md`, When `update` runs without `--update`
  - Expected: Then the output lists that file as a rename target

- [ ] **T-10-02-02**: Changes no file
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md`, When `update` runs without `--update`
  - Expected: Then task files, index files, and `session.json` are unchanged by the rename step

#### T-10-03: An unfinished record names `tasks.md`

- [ ] **T-10-03-01**: Warns with the list path
  - Target: `update.sh`
  - Scenario: Given a status other than `done` and a recorded list that names `tasks.md`, When `update --update` runs
  - Expected: Then the warning holds the list path

- [ ] **T-10-03-02**: Warns with the new file name
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the warning holds the new task file name

- [ ] **T-10-03-03**: Explains the effect on `--resume`
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the warning says `--resume` stops with an error and to finish unfinished runs first

- [ ] **T-10-03-04**: Keeps the progress record
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the `bdd_coder` entry is unchanged

- [ ] **T-10-03-05**: Keeps the recorded list
  - Target: `update.sh`
  - Scenario: Given the same unfinished record, When `update --update` runs
  - Expected: Then the list under `<temp_dir>/tasklist/` is unchanged

### [Error] Error Cases

#### T-10-04: One module holds both file forms

- [ ] **T-10-04-01**: Shows both paths
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md` and a deckrd task file, When `update --update` runs
  - Expected: Then the output shows both paths

- [ ] **T-10-04-02**: Renames no module
  - Target: `update.sh`
  - Scenario: Given one conflicting module and one module with only `tasks.md`, When `update --update` runs
  - Expected: Then both `tasks.md` files remain

- [ ] **T-10-04-03**: Takes no number
  - Target: `update.sh`
  - Scenario: Given one conflicting module and one module with only `tasks.md`, When `update --update` runs
  - Expected: Then every `task-file` index keeps its value

- [ ] **T-10-04-04**: Exits with 1 on a conflict
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md` and a deckrd task file, When `update --update` runs
  - Expected: Then the exit status is 1

#### T-10-05: Several modules conflict

- [ ] **T-10-05-01**: Shows every conflict
  - Target: `update.sh`
  - Scenario: Given two conflicting modules, When `update --update` runs
  - Expected: Then the output shows the paths of both conflicts

#### T-10-06: The file number cannot be taken

- [ ] **T-10-06-01**: Keeps `tasks.md`
  - Target: `rename_tasks_md`
  - Scenario: Given a non-numeric `task-file` index, When `update --update` renames that module
  - Expected: Then it reports the failure and `tasks.md` is unchanged

- [ ] **T-10-06-02**: Keeps earlier renames
  - Target: `update.sh`
  - Scenario: Given two modules where the second rename fails, When `update --update` runs
  - Expected: Then the first module stays renamed and the status is 1

- [ ] **T-10-06-03**: Reports both groups
  - Target: `update.sh`
  - Scenario: Given two modules where the second rename fails, When `update --update` runs
  - Expected: Then the output names the renamed module and the remaining module

- [ ] **T-10-06-04**: Renames the rest on a rerun
  - Target: `update.sh`
  - Scenario: Given one renamed module and one remaining module, When `update --update` runs again
  - Expected: Then the remaining module is renamed

#### T-10-07: The new file name is ignored

- [ ] **T-10-07-01**: Use the slug `tasks` for an ignored name
  - Target: `rename_tasks_md`
  - Scenario: Given a sandbox whose `.gitignore` holds `**/*api-key*` and `tasks.md` in `ns/api-key`, When `update --update` runs
  - Expected: Then `tasks.md` is renamed to a `task-<xx>-tasks.tasks.md` file

### [Edge] Edge Cases

#### T-10-08: A request task file beside `tasks.md`

- [ ] **T-10-08-01**: Is not a conflict
  - Target: `update.sh`
  - Scenario: Given `tasks.md` and a task file with `source: natural-language`, When `update --update` runs
  - Expected: Then `tasks.md` is renamed

#### T-10-09: Nothing to rename

- [ ] **T-10-09-01**: A second run changes nothing
  - Target: `update.sh`
  - Scenario: Given modules already renamed, When `update --update` runs again
  - Expected: Then task files and index files are unchanged

#### T-10-10: A long module name

- [ ] **T-10-10-01**: Shortens the slug
  - Target: `rename_tasks_md`
  - Scenario: Given a module name of 5 words, When its `tasks.md` is renamed
  - Expected: Then the slug holds the first 4 words

#### T-10-11: Boundaries of the unfinished record

- [ ] **T-10-11-01**: No warning for a finished run
  - Target: `update.sh`
  - Scenario: Given `bdd_coder.status` of `done` and a list that names `tasks.md`, When `update --update` runs
  - Expected: Then no warning is shown

- [ ] **T-10-11-02**: An absent status counts as unfinished
  - Target: `update.sh`
  - Scenario: Given a record without `status` and a list that names `tasks.md`, When `update --update` runs
  - Expected: Then the warning is shown

- [ ] **T-10-11-03**: No warning for a list that names another file
  - Target: `update.sh`
  - Scenario: Given an unfinished record whose list has `tasks_md` naming `task-01-foo.tasks.md`, When `update --update` runs
  - Expected: Then no warning is shown

- [ ] **T-10-11-04**: Reads the `tasks_md` value of the list
  - Target: `rename_tasks_md`
  - Scenario: Given an unfinished record whose list has a `tasks_md` file name of `tasks.md`, When `update --update` runs
  - Expected: Then it warns

### [Edge] Edge Cases

#### T-10-12: Meaning of an ignored name

- [ ] **T-10-12-01**: Keep the module name in the summary
  - Target: `rename_tasks_md`
  - Scenario: Given a sandbox whose `.gitignore` holds `**/*api-key*` and `tasks.md` in `ns/api-key`, When `update --update` runs
  - Expected: Then the frontmatter `summary` of the renamed file holds `api-key`

---

## T-11: `check-tasks-md.sh` (#416, Phase 2, Commit 5)

> Commit: `feat(deckrd/scripts): stop on leftover tasks.md`

### [Normal] Normal Cases

#### T-11-01: A module without `tasks.md`

- [ ] **T-11-01-01**: Exits with 0
  - Target: `check-tasks-md.sh`
  - Scenario: Given an existing module without `tasks.md`, When the script runs
  - Expected: Then the exit status is 0

- [ ] **T-11-01-02**: Checks the active module without an argument
  - Target: `check-tasks-md.sh`
  - Scenario: Given an active module without `tasks.md`, When the script runs without arguments
  - Expected: Then the exit status is 0

- [ ] **T-11-01-03**: Succeeds silently with no active module
  - Target: `check-tasks-md.sh`
  - Scenario: Given no active module, When the script runs without arguments
  - Expected: Then the exit status is 0 and nothing is printed

#### T-11-02: Every listed command file

- [ ] **T-11-02-01**: `module.md` runs the check first
  - Target: `references/commands/module.md`
  - Scenario: Given the command file, When its steps for an existing module are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-02**: `req.md` runs the check first
  - Target: `references/commands/req.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-03**: `dr.md` runs the check first
  - Target: `references/commands/dr.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-04**: `spec.md` runs the check first
  - Target: `references/commands/spec.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-05**: `impl.md` runs the check first
  - Target: `references/commands/impl.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-06**: `tasks.md` runs the check first
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-07**: `rev.md` runs the check first
  - Target: `references/commands/rev.md`
  - Scenario: Given the command file, When its steps for an existing module are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-08**: `review.md` runs the check first
  - Target: `references/commands/review.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-09**: `status.md` runs the check first
  - Target: `references/commands/status.md`
  - Scenario: Given the command file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-10**: `deckrd-review` runs the check first
  - Target: `deckrd-review/SKILL.md`
  - Scenario: Given the skill file, When its steps are read
  - Expected: Then the first step runs `check-tasks-md.sh`

- [ ] **T-11-02-11**: Every listed file stops on failure
  - Target: `command files that call check-tasks-md.sh`
  - Scenario: Given the ten listed files, When their check steps are read
  - Expected: Then each step says to stop when the script fails

- [ ] **T-11-02-12**: `init.md` does not run the check
  - Target: `references/commands/init.md`
  - Scenario: Given the updated `init.md`, When it is read
  - Expected: Then it does not call `check-tasks-md.sh`

- [ ] **T-11-02-13**: `project.md` does not run the check
  - Target: `references/commands/project.md`
  - Scenario: Given the updated `project.md`, When it is read
  - Expected: Then it does not call `check-tasks-md.sh`

#### T-11-03: The shared check function

- [ ] **T-11-03-01**: Is identical in both plugins
  - Target: `libs/tasks-md.lib.sh`
  - Scenario: Given both `scripts/libs` directories, When they are compared
  - Expected: Then the library with the check is identical

### [Error] Error Cases

#### T-11-04: A leftover `tasks.md`

- [ ] **T-11-04-01**: Exits with 1
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module with `tasks.md`, When the script runs
  - Expected: Then the exit status is 1

- [ ] **T-11-04-02**: Names the migration command
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module with `tasks.md`, When the script runs
  - Expected: Then the message names `/deckrd update --update`

- [ ] **T-11-04-03**: Changes no file
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module with `tasks.md`, When the script runs
  - Expected: Then every file, including the index files, is unchanged

- [ ] **T-11-04-04**: Stops for the active module
  - Target: `check-tasks-md.sh`
  - Scenario: Given an active module with `tasks.md`, When the script runs without arguments
  - Expected: Then the exit status is 1

#### T-11-05: An unknown module

- [ ] **T-11-05-01**: Exits with 2
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then the exit status is 2

- [ ] **T-11-05-02**: Names the module
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then the message names that module

- [ ] **T-11-05-03**: Creates nothing
  - Target: `check-tasks-md.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then no directory or file is created

### [Edge] Edge Cases

#### T-11-06: Commands that can create a module

- [ ] **T-11-06-01**: `module.md` skips the check for a new module
  - Target: `references/commands/module.md`
  - Scenario: Given a module that does not exist, When the steps of `module.md` are read
  - Expected: Then the check is skipped

- [ ] **T-11-06-02**: `rev.md` skips the check for a new module
  - Target: `references/commands/rev.md`
  - Scenario: Given a module that does not exist, When the steps of `rev.md` are read
  - Expected: Then the check is skipped

#### T-11-07: The update command

- [ ] **T-11-07-01**: Does not stop on `tasks.md`
  - Target: `update.sh`
  - Scenario: Given a module with `tasks.md`, When `/deckrd update` runs
  - Expected: Then it does not stop with the leftover `tasks.md` error

---

## T-12: Task file references (#416, Phase 2, Commit 6)

> Commit: `docs(deckrd): update task file references`
>
> Paths are under `skills/deckrd/` unless stated otherwise.

### [Normal] Normal Cases

#### T-12-01: Documents name the new task file form

- [ ] **T-12-01-01**: The plugin README names the new form
  - Target: `README.md`
  - Scenario: Given the plugin README, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-02**: The review skill names the new form
  - Target: `skills/deckrd-review/SKILL.md`
  - Scenario: Given the review skill, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-03**: The deckrd skill names the new form
  - Target: `skills/deckrd/SKILL.md`
  - Scenario: Given the deckrd skill, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-04**: The tasks command names the new form
  - Target: `skills/deckrd/references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-05**: The rev command names the new form
  - Target: `skills/deckrd/references/commands/rev.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-06**: The review command names the new form
  - Target: `skills/deckrd/references/commands/review.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-07**: The module command names the new form
  - Target: `skills/deckrd/references/commands/module.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-08**: The workflow reference names the new form
  - Target: `skills/deckrd/references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-09**: The session reference names the new form
  - Target: `skills/deckrd/references/session.md`
  - Scenario: Given the session reference, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-10**: The rev prompt names the new form
  - Target: `skills/deckrd/assets/prompts/rev.prompt.md`
  - Scenario: Given the prompt, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-12-01-11**: The checklist template names the new form
  - Target: `skills/deckrd/assets/templates/implementation-checklist.template.md`
  - Scenario: Given the template, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

### [Error] Error Cases

#### T-12-02: No reference treats the old file as current

- [ ] **T-12-02-01**: No legacy task file name remains in the plugin
  - Target: all files of `skills/deckrd/`
  - Scenario: Given the plugin files without tests, the rename, and the stop check, When they are searched for `tasks.md` as a task file name
  - Expected: Then there is no match

- [ ] **T-12-02-02**: The old search pattern is removed from the rev command
  - Target: `skills/deckrd/references/commands/rev.md`
  - Scenario: Given the command document, When it is searched for `tasks/tasks*.md`
  - Expected: Then there is no match

### [Edge] Edge Cases

#### T-12-03: The search separates legacy names from valid ones

- [ ] **T-12-03-01**: A link to the tasks command document is not reported
  - Target: the legacy reference check helper
  - Scenario: Given a fixture line with `references/commands/tasks.md`, When the check runs
  - Expected: Then it reports no match

- [ ] **T-12-03-02**: The new task file form is not reported
  - Target: the legacy reference check helper
  - Scenario: Given a fixture line with `task-01-sample.tasks.md`, When the check runs
  - Expected: Then it reports no match

- [ ] **T-12-03-03**: A bare legacy name is reported
  - Target: the legacy reference check helper
  - Scenario: Given a fixture line with `tasks/tasks.md`, When the check runs
  - Expected: Then it reports that line

- [ ] **T-12-03-04**: The rename description keeps the old name
  - Target: `skills/deckrd/references/commands/update.md`
  - Scenario: Given the update command document, When it is searched for `tasks.md`
  - Expected: Then the rename description still names it

- [ ] **T-12-03-05**: The stop check keeps the old name
  - Target: `skills/deckrd/scripts/check-tasks-md.sh`
  - Scenario: Given the entry script, When it is searched for `tasks.md`
  - Expected: Then it still names it

---

## Manual Checks

These checks are run by hand and are not `it()` cases (DR-66).

- M-02 is the check that `review` stops on a leftover `tasks.md`.
  Run `/deckrd review` on a module with `tasks.md`.
  It stops and names `/deckrd update --update`.

---

## Coverage Check

| Source                                                            | Task IDs                                                     |
| ----------------------------------------------------------------- | ------------------------------------------------------------ |
| DR-46                                                             | T-11-03-01                                                   |
| NUM R-019                                                         | T-10-01-01 to T-10-01-06                                     |
| NUM R-020                                                         | T-11-02-01 to T-11-02-11, T-11-04-01, T-11-04-02, T-11-07-01 |
| NUM R-022                                                         | T-10-04-01 to T-10-05-01                                     |
| NUM R-023                                                         | T-10-02-01, T-10-02-02                                       |
| NUM R-025                                                         | T-10-03-01 to T-10-03-05, T-10-11-01 to T-10-11-03           |
| Edge row: module still holds `tasks.md`                           | T-11-04-02                                                   |
| Edge row: `tasks.md` and a deckrd task file both exist            | T-10-04-01                                                   |
| DR-29                                                             | T-10-01-01, T-11-04-01                                       |
| DR-44                                                             | T-10-01-02, T-10-08-01                                       |
| DR-48                                                             | T-10-01-05, T-10-02-02, T-10-04-02                           |
| DR-49                                                             | T-10-03-03                                                   |
| DR-53                                                             | T-10-01-01                                                   |
| DR-54                                                             | T-10-03-01, T-10-03-02, T-10-03-04                           |
| DR-57                                                             | T-10-10-01                                                   |
| DR-62 `tasks.md` check                                            | T-11-01-02, T-11-01-03, T-11-02-12, T-11-02-13, T-11-04-04   |
| DR-63 rename and session list                                     | T-10-01-07, T-10-01-08, T-10-04-04, T-10-06-02 to T-10-06-04 |
| Plan 416 Phase 2 commit 6, DR-29 and DR-47 (task file references) | T-12-01-01 to T-12-03-05                                     |
| DR-69                                                             | T-10-12-01, T-10-07-01                                       |
| NUM R-043                                                         | T-10-07-01                                                   |
| NUM R-040                                                         | T-10-11-04                                                   |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-10        | 15     | 10    | 8    | [OK]   |
| T-11        | 17     | 7     | 3    | [OK]   |
| T-12        | 11     | 2     | 5    | [OK]   |
