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

> Implementation tasks derived from specifications.
> Each task is one unit test case (`it()` block).
>
> Issue #416 (deckrd): T-29 to T-31, and the additional cases T-33 to T-39.
> Implement T-29 before the pull request of the `feat-416` branch.
> Cases that read a document are static checks.
> They do not prove that the agent follows the text.

## Task Summary

| Test Target                                                | Scenarios | Cases | Status  |
| ---------------------------------------------------------- | --------- | ----- | ------- |
| T-29: CI workflow triggers (Issue #416, Phase 0 commit 1)  | 3         | 7     | pending |
| T-30: Task file references (Issue #416, Phase 2 commit 6)  | 3         | 18    | pending |
| T-31: `--force` description (Issue #416, Phase 3 commit 3) | 4         | 16    | pending |
| T-33: Additional cases for T-01 (#416 Phase 1 Commit 1)    | 10        | 20    | pending |
| T-34: Additional cases for T-05 (#416 Phase 1 Commit 5)    | 1         | 1     | pending |
| T-35: Additional cases for T-06 (#416 Phase 2 Commit 1)    | 7         | 9     | pending |
| T-36: Additional cases for T-07 (#416 Phase 2 Commit 2)    | 3         | 4     | pending |
| T-37: Additional cases for T-08 (#416 Phase 2 Commit 3)    | 1         | 1     | pending |
| T-38: Additional cases for T-11 (#416 Phase 3 Commit 1)    | 3         | 4     | pending |
| T-39: Additional cases for T-12 (#416 Phase 3 Commit 2)    | 3         | 3     | pending |

---

## T-29: CI workflow triggers (Issue #416, Phase 0 commit 1)

### [Normal] Normal Cases

#### T-29-01: Pull requests to the integration branch are checked

- [ ] **T-29-01-01**: The ShellSpec workflow covers the integration branch
  - Target: `.github/workflows/ci-test-shellspec.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

- [ ] **T-29-01-02**: The docs QA workflow covers the integration branch
  - Target: `.github/workflows/ci-docs-qa.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

- [ ] **T-29-01-03**: The workflows QA workflow covers the integration branch
  - Target: `.github/workflows/ci-workflows-qa.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

- [ ] **T-29-01-04**: The secret scan workflow covers the integration branch
  - Target: `.github/workflows/ci-scan-secrets.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

### [Error] Error Cases

#### T-29-02: Other triggers are not widened

- [ ] **T-29-02-01**: The integration branch is added to pull request triggers only
  - Target: the four CI workflow files
  - Scenario: Given all four workflow files, When the lines outside `pull_request.branches` are searched
  - Expected: Then none of them contains `feat-415`

### [Edge] Edge Cases

#### T-29-03: Existing branches and check accuracy

- [ ] **T-29-03-01**: Existing pull request branches are kept
  - Target: the four CI workflow files
  - Scenario: Given all four workflow files, When each `pull_request.branches` list is read
  - Expected: Then every list still contains `main`, `master`, and `releases`

- [ ] **T-29-03-02**: An entry under `push` does not satisfy the check
  - Target: the workflow branch check helper
  - Scenario: Given a fixture that lists `feat-415/**` only under `push.branches`, When the check runs
  - Expected: Then it reports the pull request entry as missing

---

## T-30: Task file references (Issue #416, Phase 2 commit 6)

Paths are under `skills/deckrd/` unless stated otherwise.

### [Normal] Normal Cases

#### T-30-01: Documents name the new task file form

- [ ] **T-30-01-01**: The plugin README names the new form
  - Target: `README.md`
  - Scenario: Given the plugin README, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-02**: The review skill names the new form
  - Target: `skills/deckrd-review/SKILL.md`
  - Scenario: Given the review skill, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-03**: The deckrd skill names the new form
  - Target: `skills/deckrd/SKILL.md`
  - Scenario: Given the deckrd skill, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-04**: The tasks command names the new form
  - Target: `skills/deckrd/references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-05**: The rev command names the new form
  - Target: `skills/deckrd/references/commands/rev.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-06**: The review command names the new form
  - Target: `skills/deckrd/references/commands/review.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-07**: The module command names the new form
  - Target: `skills/deckrd/references/commands/module.md`
  - Scenario: Given the command document, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-08**: The workflow reference names the new form
  - Target: `skills/deckrd/references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-09**: The session reference names the new form
  - Target: `skills/deckrd/references/session.md`
  - Scenario: Given the session reference, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-10**: The rev prompt names the new form
  - Target: `skills/deckrd/assets/prompts/rev.prompt.md`
  - Scenario: Given the prompt, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

- [ ] **T-30-01-11**: The checklist template names the new form
  - Target: `skills/deckrd/assets/templates/implementation-checklist.template.md`
  - Scenario: Given the template, When it is searched for the task file form
  - Expected: Then it contains `task-<xx>-<slug>.tasks.md`

### [Error] Error Cases

#### T-30-02: No reference treats the old file as current

- [ ] **T-30-02-01**: No legacy task file name remains in the plugin
  - Target: all files of `skills/deckrd/`
  - Scenario: Given the plugin files without tests, the rename, and the stop check, When they are searched for `tasks.md` as a task file name
  - Expected: Then there is no match

- [ ] **T-30-02-02**: The old search pattern is removed from the rev command
  - Target: `skills/deckrd/references/commands/rev.md`
  - Scenario: Given the command document, When it is searched for `tasks/tasks*.md`
  - Expected: Then there is no match

### [Edge] Edge Cases

#### T-30-03: The search separates legacy names from valid ones

- [ ] **T-30-03-01**: A link to the tasks command document is not reported
  - Target: the legacy reference check helper
  - Scenario: Given a fixture line with `references/commands/tasks.md`, When the check runs
  - Expected: Then it reports no match

- [ ] **T-30-03-02**: The new task file form is not reported
  - Target: the legacy reference check helper
  - Scenario: Given a fixture line with `task-01-sample.tasks.md`, When the check runs
  - Expected: Then it reports no match

- [ ] **T-30-03-03**: A bare legacy name is reported
  - Target: the legacy reference check helper
  - Scenario: Given a fixture line with `tasks/tasks.md`, When the check runs
  - Expected: Then it reports that line

- [ ] **T-30-03-04**: The rename description keeps the old name
  - Target: `skills/deckrd/references/commands/update.md`
  - Scenario: Given the update command document, When it is searched for `tasks.md`
  - Expected: Then the rename description still names it

- [ ] **T-30-03-05**: The stop check keeps the old name
  - Target: `skills/deckrd/scripts/check-tasks-md.sh`
  - Scenario: Given the entry script, When it is searched for `tasks.md`
  - Expected: Then it still names it

---

## T-31: `--force` description (Issue #416, Phase 3 commit 3)

Paths are under `skills/deckrd/skills/deckrd/`.

### [Normal] Normal Cases

#### T-31-01: The command document describes forced task addition

- [ ] **T-31-01-01**: New task files are described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section is read
  - Expected: Then it says that new tasks are written to new task files

- [ ] **T-31-01-02**: The superseded marker is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section is searched for the marker
  - Expected: Then it says that earlier deckrd tasks get `status: superseded`

- [ ] **T-31-01-03**: Preservation is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section is searched for deletion
  - Expected: Then it says that no task, task list, checklist, or task file is deleted

- [ ] **T-31-01-04**: The case without a task file is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section covers a module without a deckrd task file
  - Expected: Then it says that the files are created as without `--force`

- [ ] **T-31-01-05**: Request task files are described as unchanged
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section covers request task files
  - Expected: Then it says that they are not changed

- [ ] **T-31-01-06**: The progress record rule is described
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When its `--force` section covers the bdd-coder progress record
  - Expected: Then it says that the record is cleared when its parent task is superseded

#### T-31-02: The script describes forced task addition

- [ ] **T-31-02-01**: The usage text says that `--force` adds tasks
  - Target: `scripts/subcommands/generate-doc.sh` (`show_usage`)
  - Scenario: Given the script, When it runs with `--help`
  - Expected: Then the `--force` entry says that it adds tasks

- [ ] **T-31-02-02**: The header says that `--force` adds tasks
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header comment is read
  - Expected: Then it says that `--force` adds new tasks and keeps earlier ones

### [Error] Error Cases

#### T-31-03: No text promises an overwrite or a restart

- [ ] **T-31-03-01**: The command document has no overwrite claim
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for text that `--force` overwrites or regenerates tasks
  - Expected: Then there is no match

- [ ] **T-31-03-02**: The command document has no restart claim
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for text that bdd-coder starts over
  - Expected: Then there is no match

- [ ] **T-31-03-03**: The usage text has no overwrite claim
  - Target: `scripts/subcommands/generate-doc.sh` (`show_usage`)
  - Scenario: Given the script, When it runs with `--help`
  - Expected: Then the output does not say that `--force` overwrites a tasks file

- [ ] **T-31-03-04**: The header has no overwrite claim
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header is searched for a tasks overwrite with `--force`
  - Expected: Then there is no match

- [ ] **T-31-03-05**: The header has no unconditional progress reset claim
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header is searched for a progress reset after `--force`
  - Expected: Then no line says that all bdd-coder progress is cleared

### [Edge] Edge Cases

#### T-31-04: Unrelated behavior and text are kept

- [ ] **T-31-04-01**: Help with `--force` changes no file
  - Target: `scripts/subcommands/generate-doc.sh` (`main`)
  - Scenario: Given a sandbox module with a task file, When the script runs with `--force --help`
  - Expected: Then it exits 0 and every sandbox file is unchanged

- [ ] **T-31-04-02**: The `rev` limit stays in the header
  - Target: `scripts/subcommands/generate-doc.sh` (header comment)
  - Scenario: Given the script file, When its header text about `rev` is read
  - Expected: Then it still says that `--force` does not override the existing-document stop

- [ ] **T-31-04-03**: The agent is still told not to add `--force`
  - Target: `references/commands/tasks.md`
  - Scenario: Given the command document, When it is searched for the rule about adding `--force`
  - Expected: Then it says to add `--force` only when the user gave it

---

## T-33: Additional cases for T-01 (Issue #416, Phase 1 Commit 1)

### [Normal] Normal Cases

#### T-33-01: Seed a missing index from several files

- [ ] **T-33-01-01**: Seed `task-file` from the highest of several files
  - Target: `get_reserved_id`
  - Scenario: Given no `task-file` index and the files `task-02-a.tasks.md` and `task-05-b.tasks.md`, When a number is requested for `task-file`
  - Expected: Then stdout is `06`
- [ ] **T-33-01-02**: Seed `n-id` from the highest of several lists
  - Target: `get_reserved_id`
  - Scenario: Given no `n-id` index and the lists `N-004-a.tasklist.md` and `N-012-b.tasklist.md`, When a number is requested for `n-id`
  - Expected: Then stdout is `013`

#### T-33-02: Hold exclusive access until the update ends

- [ ] **T-33-02-01**: Keep the lock while the index is replaced
  - Target: `get_reserved_id`
  - Scenario: Given an `mv` wrapper that records the lock file state, When a number is requested from a valid index
  - Expected: Then the lock file exists at the time of the index replacement

#### T-33-03: Run the bdd-coder copy

- [ ] **T-33-03-01**: Behave the same from the bdd-coder copy
  - Target: bdd-coder copy of `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7`, When the bdd-coder copy is sourced and a number is requested
  - Expected: Then stdout is `007` and the status is 0

### [Error] Error Cases

#### T-33-04: Reject further invalid arguments

- [ ] **T-33-04-01**: Reject a module name without a namespace
  - Target: `get_reserved_id`
  - Scenario: Given a bare module name, When a number is requested
  - Expected: Then the status is 1 with an error message
- [ ] **T-33-04-02**: Create no directory on an unknown kind
  - Target: `get_reserved_id`
  - Scenario: Given an existing module without `tasks/` and `temp/`, When a number is requested for the kind `x-id`
  - Expected: Then neither directory is created

#### T-33-05: Reject further broken index content

- [ ] **T-33-05-01**: Reject a leading space
  - Target: `get_reserved_id`
  - Scenario: Given an index holding a space followed by `7`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged
- [ ] **T-33-05-02**: Reject a trailing space
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` followed by a space, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged
- [ ] **T-33-05-03**: Reject a plus sign
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `+7`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged
- [ ] **T-33-05-04**: Reject a negative number
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `-7`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged
- [ ] **T-33-05-05**: Reject a second line with a number
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7`, one LF, and `8`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged

#### T-33-06: Stop on a stale `task-file` index

- [ ] **T-33-06-01**: Fail without issuing a number
  - Target: `get_reserved_id`
  - Scenario: Given a `task-file` index holding `3` and a file `task-07-a.tasks.md`, When a number is requested
  - Expected: Then the status is 2 and stdout holds no number
- [ ] **T-33-06-02**: Correct the stale index
  - Target: `get_reserved_id`
  - Scenario: Given a `task-file` index holding `3` and a file `task-07-a.tasks.md`, When a number is requested
  - Expected: Then the index holds `8`

#### T-33-07: Fail to write a new index

- [ ] **T-33-07-01**: Issue no number when the seeded index cannot be written
  - Target: `get_reserved_id`
  - Scenario: Given no index file and an `mv` that fails, When a number is requested
  - Expected: Then the status is 2 and no number is output
- [ ] **T-33-07-02**: Fail index creation when the index cannot be written
  - Target: `create_index_files`
  - Scenario: Given no index file and an `mv` that fails, When index creation is requested
  - Expected: Then the status is 2 and stderr names the path

#### T-33-08: Release exclusive access after a failed call

- [ ] **T-33-08-01**: Release the lock after a stale index
  - Target: `get_reserved_id`
  - Scenario: Given a stale index, When the call fails
  - Expected: Then no lock file remains in `temp/`
- [ ] **T-33-08-02**: Release the lock after broken content
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `abc`, When the call fails
  - Expected: Then no lock file remains in `temp/`
- [ ] **T-33-08-03**: Release the lock after a write failure
  - Target: `get_reserved_id`
  - Scenario: Given an index replacement that fails at `mv`, When the call fails
  - Expected: Then no lock file remains in `temp/`

#### T-33-09: Wait with the default limit

- [ ] **T-33-09-01**: Request no more than 180 seconds of waiting
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file, no wait override, and a `sleep` stub that adds up its arguments, When a number is requested
  - Expected: Then the status is 2 and the total is greater than 0 and at most 180 seconds

### [Edge] Edge Cases

#### T-33-10: Seed from a number with a leading zero

- [ ] **T-33-10-01**: Read a `task-file` number `08` as decimal
  - Target: `get_reserved_id`
  - Scenario: Given no `task-file` index and a file `task-08-a.tasks.md`, When a number is requested
  - Expected: Then stdout is `09`

---

## T-34: Additional cases for T-05 (Issue #416, Phase 1 Commit 5)

### [Error] Error Cases

#### T-34-01: Create a missing index against a leftover lock

- [ ] **T-34-01-01**: Write no index without exclusive access
  - Target: `module.sh`
  - Scenario: Given a module without index files, a leftover lock file, and a shortened wait limit, When `module.sh --force` runs
  - Expected: Then no index file is created

---

## T-35: Additional cases for T-06 (Issue #416, Phase 2 Commit 1)

### [Normal] Normal Cases

#### T-35-01: Record several files

- [ ] **T-35-01-01**: Record every new file name
  - Target: `finalize-tasks.sh`
  - Scenario: Given two checked outputs, When they are finalized
  - Expected: Then `documents.tasks` lists both new file names

#### T-35-02: Replace provisional numbers outside the task list

- [ ] **T-35-02-01**: Replace numbers in the Coverage Check
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and a Coverage Check row naming a defined `T-01-01-01`, When the output is finalized
  - Expected: Then the row names `T-06-01-01`
- [ ] **T-35-02-02**: Replace both ends of an ID range
  - Target: `finalize-tasks.sh`
  - Scenario: Given a T-xx index of 6 and the text `T-01-01-01 to T-01-01-03` for defined Cases, When the output is finalized
  - Expected: Then the text is `T-06-01-01 to T-06-01-03`

#### T-35-03: The command calls `finalize-tasks.sh`

- [ ] **T-35-03-01**: Call `finalize-tasks.sh` after the generation
  - Target: `references/commands/tasks.md`
  - Scenario: Given the updated command file, When its steps are read
  - Expected: Then a step after the generation calls `finalize-tasks.sh`

### [Error] Error Cases

#### T-35-04: One of two outputs fails a check

- [ ] **T-35-04-01**: Write neither file
  - Target: `finalize-tasks.sh`
  - Scenario: Given two outputs where only the second fails a check, When they are finalized
  - Expected: Then `tasks/` holds no new task file
- [ ] **T-35-04-02**: Take no number for the passing file
  - Target: `finalize-tasks.sh`
  - Scenario: Given two outputs where only the second fails a check, When they are finalized
  - Expected: Then `tasks.index` and `tasks.t-id.index` keep their values

### [Edge] Edge Cases

#### T-35-05: Only a request task file exists

- [ ] **T-35-05-01**: Do not stop without `--force`
  - Target: `generate-doc.sh`
  - Scenario: Given only a task file with `source: natural-language`, When `/deckrd tasks` runs without `--force`
  - Expected: Then it does not stop and writes a temporary output

#### T-35-06: A deckrd task file with a later file number

- [ ] **T-35-06-01**: Find the file by its `source` value
  - Target: `generate-doc.sh`
  - Scenario: Given only `task-07-bar.tasks.md` with `source: deckrd`, When `/deckrd tasks` runs without `--force`
  - Expected: Then it fails and every file is unchanged

#### T-35-07: A name with underscores

- [ ] **T-35-07-01**: Build a kebab-case slug
  - Target: `make_slug`
  - Scenario: Given the unit name `my_new_feature_for_task_lists`, When `make_slug` runs
  - Expected: Then it is `my-new-feature-for`

---

## T-36: Additional cases for T-07 (Issue #416, Phase 2 Commit 2)

### [Normal] Normal Cases

#### T-36-01: Reverse engineer two units

- [ ] **T-36-01-01**: Write one file per unit
  - Target: `finalize-tasks.sh`
  - Scenario: Given reverse engineered outputs for two units, When they are finalized
  - Expected: Then two deckrd task files are written
- [ ] **T-36-01-02**: Record the file names
  - Target: `finalize-tasks.sh`
  - Scenario: Given reverse engineered outputs for two units, When finalizing completes
  - Expected: Then `documents.tasks` lists both new file names

#### T-36-02: The command calls `finalize-tasks.sh`

- [ ] **T-36-02-01**: Use the same `finalize-tasks.sh` as `/deckrd tasks`
  - Target: `references/commands/rev.md`
  - Scenario: Given the updated command file, When its `rev --to tasks` steps are read
  - Expected: Then they call `finalize-tasks.sh` that `tasks.md` calls

### [Edge] Edge Cases

#### T-36-03: More cases than one file holds

- [ ] **T-36-03-01**: Keep each file within 100 cases
  - Target: `skills/deckrd/assets/prompts/rev.prompt.md`
  - Scenario: Given targets that total more than 100 cases, When the reverse engineering prompt is read
  - Expected: Then it limits each file to at most 100 cases

---

## T-37: Additional cases for T-08 (Issue #416, Phase 2 Commit 3)

### [Edge] Edge Cases

#### T-37-01: An old list exists under the temporary directory

- [ ] **T-37-01-01**: Leave the old list unchanged
  - Target: `finalize-tasks.sh`
  - Scenario: Given a list under `<temp_dir>/tasklist/<ns>/<module>/`, When an output is finalized
  - Expected: Then the list is unchanged

---

## T-38: Additional cases for T-11 (Issue #416, Phase 3 Commit 1)

### [Normal] Normal Cases

#### T-38-01: Add two units with `--force`

- [ ] **T-38-01-01**: Write one new file per unit
  - Target: `finalize-tasks.sh`
  - Scenario: Given one deckrd task file and new tasks in two units, When `--force` runs
  - Expected: Then two new deckrd task files are written
- [ ] **T-38-01-02**: Leave the new tasks unmarked
  - Target: `finalize-tasks.sh`
  - Scenario: Given one deckrd task file and new tasks in two units, When `--force` runs
  - Expected: Then no task in the new files has `status: superseded`

### [Error] Error Cases

#### T-38-02: Marking fails after the first earlier file

- [ ] **T-38-02-01**: Restore the file already marked
  - Target: `finalize-tasks.sh`
  - Scenario: Given two earlier deckrd task files and a write that fails on the second, When `--force` runs
  - Expected: Then the first file is identical to its earlier content

### [Edge] Edge Cases

#### T-38-03: An old list exists under the temporary directory

- [ ] **T-38-03-01**: Keep the old list on `--force`
  - Target: `finalize-tasks.sh`
  - Scenario: Given a list under `<temp_dir>/tasklist/<ns>/<module>/`, When an output is finalized with `--force`
  - Expected: Then the list exists with unchanged content

---

## T-39: Additional cases for T-12 (Issue #416, Phase 3 Commit 2)

### [Normal] Normal Cases

#### T-39-01: The command runs the record step

- [ ] **T-39-01-01**: Clear a superseded record through the command
  - Target: `finalize-tasks.sh`
  - Scenario: Given a record whose list items have a parent in the deckrd task file, When `finalize-tasks.sh --force` completes
  - Expected: Then the `bdd_coder` progress record is cleared

### [Error] Error Cases

#### T-39-02: The record holds no task list

- [ ] **T-39-02-01**: Keep the record and warn
  - Target: `clear_superseded_record`
  - Scenario: Given a record with `tasklist` set to `null`, When `--force` completes
  - Expected: Then the record is kept and a warning is shown

### [Edge] Edge Cases

#### T-39-03: Another module has the same `T-xx`

- [ ] **T-39-03-01**: Keep a record that points to another module
  - Target: `clear_superseded_record`
  - Scenario: Given a record for `T-01` of another module, When `--force` supersedes `T-01` of the target module
  - Expected: Then the record is unchanged

---

## Coverage Check

| Source                                                            | Task ID(s)                                       |
| ----------------------------------------------------------------- | ------------------------------------------------ |
| Plan 416 Phase 0 commit 1, DR-45 (CI triggers)                    | T-29-01-01 to T-29-03-02                         |
| Plan 416 Phase 2 commit 6, DR-29 and DR-47 (task file references) | T-30-01-01 to T-30-03-05                         |
| Plan 416 Phase 3 commit 3 (`--force` description)                 | T-31-01-01 to T-31-04-03                         |
| Numbering R-011, DR-50, DR-58                                     | T-31-01-01, T-31-01-02, T-31-01-05               |
| Numbering R-012                                                   | T-31-01-03                                       |
| Numbering R-027, DR-59                                            | T-31-01-04                                       |
| Numbering R-017, DR-43                                            | T-31-01-06, T-31-03-05                           |
| NUM R-001, 3.1 module form                                        | T-33-04-01, T-33-04-02                           |
| NUM R-003                                                         | T-33-02-01, T-33-08-01 to T-33-08-03, T-34-01-01 |
| NUM R-004, DR-56                                                  | T-33-09-01, T-34-01-01                           |
| NUM R-005                                                         | T-33-01-01, T-33-01-02, T-33-10-01               |
| NUM R-006                                                         | T-33-05-01 to T-33-05-05                         |
| NUM R-009, DR-44, DR-47                                           | T-35-05-01, T-35-06-01                           |
| NUM R-011, DR-58                                                  | T-38-01-01, T-38-01-02                           |
| NUM R-012, REQ-F-010                                              | T-37-01-01, T-38-03-01                           |
| NUM R-014                                                         | T-33-06-01, T-33-06-02                           |
| NUM R-015                                                         | T-33-07-01, T-33-07-02                           |
| NUM R-016                                                         | T-38-02-01                                       |
| NUM R-017, DR-43                                                  | T-39-01-01, T-39-02-01, T-39-03-01               |
| NUM R-018, REQ-F-036                                              | T-35-01-01, T-36-01-01, T-36-01-02, T-36-03-01   |
| NUM R-021, REQ-F-037, DR-58                                       | T-35-02-01, T-35-02-02, T-35-04-01, T-35-04-02   |
| NUM 3.2 same behavior per plugin                                  | T-33-03-01                                       |
| REQ-C-006, AC-038, DR-57                                          | T-35-07-01                                       |
| Plan 416 Phase 2 Commits 1 and 2 (script calls)                   | T-35-03-01, T-36-02-01                           |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result          |
| ----------- | ------ | ----- | ---- | --------------- |
| T-29        | 4      | 1     | 2    | [OK]            |
| T-30        | 11     | 2     | 5    | [OK]            |
| T-31        | 8      | 5     | 3    | [OK]            |
| T-33        | 4      | 15    | 1    | [OK]            |
| T-34        | 0      | 1     | 0    | additional only |
| T-35        | 4      | 2     | 3    | [OK]            |
| T-36        | 3      | 0     | 1    | additional only |
| T-37        | 0      | 0     | 1    | additional only |
| T-38        | 2      | 1     | 1    | [OK]            |
| T-39        | 1      | 1     | 1    | [OK]            |

---

<!--
Task ID Format: T-<TestTarget>-<Scenario>-<Case>
- TestTarget: 2-digit (01, 02, ...)
- Scenario: 2-digit (01, 02, ...)
- Case: 2-digit (01, 02, ...)

Example: T-01-02-03 = TestTarget 01, Scenario 02, Case 03
-->
