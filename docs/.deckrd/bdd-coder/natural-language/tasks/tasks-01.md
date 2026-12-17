---
title: "Implementation Tasks: #416 Phase 0 and 1, CI and per-module numbering"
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
> Issue #416, Phase 0 and 1: CI and per-module numbering. Plan: `implementation-416-deckrd.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.
> Implement T-01 before the pull request of the `feat-416` branch.

---

## Task Summary

| Test Target                                          | Scenarios | Cases | Status  |
| ---------------------------------------------------- | --------- | ----- | ------- |
| T-01: CI workflow triggers (#416, Phase 0, Commit 1) | 3         | 7     | pending |
| T-02: `get_reserved_id` (#416, Phase 1, Commit 1)    | 29        | 85    | pending |

---

## T-01: CI workflow triggers (#416, Phase 0, Commit 1)

> Commit: `ci(workflows): check pull requests to the integration branch`

### [Normal] Normal Cases

#### T-01-01: Pull requests to the integration branch are checked

- [ ] **T-01-01-01**: The ShellSpec workflow covers the integration branch
  - Target: `.github/workflows/ci-test-shellspec.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

- [ ] **T-01-01-02**: The docs QA workflow covers the integration branch
  - Target: `.github/workflows/ci-docs-qa.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

- [ ] **T-01-01-03**: The workflows QA workflow covers the integration branch
  - Target: `.github/workflows/ci-workflows-qa.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

- [ ] **T-01-01-04**: The secret scan workflow covers the integration branch
  - Target: `.github/workflows/ci-scan-secrets.yml`
  - Scenario: Given the workflow file, When `pull_request.branches` is read
  - Expected: Then it lists `feat-415/**`

### [Error] Error Cases

#### T-01-02: Other triggers are not widened

- [ ] **T-01-02-01**: The integration branch is added to pull request triggers only
  - Target: the four CI workflow files
  - Scenario: Given all four workflow files, When the lines outside `pull_request.branches` are searched
  - Expected: Then none of them contains `feat-415`

### [Edge] Edge Cases

#### T-01-03: Existing branches and check accuracy

- [ ] **T-01-03-01**: Existing pull request branches are kept
  - Target: the four CI workflow files
  - Scenario: Given all four workflow files, When each `pull_request.branches` list is read
  - Expected: Then every list still contains `main`, `master`, and `releases`

- [ ] **T-01-03-02**: An entry under `push` does not satisfy the check
  - Target: the workflow branch check helper
  - Scenario: Given a fixture that lists `feat-415/**` only under `push.branches`, When the check runs
  - Expected: Then it reports the pull request entry as missing

---

## T-02: `get_reserved_id` (#416, Phase 1, Commit 1)

> Commit: `feat(deckrd/libs): add per-module numbering library`
>
> Library `reserved-id.lib.sh`. `create_index_files` creates an index without issuing a number (DR-51, DR-60).

### [Normal] Normal Cases

#### T-02-01: Issue a number from a valid index

- [ ] **T-02-01-01**: Return the padded N-xx number
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7`, When a number is requested for `n-id`
  - Expected: Then stdout is `007` and the status is 0

- [ ] **T-02-01-02**: Advance the index by one
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7`, When a number is requested for `n-id`
  - Expected: Then `tasks/tasks.n-tasklist.index` holds `8` without padding

- [ ] **T-02-01-03**: Pad a task-file number to 2 digits
  - Target: `get_reserved_id`
  - Scenario: Given a `task-file` index holding `3`, When a number is requested for `task-file`
  - Expected: Then stdout is `03`

- [ ] **T-02-01-04**: Pad a task-id number to 2 digits
  - Target: `get_reserved_id`
  - Scenario: Given a `task-id` index holding `4`, When a number is requested for `task-id`
  - Expected: Then stdout is `04`

- [ ] **T-02-01-05**: Never repeat a number on consecutive calls
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7` and no record written after the first call, When a second number is requested
  - Expected: Then stdout is `008`

- [ ] **T-02-01-06**: Keep the indexes of other kinds unchanged
  - Target: `get_reserved_id`
  - Scenario: Given all three index files, When a number is requested for `task-id`
  - Expected: Then the `task-file` and `n-id` indexes keep their values

- [ ] **T-02-01-07**: Keep the indexes of other modules unchanged
  - Target: `get_reserved_id`
  - Scenario: Given two modules with index files, When a number is requested in the first module
  - Expected: Then every index of the second module keeps its value

- [ ] **T-02-01-08**: Write no reservation record
  - Target: `get_reserved_id`
  - Scenario: Given a valid `n-id` index, When a number is requested
  - Expected: Then no `id-reservations` entry is created

#### T-02-02: Seed a missing index from existing numbers

- [ ] **T-02-02-01**: Seed `task-file` from task file names
  - Target: `get_reserved_id`
  - Scenario: Given no `task-file` index and a file `task-04-a.tasks.md`, When a number is requested for `task-file`
  - Expected: Then stdout is `05`

- [ ] **T-02-02-02**: Seed `task-id` from tasks in task files
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and task files holding tasks up to `T-05`, When a number is requested for `task-id`
  - Expected: Then stdout is `06`

- [ ] **T-02-02-03**: Count tasks across all task files
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and a highest task `T-09` in the first of two task files, When a number is requested for `task-id`
  - Expected: Then stdout is `10`

- [ ] **T-02-02-04**: Count tasks in a remaining `tasks.md`
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and a `tasks.md` holding tasks up to `T-07`, When a number is requested for `task-id`
  - Expected: Then stdout is `08`

- [ ] **T-02-02-05**: Seed `n-id` from basic task list file names
  - Target: `get_reserved_id`
  - Scenario: Given no `n-id` index and a list `N-009-a.tasklist.md`, When a number is requested for `n-id`
  - Expected: Then stdout is `010`, with the zero-padded number read as decimal

- [ ] **T-02-02-06**: Start at 1 when no number exists
  - Target: `get_reserved_id`
  - Scenario: Given no `n-id` index and no basic task list, When a number is requested for `n-id`
  - Expected: Then stdout is `001`

- [ ] **T-02-02-07**: Store the value after the seeded number
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and tasks up to `T-05`, When a number is requested for `task-id`
  - Expected: Then the index holds `7`

- [ ] **T-02-02-08**: Ignore a `T-xx` in an `Origin:` line
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index, tasks up to `T-05`, and an `Origin: T-40` line, When a number is requested for `task-id`
  - Expected: Then stdout is `06`

- [ ] **T-02-02-09**: Count a checked Case line
  - Target: `get_reserved_id`
  - Scenario: Given no `task-id` index and only the checked Case `T-12-01-01`, When a number is requested for `task-id`
  - Expected: Then stdout is `13`

#### T-02-03: Prepare missing module directories

- [ ] **T-02-03-01**: Create a missing `tasks/` directory
  - Target: `get_reserved_id`
  - Scenario: Given a module without `tasks/`, When a number is requested
  - Expected: Then `tasks/` exists

- [ ] **T-02-03-02**: Create a missing `temp/` directory
  - Target: `get_reserved_id`
  - Scenario: Given a module without `temp/`, When a number is requested
  - Expected: Then `temp/` exists

#### T-02-04: Take exclusive access

- [ ] **T-02-04-01**: Wait for a lock that is released within the limit
  - Target: `get_reserved_id`
  - Scenario: Given a held lock that is released within the wait limit, When a number is requested
  - Expected: Then the call succeeds with status 0

- [ ] **T-02-04-02**: Lock before seeding a missing index
  - Target: `get_reserved_id`
  - Scenario: Given a held lock and no index file, When a number is requested with a shortened wait limit
  - Expected: Then no index file is created

- [ ] **T-02-04-03**: Release the lock after success
  - Target: `get_reserved_id`
  - Scenario: Given a valid index, When a number is issued
  - Expected: Then no lock file remains in `temp/`

#### T-02-05: Create an index without issuing a number

- [ ] **T-02-05-01**: Create a missing index with the initial value
  - Target: `create_index_files`
  - Scenario: Given no `n-id` index and no basic task list, When the index is created
  - Expected: Then the index holds `1`

- [ ] **T-02-05-02**: Seed the new index from existing numbers
  - Target: `create_index_files`
  - Scenario: Given no `task-id` index and tasks up to `T-05`, When the index is created
  - Expected: Then the index holds `6`

- [ ] **T-02-05-03**: Output no number
  - Target: `create_index_files`
  - Scenario: Given no index file, When the index is created
  - Expected: Then stdout is empty and the status is 0

- [ ] **T-02-05-04**: Never reset an existing value
  - Target: `create_index_files`
  - Scenario: Given an index holding `5`, When index creation is requested
  - Expected: Then the index still holds `5`

- [ ] **T-02-05-05**: Leave a broken value with status 0
  - Target: `create_index_files`
  - Scenario: Given an index holding `008`, When index creation is requested
  - Expected: Then the status is 0 and the file is unchanged

- [ ] **T-02-05-06**: Leave a stale value unchanged
  - Target: `create_index_files`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007`, When index creation is requested
  - Expected: Then the index still holds `3`

#### T-02-06: Share the library with bdd-coder

- [ ] **T-02-06-01**: Keep both library copies identical
  - Target: `reserved-id.lib.sh`
  - Scenario: Given the deckrd and bdd-coder `scripts/libs` directories, When the shared-copies spec compares them
  - Expected: Then `reserved-id.lib.sh` is identical in both

#### T-02-07: Seed a missing index from several files

- [ ] **T-02-07-01**: Seed `task-file` from the highest of several files
  - Target: `get_reserved_id`
  - Scenario: Given no `task-file` index and the files `task-02-a.tasks.md` and `task-05-b.tasks.md`, When a number is requested for `task-file`
  - Expected: Then stdout is `06`

- [ ] **T-02-07-02**: Seed `n-id` from the highest of several lists
  - Target: `get_reserved_id`
  - Scenario: Given no `n-id` index and the lists `N-004-a.tasklist.md` and `N-012-b.tasklist.md`, When a number is requested for `n-id`
  - Expected: Then stdout is `013`

#### T-02-08: Hold exclusive access until the update ends

- [ ] **T-02-08-01**: Keep the lock while the index is replaced
  - Target: `get_reserved_id`
  - Scenario: Given an `mv` wrapper that records the lock file state, When a number is requested from a valid index
  - Expected: Then the lock file exists at the time of the index replacement

#### T-02-09: Run the bdd-coder copy

- [ ] **T-02-09-01**: Behave the same from the bdd-coder copy
  - Target: bdd-coder copy of `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7`, When the bdd-coder copy is sourced and a number is requested
  - Expected: Then stdout is `007` and the status is 0

### [Error] Error Cases

#### T-02-10: Reject invalid arguments

- [ ] **T-02-10-01**: Fail without a module
  - Target: `get_reserved_id`
  - Scenario: Given no arguments, When `get_reserved_id` is called
  - Expected: Then the status is 1 with an error message

- [ ] **T-02-10-02**: Fail without a kind
  - Target: `get_reserved_id`
  - Scenario: Given only an existing module, When `get_reserved_id` is called
  - Expected: Then the status is 1 with an error message

- [ ] **T-02-10-03**: Fail on an unknown kind
  - Target: `get_reserved_id`
  - Scenario: Given the kind `x-id`, When a number is requested
  - Expected: Then the status is 1 with an error message

- [ ] **T-02-10-04**: Fail on a module that does not exist
  - Target: `get_reserved_id`
  - Scenario: Given a `<namespace>/<module>` with no directory, When a number is requested
  - Expected: Then the status is 1 with an error message

- [ ] **T-02-10-05**: Create nothing on an argument error
  - Target: `get_reserved_id`
  - Scenario: Given a `<namespace>/<module>` with no directory, When a number is requested
  - Expected: Then no directory, index file, or lock file is created

#### T-02-11: Stop when exclusive access is not obtained

- [ ] **T-02-11-01**: Fail with status 2 after the bounded wait
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When a number is requested
  - Expected: Then the status is 2 and no number is output

- [ ] **T-02-11-02**: Name the index file in the error
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When a number is requested
  - Expected: Then stderr contains the index file path

- [ ] **T-02-11-03**: Name the lock file in the error
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When a number is requested
  - Expected: Then stderr contains the lock file path

- [ ] **T-02-11-04**: Leave the index unchanged
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and a leftover lock file, When a number is requested with a shortened wait limit
  - Expected: Then the index holds `7`

- [ ] **T-02-11-05**: Never clear the lock automatically
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file and a shortened wait limit, When the call fails
  - Expected: Then the lock file still exists

- [ ] **T-02-11-06**: Apply exclusive access to index creation
  - Target: `create_index_files`
  - Scenario: Given a leftover lock file and a shortened wait limit, When index creation is requested
  - Expected: Then the status is 2 and no index file is created

#### T-02-12: Reject broken index content

- [ ] **T-02-12-01**: Reject an empty index
  - Target: `get_reserved_id`
  - Scenario: Given an empty index file, When a number is requested
  - Expected: Then the status is 2 and stderr names the file

- [ ] **T-02-12-02**: Reject non-numeric text
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `abc`, When a number is requested
  - Expected: Then the status is 2 and stderr names the file

- [ ] **T-02-12-03**: Reject a padded value
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `008`, When a number is requested
  - Expected: Then the status is 2 and stderr names the file

- [ ] **T-02-12-04**: Reject zero
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `0`, When a number is requested
  - Expected: Then the status is 2 and stderr names the file

- [ ] **T-02-12-05**: Reject a second trailing line ending
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` followed by two LF, When a number is requested
  - Expected: Then the status is 2 and stderr names the file

- [ ] **T-02-12-06**: Leave a broken index unchanged
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `008`, When a number is requested
  - Expected: Then the file content is byte-for-byte unchanged

#### T-02-13: Stop on a stale index

- [ ] **T-02-13-01**: Fail without issuing a number
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007-a.tasklist.md`, When a number is requested
  - Expected: Then the status is 2, stdout holds no number, and stderr names the index path

- [ ] **T-02-13-02**: Correct the stale index
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `3` and a list `N-007-a.tasklist.md`, When a number is requested
  - Expected: Then the index holds `8`

- [ ] **T-02-13-03**: Succeed on the call after the correction
  - Target: `get_reserved_id`
  - Scenario: Given an index corrected after one stale-index failure, When a number is requested again
  - Expected: Then stdout is `008`

#### T-02-14: Stop on a store failure

- [ ] **T-02-14-01**: Fail when a required directory cannot be created
  - Target: `get_reserved_id`
  - Scenario: Given a regular file at the module's `temp` path, When a number is requested
  - Expected: Then the status is 2 and stderr names the path

- [ ] **T-02-14-02**: Fail when the index cannot be read
  - Target: `get_reserved_id`
  - Scenario: Given a directory at the index file path, When a number is requested
  - Expected: Then the status is 2 and stderr names the path

- [ ] **T-02-14-03**: Fail when the index cannot be written
  - Target: `get_reserved_id`
  - Scenario: Given an index replacement that fails at `mv`, When a number is requested
  - Expected: Then the status is 2 and no number is output

- [ ] **T-02-14-04**: Keep the old value when the write fails
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and an `mv` that fails, When a number is requested
  - Expected: Then the index holds `7`

#### T-02-15: Reject further invalid arguments

- [ ] **T-02-15-01**: Reject a module name without a namespace
  - Target: `get_reserved_id`
  - Scenario: Given a bare module name, When a number is requested
  - Expected: Then the status is 1 with an error message

- [ ] **T-02-15-02**: Create no directory on an unknown kind
  - Target: `get_reserved_id`
  - Scenario: Given an existing module without `tasks/` and `temp/`, When a number is requested for the kind `x-id`
  - Expected: Then neither directory is created

#### T-02-16: Reject further broken index content

- [ ] **T-02-16-01**: Reject a leading space
  - Target: `get_reserved_id`
  - Scenario: Given an index holding a space followed by `7`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged

- [ ] **T-02-16-02**: Reject a trailing space
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` followed by a space, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged

- [ ] **T-02-16-03**: Reject a plus sign
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `+7`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged

- [ ] **T-02-16-04**: Reject a negative number
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `-7`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged

- [ ] **T-02-16-05**: Reject a second line with a number
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7`, one LF, and `8`, When a number is requested
  - Expected: Then the status is 2 and the file is unchanged

#### T-02-17: Stop on a stale `task-file` index

- [ ] **T-02-17-01**: Fail without issuing a number
  - Target: `get_reserved_id`
  - Scenario: Given a `task-file` index holding `3` and a file `task-07-a.tasks.md`, When a number is requested
  - Expected: Then the status is 2 and stdout holds no number

- [ ] **T-02-17-02**: Correct the stale index
  - Target: `get_reserved_id`
  - Scenario: Given a `task-file` index holding `3` and a file `task-07-a.tasks.md`, When a number is requested
  - Expected: Then the index holds `8`

#### T-02-18: Fail to write a new index

- [ ] **T-02-18-01**: Issue no number when the seeded index cannot be written
  - Target: `get_reserved_id`
  - Scenario: Given no index file and an `mv` that fails, When a number is requested
  - Expected: Then the status is 2 and no number is output

- [ ] **T-02-18-02**: Fail index creation when the index cannot be written
  - Target: `create_index_files`
  - Scenario: Given no index file and an `mv` that fails, When index creation is requested
  - Expected: Then the status is 2 and stderr names the path

#### T-02-19: Release exclusive access after a failed call

- [ ] **T-02-19-01**: Release the lock after a stale index
  - Target: `get_reserved_id`
  - Scenario: Given a stale index, When the call fails
  - Expected: Then no lock file remains in `temp/`

- [ ] **T-02-19-02**: Release the lock after broken content
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `abc`, When the call fails
  - Expected: Then no lock file remains in `temp/`

- [ ] **T-02-19-03**: Release the lock after a write failure
  - Target: `get_reserved_id`
  - Scenario: Given an index replacement that fails at `mv`, When the call fails
  - Expected: Then no lock file remains in `temp/`

#### T-02-20: Wait with the default limit

- [ ] **T-02-20-01**: Request no more than 180 seconds of waiting
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file, no wait override, and a `sleep` stub that adds up its arguments, When a number is requested
  - Expected: Then the status is 2 and the total is greater than 0 and at most 180 seconds

### [Edge] Edge Cases

#### T-02-21: Accept a permitted line ending

- [ ] **T-02-21-01**: Accept a value without a line ending
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` with no line ending, When a number is requested
  - Expected: Then the status is 0

- [ ] **T-02-21-02**: Accept a value followed by one LF
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and one LF, When a number is requested
  - Expected: Then the status is 0

- [ ] **T-02-21-03**: Accept a value followed by one CRLF
  - Target: `get_reserved_id`
  - Scenario: Given an index holding `7` and one CRLF, When a number is requested
  - Expected: Then the status is 0

#### T-02-22: Exceed the standard width

- [ ] **T-02-22-01**: Keep all digits of a wide task-id number
  - Target: `get_reserved_id`
  - Scenario: Given a `task-id` index holding `100`, When a number is requested
  - Expected: Then stdout is `100`

#### T-02-23: Index value at the stale boundary

- [ ] **T-02-23-01**: Treat a value equal to the highest number as stale
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `7` and a highest list `N-007`, When a number is requested
  - Expected: Then the status is 2

#### T-02-24: Index value above a number gap

- [ ] **T-02-24-01**: Keep a gap unused
  - Target: `get_reserved_id`
  - Scenario: Given an `n-id` index holding `10` and a highest list `N-007`, When a number is requested
  - Expected: Then stdout is `010`

#### T-02-25: Stale index of the task-id kind

- [ ] **T-02-25-01**: Count superseded tasks as used numbers
  - Target: `get_reserved_id`
  - Scenario: Given a `task-id` index holding `3` and a superseded task `T-05`, When a number is requested
  - Expected: Then the status is 2 and the index holds `6`

#### T-02-26: Default wait limit

- [ ] **T-02-26-01**: Bound the default wait at 3 minutes
  - Target: `reserved-id.lib.sh`
  - Scenario: Given no wait override, When the configured wait limit is read
  - Expected: Then it is greater than 0 and at most 180 seconds

#### T-02-27: Seed from a number with a leading zero

- [ ] **T-02-27-01**: Read a `task-file` number `08` as decimal
  - Target: `get_reserved_id`
  - Scenario: Given no `task-file` index and a file `task-08-a.tasks.md`, When a number is requested
  - Expected: Then stdout is `09`

### [Normal] Normal Cases

#### T-02-28: Lock names and index creation form

- [ ] **T-02-28-01**: Name the lock after the index
  - Target: `get_reserved_id`
  - Scenario: Given an `mv` wrapper that records the lock files, When an `n-id` number is requested
  - Expected: Then the recorded lock is `temp/tasks.n-tasklist.index.lock`

- [ ] **T-02-28-02**: Shorten the wait by variable
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file, `DECKRD_LOCK_WAIT=1`, and a `sleep` stub that adds up its arguments, When a number is requested
  - Expected: Then the status is 2 and the total is at most 1 second

- [ ] **T-02-28-03**: Create indexes for a module directory
  - Target: `create_index_files`
  - Scenario: Given a module directory without index files, When the function runs with that directory
  - Expected: Then the three index files exist under its `tasks/`

### [Edge] Edge Cases

#### T-02-29: Wait variable above the limit

- [ ] **T-02-29-01**: Keep the upper limit
  - Target: `get_reserved_id`
  - Scenario: Given a leftover lock file, `DECKRD_LOCK_WAIT=600`, and a `sleep` stub that adds up its arguments, When a number is requested
  - Expected: Then the status is 2 and the total is greater than 0 and at most 180 seconds

---

## Coverage Check

| Source                                                 | Task IDs                                                                     |
| ------------------------------------------------------ | ---------------------------------------------------------------------------- |
| NUM R-001                                              | T-02-10-01 to T-02-10-05                                                     |
| NUM R-002                                              | T-02-03-01, T-02-03-02                                                       |
| NUM R-003                                              | T-02-04-01 to T-02-04-03, T-02-08-01, T-02-19-01 to T-02-19-03               |
| NUM R-004                                              | T-02-11-01 to T-02-11-06, T-02-26-01                                         |
| NUM R-005                                              | T-02-02-01 to T-02-02-07, T-02-07-01, T-02-07-02, T-02-27-01                 |
| NUM R-006                                              | T-02-12-01 to T-02-12-06, T-02-16-01 to T-02-16-05, T-02-21-01 to T-02-21-03 |
| NUM R-007                                              | T-02-01-02, T-02-14-04                                                       |
| NUM R-008                                              | T-02-01-01, T-02-01-03, T-02-01-04, T-02-22-01                               |
| NUM R-014                                              | T-02-13-01 to T-02-13-03, T-02-17-01, T-02-17-02, T-02-23-01, T-02-25-01     |
| NUM R-015                                              | T-02-14-01 to T-02-14-04, T-02-18-01, T-02-18-02                             |
| NUM R-028                                              | T-02-05-05, T-02-05-06                                                       |
| NUM R-030                                              | T-02-02-08, T-02-02-09                                                       |
| NUM 3.1 existing numbers                               | T-02-02-01 to T-02-02-05                                                     |
| NUM 3.2 uniqueness, module independence                | T-02-01-05 to T-02-01-07                                                     |
| NUM 3.2 atomic update                                  | T-02-14-03, T-02-14-04                                                       |
| NUM 3.2 single numbering source                        | T-02-01-08                                                                   |
| NUM 3.2 same behavior per plugin                       | T-02-06-01, T-02-09-01                                                       |
| Edge Case: unknown kind                                | T-02-10-03                                                                   |
| Edge Case: empty or non-numeric index                  | T-02-12-01, T-02-12-02                                                       |
| Edge Case: N-xx index holds 7                          | T-02-01-01, T-02-01-02                                                       |
| Edge Case: T-xx index holds 100                        | T-02-22-01                                                                   |
| Edge Case: T-xx index missing, tasks up to T-05        | T-02-02-02                                                                   |
| Edge Case: missing index, no existing number           | T-02-02-06                                                                   |
| Edge Case: leftover exclusive access                   | T-02-11-01                                                                   |
| Edge Case: task writing fails after a number was taken | T-02-01-05                                                                   |
| Edge Case: stale N-xx index                            | T-02-13-01 to T-02-13-03                                                     |
| Edge Case: index holds `008`                           | T-02-12-03, T-02-12-06                                                       |
| DD-01 (promoted to DR-04)                              | T-02-01-02                                                                   |
| DD-03 (promoted to DR-10)                              | T-02-01-08                                                                   |
| DR-04                                                  | T-02-01-02                                                                   |
| DR-11 (gaps are not reused)                            | T-02-24-01                                                                   |
| DR-13                                                  | T-02-11-05, T-02-12-06, T-02-13-02, T-02-14-03                               |
| DR-33                                                  | T-02-11-03                                                                   |
| DR-51                                                  | T-02-05-01 to T-02-05-04                                                     |
| DR-56                                                  | T-02-26-01                                                                   |
| DR-62 index creation, seeding, library                 | T-02-02-08, T-02-02-09, T-02-05-05, T-02-05-06                               |
| Plan 416 Phase 0 commit 1, DR-45 (CI triggers)         | T-01-01-01 to T-01-03-02                                                     |
| NUM R-001, 3.1 module form                             | T-02-15-01, T-02-15-02                                                       |
| NUM R-004, DR-56                                       | T-02-20-01                                                                   |
| DR-68                                                  | T-02-28-01, T-02-28-02, T-02-28-03, T-02-29-01                               |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-01        | 4      | 1     | 2    | [OK]   |
| T-02        | 36     | 39    | 10   | [OK]   |
