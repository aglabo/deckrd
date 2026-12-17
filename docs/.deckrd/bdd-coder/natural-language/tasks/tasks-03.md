---
title: "Implementation Tasks"
module: "bdd-coder/natural-language"
status: Active
created: "2026-12-17 00:00:00"
source: specifications.md
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> Implementation tasks derived from specifications.
> Each task is one unit test case (`it()` block).
>
> Part 3 of 5: Issue #417, T-13 to T-16.
> `<B>` is `skills/bdd-coder/skills/bdd-coder`.

---

## Task Summary

| Test Target                 | Scenarios | Cases | Status  |
| --------------------------- | --------- | ----- | ------- |
| T-13: `get-reserved-id.sh`  | 13        | 30    | pending |
| T-14: `setup-module.sh`     | 13        | 35    | pending |
| T-15: `id-manager` (assign) | 7         | 13    | pending |
| T-16: `write-records.sh`    | 10        | 22    | pending |

---

## T-13: `get-reserved-id.sh`

Issue #417, Phase 1, Commit 1: `feat(bdd-coder/scripts): replace reserve-n-id.sh with get-reserved-id.sh`

### [Normal] Normal Cases

#### T-13-01: Issue a number from a valid index

- [ ] **T-13-01-01**: Return the padded `N-xx` number
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When an `n-id` is requested
  - Expected: Then stdout is `007` and the exit status is 0

- [ ] **T-13-01-02**: Advance the index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When an `n-id` is requested
  - Expected: Then the index holds `8`

- [ ] **T-13-01-03**: Pad a `T-xx` number to 2 digits
  - Target: `get-reserved-id.sh`
  - Scenario: Given a `task-id` index holding `5`, When a `task-id` is requested
  - Expected: Then stdout is `05`

- [ ] **T-13-01-04**: Pad a task file number to 2 digits
  - Target: `get-reserved-id.sh`
  - Scenario: Given a `task-file` index holding `3`, When a `task-file` number is requested
  - Expected: Then stdout is `03`

- [ ] **T-13-01-05**: Leave other modules unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given two modules with index files, When a number is requested for the first module
  - Expected: Then the index files of the second module are unchanged

- [ ] **T-13-01-06**: Write no reservation record
  - Target: `get-reserved-id.sh`
  - Scenario: Given an empty local data directory, When an `n-id` is requested
  - Expected: Then no `id-reservations/` entry is created

#### T-13-02: Replace the old reservation script

- [ ] **T-13-02-01**: Keep the wrapper identical in both plugins
  - Target: `get-reserved-id.sh`
  - Scenario: Given the deckrd and bdd-coder copies of the wrapper, When the shared copy check compares them
  - Expected: Then the two files are identical

- [ ] **T-13-02-02**: Remove the old script
  - Target: `get-reserved-id.sh`
  - Scenario: Given the bdd-coder scripts directory, When it is inspected
  - Expected: Then `reserve-n-id.sh` does not exist

- [ ] **T-13-02-03**: Remove references to the old script
  - Target: `get-reserved-id.sh`
  - Scenario: Given all files of the bdd-coder plugin, When they are searched for `reserve-n-id`
  - Expected: Then no file matches

- [ ] **T-13-02-04**: Point id-manager at the wrapper
  - Target: `get-reserved-id.sh`
  - Scenario: Given the id-manager role file, When its numbering step is inspected
  - Expected: Then it calls `get-reserved-id.sh`

### [Error] Error Cases

#### T-13-03: Invalid arguments

- [ ] **T-13-03-01**: Reject an unknown kind
  - Target: `get-reserved-id.sh`
  - Scenario: Given an existing module, When the kind `bogus` is requested
  - Expected: Then the exit status is 1 with an error message

- [ ] **T-13-03-02**: Reject a missing kind
  - Target: `get-reserved-id.sh`
  - Scenario: Given an existing module, When the script runs without a kind
  - Expected: Then the exit status is 1

- [ ] **T-13-03-03**: Reject a call without arguments
  - Target: `get-reserved-id.sh`
  - Scenario: Given a docs directory, When the script runs without arguments
  - Expected: Then the exit status is 1

- [ ] **T-13-03-04**: Reject an unknown module
  - Target: `get-reserved-id.sh`
  - Scenario: Given no module `ns/none`, When an `n-id` is requested for it
  - Expected: Then the exit status is 1

