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
> Part 1 of 7: `implementation-416-deckrd.md` (Issue #416), Phase 1, Commits 1 to 5.

---

## Task Summary

| Test Target                                                 | Scenarios | Cases | Status  |
| ----------------------------------------------------------- | --------- | ----- | ------- |
| T-01: `get_reserved_id` (#416 Phase 1 Commit 1)             | 17        | 61    | pending |
| T-02: `get-reserved-id.sh` (#416 Phase 1 Commit 2)          | 6         | 9     | pending |
| T-03: root `.gitignore` (#416 Phase 1 Commit 3)             | 4         | 7     | pending |
| T-04: `module.lib.sh` (#416 Phase 1 Commit 4)               | 11        | 15    | pending |
| T-05: `/deckrd module`, `module.sh` (#416 Phase 1 Commit 5) | 8         | 17    | pending |

---

## T-01: `get_reserved_id` (Issue #416, Phase 1 Commit 1)

> Library `reserved-id.lib.sh`. `create_index_files` creates an index without issuing a number (DR-51, DR-60).

### [Normal] Normal Cases

#### T-01-01: Issue a number from a valid index

- [ ] **T-01-01-01**: Return the padded N-xx number
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7`, When a number is requested for `n-id`
  - Expected: Then stdout is `007` and the status is 0
- [ ] **T-01-01-02**: Advance the index by one
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7`, When a number is requested for `n-id`
  - Expected: Then `tasks/tasks.n-tasklist.index` holds `8` without padding
- [ ] **T-01-01-03**: Pad a task-file number to 2 digits
  - Target: `get_reserved_id`
  - Scenario: Given a `task-file` index holding `3`, When a number is requested for `task-file`
  - Expected: Then stdout is `03`
- [ ] **T-01-01-04**: Pad a task-id number to 2 digits
  - Target: `get_reserved_id`
  - Scenario: Given a `task-id` index holding `4`, When a number is requested for `task-id`
  - Expected: Then stdout is `04`
- [ ] **T-01-01-05**: Never repeat a number on consecutive calls
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7` and no record written after the first call, When a second number is requested
  - Expected: Then stdout is `008`
- [ ] **T-01-01-06**: Keep the indexes of other kinds unchanged
  - Target: `get_reserved_id`
  - Scenario: Given all three index files, When a number is requested for `task-id`
  - Expected: Then the `task-file` and `n-id` indexes keep their values
- [ ] **T-01-01-07**: Keep the indexes of other modules unchanged
  - Target: `get_reserved_id`
  - Scenario: Given two modules with index files, When a number is requested in the first module
  - Expected: Then every index of the second module keeps its value
- [ ] **T-01-01-08**: Write no reservation record
  - Target: `get_reserved_id`
  - Scenario: Given a valid `n-id` index, When a number is requested
  - Expected: Then no `id-reservations` entry is created

#### T-01-02: Seed a missing index from existing numbers

- [ ] **T-01-02-01**: Seed `task-file` from task file names
  - Target: `get_reserved_id`
  - Scenario: Given no `task-file` index and a file `task-04-a.tasks.md`, When a number is requested for `task-file`
  - Expected: Then stdout is `05`
- [ ] **T-01-02-02**: Seed `task-id` from tasks in task files
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and task files holding tasks up to `T-05`, When a number is requested for `task-id`
  - Expected: Then stdout is `06`
- [ ] **T-01-02-03**: Count tasks across all task files
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and a highest task `T-09` in the first of two task files, When a number is requested for `task-id`
  - Expected: Then stdout is `10`
- [ ] **T-01-02-04**: Count tasks in a remaining `tasks.md`
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and a `tasks.md` holding tasks up to `T-07`, When a number is requested for `task-id`
  - Expected: Then stdout is `08`
- [ ] **T-01-02-05**: Seed `n-id` from basic task list file names
  - Target: `get_reserved_id`
  - Scenario: Given no `n-id` index and a list `N-009-a.tasklist.md`, When a number is requested for `n-id`
  - Expected: Then stdout is `010`, with the zero-padded number read as decimal
- [ ] **T-01-02-06**: Start at 1 when no number exists
  - Target: `get_reserved_id`
  - Scenario: Given no `n-id` index and no basic task list, When a number is requested for `n-id`
  - Expected: Then stdout is `001`
- [ ] **T-01-02-07**: Store the value after the seeded number
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and tasks up to `T-05`, When a number is requested for `task-id`
  - Expected: Then the index holds `7`

- [ ] **T-01-02-08**: Ignore a `T-xx` in an `Origin:` line
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index, tasks up to `T-05`, and an `Origin: T-40` line, When a number is requested for `task-id`
  - Expected: Then stdout is `06`

- [ ] **T-01-02-09**: Count a checked Case line
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and only the checked Case `T-12-01-01`, When a number is requested for `task-id`
  - Expected: Then stdout is `13`

#### T-01-03: Prepare missing module directories

- [ ] **T-01-03-01**: Create a missing `tasks/` directory
  - Target: `get_reserved_id`
  - Scenario: Given a module without `tasks/`, When a number is requested
  - Expected: Then `tasks/` exists
- [ ] **T-01-03-02**: Create a missing `temp/` directory
  - Target: `get_reserved_id`
  - Scenario: Given a module without `temp/`, When a number is requested
  - Expected: Then `temp/` exists

#### T-01-04: Take exclusive access

- [ ] **T-01-04-01**: Wait for a lock that is released within the limit
  - Target: `get_reserved_id`
  - Scenario: Given a held lock that is released within the wait limit, When a number is requested
  - Expected: Then the call succeeds with status 0
- [ ] **T-01-04-02**: Lock before seeding a missing index
  - Target: `get_reserved_id`
  - Scenario: Given a held lock and no index file, When a number is requested with a shortened wait limit
  - Expected: Then no index file is created
- [ ] **T-01-04-03**: Release the lock after success
  - Target: `get_reserved_id`
  - Scenario: Given a valid index, When a number is issued
  - Expected: Then no lock file remains in `temp/`

#### T-01-05: Create an index without issuing a number

- [ ] **T-01-05-01**: Create a missing index with the initial value
  - Target: `create_index_files`
  - Scenario: Given no `n-id` index and no basic task list, When the index is created
  - Expected: Then the index holds `1`
- [ ] **T-01-05-02**: Seed the new index from existing numbers
  - Target: `create_index_files`
  - Scenario: Given no `task-id` index and tasks up to `T-05`, When the index is created
  - Expected: Then the index holds `6`
- [ ] **T-01-05-03**: Output no number
  - Target: `create_index_files`
  - Scenario: Given no index file, When the index is created
  - Expected: Then stdout is empty and the status is 0
- [ ] **T-01-05-04**: Never reset an existing value
  - Target: `create_index_files`
  - Scenario: Given an index holding `5`, When index creation is requested
  - Expected: Then the index still holds `5`

- [ ] **T-01-05-05**: Leave a broken value with status 0
  - Target: `create_index_files`
  - Scenario: Given an index holding `008`, When index creation is requested
  - Expected: Then the status is 0 and the file is unchanged

- [ ] **T-01-05-06**: Leave a stale value unchanged
  - Target: `create_index_files`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007`, When index creation is requested
  - Expected: Then the index still holds `3`

#### T-01-06: Share the library with bdd-coder

- [ ] **T-01-06-01**: Keep both library copies identical
  - Target: `reserved-id.lib.sh`
  - Scenario: Given the deckrd and bdd-coder `scripts/libs` directories, When the shared-copies spec compares them
  - Expected: Then `reserved-id.lib.sh` is identical in both

### [Error] Error Cases

#### T-01-07: Reject invalid arguments

- [ ] **T-01-07-01**: Fail without a module
  - Target: `get_reserved_id`
  - Scenario: Given no arguments, When `get_reserved_id` is called
  - Expected: Then the status is 1 with an error message
- [ ] **T-01-07-02**: Fail without a kind
  - Target: `get_reserved_id`
  - Scenario: Given only an existing module, When `get_reserved_id` is called
  - Expected: Then the status is 1 with an error message
- [ ] **T-01-07-03**: Fail on an unknown kind
  - Target: `get_reserved_id`
  - Scenario: Given the kind `x-id`, When a number is requested
  - Expected: Then the status is 1 with an error message
- [ ] **T-01-07-04**: Fail on a module that does not exist
  - Target: `get_reserved_id`
  - Scenario: Given a `<namespace>/<module>` with no directory, When a number is requested
  - Expected: Then the status is 1 with an error message
- [ ] **T-01-07-05**: Create nothing on an argument error
  - Target: `get_reserved_id`
  - Scenario: Given a `<namespace>/<module>` with no directory, When a number is requested
  - Expected: Then no directory, index file, or lock file is created

#### T-01-08: Stop when exclusive access is not obtained

- [ ] **T-01-08-01**: Fail with status 2 after the bounded wait
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When a number is requested
  - Expected: Then the status is 2 and no number is output
- [ ] **T-01-08-02**: Name the index file in the error
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When a number is requested
  - Expected: Then stderr contains the index file path
- [ ] **T-01-08-03**: Name the lock file in the error
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When a number is requested
  - Expected: Then stderr contains the lock file path
- [ ] **T-01-08-04**: Leave the index unchanged
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and a leftover lock file, When a number is requested with a shortened wait limit
  - Expected: Then the index holds `7`
- [ ] **T-01-08-05**: Never clear the lock automatically
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When the call fails
  - Expected: Then the lock file still exists
- [ ] **T-01-08-06**: Apply exclusive access to index creation
  - Target: `create_index_files`
  - Scenario: Given a leftover lock file and a shortened wait limit, When index creation is requested
  - Expected: Then the status is 2 and no index file is created

#### T-01-09: Reject broken index content

- [ ] **T-01-09-01**: Reject an empty index
  - Target: `get_reserved_id`
  - Scenario: Given an empty index file, When a number is requested
  - Expected: Then the status is 2 and stderr names the file
- [ ] **T-01-09-02**: Reject non-numeric text
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `abc`, When a number is requested
  - Expected: Then the status is 2 and stderr names the file
- [ ] **T-01-09-03**: Reject a padded value
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `008`, When a number is requested
  - Expected: Then the status is 2 and stderr names the file
- [ ] **T-01-09-04**: Reject zero
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `0`, When a number is requested
  - Expected: Then the status is 2 and stderr names the file
- [ ] **T-01-09-05**: Reject a second trailing line ending
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` followed by two LF, When a number is requested
  - Expected: Then the status is 2 and stderr names the file
- [ ] **T-01-09-06**: Leave a broken index unchanged
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `008`, When a number is requested
  - Expected: Then the file content is byte-for-byte unchanged

#### T-01-10: Stop on a stale index

- [ ] **T-01-10-01**: Fail without issuing a number
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007-a.tasklist.md`, When a number is requested
  - Expected: Then the status is 2, stdout holds no number, and stderr names the index path
- [ ] **T-01-10-02**: Correct the stale index
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007-a.tasklist.md`, When a number is requested
  - Expected: Then the index holds `8`
- [ ] **T-01-10-03**: Succeed on the call after the correction
  - Target: `get_reserved_id`
  - Scenario: Given an index corrected after one stale-index failure, When a number is requested again
  - Expected: Then stdout is `008`

#### T-01-11: Stop on a store failure

- [ ] **T-01-11-01**: Fail when a required directory cannot be created
  - Target: `get_reserved_id`
  - Scenario: Given a regular file at the module's `temp` path, When a number is requested
  - Expected: Then the status is 2 and stderr names the path
- [ ] **T-01-11-02**: Fail when the index cannot be read
  - Target: `get_reserved_id`
  - Scenario: Given a directory at the index file path, When a number is requested
  - Expected: Then the status is 2 and stderr names the path
- [ ] **T-01-11-03**: Fail when the index cannot be written
  - Target: `get_reserved_id`
  - Scenario: Given an index replacement that fails at `mv`, When a number is requested
  - Expected: Then the status is 2 and no number is output
- [ ] **T-01-11-04**: Keep the old value when the write fails
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and an `mv` that fails, When a number is requested
  - Expected: Then the index holds `7`

### [Edge] Edge Cases

#### T-01-12: Accept a permitted line ending

- [ ] **T-01-12-01**: Accept a value without a line ending
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` with no line ending, When a number is requested
  - Expected: Then the status is 0
- [ ] **T-01-12-02**: Accept a value followed by one LF
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and one LF, When a number is requested
  - Expected: Then the status is 0
- [ ] **T-01-12-03**: Accept a value followed by one CRLF
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and one CRLF, When a number is requested
  - Expected: Then the status is 0

#### T-01-13: Exceed the standard width

- [ ] **T-01-13-01**: Keep all digits of a wide task-id number
  - Target: `get_reserved_id`
  - Scenario: Given a `task-id` index holding `100`, When a number is requested
  - Expected: Then stdout is `100`

#### T-01-14: Index value at the stale boundary

- [ ] **T-01-14-01**: Treat a value equal to the highest number as stale
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7` and a highest list `N-007`, When a number is requested
  - Expected: Then the status is 2

#### T-01-15: Index value above a number gap

- [ ] **T-01-15-01**: Keep a gap unused
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `10` and a highest list `N-007`, When a number is requested
  - Expected: Then stdout is `010`

#### T-01-16: Stale index of the task-id kind

- [ ] **T-01-16-01**: Count superseded tasks as used numbers
  - Target: `get_reserved_id`
  - Scenario: Given a `task-id` index holding `3` and a superseded task `T-05`, When a number is requested
  - Expected: Then the status is 2 and the index holds `6`

#### T-01-17: Default wait limit

- [ ] **T-01-17-01**: Bound the default wait at 3 minutes
  - Target: `reserved-id.lib.sh`
  - Scenario: Given no wait override, When the configured wait limit is read
  - Expected: Then it is greater than 0 and at most 180 seconds

---

## T-02: `get-reserved-id.sh` (Issue #416, Phase 1 Commit 2)

### [Normal] Normal Cases

#### T-02-01: Run the wrapper with valid arguments

- [ ] **T-02-01-01**: Pass the issued number through
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When the wrapper runs for `n-id`
  - Expected: Then stdout is exactly `007` and the exit status is 0
- [ ] **T-02-01-02**: Resolve the docs directory
  - Target: `get-reserved-id.sh`
  - Scenario: Given `DECKRD_DOCS_DIR` pointing to a sandbox module, When the wrapper runs
  - Expected: Then the index under that directory advances

### [Error] Error Cases

#### T-02-02: Run the wrapper with an invalid argument

- [ ] **T-02-02-01**: Return status 1 unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given an unknown kind, When the wrapper runs
  - Expected: Then the exit status is 1
- [ ] **T-02-02-02**: Pass the error message through
  - Target: `get-reserved-id.sh`
  - Scenario: Given a module that does not exist, When the wrapper runs
  - Expected: Then stderr holds the library's error message

#### T-02-03: Run the wrapper on a broken index

- [ ] **T-02-03-01**: Return status 2 unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `abc`, When the wrapper runs
  - Expected: Then the exit status is 2

#### T-02-04: Run the wrapper against a leftover lock

- [ ] **T-02-04-01**: Stop after the bounded wait
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait limit, When the wrapper runs
  - Expected: Then the exit status is 2

### [Edge] Edge Cases

#### T-02-05: Run two calls at the same time

- [ ] **T-02-05-01**: Give each call a different number
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When two wrapper processes run concurrently
  - Expected: Then one call outputs `007` and the other outputs `008`
- [ ] **T-02-05-02**: Count both calls in the index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When two wrapper processes run concurrently
  - Expected: Then the index holds `9`

#### T-02-06: Run the wrapper without arguments

- [ ] **T-02-06-01**: Fail as an argument error
  - Target: `get-reserved-id.sh`
  - Scenario: Given an empty argument list, When the wrapper runs
  - Expected: Then the exit status is 1

---

## T-03: root `.gitignore` (Issue #416, Phase 1 Commit 3)

### [Normal] Normal Cases

#### T-03-01: Check ignore rules for index files of a module

- [ ] **T-03-01-01**: Track the task-file index
  - Target: `.gitignore`
  - Scenario: Given the path of a module's `tasks/tasks.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1
- [ ] **T-03-01-02**: Track the task-id index
  - Target: `.gitignore`
  - Scenario: Given the path of a module's `tasks/tasks.t-id.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1
- [ ] **T-03-01-03**: Track the n-id index
  - Target: `.gitignore`
  - Scenario: Given the path of a module's `tasks/tasks.n-tasklist.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1

### [Error] Error Cases

#### T-03-02: Check an index file outside the docs tree

- [ ] **T-03-02-01**: Do not widen the exception beyond docs
  - Target: `.gitignore`
  - Scenario: Given the path `sample.index` at the repository root, When `git check-ignore --no-index` runs
  - Expected: Then the path is still ignored, with status 0

#### T-03-03: Check files in a module temporary area

- [ ] **T-03-03-01**: Keep the lock file ignored
  - Target: `.gitignore`
  - Scenario: Given a lock file path in a module's `temp/`, When `git check-ignore --no-index` runs
  - Expected: Then the path is ignored, with status 0
- [ ] **T-03-03-02**: Keep an index file in `temp/` ignored
  - Target: `.gitignore`
  - Scenario: Given an `.index` path in a module's `temp/`, When `git check-ignore --no-index` runs
  - Expected: Then the path is ignored, with status 0

### [Edge] Edge Cases

#### T-03-04: Check an index file of a natural-language module

- [ ] **T-03-04-01**: Track an index under `naturallanguage`
  - Target: `.gitignore`
  - Scenario: Given `docs/.deckrd/naturallanguage/sample/tasks/tasks.index`, When `git check-ignore --no-index` runs
  - Expected: Then the path is not ignored, with status 1

---

## T-04: `module.lib.sh` (Issue #416, Phase 1 Commit 4)

> Every function of `module.sh` moves to the library, except four (DR-62).
> `init_vars`, `show_usage`, `resolve_prog`, and `main` stay in `module.sh`.
> Behavior must not change in this commit.

### [Normal] Normal Cases

#### T-04-01: Load the extracted library

- [ ] **T-04-01-01**: Source without side effects
  - Target: `module.lib.sh`
  - Scenario: Given an empty sandbox, When the library is sourced
  - Expected: Then no file or directory is created
- [ ] **T-04-01-02**: Keep both library copies identical
  - Target: `module.lib.sh`
  - Scenario: Given the deckrd and bdd-coder `scripts/libs` directories, When the shared-copies spec compares them
  - Expected: Then `module.lib.sh` is identical in both

#### T-04-02: Create a module through the library

- [ ] **T-04-02-01**: Create the existing five directories
  - Target: `create_module_dirs`
  - Scenario: Given a new module path, When its directories are created
  - Expected: Then `requirements`, `specifications`, `implementation`, `tasks`, and `workspaces` exist
- [ ] **T-04-02-02**: Declare the test scope
  - Target: `create_module_meta`
  - Scenario: Given a new module and the scope `NL`, When the module declaration is created
  - Expected: Then `workspaces/module/module.md` holds `test_scope: NL`
- [ ] **T-04-02-03**: Register the module as active
  - Target: `update_session`
  - Scenario: Given a new module path, When the session is updated
  - Expected: Then `.active` is that path

#### T-04-03: Switch the active module

- [ ] **T-04-03-01**: Keep every module entry
  - Target: `switch_session`
  - Scenario: Given a session with two registered modules, When the active module is switched
  - Expected: Then `.modules` is unchanged

#### T-04-04: Derive a test scope

- [ ] **T-04-04-01**: Use word initials
  - Target: `derive_test_scope`
  - Scenario: Given the name `natural-language`, When the scope is derived
  - Expected: Then stdout is `NL`
- [ ] **T-04-04-02**: Use the first 3 characters of one word
  - Target: `derive_test_scope`
  - Scenario: Given the name `module`, When the scope is derived
  - Expected: Then stdout is `MOD`

#### T-04-11: Load with the bootstrap library alone

- [ ] **T-04-11-01**: Create a module with only the bootstrap library loaded
  - Target: `module.lib.sh`
  - Scenario: Given a shell that sourced only `bootstrap.lib.sh`, When the library is sourced and creates a module
  - Expected: Then the module directories exist

### [Error] Error Cases

#### T-04-05: Reject an invalid module path

- [ ] **T-04-05-01**: Keep rejecting invalid characters
  - Target: `validate_and_normalize`
  - Scenario: Given the path `ns/My Feature`, When it is validated
  - Expected: Then the status is 1 with no normalization

#### T-04-06: Reject a colliding test scope

- [ ] **T-04-06-01**: Keep failing without a numeric suffix
  - Target: `resolve_test_scope`
  - Scenario: Given a scope already declared by another module, When the scope is resolved
  - Expected: Then the status is 1

#### T-04-07: Create over an existing module

- [ ] **T-04-07-01**: Refuse without force
  - Target: `create_module_dirs`
  - Scenario: Given an existing module directory, When creation runs with force `false`
  - Expected: Then the status is 1

#### T-04-08: Switch to an unregistered module

- [ ] **T-04-08-01**: Fail without a session entry
  - Target: `switch_session`
  - Scenario: Given a module with no session entry, When a switch is requested
  - Expected: Then the status is 1

### [Edge] Edge Cases

#### T-04-09: Derive a scope from a one-character name

- [ ] **T-04-09-01**: Reject a too short scope
  - Target: `derive_test_scope`
  - Scenario: Given the name `a`, When the scope is derived
  - Expected: Then the status is 1

#### T-04-10: Re-create a module with an existing declaration

- [ ] **T-04-10-01**: Keep the existing declaration on forced creation
  - Target: `create_module_meta`
  - Scenario: Given an existing `module.md` and no explicit scope, When the declaration step runs again
  - Expected: Then `module.md` is unchanged

---

## T-05: `/deckrd module`, `module.sh` (Issue #416, Phase 1 Commit 5)

### [Normal] Normal Cases

#### T-05-01: Create a new module

- [ ] **T-05-01-01**: Create the temporary area
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `temp/` exists
- [ ] **T-05-01-02**: Create the task-file index
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `tasks/tasks.index` holds `1`
- [ ] **T-05-01-03**: Create the task-id index
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `tasks/tasks.t-id.index` holds `1`
- [ ] **T-05-01-04**: Create the n-id index
  - Target: `module.sh`
  - Scenario: Given a module that does not exist, When `module.sh` creates it
  - Expected: Then `tasks/tasks.n-tasklist.index` holds `1`
- [ ] **T-05-01-05**: Issue no number at creation
  - Target: `module.sh`
  - Scenario: Given a newly created module, When the first `n-id` number is requested
  - Expected: Then stdout is `001`

#### T-05-02: Re-initialize a module that has index values

- [ ] **T-05-02-01**: Keep the task-file value
  - Target: `module.sh`
  - Scenario: Given `tasks.index` holding `5`, When `module.sh --force` runs
  - Expected: Then the file holds `5`
- [ ] **T-05-02-02**: Keep the task-id value
  - Target: `module.sh`
  - Scenario: Given `tasks.t-id.index` holding `5`, When `module.sh --force` runs
  - Expected: Then the file holds `5`
- [ ] **T-05-02-03**: Keep the n-id value
  - Target: `module.sh`
  - Scenario: Given `tasks.n-tasklist.index` holding `5`, When `module.sh --force` runs
  - Expected: Then the file holds `5`

#### T-05-03: Re-initialize a module that lacks an index

- [ ] **T-05-03-01**: Seed the missing index from existing tasks
  - Target: `module.sh`
  - Scenario: Given tasks up to `T-05` and no `task-id` index, When `module.sh --force` runs
  - Expected: Then `tasks/tasks.t-id.index` holds `6`

### [Error] Error Cases

#### T-05-04: Fail to create an index file

- [ ] **T-05-04-01**: Report the failure
  - Target: `module.sh`
  - Scenario: Given a directory at the `tasks/tasks.index` path, When `module.sh --force` runs
  - Expected: Then the exit status is 1 and stderr names the path

- [ ] **T-05-04-02**: Register nothing after an index failure
  - Target: `module.sh`
  - Scenario: Given an unregistered module and a directory at the `tasks/tasks.index` path, When `module.sh --force` runs
  - Expected: Then the exit status is 1 and `session.json` has no entry for the module

#### T-05-05: Create against a leftover lock

- [ ] **T-05-05-01**: Stop instead of writing without the lock
  - Target: `module.sh`
  - Scenario: Given a leftover lock file and a shortened wait limit, When `module.sh --force` runs
  - Expected: Then the exit status is 1

#### T-05-06: Reject a module before creation

- [ ] **T-05-06-01**: Leave no temporary area or index behind
  - Target: `module.sh`
  - Scenario: Given a new module whose test scope collides, When `module.sh` runs
  - Expected: Then the module directory does not exist

### [Edge] Edge Cases

#### T-05-07: Switch to an existing module

- [ ] **T-05-07-01**: Create no index on a switch
  - Target: `module.sh`
  - Scenario: Given a registered module without index files, When `module.sh` switches to it
  - Expected: Then no index file is created

#### T-05-08: Re-initialize a module with a broken index

- [ ] **T-05-08-01**: Do not reset the broken value
  - Target: `module.sh`
  - Scenario: Given `tasks.index` holding `008`, When `module.sh --force` runs
  - Expected: Then the file still holds `008`
- [ ] **T-05-08-02**: Keep a stale value unchanged
  - Target: `module.sh`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007`, When `module.sh --force` runs
  - Expected: Then the index holds `3`

- [ ] **T-05-08-03**: Succeed with a broken index
  - Target: `module.sh`
  - Scenario: Given `tasks.index` holding `008`, When `module.sh --force` runs
  - Expected: Then the exit status is 0

---

## Manual Checks

These checks are run by hand and are not `it()` cases (DR-66).

- T-04-10-02 keeps the `module.sh` behavior.
  Run the existing module specs after the extraction.
  All pass without changed expectations.

---

## Coverage Check

| Source                                                  | Task IDs                                                   |
| ------------------------------------------------------- | ---------------------------------------------------------- |
| NUM R-001                                               | T-01-07-01 to T-01-07-05, T-02-02-01                       |
| NUM R-002                                               | T-01-03-01, T-01-03-02                                     |
| NUM R-003                                               | T-01-04-01 to T-01-04-03, T-02-05-01                       |
| NUM R-004                                               | T-01-08-01 to T-01-08-06, T-01-17-01, T-02-04-01           |
| NUM R-005                                               | T-01-02-01 to T-01-02-07, T-05-03-01                       |
| NUM R-006                                               | T-01-09-01 to T-01-09-06, T-01-12-01 to T-01-12-03         |
| NUM R-007                                               | T-01-01-02, T-01-11-04                                     |
| NUM R-008                                               | T-01-01-01, T-01-01-03, T-01-01-04, T-01-13-01             |
| NUM R-013                                               | T-05-01-01 to T-05-01-05, T-05-02-01 to T-05-02-03         |
| NUM R-014                                               | T-01-10-01 to T-01-10-03, T-01-14-01, T-01-16-01           |
| NUM R-015                                               | T-01-11-01 to T-01-11-04, T-05-04-01                       |
| NUM R-028                                               | T-01-05-05, T-01-05-06                                     |
| NUM R-029                                               | T-05-04-01, T-05-04-02, T-05-05-01                         |
| NUM R-030                                               | T-01-02-08, T-01-02-09                                     |
| NUM 3.1 existing numbers                                | T-01-02-01 to T-01-02-05                                   |
| NUM 3.2 command entry point                             | T-02-01-01, T-02-02-01, T-02-02-02, T-02-03-01             |
| NUM 3.2 tracking (REQ-C-004)                            | T-03-01-01 to T-03-01-03, T-03-04-01                       |
| NUM 3.2 uniqueness, module independence                 | T-01-01-05 to T-01-01-07                                   |
| NUM 3.2 atomic update                                   | T-01-11-03, T-01-11-04                                     |
| NUM 3.2 single numbering source                         | T-01-01-08                                                 |
| NUM 3.2 same behavior per plugin                        | T-01-06-01, T-04-01-02                                     |
| NUM 3.2 scripted changes                                | T-02-01-01, T-05-01-02                                     |
| Edge Case: unknown kind                                 | T-01-07-03                                                 |
| Edge Case: empty or non-numeric index                   | T-01-09-01, T-01-09-02                                     |
| Edge Case: N-xx index holds 7                           | T-01-01-01, T-01-01-02                                     |
| Edge Case: T-xx index holds 100                         | T-01-13-01                                                 |
| Edge Case: T-xx index missing, tasks up to T-05         | T-01-02-02                                                 |
| Edge Case: missing index, no existing number            | T-01-02-06                                                 |
| Edge Case: two concurrent calls                         | T-02-05-01, T-02-05-02                                     |
| Edge Case: leftover exclusive access                    | T-01-08-01, T-02-04-01                                     |
| Edge Case: task writing fails after a number was taken  | T-01-01-05                                                 |
| Edge Case: stale N-xx index                             | T-01-10-01 to T-01-10-03                                   |
| Edge Case: index holds `008`                            | T-01-09-03, T-01-09-06                                     |
| Edge Cases: `--force` on tasks, `tasks.md`, task checks | Other parts (later plan commits)                           |
| DD-01 (promoted to DR-04)                               | T-01-01-02, T-05-01-02 to T-05-01-04                       |
| DD-03 (promoted to DR-10)                               | T-01-01-08, T-02-01-01                                     |
| DR-04                                                   | T-01-01-02, T-03-01-01, T-05-01-02                         |
| DR-10                                                   | T-02-01-01, T-02-02-01, T-02-03-01                         |
| DR-11 (gaps are not reused)                             | T-01-15-01                                                 |
| DR-13                                                   | T-01-08-05, T-01-09-06, T-01-10-02, T-01-11-03             |
| DR-33                                                   | T-01-08-03                                                 |
| DR-46                                                   | T-02-01-01, T-05-01-01                                     |
| DR-51                                                   | T-01-05-01 to T-01-05-04, T-05-01-05                       |
| DR-56                                                   | T-01-17-01                                                 |
| Plan P1C4: behavior unchanged                           | T-04-01-01 to T-04-10-01                                   |
| DR-62 index creation, seeding, library                  | T-01-02-08, T-01-02-09, T-01-05-05, T-01-05-06, T-04-11-01 |
| DR-62 module creation                                   | T-05-04-02, T-05-08-03                                     |
| DR-66 ignore checks                                     | T-03-01-01 to T-03-04-01                                   |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-01        | 29     | 24    | 8    | [OK]   |
| T-02        | 2      | 4     | 3    | [OK]   |
| T-03        | 3      | 3     | 1    | [OK]   |
| T-04        | 9      | 4     | 2    | [OK]   |
| T-05        | 9      | 4     | 4    | [OK]   |

<!--
Task ID Format: T-<TestTarget>-<Scenario>-<Case>
- TestTarget: 2-digit (01, 02, ...)
- Scenario: 2-digit (01, 02, ...)
- Case: 2-digit (01, 02, ...)

Example: T-01-02-03 = TestTarget 01, Scenario 02, Case 03
-->
