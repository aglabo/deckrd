---
title: "Implementation Tasks: #417 Phase 1, shared wrapper and module selection"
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
> Issue #417, Phase 1: shared wrapper and module selection. Plan: `implementation-417-bdd-coder.md`.
> Implement in task ID order. See `tasks-index.md` for the order of the files.
> Cases that read a document are static checks. They do not prove that the agent follows the text.
> Rule prefixes: NUM = numbering, MOD = module, REC = recording, RES = resolution.
> Script and function names follow DR-60.

---

## Task Summary

| Test Target                                                                       | Scenarios | Cases | Status  |
| --------------------------------------------------------------------------------- | --------- | ----- | ------- |
| T-16: `get-reserved-id.sh` (#417, Phase 1, Commit 1)                              | 15        | 36    | pending |
| T-17: `setup-module.sh` (#417, Phase 1, Commit 2)                                 | 22        | 45    | pending |
| T-18: `module-builder` agent and role (#417, Phase 1, Commit 3)                   | 8         | 13    | pending |
| T-19: module selection and switch question in the skill (#417, Phase 1, Commit 4) | 16        | 20    | pending |

---

## T-16: `get-reserved-id.sh` (#417, Phase 1, Commit 1)

> Commit: `feat(bdd-coder/scripts): replace reserve-n-id.sh with get-reserved-id.sh`

### [Normal] Normal Cases

#### T-16-01: Issue a number from a valid index

- [ ] **T-16-01-01**: Return the padded `N-xx` number
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When an `n-id` is requested
  - Expected: Then stdout is `007` and the exit status is 0

- [ ] **T-16-01-02**: Advance the index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When an `n-id` is requested
  - Expected: Then the index holds `8`

- [ ] **T-16-01-03**: Pad a `T-xx` number to 2 digits
  - Target: `get-reserved-id.sh`
  - Scenario: Given a `task-id` index holding `5`, When a `task-id` is requested
  - Expected: Then stdout is `05`

- [ ] **T-16-01-04**: Pad a task file number to 2 digits
  - Target: `get-reserved-id.sh`
  - Scenario: Given a `task-file` index holding `3`, When a `task-file` number is requested
  - Expected: Then stdout is `03`

- [ ] **T-16-01-05**: Leave other modules unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given two modules with index files, When a number is requested for the first module
  - Expected: Then the index files of the second module are unchanged

- [ ] **T-16-01-06**: Write no reservation record
  - Target: `get-reserved-id.sh`
  - Scenario: Given an empty local data directory, When an `n-id` is requested
  - Expected: Then no `id-reservations/` entry is created

#### T-16-02: Replace the old reservation script

- [ ] **T-16-02-01**: Keep the wrapper identical in both plugins
  - Target: `get-reserved-id.sh`
  - Scenario: Given the deckrd and bdd-coder copies of the wrapper, When the shared copy check compares them
  - Expected: Then the two files are identical

- [ ] **T-16-02-02**: Remove the old script
  - Target: `get-reserved-id.sh`
  - Scenario: Given the bdd-coder scripts directory, When it is inspected
  - Expected: Then `reserve-n-id.sh` does not exist

- [ ] **T-16-02-03**: Remove references to the old script
  - Target: `get-reserved-id.sh`
  - Scenario: Given all files of the bdd-coder plugin outside `__tests__/`, When they are searched for `reserve-n-id`
  - Expected: Then no file matches

- [ ] **T-16-02-04**: Point id-manager at the wrapper
  - Target: `get-reserved-id.sh`
  - Scenario: Given the id-manager role file, When its numbering step is inspected
  - Expected: Then it calls `get-reserved-id.sh`

#### T-16-03: id-manager calls the wrapper

- [ ] **T-16-03-01**: Pass the module and the kind (static check)
  - Target: `id-manager` role
  - Scenario: Given the id-manager role file, When its numbering command is read
  - Expected: Then it passes `<ns>/<module>` and a kind to `get-reserved-id.sh`

### [Error] Error Cases

#### T-16-04: Invalid arguments

- [ ] **T-16-04-01**: Reject an unknown kind
  - Target: `get-reserved-id.sh`
  - Scenario: Given an existing module, When the kind `bogus` is requested
  - Expected: Then the exit status is 1 with an error message

- [ ] **T-16-04-02**: Reject a missing kind
  - Target: `get-reserved-id.sh`
  - Scenario: Given an existing module, When the script runs without a kind
  - Expected: Then the exit status is 1

- [ ] **T-16-04-03**: Reject a call without arguments
  - Target: `get-reserved-id.sh`
  - Scenario: Given a docs directory, When the script runs without arguments
  - Expected: Then the exit status is 1

- [ ] **T-16-04-04**: Reject an unknown module
  - Target: `get-reserved-id.sh`
  - Scenario: Given no module `ns/none`, When an `n-id` is requested for it
  - Expected: Then the exit status is 1

- [ ] **T-16-04-05**: Create nothing for an unknown module
  - Target: `get-reserved-id.sh`
  - Scenario: Given no module `ns/none`, When an `n-id` is requested for it
  - Expected: Then no directory or file is created

#### T-16-05: Broken index content

- [ ] **T-16-05-01**: Reject an empty index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an empty index file, When a number is requested
  - Expected: Then the exit status is 2

- [ ] **T-16-05-02**: Name a non-numeric index file
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `abc`, When a number is requested
  - Expected: Then the error message names the index path

- [ ] **T-16-05-03**: Leave a padded index unchanged
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `008`, When a number is requested
  - Expected: Then the file still holds `008`

- [ ] **T-16-05-04**: Reject zero
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `0`, When a number is requested
  - Expected: Then the exit status is 2

- [ ] **T-16-05-05**: Reject a second line
  - Target: `get-reserved-id.sh`
  - Scenario: Given an index holding `7` and `8` on two lines, When a number is requested
  - Expected: Then the exit status is 2

#### T-16-06: Exclusive access is not obtained

- [ ] **T-16-06-01**: Fail after the bounded wait
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait, When a number is requested
  - Expected: Then the exit status is 2

- [ ] **T-16-06-02**: Name both paths
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait, When a number is requested
  - Expected: Then the error message names the index path and the lock file path

- [ ] **T-16-06-03**: Keep the lock and the index
  - Target: `get-reserved-id.sh`
  - Scenario: Given a leftover lock file and a shortened wait, When a number is requested
  - Expected: Then the lock file remains and the index is unchanged

#### T-16-07: The numbering store fails

- [ ] **T-16-07-01**: Fail when a directory cannot be created
  - Target: `get-reserved-id.sh`
  - Scenario: Given a regular file at the module `tasks` path, When a number is requested
  - Expected: Then the exit status is 2 and no number is output

#### T-16-08: Stale index

- [ ] **T-16-08-01**: Issue no number from a stale index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `3` and a list numbered 7, When an `n-id` is requested
  - Expected: Then the exit status is 2 and no number is output

- [ ] **T-16-08-02**: Correct the stale index
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `3` and a list numbered 7, When an `n-id` is requested
  - Expected: Then the index holds `8`

### [Edge] Edge Cases

#### T-16-09: Line endings and width

- [ ] **T-16-09-01**: Accept a CRLF ending
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7` followed by CRLF, When an `n-id` is requested
  - Expected: Then stdout is `007`

- [ ] **T-16-09-02**: Keep all digits of a wide number
  - Target: `get-reserved-id.sh`
  - Scenario: Given a `task-id` index holding `100`, When a `task-id` is requested
  - Expected: Then stdout is `100`

#### T-16-10: Missing `n-id` index without lists

- [ ] **T-16-10-01**: Start at 1
  - Target: `get-reserved-id.sh`
  - Scenario: Given no index and no basic task list, When an `n-id` is requested
  - Expected: Then stdout is `001`

#### T-16-11: Missing index with existing numbers

- [ ] **T-16-11-01**: Seed from basic task list names
  - Target: `get-reserved-id.sh`
  - Scenario: Given no `n-id` index and a list `N-007`, When an `n-id` is requested
  - Expected: Then stdout is `008`

- [ ] **T-16-11-02**: Seed from `tasks.md`
  - Target: `get-reserved-id.sh`
  - Scenario: Given no `task-id` index and a `tasks.md` holding `T-09`, When a `task-id` is requested
  - Expected: Then stdout is `10`

#### T-16-12: Missing module directory

- [ ] **T-16-12-01**: Create a missing `temp/`
  - Target: `get-reserved-id.sh`
  - Scenario: Given a module without `temp/`, When a number is requested
  - Expected: Then `temp/` exists afterwards

#### T-16-13: Missing `tasks/` directory

- [ ] **T-16-13-01**: Create a missing `tasks/`
  - Target: `get-reserved-id.sh`
  - Scenario: Given a module without `tasks/`, When a number is requested
  - Expected: Then `tasks/` exists afterwards

#### T-16-14: Concurrent calls

- [ ] **T-16-14-01**: Never issue a number twice
  - Target: `get-reserved-id.sh`
  - Scenario: Given an `n-id` index holding `7`, When two calls run at the same time
  - Expected: Then the outputs are `007` and `008`

#### T-16-15: Missing `task-id` index with task files

- [ ] **T-16-15-01**: Continue after the tasks of the task files
  - Target: `get-reserved-id.sh`
  - Scenario: Given no `task-id` index and a task file holding tasks up to `T-05`, When a `task-id` is requested
  - Expected: Then stdout is `06`

---

## T-17: `setup-module.sh` (#417, Phase 1, Commit 2)

> Commit: `feat(bdd-coder/scripts): add setup-module.sh`

### [Normal] Normal Cases

#### T-17-01: Create a new module

- [ ] **T-17-01-01**: Create only the three items
  - Target: `setup-module.sh`
  - Scenario: Given no module `feature-x`, When the script runs with `feature-x`
  - Expected: Then the natural-language module holds only `tasks/`, `temp/` and `workspaces/module/module.md`

- [ ] **T-17-01-02**: Record the test scope
  - Target: `setup-module.sh`
  - Scenario: Given no module `feature-x`, When the script runs with `feature-x`
  - Expected: Then `module.md` declares the scope `FX`

- [ ] **T-17-01-03**: Show the test scope
  - Target: `setup-module.sh`
  - Scenario: Given no module `feature-x`, When the script runs with `feature-x`
  - Expected: Then the output has the line `TEST_SCOPE: FX`

- [ ] **T-17-01-04**: Ignore a same name in another namespace
  - Target: `setup-module.sh`
  - Scenario: Given an inactive module `app/logger`, When the script runs with `logger`
  - Expected: Then a natural-language module `logger` is created

- [ ] **T-17-01-05**: Show the module
  - Target: `setup-module.sh`
  - Scenario: Given no module `feature-x`, When the script runs with `feature-x`
  - Expected: Then the output has the line `MODULE: naturallanguage/feature-x`

#### T-17-02: Reuse an existing module

- [ ] **T-17-02-01**: Keep existing task records
  - Target: `setup-module.sh`
  - Scenario: Given a natural-language module with a task file and a basic task list, When the script runs with its name
  - Expected: Then both files are unchanged

- [ ] **T-17-02-02**: Keep the declaration
  - Target: `setup-module.sh`
  - Scenario: Given a natural-language module with a declared scope, When the script runs with its name
  - Expected: Then `module.md` is unchanged

#### T-17-03: Run without `--activate`

- [ ] **T-17-03-01**: Leave the session record unchanged
  - Target: `setup-module.sh`
  - Scenario: Given a session record with an active module, When the script runs without `--activate`
  - Expected: Then the session record is unchanged

#### T-17-04: Activate an unregistered module

- [ ] **T-17-04-01**: Register and activate
  - Target: `setup-module.sh`
  - Scenario: Given no session entry for `feature-x`, When the script runs with `--activate`
  - Expected: Then `feature-x` has an entry and is the active module

- [ ] **T-17-04-02**: Keep other entries
  - Target: `setup-module.sh`
  - Scenario: Given session entries for other modules, When the script runs with `--activate`
  - Expected: Then those entries are unchanged

- [ ] **T-17-04-03**: Keep progress records
  - Target: `setup-module.sh`
  - Scenario: Given an unfinished `bdd_coder` record, When the script runs with `--activate`
  - Expected: Then the record is unchanged

- [ ] **T-17-04-04**: Add no module file at registration
  - Target: `setup-module.sh`
  - Scenario: Given an existing unregistered natural-language module, When the script runs with `--activate`
  - Expected: Then the module file list is unchanged

#### T-17-05: Activate a registered module

- [ ] **T-17-05-01**: Keep the existing entry
  - Target: `setup-module.sh`
  - Scenario: Given a session entry with recorded progress, When the script runs with `--activate`
  - Expected: Then the entry is unchanged and the module is active

#### T-17-06: Normalize the name

- [ ] **T-17-06-01**: Lowercase and replace spaces
  - Target: `module_normalize`
  - Scenario: Given the name `My Feature`, When `module_normalize` runs
  - Expected: Then the module name is `my-feature`

- [ ] **T-17-06-02**: Replace other characters
  - Target: `module_normalize`
  - Scenario: Given the name `api.v2`, When `module_normalize` runs
  - Expected: Then the module name is `api-v2`

- [ ] **T-17-06-03**: Merge repeated hyphens
  - Target: `module_normalize`
  - Scenario: Given the name `log--viewer`, When `module_normalize` runs
  - Expected: Then the module name is `log-viewer`

- [ ] **T-17-06-04**: Trim end hyphens
  - Target: `module_normalize`
  - Scenario: Given the name `-logger-`, When `module_normalize` runs
  - Expected: Then the module name is `logger`

#### T-17-07: Derive the test scope

- [ ] **T-17-07-01**: Use initials of underscore-separated words
  - Target: `setup-module.sh`
  - Scenario: Given the name `log_viewer`, When the module is created
  - Expected: Then the scope is `LV`

- [ ] **T-17-07-02**: Use the first 3 characters of one word
  - Target: `setup-module.sh`
  - Scenario: Given the name `logging`, When the module is created
  - Expected: Then the scope is `LOG`

- [ ] **T-17-07-03**: Limit initials to 4
  - Target: `setup-module.sh`
  - Scenario: Given the name `one-two-three-four-five`, When the module is created
  - Expected: Then the scope is `OTTF`

#### T-17-08: `--activate` without a session record

- [ ] **T-17-08-01**: Create the session record
  - Target: `setup-module.sh`
  - Scenario: Given no `session.json`, When the script runs with `--activate`
  - Expected: Then `session.json` exists and the module is active

#### T-17-09: Output for a reused module

- [ ] **T-17-09-01**: Print the reused module
  - Target: `setup-module.sh`
  - Scenario: Given an existing natural-language module `feature-x`, When the script runs with `feature-x`
  - Expected: Then it prints `MODULE: naturallanguage/feature-x` and a `TEST_SCOPE:` line

#### T-17-10: Name with an underscore

- [ ] **T-17-10-01**: Keep the underscore in the module name
  - Target: `module_normalize`
  - Scenario: Given the name `log_viewer`, When `module_normalize` runs
  - Expected: Then the module name is `log_viewer`

### [Error] Error Cases

#### T-17-11: Name stays invalid

- [ ] **T-17-11-01**: Reject digits only
  - Target: `setup-module.sh`
  - Scenario: Given the name `123`, When the script runs
  - Expected: Then it exits with status 1 and a name error

- [ ] **T-17-11-02**: Reject symbols only
  - Target: `setup-module.sh`
  - Scenario: Given the name `!!!`, When the script runs
  - Expected: Then it exits with status 1 and a name error

- [ ] **T-17-11-03**: Reject a leading underscore
  - Target: `setup-module.sh`
  - Scenario: Given the name `_cache`, When the script runs
  - Expected: Then it exits with status 1 and a name error

- [ ] **T-17-11-04**: Reject a one-character scope
  - Target: `setup-module.sh`
  - Scenario: Given the name `x`, When the script runs
  - Expected: Then it exits with status 1 and a name error

- [ ] **T-17-11-05**: Create no module for an invalid name
  - Target: `setup-module.sh`
  - Scenario: Given the name `123`, When the script runs
  - Expected: Then no module directory is created

- [ ] **T-17-11-06**: Register nothing for an invalid name
  - Target: `setup-module.sh`
  - Scenario: Given the name `_cache`, When the script runs with `--activate`
  - Expected: Then the session record is unchanged

#### T-17-12: Missing name

- [ ] **T-17-12-01**: Reject a call without a name
  - Target: `setup-module.sh`
  - Scenario: Given a docs directory, When the script runs without arguments
  - Expected: Then it exits 1 and creates nothing

#### T-17-13: `--activate` with a broken session record

- [ ] **T-17-13-01**: Fail with status 2
  - Target: `setup-module.sh`
  - Scenario: Given a `session.json` that is not JSON, When the script runs with `--activate`
  - Expected: Then it exits with status 2

- [ ] **T-17-13-02**: Keep the broken record
  - Target: `setup-module.sh`
  - Scenario: Given a `session.json` that is not JSON, When the script runs with `--activate`
  - Expected: Then the file is unchanged

- [ ] **T-17-13-03**: Keep the module directory
  - Target: `setup-module.sh`
  - Scenario: Given a `session.json` that is not JSON, When the script runs with `--activate`
  - Expected: Then the module directory exists

#### T-17-14: Module cannot be written

- [ ] **T-17-14-01**: Fail with status 2
  - Target: `setup-module.sh`
  - Scenario: Given a regular file at the module path, When the script runs
  - Expected: Then it exits with status 2

#### T-17-15: Separator name with one initial

- [ ] **T-17-15-01**: Reject a name whose scope has one character
  - Target: `setup-module.sh`
  - Scenario: Given the name `log_`, When the script runs
  - Expected: Then it exits with status 1 and a name error, and creates no module

### [Edge] Edge Cases

#### T-17-16: Scope collision

- [ ] **T-17-16-01**: Suffix a scope declared by a module
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` in a module declaration, When `logging` is created
  - Expected: Then the scope is `LOG2`

- [ ] **T-17-16-02**: Suffix a scope recorded in the session
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` only in the session record, When `logging` is created
  - Expected: Then the scope is `LOG2`

- [ ] **T-17-16-03**: Use the smallest unused number
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` and `LOG2` in use, When `logging` is created
  - Expected: Then the scope is `LOG3`

- [ ] **T-17-16-04**: Shorten a 4-character base
  - Target: `setup-module.sh`
  - Scenario: Given `OTTF` in use, When `one-two-three-four` is created
  - Expected: Then the scope is `OTT2`

#### T-17-17: Adjusted scope is reported

- [ ] **T-17-17-01**: Show the suffixed scope
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` in use, When `logging` is created
  - Expected: Then the output contains `LOG2`

#### T-17-18: Module left empty by an earlier run

- [ ] **T-17-18-01**: Reuse the empty module
  - Target: `setup-module.sh`
  - Scenario: Given a natural-language module without task records, When the script runs with its name
  - Expected: Then it exits 0 and reuses that module

#### T-17-19: Shortest valid name

- [ ] **T-17-19-01**: Accept a two-character name
  - Target: `setup-module.sh`
  - Scenario: Given the name `ui`, When the module is created
  - Expected: Then the scope is `UI`

#### T-17-20: Name with a leading hyphen

- [ ] **T-17-20-01**: Accept a name after `--`
  - Target: `setup-module.sh`
  - Scenario: Given the arguments `-- -logger`, When the script runs
  - Expected: Then the module `logger` is created

#### T-17-21: Reused module without `temp/`

- [ ] **T-17-21-01**: Create the missing `temp/`
  - Target: `setup-module.sh`
  - Scenario: Given an existing natural-language module without `temp/`, When the script runs with its name
  - Expected: Then `temp/` exists

#### T-17-22: Two-digit scope suffix

- [ ] **T-17-22-01**: Shorten the base for a two-digit suffix
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` and `LOG2` to `LOG9` in use, When `logging` is created
  - Expected: Then the scope is `LO10`

---

## T-18: `module-builder` agent and role (#417, Phase 1, Commit 3)

> Commit: `feat(bdd-coder/agents): add the module-builder agent and role`
>
> Files: `skills/bdd-coder/agents/module-builder.md` and `skills/bdd-coder/skills/bdd-coder/references/roles/module-builder.md`. All cases are static checks. T-17 tests the behavior of `setup-module.sh`.

### [Normal] Normal Cases

#### T-18-01: Given the agent file, When it is read

- [ ] **T-18-01-01**: Declare the agent name
  - Target: `module-builder` agent
  - Scenario: Given `agents/module-builder.md`, When its frontmatter is read
  - Expected: Then `name` is `module-builder`

- [ ] **T-18-01-02**: Point to the role file
  - Target: `module-builder` agent
  - Scenario: Given `agents/module-builder.md`, When its body is read
  - Expected: Then it names `references/roles/module-builder.md`, and that file exists

#### T-18-02: Given the role file, When its procedure is read

- [ ] **T-18-02-01**: Infer the name from the request
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the procedure is read
  - Expected: Then it says to infer the module name from the request (fixed string: `infer the module name`)

- [ ] **T-18-02-02**: Set up the module by script
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the procedure is read
  - Expected: Then it normalizes, creates, or reuses the module with `setup-module.sh`

- [ ] **T-18-02-03**: Return the module
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the output section is read
  - Expected: Then a successful result returns the module name (fixed string: `return the module name`)

- [ ] **T-18-02-04**: Pass the name after `--` (static check)
  - Target: `module-builder` role
  - Scenario: Given the `setup-module.sh` command line in the role, When it is checked
  - Expected: Then the name follows `--`

### [Error] Error Cases

#### T-18-03: Given a request that yields no valid name, When the role is read

- [ ] **T-18-03-01**: Return an error to the skill
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the invalid-name handling is read
  - Expected: Then it returns an error status so that the skill can ask the user (fixed string: `return an error status`)

#### T-18-04: Given a failing setup script, When the role is read

- [ ] **T-18-04-01**: Do not create the module by hand
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the failure handling for `setup-module.sh` is read
  - Expected: Then it reports the failure and forbids creating or editing module files directly (fixed string: `do not create or edit module files`)

### [Edge] Edge Cases

#### T-18-05: Given the role boundary on dialogue, When the agent file is read

- [ ] **T-18-05-01**: Hold no user dialogue
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When its constraints are read
  - Expected: Then it forbids asking the user (fixed string: `do not ask the user`)

#### T-18-06: Given the role boundary on delegation, When the agent tools are read

- [ ] **T-18-06-01**: Grant no spawning tool
  - Target: `module-builder` agent
  - Scenario: Given the `tools` line of `agents/module-builder.md`, When it is checked
  - Expected: Then it lists neither `Agent` nor `Task`

- [ ] **T-18-06-02**: State that no other role is called
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When its constraints are read
  - Expected: Then it forbids calling other roles (fixed string: `do not call other roles`)

#### T-18-07: Given consent-only switching, When the setup command in the role is read

- [ ] **T-18-07-01**: Do not activate the module
  - Target: `module-builder` role
  - Scenario: Given the `setup-module.sh` command line in the role, When it is checked
  - Expected: Then it has no `--activate`

#### T-18-08: Given the scope of the role, When its outputs are read

- [ ] **T-18-08-01**: Write no spec documents
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When its constraints are read
  - Expected: Then it forbids creating requirements, specifications, or implementation documents (fixed string: `do not create requirements`)

---

## T-19: module selection and switch question in the skill (#417, Phase 1, Commit 4)

> Commit: `feat(bdd-coder/skill): add module selection and the switch question to the natural-language flow`
>
> Each static check searches for the fixed strings that its Expected line names.
>
> Files: `SKILL.md` and `references/phases/tasklist-checklist.md` of the bdd-coder skill. All cases are static checks. "The flow" is the natural-language input section.

### [Normal] Normal Cases

#### T-19-01: Given the natural-language flow, When its step order is read

- [ ] **T-19-01-01**: Select the module before decomposition
  - Target: natural-language flow
  - Scenario: Given the flow, When the order of its steps is checked
  - Expected: Then `module-builder` is spawned before the `tasklist-builder` decompose step

- [ ] **T-19-01-02**: List the new role in the skill
  - Target: `SKILL.md`
  - Scenario: Given the "Spawning a Role" list, When it is read
  - Expected: Then it links `references/roles/module-builder.md`

#### T-19-02: Given an active module in the session record, When the selection step is read

- [ ] **T-19-02-01**: Compare without the namespace
  - Target: natural-language flow
  - Scenario: Given the selection step, When the comparison rule is read
  - Expected: Then it compares the module names without the namespace (fixed string: `without the namespace`)

- [ ] **T-19-02-02**: Use the active name as recorded
  - Target: natural-language flow
  - Scenario: Given the selection step, When the handling of the active module name is read
  - Expected: Then the active name is not normalized (fixed string: `not normalized`)

#### T-19-03: Given an inferred name equal to the active module, When the flow is read

- [ ] **T-19-03-01**: Target the active module
  - Target: natural-language flow
  - Scenario: Given the equal-name branch, When it is read
  - Expected: Then the active module is the target and no natural-language module is created (fixed string: `active module`)

- [ ] **T-19-03-02**: Ask no switch question
  - Target: natural-language flow
  - Scenario: Given the equal-name branch, When the step after recording is read
  - Expected: Then no switch question is asked (fixed string: `no switch question`)

#### T-19-04: Given a differing name, When the flow is read

- [ ] **T-19-04-01**: Target the natural-language module
  - Target: natural-language flow
  - Scenario: Given the differing-name branch, When it is read
  - Expected: Then the natural-language module is created or reused as the target (fixed string: `natural-language module`)

#### T-19-05: Given no active module, When the flow is read

- [ ] **T-19-05-01**: Target the natural-language module
  - Target: natural-language flow
  - Scenario: Given the no-active-module branch, When it is read
  - Expected: Then the natural-language module is the target (fixed string: `natural-language module`)

#### T-19-06: Given recording is complete for another module, When the last step is read

- [ ] **T-19-06-01**: Report the target and ask to switch
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then it reports the target module name and asks whether to switch (fixed string: `report the target module`)

#### T-19-07: Given the user consents, When the switch step is read

- [ ] **T-19-07-01**: Switch by script
  - Target: natural-language flow
  - Scenario: Given the consent branch, When its command is read
  - Expected: Then it runs `setup-module.sh` with `--activate`

#### T-19-08: Name passed after `--`

- [ ] **T-19-08-01**: Separate the name from the options (static check)
  - Target: natural-language flow
  - Scenario: Given the consent branch, When the name in its `--activate` command is read
  - Expected: Then the name follows `--`

### [Error] Error Cases

#### T-19-09: Given an invalid module name, When the flow is read

- [ ] **T-19-09-01**: Ask until the name is valid
  - Target: natural-language flow
  - Scenario: Given the invalid-name branch, When it is read
  - Expected: Then it asks the user for a name and checks each answer again while it is invalid (fixed string: `ask for another module name`)

#### T-19-10: Given no name can be obtained, When the flow is read

- [ ] **T-19-10-01**: End with an error
  - Target: natural-language flow
  - Scenario: Given the no-name branch, When it is read
  - Expected: Then the run ends with an error (fixed string: `error`)

- [ ] **T-19-10-02**: Record nothing
  - Target: natural-language flow
  - Scenario: Given the no-name branch, When its side effects are read
  - Expected: Then no module is created, no ID is assigned, and nothing is written (fixed string: `nothing is written`)

### [Edge] Edge Cases

#### T-19-11: Given an absent run status, When the switch step is read

- [ ] **T-19-11-01**: Treat it as unfinished
  - Target: natural-language flow
  - Scenario: Given the warning condition, When the absent-status case is read
  - Expected: Then a warning is shown (fixed string: `warning`)

#### T-19-12: Given a run status other than `done`, When the switch step is read

- [ ] **T-19-12-01**: Warn before the answer
  - Target: natural-language flow
  - Scenario: Given the switch step, When the order of the warning and the question is checked
  - Expected: Then the warning comes before the user is asked to answer (fixed string: `warning`)

#### T-19-13: Given the user declines, When the switch step is read

- [ ] **T-19-13-01**: Keep the active module and the records
  - Target: natural-language flow
  - Scenario: Given the decline branch, When it is read
  - Expected: Then it does not switch, and the records stay in the target module (fixed string: `keep the records in the target module`)

#### T-19-14: Given the question cannot be asked, When the switch step is read

- [ ] **T-19-14-01**: Do not switch
  - Target: natural-language flow
  - Scenario: Given the cannot-ask branch, When it is read
  - Expected: Then it does not switch (fixed string: `do not switch`)

#### T-19-15: Given the steps before consent, When their commands are read

- [ ] **T-19-15-01**: Use `--activate` only on consent
  - Target: natural-language flow
  - Scenario: Given every `setup-module.sh` command line in the skill files, When those with `--activate` are located
  - Expected: Then each is inside the consent branch

#### T-19-16: No active module at the switch step

- [ ] **T-19-16-01**: Ask to switch without an active module (static check)
  - Target: natural-language flow
  - Scenario: Given the no-active-module branch, When the step after recording is read
  - Expected: Then it reports the target module name and asks whether to switch (fixed string: `asks whether to switch`)

---

## Coverage Check

| Source                                      | Task IDs                                                                                                     |
| ------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| NUM R-001                                   | T-16-04-01 to T-16-04-05                                                                                     |
| NUM R-002                                   | T-16-12-01, T-16-13-01                                                                                       |
| NUM R-004                                   | T-16-06-01 to T-16-06-03                                                                                     |
| NUM R-005                                   | T-16-10-01 to T-16-11-02                                                                                     |
| NUM R-006                                   | T-16-05-01 to T-16-05-05, T-16-09-01                                                                         |
| NUM R-008                                   | T-16-01-01, T-16-01-03, T-16-01-04                                                                           |
| NUM R-014                                   | T-16-08-01, T-16-08-02                                                                                       |
| NUM R-015                                   | T-16-07-01                                                                                                   |
| DR-13                                       | T-16-06-03, T-16-07-01, T-16-08-02                                                                           |
| NUM R-003, R-007 (exclusive update)         | T-16-01-02, T-16-14-01                                                                                       |
| NUM Edge: unknown kind                      | T-16-04-01                                                                                                   |
| NUM Edge: empty or non-numeric index        | T-16-05-01, T-16-05-02                                                                                       |
| NUM Edge: `N-xx` index holds 7              | T-16-01-01, T-16-01-02                                                                                       |
| NUM Edge: `T-xx` index holds 100            | T-16-09-02                                                                                                   |
| NUM Edge: missing index                     | T-16-10-01, T-16-11-01                                                                                       |
| NUM Edge: concurrent calls                  | T-16-14-01                                                                                                   |
| NUM Edge: leftover lock                     | T-16-06-01                                                                                                   |
| NUM Edge: stale index                       | T-16-08-01, T-16-08-02                                                                                       |
| NUM Edge: index holds `008`                 | T-16-05-03                                                                                                   |
| MOD R-001                                   | T-17-06-01 to T-17-06-04                                                                                     |
| MOD R-002                                   | T-17-11-01 to T-17-11-06                                                                                     |
| MOD R-005                                   | T-17-02-01, T-17-02-02                                                                                       |
| MOD R-006                                   | T-17-01-01                                                                                                   |
| MOD R-009                                   | T-17-04-01 to T-17-05-01                                                                                     |
| MOD R-013                                   | T-17-16-01 to T-17-16-04                                                                                     |
| MOD R-014                                   | T-17-01-02, T-17-01-03, T-17-17-01                                                                           |
| MOD Edge: "My Feature"                      | T-17-06-01                                                                                                   |
| MOD Edge: no valid letter                   | T-17-11-01                                                                                                   |
| MOD Edge: leading underscore                | T-17-11-03                                                                                                   |
| MOD Edge: same name in another namespace    | T-17-01-04                                                                                                   |
| MOD Edge: module already exists             | T-17-02-01                                                                                                   |
| MOD Edge: earlier run recorded no tasks     | T-17-18-01                                                                                                   |
| MOD Edge: reused module has a session entry | T-17-05-01                                                                                                   |
| DR-04, DR-10                                | T-16-01-01 to T-16-01-06                                                                                     |
| DR-15                                       | T-17-11-05                                                                                                   |
| DR-17                                       | T-17-01-01, T-17-16-01                                                                                       |
| DR-18, DR-36                                | T-17-04-02 to T-17-04-04                                                                                     |
| DR-33, DR-56                                | T-16-06-01, T-16-06-02                                                                                       |
| DR-38                                       | T-17-07-01 to T-17-07-03                                                                                     |
| MOD R-015                                   | T-17-01-03, T-17-01-05                                                                                       |
| MOD R-016                                   | T-17-08-01                                                                                                   |
| MOD R-017                                   | T-17-13-01                                                                                                   |
| DR-61 to DR-67                              | T-17-01-05, T-17-08-01, T-17-09-01, T-17-13-01 to T-17-14-01, T-17-20-01, T-18-02-04, T-19-08-01, T-19-16-01 |
| MOD R-001 name inference                    | T-18-02-01, T-18-02-02                                                                                       |
| MOD R-002 invalid name                      | T-18-03-01, T-19-09-01                                                                                       |
| MOD R-003 active module and comparison      | T-19-02-01, T-19-02-02                                                                                       |
| MOD R-004 equal name                        | T-19-03-01, T-19-03-02                                                                                       |
| MOD R-005, R-006 reuse or create            | T-18-02-02, T-19-04-01, T-19-05-01                                                                           |
| MOD R-007 report and ask                    | T-19-06-01                                                                                                   |
| MOD R-008 warning before the answer         | T-19-11-01, T-19-12-01                                                                                       |
| MOD R-009 switch on consent                 | T-19-07-01, T-19-15-01                                                                                       |
| MOD R-010 no switch                         | T-19-13-01, T-19-14-01                                                                                       |
| MOD R-011 user-given name                   | T-19-09-01                                                                                                   |
| MOD R-012 no name                           | T-19-10-01, T-19-10-02                                                                                       |
| MOD Section 2.2 role boundaries             | T-18-05-01 to T-18-06-02                                                                                     |
| MOD 3.2 consent-only switching              | T-18-07-01, T-19-15-01                                                                                       |
| MOD 3.2 new module contents                 | T-18-08-01                                                                                                   |
| DR-05 `module-builder` agent                | T-18-01-01, T-19-01-01                                                                                       |
| DR-15 name validation                       | T-19-09-01, T-19-10-02                                                                                       |
| DR-16 comparison without namespace          | T-19-02-01, T-19-02-02                                                                                       |
| DR-18 warning order                         | T-19-11-01, T-19-12-01                                                                                       |
| DR-34 run order                             | T-19-01-01                                                                                                   |
| DR-46 changes by scripts                    | T-18-04-01, T-19-07-01                                                                                       |
| REQ-F-018 wrapper arguments                 | T-16-03-01                                                                                                   |
| NUM R-005, edge case: missing `T-xx` index  | T-16-15-01                                                                                                   |
| MOD R-001 underscore kept                   | T-17-10-01                                                                                                   |
| MOD R-002, DR-38                            | T-17-15-01                                                                                                   |
| REC 3.1 target module readiness             | T-17-21-01                                                                                                   |
| MOD R-013 two-digit suffix                  | T-17-22-01                                                                                                   |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result |
| ----------- | ------ | ----- | ---- | ------ |
| T-16        | 11     | 16    | 9    | [OK]   |
| T-17        | 23     | 12    | 10   | [OK]   |
| T-18        | 6      | 2     | 5    | [OK]   |
| T-19        | 11     | 3     | 6    | [OK]   |