- [ ] **T-13-03-05**: Create nothing for an unknown module
  - Target: `get-reserved-id.sh`
  - Scenario: Given no module `ns/none`, When an `n-id` is requested for it
  - Expected: Then no directory or file is created

#### T-13-04: Broken index content

- [ ] **T-13-04-01**: Reject an empty index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an empty index file, When a number is requested
  - Expected: Then the exit status is 2

- [ ] **T-13-04-02**: Name a non-numeric index file
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `abc`, When a number is requested
  - Expected: Then the error message names the index path

- [ ] **T-13-04-03**: Leave a padded index unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `008`, When a number is requested
  - Expected: Then the file still holds `008`

- [ ] **T-13-04-04**: Reject zero
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `0`, When a number is requested
  - Expected: Then the exit status is 2

- [ ] **T-13-04-05**: Reject a second line
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `7` and `8` on two lines, When a number is requested
  - Expected: Then the exit status is 2

#### T-13-05: Exclusive access is not obtained

- [ ] **T-13-05-01**: Fail after the bounded wait
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait, When a number is requested
  - Expected: Then the exit status is 2

- [ ] **T-13-05-02**: Name both paths
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait, When a number is requested
  - Expected: Then the error message names the index path and the lock file path

- [ ] **T-13-05-03**: Keep the lock and the index
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait, When a number is requested
  - Expected: Then the lock file remains and the index is unchanged

#### T-13-06: The numbering store fails

- [ ] **T-13-06-01**: Fail when a directory cannot be created
  - Target: `get-reserved-id.sh`
  - Scenario: Given a regular file at the module `tasks` path, When a number is requested
  - Expected: Then the exit status is 2 and no number is output

#### T-13-07: Stale index

- [ ] **T-13-07-01**: Issue no number from a stale index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `3` and a list numbered 7, When an `n-id` is requested
  - Expected: Then the exit status is 2 and no number is output

- [ ] **T-13-07-02**: Correct the stale index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `3` and a list numbered 7, When an `n-id` is requested
  - Expected: Then the index holds `8`

### [Edge] Edge Cases

#### T-13-08: Line endings and width

