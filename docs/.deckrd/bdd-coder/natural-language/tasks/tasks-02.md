---
title: "Implementation Tasks: #416 Phase 1, wrapper, ignore rules, and module setup"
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
> Issue #416, Phase 1: wrapper, ignore rules, and module setup. Plan: `implementation-416-deckrd.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                   | Scenarios | Cases | Status  |
| ------------------------------------------------------------- | --------- | ----- | ------- |
| T-03: `get-reserved-id.sh` (#416, Phase 1, Commit 2)          | 6         | 9     | pending |
| T-04: root `.gitignore` (#416, Phase 1, Commit 3)             | 4         | 7     | pending |
| T-05: `module.lib.sh` (#416, Phase 1, Commit 4)               | 11        | 15    | pending |
| T-06: `/deckrd module`, `module.sh` (#416, Phase 1, Commit 5) | 9         | 18    | pending |

---

## T-03: `get-reserved-id.sh` (#416, Phase 1, Commit 2)

> Commit: `feat(deckrd/scripts): add get-reserved-id.sh wrapper`

### [Normal] Normal Cases

#### T-03-01: Run the wrapper with valid arguments

- [ ] **T-03-01-01**: Pass the issued number through
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When the wrapper runs for `n-id`
  - Expected: Then stdout is exactly `007` and the exit status is 0

- [ ] **T-03-01-02**: Resolve the docs directory
  - Target: `get-reserved-id.sh`
  - Scenario: Given `DECKRD_DOCS_DIR` pointing to a sandbox module, When the wrapper runs
  - Expected: Then the index under that directory advances

### [Error] Error Cases

#### T-03-02: Run the wrapper with an invalid argument

- [ ] **T-03-02-01**: Return status 1 unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given an unknown kind, When the wrapper runs
  - Expected: Then the exit status is 1

- [ ] **T-03-02-02**: Pass the error message through
  - Target: `get-reserved-id.sh`
  - Scenario: Given a module that does not exist, When the wrapper runs
  - Expected: Then stderr holds the library's error message

#### T-03-03: Run the wrapper on a broken index

- [ ] **T-03-03-01**: Return status 2 unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `abc`, When the wrapper runs
  - Expected: Then the exit status is 2

#### T-03-04: Run the wrapper against a leftover lock

- [ ] **T-03-04-01**: Stop after the bounded wait
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait limit, When the wrapper runs
  - Expected: Then the exit status is 2

### [Edge] Edge Cases

#### T-03-05: Run two calls at the same time

- [ ] **T-03-05-01**: Give each call a different number
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When two wrapper processes run concurrently
  - Expected: Then one call outputs `007` and the other outputs `008`

- [ ] **T-03-05-02**: Count both calls in the index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When two wrapper processes run concurrently
  - Expected: Then the index holds `9`

#### T-03-06: Run the wrapper without arguments

- [ ] **T-03-06-01**: Fail as an argument error
  - Target: `get-reserved-id.sh`
  - Scenario: Given an empty argument list, When the wrapper runs
  - Expected: Then the exit status is 1

---

## T-04: root `.gitignore` (#416, Phase 1, Commit 3)

> Commit: `chore(gitignore): track docs index files`

### [Normal] Normal Cases

#### T-04-01: Check ignore rules for index files of a module

- [ ] **T-04-01-01**: Track the task-file index
  - Target: `.gitignore`
  - Scenario: Given the path of a module's `tasks/tasks.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1

- [ ] **T-04-01-02**: Track the task-id index
  - Target: `.gitignore`
  - Scenario: Given the path of a module's `tasks/tasks.t-id.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1

- [ ] **T-04-01-03**: Track the n-id index
  - Target: `.gitignore`
  - Scenario: Given the path of a module's `tasks/tasks.n-tasklist.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1

### [Error] Error Cases

#### T-04-02: Check an index file outside the docs tree

- [ ] **T-04-02-01**: Do not widen the exception beyond docs
  - Target: `.gitignore`
  - Scenario: Given the path `sample.index` at the repository root, When `git check-ignore --no-index` runs
  - Expected: Then the path is still ignored, with status 0

#### T-04-03: Check files in a module temporary area

- [ ] **T-04-03-01**: Keep the lock file ignored
  - Target: `.gitignore`
  - Scenario: Given a lock file path in a module's `temp/`, When `git check-ignore --no-index` runs
  - Expected: Then the path is ignored, with status 0

- [ ] **T-04-03-02**: Keep an index file in `temp/` ignored
  - Target: `.gitignore`
  - Scenario: Given an `.index` path in a module's `temp/`, When `git check-ignore --no-index` runs
  - Expected: Then the path is ignored, with status 0

### [Edge] Edge Cases

#### T-04-04: Check an index file of a natural-language module

- [ ] **T-04-04-01**: Track an index under `naturallanguage`
  - Target: `.gitignore`
  - Scenario: Given `docs/.deckrd/naturallanguage/sample/tasks/tasks.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1

---

## T-05: `module.lib.sh` (#416, Phase 1, Commit 4)

> Commit: `refactor(deckrd/libs): extract module.lib.sh`
>
> Every function of `module.sh` moves to the library, except four (DR-62).
>
> `init_vars`, `show_usage`, `resolve_prog`, and `main` stay in `module.sh`.
>
> Behavior must not change in this commit.

### [Normal] Normal Cases

#### T-05-01: Load the extracted library

- [ ] **T-05-01-01**: Source without side effects
  - Target: `module.lib.sh`
  - Scenario: Given an empty sandbox, When the library is sourced
  - Expected: Then no file or directory is created

- [ ] **T-05-01-02**: Keep both library copies identical
  - Target: `module.lib.sh`
  - Scenario: Given the deckrd and bdd-coder `scripts/libs` directories, When the shared-copies spec compares them
  - Expected: Then `module.lib.sh` is identical in both

#### T-05-02: Create a module through the library

- [ ] **T-05-02-01**: Create the existing five directories
  - Target: `create_module_dirs`
  - Scenario: Given a new module path, When its directories are created
  - Expected: Then `requirements`, `specifications`, `implementation`, `tasks`, and `workspaces` exist

- [ ] **T-05-02-02**: Declare the test scope
  - Target: `create_module_meta`
  - Scenario: Given a new module and the scope `NL`, When the module declaration is created
  - Expected: Then `workspaces/module/module.md` holds `test_scope: NL`

- [ ] **T-05-02-03**: Register the module as active
  - Target: `update_session`
  - Scenario: Given a new module path, When the session is updated
  - Expected: Then `.active` is that path

#### T-05-03: Switch the active module

- [ ] **T-05-03-01**: Keep every module entry
  - Target: `switch_session`
  - Scenario: Given a session with two registered modules, When the active module is switched
  - Expected: Then `.modules` is unchanged

#### T-05-04: Derive a test scope

- [ ] **T-05-04-01**: Use word initials
  - Target: `derive_test_scope`
  - Scenario: Given the name `natural-language`, When the scope is derived
  - Expected: Then stdout is `NL`

- [ ] **T-05-04-02**: Use the first 3 characters of one word
  - Target: `derive_test_scope`
  - Scenario: Given the name `module`, When the scope is derived
  - Expected: Then stdout is `MOD`

#### T-05-05: Load with the bootstrap library alone

- [ ] **T-05-05-01**: Create a module with only the bootstrap library loaded
  - Target: `module.lib.sh`
  - Scenario: Given a shell that sourced only `bootstrap.lib.sh`, When the library is sourced and creates a module
  - Expected: Then the module directories exist

### [Error] Error Cases

#### T-05-06: Reject an invalid module path

- [ ] **T-05-06-01**: Keep rejecting invalid characters
  - Target: `validate_and_normalize`
  - Scenario: Given the path `ns/My Feature`, When it is validated
  - Expected: Then the status is 1 with no normalization

#### T-05-07: Reject a colliding test scope

- [ ] **T-05-07-01**: Keep failing without a numeric suffix
  - Target: `resolve_test_scope`
  - Scenario: Given a scope already declared by another module, When the scope is resolved
  - Expected: Then the status is 1

#### T-05-08: Create over an existing module

- [ ] **T-05-08-01**: Refuse without force
  - Target: `create_module_dirs`
  - Scenario: Given an existing module directory, When creation runs with force `false`
  - Expected: Then the status is 1

#### T-05-09: Switch to an unregistered module

- [ ] **T-05-09-01**: Fail without a session entry
  - Target: `switch_session`
  - Scenario: Given a module with no session entry, When a switch is requested
  - Expected: Then the status is 1

### [Edge] Edge Cases

#### T-05-10: Derive a scope from a one-character name

- [ ] **T-05-10-01**: Reject a too short scope
  - Target: `derive_test_scope`
  - Scenario: Given the name `a`, When the scope is derived
  - Expected: Then the status is 1

#### T-05-11: Re-create a module with an existing declaration

- [ ] **T-05-11-01**: Keep the existing declaration on forced creation
  - Target: `create_module_meta`
  - Scenario: Given an existing `module.md` and no explicit scope, When the declaration step runs again
  - Expected: Then `module.md` is unchanged

---

## T-06: `/deckrd module`, `module.sh` (#416, Phase 1, Commit 5)

> Commit: `feat(deckrd/module): create index files and temp directory`

### [Normal] Normal Cases

#### T-06-01: Create a new module

- [ ] **T-06-01-01**: Create the temporary area
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `temp/` exists

- [ ] **T-06-01-02**: Create the task-file index
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `tasks/tasks.index` holds `1`

- [ ] **T-06-01-03**: Create the task-id index
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `tasks/tasks.t-id.index` holds `1`

- [ ] **T-06-01-04**: Create the n-id index
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `tasks/tasks.n-tasklist.index` holds `1`

- [ ] **T-06-01-05**: Issue no number at creation
  - Target: `module.sh`
  - Scenario: Given a newly created module, When the first `n-id` number is requested
  - Expected: Then stdout is `001`

#### T-06-02: Re-initialize a module that has index values

- [ ] **T-06-02-01**: Keep the task-file value
  - Target: `module.sh`
  - Scenario: Given `tasks.index` holding `5`, When `module.sh --force` runs
  - Expected: Then the file holds `5`

- [ ] **T-06-02-02**: Keep the task-id value
  - Target: `module.sh`
  - Scenario: Given `tasks.t-id.index` holding `5`, When `module.sh --force` runs
  - Expected: Then the file holds `5`

- [ ] **T-06-02-03**: Keep the n-id value
  - Target: `module.sh`
  - Scenario: Given `tasks.n-tasklist.index` holding `5`, When `module.sh --force` runs
  - Expected: Then the file holds `5`

#### T-06-03: Re-initialize a module that lacks an index

- [ ] **T-06-03-01**: Seed the missing index from existing tasks
  - Target: `module.sh`
  - Scenario: Given tasks up to `T-05` and no `task-id` index, When `module.sh --force` runs
  - Expected: Then `tasks/tasks.t-id.index` holds `6`

### [Error] Error Cases

#### T-06-04: Fail to create an index file

- [ ] **T-06-04-01**: Report the failure
  - Target: `module.sh`
  - Scenario: Given a directory at the `tasks/tasks.index` path, When `module.sh --force` runs
  - Expected: Then the exit status is 1 and stderr names the path

- [ ] **T-06-04-02**: Register nothing after an index failure
  - Target: `module.sh`
  - Scenario: Given an unregistered module and a directory at the `tasks/tasks.index` path, When `module.sh --force` runs
  - Expected: Then the exit status is 1 and `session.json` has no entry for the module

#### T-06-05: Create against a leftover lock

- [ ] **T-06-05-01**: Stop instead of writing without the lock
  - Target: `module.sh`
  - Scenario: Given a leftover lock file and a shortened wait limit, When `module.sh --force` runs
  - Expected: Then the exit status is 1

#### T-06-06: Reject a module before creation

- [ ] **T-06-06-01**: Leave no temporary area or index behind
  - Target: `module.sh`
  - Scenario: Given a new module whose test scope collides, When `module.sh` runs
  - Expected: Then the module directory does not exist

#### T-06-07: Create a missing index against a leftover lock

- [ ] **T-06-07-01**: Write no index without exclusive access
  - Target: `module.sh`
  - Scenario: Given a module without index files, a leftover lock file, and a shortened wait limit, When `module.sh --force` runs
  - Expected: Then no index file is created

### [Edge] Edge Cases

#### T-06-08: Switch to an existing module

- [ ] **T-06-08-01**: Create no index on a switch
  - Target: `module.sh`
  - Scenario: Given a registered module without index files, When `module.sh` switches to it
  - Expected: Then no index file is created

#### T-06-09: Re-initialize a module with a broken index

- [ ] **T-06-09-01**: Do not reset the broken value
  - Target: `module.sh`
  - Scenario: Given `tasks.index` holding `008`, When `module.sh --force` runs
  - Expected: Then the file still holds `008`

- [ ] **T-06-09-02**: Keep a stale value unchanged
  - Target: `module.sh`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007`, When `module.sh --force` runs
  - Expected: Then the index holds `3`

- [ ] **T-06-09-03**: Succeed with a broken index
  - Target: `module.sh`
  - Scenario: Given `tasks.index` holding `008`, When `module.sh --force` runs
  - Expected: Then the exit status is 0

---

## Manual Checks

These checks are run by hand and are not `it()` cases (DR-66).

- M-01 keeps the `module.sh` behavior.
  Run the existing module specs after the extraction.
  All pass without changed expectations.

---

## Coverage Check

| Source                                 | Task IDs                                           |
| -------------------------------------- | -------------------------------------------------- |
| NUM R-001                              | T-03-02-01                                         |
| NUM R-003                              | T-03-05-01, T-06-07-01                             |
| NUM R-004                              | T-03-04-01                                         |
| NUM R-005                              | T-06-03-01                                         |
| NUM R-013                              | T-06-01-01 to T-06-02-03                           |
| NUM R-015                              | T-06-04-01                                         |
| NUM R-029                              | T-06-04-01 to T-06-05-01                           |
| NUM 3.2 command entry point            | T-03-01-01, T-03-02-01 to T-03-03-01               |
| NUM 3.2 tracking (REQ-C-004)           | T-04-01-01 to T-04-01-03, T-04-04-01               |
| NUM 3.2 same behavior per plugin       | T-05-01-02                                         |
| NUM 3.2 scripted changes               | T-03-01-01, T-06-01-02                             |
| Edge Case: two concurrent calls        | T-03-05-01, T-03-05-02                             |
| Edge Case: leftover exclusive access   | T-03-04-01                                         |
| DD-01 (promoted to DR-04)              | T-06-01-02 to T-06-01-04                           |
| DD-03 (promoted to DR-10)              | T-03-01-01                                         |
| DR-04                                  | T-04-01-01, T-06-01-02                             |
| DR-10                                  | T-03-01-01, T-03-02-01, T-03-03-01                 |
| DR-46                                  | T-03-01-01, T-06-01-01                             |
| DR-51                                  | T-06-01-05                                         |
| Plan P1C4: behavior unchanged          | T-05-01-01 to T-05-04-02, T-05-06-01 to T-05-11-01 |
| DR-62 index creation, seeding, library | T-05-05-01                                         |
| DR-62 module creation                  | T-06-04-02, T-06-09-03                             |
| DR-66 ignore checks                    | T-04-01-01 to T-04-04-01                           |
| NUM R-004, DR-56                       | T-06-07-01                                         |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-03        | 2      | 4     | 3    | [OK]   |
| T-04        | 3      | 3     | 1    | [OK]   |
| T-05        | 9      | 4     | 2    | [OK]   |
| T-06        | 9      | 5     | 4    | [OK]   |