- [ ] **T-13-08-01**: Accept a CRLF ending
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7` followed by CRLF, When an `n-id` is requested
  - Expected: Then stdout is `007`

- [ ] **T-13-08-02**: Keep all digits of a wide number
  - Target: `get-reserved-id.sh`
  - Scenario: Given a `task-id` index holding `100`, When a `task-id` is requested
  - Expected: Then stdout is `100`

#### T-13-09: Missing `n-id` index without lists

- [ ] **T-13-09-01**: Start at 1
  - Target: `get-reserved-id.sh`
  - Scenario: Given no index and no basic task list, When an `n-id` is requested
  - Expected: Then stdout is `001`

#### T-13-10: Missing index with existing numbers

- [ ] **T-13-10-01**: Seed from basic task list names
  - Target: `get-reserved-id.sh`
  - Scenario: Given no `n-id` index and a list `N-007`, When an `n-id` is requested
  - Expected: Then stdout is `008`

- [ ] **T-13-10-02**: Seed from `tasks.md`
  - Target: `get-reserved-id.sh`
  - Scenario: Given no `task-id` index and a `tasks.md` holding `T-09`, When a `task-id` is requested
  - Expected: Then stdout is `10`

#### T-13-11: Missing module directory

- [ ] **T-13-11-01**: Create a missing `temp/`
  - Target: `get-reserved-id.sh`
  - Scenario: Given a module without `temp/`, When a number is requested
  - Expected: Then `temp/` exists afterwards

#### T-13-12: Missing `tasks/` directory

- [ ] **T-13-12-01**: Create a missing `tasks/`
  - Target: `get-reserved-id.sh`
  - Scenario: Given a module without `tasks/`, When a number is requested
  - Expected: Then `tasks/` exists afterwards

#### T-13-13: Concurrent calls

- [ ] **T-13-13-01**: Never issue a number twice
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When two calls run at the same time
  - Expected: Then the outputs are `007` and `008`

---

## T-14: `setup-module.sh`

Issue #417, Phase 1, Commit 2: `feat(bdd-coder/scripts): add setup-module.sh`

### [Normal] Normal Cases

#### T-14-01: Create a new module

- [ ] **T-14-01-01**: Create only the three items
  - Target: `setup-module.sh`
  - Scenario: Given no module `feature-x`, When the script runs with `feature-x`
  - Expected: Then the natural-language module holds only `tasks/`, `temp/` and `workspaces/module/module.md`

- [ ] **T-14-01-02**: Record the test scope
  - Target: `setup-module.sh`
  - Scenario: Given no module `feature-x`, When the script runs with `feature-x`
  - Expected: Then `module.md` declares the scope `FX`

- [ ] **T-14-01-03**: Show the test scope
  - Target: `setup-module.sh`
  - Scenario: Given no module `feature-x`, When the script runs with `feature-x`
  - Expected: Then the output contains `FX`

- [ ] **T-14-01-04**: Ignore a same name in another namespace
  - Target: `setup-module.sh`
  - Scenario: Given an inactive module `app/logger`, When the script runs with `logger`
  - Expected: Then a natural-language module `logger` is created

#### T-14-02: Reuse an existing module

- [ ] **T-14-02-01**: Keep existing task records
  - Target: `setup-module.sh`
  - Scenario: Given a natural-language module with a task file and a basic task list, When the script runs with its name
  - Expected: Then both files are unchanged

- [ ] **T-14-02-02**: Keep the declaration
  - Target: `setup-module.sh`
  - Scenario: Given a natural-language module with a declared scope, When the script runs with its name
  - Expected: Then `module.md` is unchanged

#### T-14-03: Run without `--activate`

- [ ] **T-14-03-01**: Leave the session record unchanged
  - Target: `setup-module.sh`
  - Scenario: Given a session record with an active module, When the script runs without `--activate`
  - Expected: Then the session record is unchanged

#### T-14-04: Activate an unregistered module

- [ ] **T-14-04-01**: Register and activate
  - Target: `setup-module.sh`
  - Scenario: Given no session entry for `feature-x`, When the script runs with `--activate`
  - Expected: Then `feature-x` has an entry and is the active module

- [ ] **T-14-04-02**: Keep other entries
  - Target: `setup-module.sh`
  - Scenario: Given session entries for other modules, When the script runs with `--activate`
  - Expected: Then those entries are unchanged

- [ ] **T-14-04-03**: Keep progress records
  - Target: `setup-module.sh`
  - Scenario: Given an unfinished `bdd_coder` record, When the script runs with `--activate`
  - Expected: Then the record is unchanged

- [ ] **T-14-04-04**: Add no module file at registration
  - Target: `setup-module.sh`
  - Scenario: Given an existing unregistered natural-language module, When the script runs with `--activate`
  - Expected: Then the module file list is unchanged

#### T-14-05: Activate a registered module

- [ ] **T-14-05-01**: Keep the existing entry
  - Target: `setup-module.sh`
  - Scenario: Given a session entry with recorded progress, When the script runs with `--activate`
  - Expected: Then the entry is unchanged and the module is active

#### T-14-06: Normalize the name

- [ ] **T-14-06-01**: Lowercase and replace spaces
  - Target: `setup-module.sh`
  - Scenario: Given the name `My Feature`, When the script runs
  - Expected: Then the module name is `my-feature`

- [ ] **T-14-06-02**: Replace other characters
  - Target: `setup-module.sh`
  - Scenario: Given the name `api.v2`, When the script runs
  - Expected: Then the module name is `api-v`

- [ ] **T-14-06-03**: Merge repeated hyphens
  - Target: `setup-module.sh`
  - Scenario: Given the name `log--viewer`, When the script runs
  - Expected: Then the module name is `log-viewer`

- [ ] **T-14-06-04**: Trim end hyphens
  - Target: `setup-module.sh`
  - Scenario: Given the name `-logger-`, When the script runs
  - Expected: Then the module name is `logger`

#### T-14-07: Derive the test scope

- [ ] **T-14-07-01**: Use initials of underscore-separated words
  - Target: `setup-module.sh`
  - Scenario: Given the name `log_viewer`, When the module is created
  - Expected: Then the scope is `LV`

- [ ] **T-14-07-02**: Use the first 3 characters of one word
  - Target: `setup-module.sh`
  - Scenario: Given the name `logging`, When the module is created
  - Expected: Then the scope is `LOG`

- [ ] **T-14-07-03**: Limit initials to 4
  - Target: `setup-module.sh`
  - Scenario: Given the name `one-two-three-four-five`, When the module is created
  - Expected: Then the scope is `OTTF`

### [Error] Error Cases

#### T-14-08: Name stays invalid

- [ ] **T-14-08-01**: Reject digits only
  - Target: `setup-module.sh`
  - Scenario: Given the name `123`, When the script runs
  - Expected: Then it exits non-zero with a name error

- [ ] **T-14-08-02**: Reject symbols only
  - Target: `setup-module.sh`
  - Scenario: Given the name `!!!`, When the script runs
  - Expected: Then it exits non-zero with a name error

- [ ] **T-14-08-03**: Reject a leading underscore
  - Target: `setup-module.sh`
  - Scenario: Given the name `_cache`, When the script runs
  - Expected: Then it exits non-zero with a name error

- [ ] **T-14-08-04**: Reject a one-character scope
  - Target: `setup-module.sh`
  - Scenario: Given the name `x`, When the script runs
  - Expected: Then it exits non-zero with a name error

- [ ] **T-14-08-05**: Create no module for an invalid name
  - Target: `setup-module.sh`
  - Scenario: Given the name `123`, When the script runs
  - Expected: Then no module directory is created

- [ ] **T-14-08-06**: Register nothing for an invalid name
  - Target: `setup-module.sh`
  - Scenario: Given the name `_cache`, When the script runs with `--activate`
  - Expected: Then the session record is unchanged

#### T-14-09: Missing name

- [ ] **T-14-09-01**: Reject a call without a name
  - Target: `setup-module.sh`
  - Scenario: Given a docs directory, When the script runs without arguments
  - Expected: Then it exits non-zero and creates nothing

### [Edge] Edge Cases

#### T-14-10: Scope collision

- [ ] **T-14-10-01**: Suffix a scope declared by a module
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` in a module declaration, When `logging` is created
  - Expected: Then the scope is `LOG2`

- [ ] **T-14-10-02**: Suffix a scope recorded in the session
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` only in the session record, When `logging` is created
  - Expected: Then the scope is `LOG2`

- [ ] **T-14-10-03**: Use the smallest unused number
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` and `LOG2` in use, When `logging` is created
  - Expected: Then the scope is `LOG3`

- [ ] **T-14-10-04**: Shorten a 4-character base
  - Target: `setup-module.sh`
  - Scenario: Given `OTTF` in use, When `one-two-three-four` is created
  - Expected: Then the scope is `OTT2`

#### T-14-11: Adjusted scope is reported

- [ ] **T-14-11-01**: Show the suffixed scope
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` in use, When `logging` is created
  - Expected: Then the output contains `LOG2`

#### T-14-12: Module left empty by an earlier run

- [ ] **T-14-12-01**: Reuse the empty module
  - Target: `setup-module.sh`
  - Scenario: Given a natural-language module without task records, When the script runs with its name
  - Expected: Then it exits 0 and reuses that module

#### T-14-13: Shortest valid name

- [ ] **T-14-13-01**: Accept a two-character name
  - Target: `setup-module.sh`
  - Scenario: Given the name `ui`, When the module is created
  - Expected: Then the scope is `UI`

---

## T-15: `id-manager` (assign)

Issue #417, Phase 2, Commit 1: `feat(bdd-coder/id-manager): assign all IDs before writing`

> The plan names no script for this commit, and agent calls of scripts have no automated test.
> Verify these cases by running the role on a fixture module.

### [Normal] Normal Cases

#### T-15-01: Assign every ID before writing

- [ ] **T-15-01-01**: Take all three kinds of number
  - Target: `id-manager`
  - Scenario: Given a decomposed request with one task and one list, When IDs are assigned
  - Expected: Then it returns one `task-<xx>`, one `T-xx` and one `N-xx` number

- [ ] **T-15-01-02**: Write no record during assignment
  - Target: `id-manager`
  - Scenario: Given a decomposed request, When IDs are assigned
  - Expected: Then no task file or basic task list exists yet

- [ ] **T-15-01-03**: Give each task its own number
  - Target: `id-manager`
  - Scenario: Given a request with two basic requirement tasks, When IDs are assigned
  - Expected: Then the two `T-xx` numbers are consecutive

- [ ] **T-15-01-04**: Give each list its own number
  - Target: `id-manager`
  - Scenario: Given a task with two basic task lists, When IDs are assigned
  - Expected: Then the two `N-xx` numbers are consecutive

#### T-15-02: Continue existing numbers

- [ ] **T-15-02-01**: Follow the module's `T-xx`
  - Target: `id-manager`
  - Scenario: Given an active module whose tasks end at `T-05`, When one task is assigned
  - Expected: Then it gets `T-06`

### [Error] Error Cases

#### T-15-03: A number cannot be issued

- [ ] **T-15-03-01**: Write no record
  - Target: `id-manager`
  - Scenario: Given a broken `n-id` index, When IDs are assigned
  - Expected: Then no task file or basic task list is written

- [ ] **T-15-03-02**: Report the failure
  - Target: `id-manager`
  - Scenario: Given a broken `n-id` index, When IDs are assigned
  - Expected: Then the output reports the numbering failure with the index path

#### T-15-04: Leftover `tasks.md`

- [ ] **T-15-04-01**: Stop with the update command
  - Target: `id-manager`
  - Scenario: Given a module holding `tasks.md`, When IDs are assigned
  - Expected: Then it stops with an error naming `/deckrd update --update`

- [ ] **T-15-04-02**: Take no number
  - Target: `id-manager`
  - Scenario: Given a module holding `tasks.md`, When IDs are assigned
  - Expected: Then all index files are unchanged

### [Edge] Edge Cases

#### T-15-05: New module without index files

- [ ] **T-15-05-01**: Start numbering on demand
  - Target: `id-manager`
  - Scenario: Given a new natural-language module, When IDs are assigned
  - Expected: Then the IDs start at `task-01`, `T-01` and `N-001`

#### T-15-06: Failure after some numbers were taken

- [ ] **T-15-06-01**: Keep taken numbers as gaps
  - Target: `id-manager`
  - Scenario: Given a broken `n-id` index, When assignment fails after a `T-xx` was taken
  - Expected: Then the `task-id` index stays advanced

- [ ] **T-15-06-02**: Do not reissue a skipped number
  - Target: `id-manager`
  - Scenario: Given a failed run that took `T-01`, When the next run assigns a task after the index repair
  - Expected: Then the task gets `T-02`

#### T-15-07: Single numbering source

- [ ] **T-15-07-01**: Keep no separate reservation
  - Target: `id-manager`
  - Scenario: Given an empty local data directory, When IDs are assigned
  - Expected: Then no `id-reservations/` entry is created

---

## T-16: `write-records.sh`

Issue #417, Phase 2, Commit 2: `feat(bdd-coder/tasklist-builder): write the task file and basic task lists to tasks/`

> The plan does not name the writing script or the shared slug function.
> `write-records.sh` and `make_slug` are names chosen by this task list.

### [Normal] Normal Cases

#### T-16-01: Write the task file of a request

- [ ] **T-16-01-01**: Put all tasks in one new file
  - Target: `write-records.sh`
  - Scenario: Given content with two basic requirement tasks, When the records are written
  - Expected: Then one new `task-<xx>-<slug>.tasks.md` holds both tasks

- [ ] **T-16-01-02**: Mark the request source
  - Target: `write-records.sh`
  - Scenario: Given request content, When the records are written
  - Expected: Then the task file frontmatter has `source: natural-language`

- [ ] **T-16-01-03**: Keep earlier task files
  - Target: `write-records.sh`
  - Scenario: Given a module with an earlier task file, When a new request is written
  - Expected: Then the earlier file is unchanged

- [ ] **T-16-01-04**: Use the same scheme for the active module
  - Target: `write-records.sh`
  - Scenario: Given the active module as target, When the records are written
  - Expected: Then the files are in that module's `tasks/`

#### T-16-02: Write the basic task lists

- [ ] **T-16-02-01**: Write one file per list
  - Target: `write-records.sh`
  - Scenario: Given a task with two lists, When the records are written
  - Expected: Then two `N-<xx>-<slug>.tasklist.md` files exist in `tasks/`

- [ ] **T-16-02-02**: Name the parent task
  - Target: `write-records.sh`
  - Scenario: Given a list under `T-01`, When the records are written
  - Expected: Then its frontmatter has `parent: T-01`

- [ ] **T-16-02-03**: Give Scenario IDs
  - Target: `write-records.sh`
  - Scenario: Given list `N-007` with two items, When the records are written
  - Expected: Then the items are `N-007-01` and `N-007-02`

- [ ] **T-16-02-04**: Set the Scope
  - Target: `write-records.sh`
  - Scenario: Given the module `logger`, When a list is written
  - Expected: Then the Scope of every item is `logger`

#### T-16-03: Side effects

- [ ] **T-16-03-01**: Keep old temporary lists
  - Target: `write-records.sh`
  - Scenario: Given lists under `<temp_dir>/tasklist/`, When the records are written
  - Expected: Then those lists are unchanged

- [ ] **T-16-03-02**: Take no number
  - Target: `write-records.sh`
  - Scenario: Given content with assigned IDs, When the records are written
  - Expected: Then all index files are unchanged

- [ ] **T-16-03-03**: Keep records trackable
  - Target: `write-records.sh`
  - Scenario: Given the repository ignore rules, When the written files are checked with `git check-ignore`
  - Expected: Then no written file is ignored

- [ ] **T-16-03-04**: Produce a reproducible result
  - Target: `write-records.sh`
  - Scenario: Given identical content and identical empty modules, When the script runs on each
  - Expected: Then the written files are byte-identical

#### T-16-04: Build slugs

- [ ] **T-16-04-01**: Make a kebab-case slug
  - Target: `make_slug`
  - Scenario: Given the summary `Add Login Form`, When the slug is made
  - Expected: Then it is `add-login-form`

- [ ] **T-16-04-02**: Keep at most 4 words
  - Target: `make_slug`
  - Scenario: Given the summary `add a new login form page`, When the slug is made
  - Expected: Then it is `add-a-new-login`

- [ ] **T-16-04-03**: Use snake_case where required
  - Target: `make_slug`
  - Scenario: Given a use that does not permit kebab-case, When a slug is made from `add login form`
  - Expected: Then it is `add_login_form`

- [ ] **T-16-04-04**: Apply the slug form to list names
  - Target: `write-records.sh`
  - Scenario: Given a list summary of six words, When the list is written
  - Expected: Then its file name slug has 4 words

### [Error] Error Cases

#### T-16-05: Unknown target module

- [ ] **T-16-05-01**: Write nothing for an unknown module
  - Target: `write-records.sh`
  - Scenario: Given a module that does not exist, When the script runs
  - Expected: Then it exits non-zero and creates no file

#### T-16-06: Missing content

- [ ] **T-16-06-01**: Reject a call without content
  - Target: `write-records.sh`
  - Scenario: Given an existing module, When the script runs with empty content
  - Expected: Then it exits non-zero and writes no record

### [Edge] Edge Cases

#### T-16-07: Long slug source

- [ ] **T-16-07-01**: Cut after a whole word
  - Target: `make_slug`
  - Scenario: Given four words whose slug exceeds 40 characters, When the slug is made
  - Expected: Then it ends at the last whole word within 40 characters

#### T-16-08: Slug at the limit

- [ ] **T-16-08-01**: Keep a 40-character slug
  - Target: `make_slug`
  - Scenario: Given four words that form exactly 40 characters, When the slug is made
  - Expected: Then all four words are kept

#### T-16-09: Wide number

- [ ] **T-16-09-01**: Keep all digits
  - Target: `write-records.sh`
  - Scenario: Given the assigned list number `1000`, When the list is written
  - Expected: Then the file name starts with `N-1000-`

#### T-16-10: Missing target directory

- [ ] **T-16-10-01**: Prepare the areas before writing
  - Target: `write-records.sh`
  - Scenario: Given a module without `tasks/`, When the records are written
  - Expected: Then `tasks/` is created and holds the records

---

## Coverage Check

| Source                                      | Task IDs                             |
| ------------------------------------------- | ------------------------------------ |
| NUM R-001 (invalid arguments)               | T-13-03-01 to T-13-03-05             |
| NUM R-002 (missing directories)             | T-13-11-01, T-13-12-01               |
| NUM R-003, R-007 (exclusive update)         | T-13-01-02, T-13-13-01               |
| NUM R-004 (lock wait)                       | T-13-05-01 to T-13-05-03             |
| NUM R-005 (missing index)                   | T-13-09-01, T-13-10-01, T-13-10-02   |
| NUM R-006 (broken index)                    | T-13-04-01 to T-13-04-05, T-13-08-01 |
| NUM R-008 (padded output)                   | T-13-01-01, T-13-01-03, T-13-01-04   |
| NUM R-010 (`T-xx` continuation)             | T-15-02-01                           |
| NUM R-014 (stale index)                     | T-13-07-01, T-13-07-02               |
| NUM R-015 (store failure)                   | T-13-06-01                           |
| NUM R-020 (leftover `tasks.md`)             | T-15-04-01, T-15-04-02               |
| NUM Edge: unknown kind                      | T-13-03-01                           |
| NUM Edge: empty or non-numeric index        | T-13-04-01, T-13-04-02               |
| NUM Edge: `N-xx` index holds 7              | T-13-01-01, T-13-01-02               |
| NUM Edge: `T-xx` index holds 100            | T-13-08-02                           |
| NUM Edge: missing index                     | T-13-09-01, T-13-10-01               |
| NUM Edge: concurrent calls                  | T-13-13-01                           |
| NUM Edge: leftover lock                     | T-13-05-01                           |
| NUM Edge: stale index                       | T-13-07-01, T-13-07-02               |
| NUM Edge: index holds `008`                 | T-13-04-03                           |
| MOD R-001 (normalization)                   | T-14-06-01 to T-14-06-04             |
| MOD R-002 (invalid name)                    | T-14-08-01 to T-14-08-06             |
| MOD R-005 (reuse)                           | T-14-02-01, T-14-02-02               |
| MOD R-006 (new module)                      | T-14-01-01                           |
| MOD R-009 (registration)                    | T-14-04-01 to T-14-05-01             |
| MOD R-013 (scope collision)                 | T-14-10-01 to T-14-10-04             |
| MOD R-014 (record and show scope)           | T-14-01-02, T-14-01-03, T-14-11-01   |
| MOD Edge: "My Feature"                      | T-14-06-01                           |
| MOD Edge: no valid letter                   | T-14-08-01                           |
| MOD Edge: leading underscore                | T-14-08-03                           |
| MOD Edge: same name in another namespace    | T-14-01-04                           |
| MOD Edge: module already exists             | T-14-02-01                           |
| MOD Edge: earlier run recorded no tasks     | T-14-12-01                           |
| MOD Edge: reused module has a session entry | T-14-05-01                           |
| REC R-003 (assign before write)             | T-15-01-01, T-15-01-02               |
| REC R-004, R-024 (task file)                | T-16-01-01, T-16-01-02               |
| REC R-005, R-006 (lists and Scope)          | T-16-02-01 to T-16-02-04             |
| REC R-021 (numbering failure)               | T-15-03-01, T-15-03-02, T-15-06-01   |
| REC Edge: several tasks in one request      | T-16-01-01                           |
| REC Edge: module already holds task files   | T-16-01-03                           |
| REC Edge: target is the active module       | T-16-01-04                           |
| REC Edge: old temporary lists               | T-16-03-01                           |
| REC Edge: recording fails after assignment  | T-15-06-01, T-15-06-02               |
| REC DD-01 to DD-06                          | None Active (all promoted)           |
| NUM DD-01 to DD-03                          | None Active (all promoted)           |
| DR-02                                       | T-16-01-04                           |
| DR-04, DR-10                                | T-13-01-01 to T-13-01-06             |
| DR-06                                       | T-16-02-01, T-16-02-02               |
| DR-13                                       | T-13-05-03, T-13-06-01, T-13-07-02   |
| DR-15                                       | T-14-08-05                           |
| DR-17                                       | T-14-01-01, T-14-10-01               |
| DR-18, DR-36                                | T-14-04-02 to T-14-04-04             |
| DR-33, DR-56                                | T-13-05-01, T-13-05-02               |
| DR-34                                       | T-15-01-02                           |
| DR-38                                       | T-14-07-01 to T-14-07-03             |
| DR-44                                       | T-16-01-02                           |
| DR-46                                       | T-16-03-04                           |
| DR-57                                       | T-16-04-01 to T-16-04-04, T-16-07-01 |

Rules that belong to other plan commits are left to the other parts of this task list.
Examples are MOD R-003, R-004, R-007, R-008, R-010 to R-012 and REC R-001, R-002, R-007, R-018.
No `Extension` rows apply.

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-13        | 10     | 16    | 9    | [OK]   |
| T-14        | 19     | 7     | 8    | [OK]   |
| T-15        | 5      | 4     | 4    | [OK]   |
| T-16        | 16     | 2     | 4    | [OK]   |
