---
title: "Requirements: bdd-coder natural-language tasks in a deckrd module"
module: "bdd-coder/natural-language"
status: Draft
version: 8.0.0
created: "2026-12-17"
---

> **Normative Statement**
> This document defines binding requirements.
> Implementations MUST conform to this document.
> RFC 2119 keywords apply to this document only.

## 1. Overview

### 1.1 Purpose

Let bdd-coder implement from natural-language requests.
Such a request becomes one task file of a deckrd module.
The file is `docs/.deckrd/<namespace>/<module>/tasks/task-<xx>-<slug>.tasks.md`.
The system then decomposes each T-xx task into basic task lists (N-xx).
Today the natural-language list goes to `<temp_dir>/tasklist/<active>/`.
This mixes N-xx basic task lists into an existing module.
Related: GitHub Issue #415.

### 1.2 Scope

The scope runs from a natural-language request to its task files.
It also covers the basic task lists (N-xx).
Both are recorded in the `tasks/` directory of a deckrd module.
The work covers these items:

- Inferring the module name from the request
- Creating the module (`tasks/`, `temp/`, and `workspaces/module/module.md`)
- Adding the tasks to the active module when the inferred name equals it
- Supporting several task files per module (`/deckrd tasks` and bdd-coder)
- Continuing T-xx numbers across the task files of a module
- Asking the user whether to switch to the new module
- Adding tasks with `/deckrd tasks --force` without deleting any
- Detecting duplicate numbers and renumbering on the user instruction
- Numbering the T-xx of `add-gaps` from the index
- Replacing `reserve-n-id.sh` with a numbering function in `scripts/libs/` and a wrapper script
- Numbering with git-tracked index files under `tasks/`:
  `tasks.index`, `tasks.t-id.index`, and `tasks.n-tasklist.index`
- Recording one task file (T-xx tasks) per request in `tasks/task-<xx>-<slug>.tasks.md`
- Recording basic task lists (N-xx) in `tasks/N-<xx>-<slug>.tasklist.md`, each a child of a T-xx task
- Creating detailed task lists (for a T-xx or N-xx) in `<ns>/<module>/temp/` with `tasklist-builder`
- Resolving the module of an N-xx or T-xx ID (active module, or `/bdd-coder [<module>] <ID>`)
- Adding the `module-builder` agent
- Writing the tasks of `/deckrd tasks` to a `task-<xx>` file, and renaming `tasks.md` with `/deckrd update`
- Writing the tasks of `/deckrd rev --to tasks` in the same form
- Making every file change of this feature with functions or scripts

**Out of Scope**:

- Spec writing
- Implementation (RGR)
- Existing lists under `<temp_dir>/tasklist/`

Implementation stays with the existing bdd-coder.
The unit of an N-xx task is the Scenario.
Each item of its checklist runs as one RGR cycle.

### 1.3 Work Split

Issue #415 becomes the EPIC.
It has two child issues, one for the deckrd plugin and one for the bdd-coder plugin.
This module holds the requirements of the whole EPIC.

| Issue                   | Plugin      | Scope                                                                    | Requirements and DRs                                                                                                                                                                                                              |
| ----------------------- | ----------- | ------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| EPIC (#415)             | both        | This module: requirements and decision records                           | all                                                                                                                                                                                                                               |
| Child: deckrd (#416)    | `deckrd`    | Several task files per module, T-xx continuation, `/deckrd module` setup | REQ-F-016, REQ-F-015 (module creation part), REQ-F-018, REQ-F-023, REQ-F-033, DR-09, DR-10, DR-13, DR-14, DR-29, REQ-F-036, REQ-F-037 to REQ-F-039, REQ-NF-004, DR-42 to DR-48, DR-50 to DR-58, REQ-C-006                         |
| Child: bdd-coder (#417) | `bdd-coder` | Natural-language path, module-builder, basic task lists, ID resolution   | REQ-F-001 to REQ-F-015, REQ-F-017, REQ-F-019 to REQ-F-022, REQ-F-024 to REQ-F-029, REQ-F-034, REQ-F-035, DR-01 to DR-08, DR-11, DR-12, DR-15 to DR-28, DR-30 to DR-41, REQ-NF-004, DR-43 to DR-46, DR-49, DR-50, DR-57, REQ-C-006 |

The bdd-coder child depends on the deckrd child.
It needs the T-xx index, the multi-file task format, and the shared numbering script.

Each child has its own branch and pull request into the `feat-415` integration branch.
Both changes reach main at once (DR-45).

## 2. Context

- Target Environment: Bash scripts, cross-platform (Windows included).
  The plugin is `skills/bdd-coder/`, with agents in `agents/` at the plugin root.
  `scripts/` paths below are relative to the skill directory `skills/bdd-coder/skills/bdd-coder/`.
- Related Components:
  - `tasklist-builder`: Role Step 3 writes natural-language lists.
    The target is `<temp_dir>/tasklist/<active>/<slug>-<adjective>.tasklist.md`.
  - `id-manager`
  - `checklist-builder`
  - `checklist-path.md`
  - `tasklist.tpl.md`
  - `scripts/find-n-tasklist.sh`
  - `scripts/reserve-n-id.sh`
  - `/deckrd tasks`
  - `session.json`
- Assumptions:
  - The active module is read from `session.json`.
  - `<temp_dir>` and the module `temp/` are git-ignored.
  - Files under `docs/.deckrd/<ns>/<module>/tasks/` are git tracked.

### Terms

| Term                    | Meaning                                                                                         |
| ----------------------- | ----------------------------------------------------------------------------------------------- |
| Task file               | `tasks/task-<xx>-<slug>.tasks.md`; a module can hold several (T-xx tasks)                       |
| Deckrd task file        | A task file with `source: deckrd`, written by `/deckrd tasks` or `rev` (DR-44)                  |
| Request task file       | A task file with `source: natural-language`, written for one request (DR-44)                    |
| Basic task list         | `tasks/N-<xx>-<slug>.tasklist.md`, a child of one T-xx task, git tracked                        |
| Detailed task list      | `temp/<slug>-<adjective>-<hash>.tasklist.md`, made by `tasklist-builder` for one run, temporary |
| Checklist               | Work file made from a detailed task list, under `temp/`                                         |
| Natural-language module | A module under `docs/.deckrd/naturallanguage/`                                                  |
| Task-file index         | `tasks/tasks.index` (kind `task-file`)                                                          |
| T-xx index              | `tasks/tasks.t-id.index` (kind `task-id`)                                                       |
| N-xx index              | `tasks/tasks.n-tasklist.index` (kind `n-id`)                                                    |
| `xx`                    | A placeholder that does not show the width of a number (see REQ-C-005)                          |

### System Context Diagram

```text
[User] --natural-language request-->
  +---------------------------------------------------------------+
  |  bdd-coder natural-language path                              |
  |  module-builder -> tasklist-builder (decompose) -> id-manager |
  |    -> tasklist-builder (write task file and basic task lists)  |
  +---------------------------------------------------------------+
     |  ^                    |                          |
     |  |                    v                          v
     |  +-- [session.json]   [docs/.deckrd/<ns>/<module>/tasks/
     |      (reads: active    task files, task lists, index files]
     |       module)         [docs/.deckrd/<ns>/<module>/temp/ (checklists)]
     v
  [id-manager] (assigns N- IDs between decomposition and writing)

[bdd-coder: checklist -> RGR per checklist item] <-- consumes N-xx Scenarios (later)
```

## 3. Design Decisions (Summary)

<!-- Decision Records: module root `<modulePath>/decision-records.md`, shared by
     req / spec / impl / tasks. From `requirements/`, link with `../`. -->

| ID    | Decision                                                                                                       | Linked Record          |
| ----- | -------------------------------------------------------------------------------------------------------------- | ---------------------- |
| DR-01 | Record one natural-language task file per request as `tasks/task-<xx>-<slug>.tasks.md`                         | ../decision-records.md |
| DR-02 | Add the tasks to the active module when the inferred name equals it, else use naturallanguage                  | ../decision-records.md |
| DR-03 | A natural-language module contains only `tasks/`, `temp/`, and `module.md` (DR-17)                             | ../decision-records.md |
| DR-04 | Keep git-tracked index files `tasks/tasks.index`, `tasks/tasks.t-id.index`, and `tasks/tasks.n-tasklist.index` | ../decision-records.md |
| DR-05 | Add a `module-builder` agent that infers the module name, creates the module and hands off                     | ../decision-records.md |
| DR-06 | Track basic task lists `tasks/N-<xx>-<slug>.tasklist.md` as children of T-xx tasks                             | ../decision-records.md |
| DR-07 | `tasklist-builder` writes detailed task lists to `<ns>/<module>/temp/` of each module                          | ../decision-records.md |
| DR-08 | Resolve an N-xx or T-xx ID in the active module, or in the module given as an argument                         | ../decision-records.md |
| DR-09 | Support several task files per module and continue T-xx numbers with an index file                             | ../decision-records.md |
| DR-10 | Implement numbering as a library function and call it from a wrapper script in `scripts/`                      | ../decision-records.md |
| DR-11 | Detect duplicate numbers by a check and stop at ID resolution                                                  | ../decision-records.md |
| DR-12 | Name detailed task lists `<slug>-<adjective>-<hash>` and make a new one on every run                           | ../decision-records.md |
| DR-13 | Numbering stops with an error instead of guessing or repairing                                                 | ../decision-records.md |
| DR-14 | Forced task addition is all-or-nothing and ends progress on superseded work                                    | ../decision-records.md |
| DR-15 | Validate every module name before creating anything                                                            | ../decision-records.md |
| DR-16 | Compare the inferred name with the active module name without its namespace                                    | ../decision-records.md |
| DR-17 | Resolve a test scope collision of a new module by a numeric suffix                                             | ../decision-records.md |
| DR-18 | Warn before the switch answer and register only the session entry                                              | ../decision-records.md |
| DR-19 | Keep implementation progress in tracked records                                                                | ../decision-records.md |
| DR-20 | Resume only from the recorded detailed task list                                                               | ../decision-records.md |
| DR-21 | Report every recording outcome and keep partial records                                                        | ../decision-records.md |
| DR-22 | Stop ID resolution when no module can be selected                                                              | ../decision-records.md |
| DR-23 | Repair every duplicate ID by user-directed renumbering without guessing parents                                | ../decision-records.md |
| DR-24 | Add no gap task unless its Target is in exactly one task file                                                  | ../decision-records.md |
| DR-25 | Run work only under exactly one parent task that is not superseded                                             | ../decision-records.md |
| DR-26 | Read the split specification with shared constraints and file-qualified rule IDs                               | ../decision-records.md |
| DR-27 | Keep checklists in the module temp/                                                                            | ../decision-records.md |
| DR-28 | Keep the existing N- and T- input forms within one module                                                      | ../decision-records.md |
| DR-29 | Store every task in task-<xx> files and drop tasks.md                                                          | ../decision-records.md |
| DR-30 | Accept only the existing range forms and renumber only reported files                                          | ../decision-records.md |
| DR-31 | End normally when decomposition questions cannot be asked                                                      | ../decision-records.md |
| DR-32 | Judge completion by case results and an unfinished run by session status                                       | ../decision-records.md |
| DR-33 | Show the lock file path when exclusive access is not obtained                                                  | ../decision-records.md |
| DR-34 | Decompose a request before assigning its IDs                                                                   | ../decision-records.md |
| DR-35 | Name detailed task lists from the existing helpers and keep them                                               | ../decision-records.md |
| DR-36 | Keep every progress entry when a module is registered                                                          | ../decision-records.md |
| DR-37 | Repair partial records by hand                                                                                 | ../decision-records.md |
| DR-38 | Derive the test scope as the deckrd module command does                                                        | ../decision-records.md |
| DR-39 | Renumber only the later duplicates inside a task file                                                          | ../decision-records.md |
| DR-40 | Report and end when nothing is left to implement                                                               | ../decision-records.md |
| DR-41 | Do not run a request task that has no basic task list                                                          | ../decision-records.md |
| DR-42 | Assign numbers only after the generated tasks pass every check                                                 | ../decision-records.md |
| DR-43 | Judge a superseded progress record from the task list content                                                  | ../decision-records.md |
| DR-44 | Identify task file kinds and task states from the file content                                                 | ../decision-records.md |
| DR-45 | Bring the changes of both plugins into main at once                                                            | ../decision-records.md |
| DR-46 | Change files with scripts that can be tested                                                                   | ../decision-records.md |
| DR-47 | Use one task file form in every command that writes tasks                                                      | ../decision-records.md |
| DR-48 | Rename all modules at once with `update --update`                                                              | ../decision-records.md |
| DR-49 | Check the write-back target before a resumed run implements                                                    | ../decision-records.md |
| DR-50 | Put the superseded marker directly under the task heading                                                      | ../decision-records.md |
| DR-51 | Create index files without issuing a number                                                                    | ../decision-records.md |
| DR-52 | Make no detailed task list in `/deckrd tasks`                                                                  | ../decision-records.md |
| DR-53 | Build the deckrd task file slug from the module name                                                           | ../decision-records.md |
| DR-54 | Warn and keep an unfinished record on rename                                                                   | ../decision-records.md |
| DR-55 | Stop `rev --to tasks --force` on an existing task file                                                         | ../decision-records.md |
| DR-56 | Bound the lock wait at 3 minutes                                                                               | ../decision-records.md |
| DR-57 | Use one form for every slug                                                                                    | ../decision-records.md |
| DR-58 | Split the deckrd tasks into several task files                                                                 | ../decision-records.md |
| DR-72 | Make numbering index-first and fail on a duplicate ID without changing the index                               | ../decision-records.md |

## 4. Functional Requirements

REQ-F-030 to REQ-F-032 and REQ-NF-001 are unused IDs.

### REQ-F-001: Module selection when the inferred name differs

- EARS Type: Event-driven

```text
GIVEN a natural-language request is given to bdd-coder
  WHEN the module name inferred from the request differs from the active module name
THEN the system SHALL use the module docs/.deckrd/naturallanguage/<inferred name>/
  as the target of the task file and the basic task lists.
```

**Rationale**: Prevents N-xx basic task lists from mixing into an existing module (Issue #415).
The names are compared without the namespace (DR-16).

**Acceptance Criteria**:

| AC ID  | Scenario                                                |
| ------ | ------------------------------------------------------- |
| AC-001 | Differing module name creates a natural-language module |

### REQ-F-002: Tasks added to the active module when the names are equal

- EARS Type: Event-driven

```text
GIVEN a natural-language request is given to bdd-coder
  WHEN the module name inferred from the request equals the active module name
THEN the system SHALL add the task file and the basic task lists to the active module, using the same file scheme.
```

**Rationale**: The tasks stay with the module they concern.
Implementation of earlier tasks and task lists works the same way as in a natural-language module.
The names are compared without the namespace (DR-16).

**Acceptance Criteria**:

| AC ID  | Scenario                                          |
| ------ | ------------------------------------------------- |
| AC-002 | Equal module name adds tasks to the active module |

### REQ-F-003: Module name inference by module-builder

- EARS Type: Event-driven

```text
GIVEN the module-builder agent has received a natural-language request
  WHEN the agent infers the module name
THEN the system SHALL produce a module name that starts with a lowercase letter a-z
  and consists only of lowercase a-z, digits, hyphen, and underscore.
```

**Rationale**: Module-name constraint (REQ-C-003).

**Acceptance Criteria**:

| AC ID  | Scenario                                          |
| ------ | ------------------------------------------------- |
| AC-006 | Inferred name with invalid characters is not used |

### REQ-F-004: Tasks-only module creation

- EARS Type: Unwanted behavior

```text
GIVEN the module-builder agent creates a new natural-language module
  NOT DO create requirements, specifications, or implementation documents
THEN the system SHALL create only tasks/, temp/, and workspaces/module/module.md
  in docs/.deckrd/naturallanguage/<inferred name>/.
```

**Rationale**: Among the spec documents, only the implementation-oriented tasks document is needed.
`module.md` declares the test scope of the module (REQ-F-034).

**Acceptance Criteria**:

| AC ID  | Scenario                                              |
| ------ | ----------------------------------------------------- |
| AC-004 | New module contains only tasks/, temp/, and module.md |

### REQ-F-005: Per-module index files

- EARS Type: Event-driven

```text
GIVEN a module under docs/.deckrd/ has a tasks/ directory
  WHEN the system assigns the number of a task file, a T-xx task, or a basic task list
THEN the system SHALL keep the next number in tasks/tasks.index (task files),
  in tasks/tasks.t-id.index (T-xx tasks),
  and in tasks/tasks.n-tasklist.index (basic task lists) of that module,
  so that numbers are assigned per module.
  Each index file SHALL hold one natural number, written without padding.
```

**Rationale**: The index files are git tracked, so numbers survive a clone.
The numbering function does the numbering (REQ-F-018).

**Acceptance Criteria**:

| AC ID  | Scenario                         |
| ------ | -------------------------------- |
| AC-003 | N-xx IDs are numbered per module |

### REQ-F-006: Record one task file per request

- EARS Type: Event-driven

```text
GIVEN the target module is docs/.deckrd/naturallanguage/<name>/
  WHEN the natural-language request has been interpreted
THEN the system SHALL record the T-xx tasks of the request in one tasks/task-<xx>-<slug>.tasks.md of that module.
  That file SHALL have source: natural-language in the frontmatter.
  <slug> SHALL summarize the request in the form of REQ-C-006.
```

**Rationale**: Each request gets its own file, so later requests do not overwrite earlier ones.
The file is git tracked, as in normal deckrd.

**Acceptance Criteria**:

| AC ID  | Scenario                                                |
| ------ | ------------------------------------------------------- |
| AC-001 | Differing module name creates a natural-language module |

### REQ-F-007: Orchestration after module-builder

- EARS Type: Event-driven

```text
GIVEN the module-builder agent has returned the module with tasks/, temp/, and module.md
  WHEN the bdd-coder skill continues the natural-language path
THEN the system SHALL invoke tasklist-builder (decomposition), id-manager (ID assignment),
  and tasklist-builder (writing) in this order.
```

**Rationale**: Roles never spawn each other, so the bdd-coder skill calls each agent in turn.

**Acceptance Criteria**:

| AC ID  | Scenario                                                |
| ------ | ------------------------------------------------------- |
| AC-001 | Differing module name creates a natural-language module |
| AC-003 | N-xx IDs are numbered per module                        |

### REQ-F-008: Active module read from session.json

- EARS Type: Event-driven

```text
GIVEN a natural-language request is given to bdd-coder
  WHEN the system compares the inferred module name with the active module name
THEN the system SHALL read the active module name from session.json.
```

**Rationale**: The context diagram shows `session.json` as read.

**Acceptance Criteria**:

| AC ID  | Scenario                                                |
| ------ | ------------------------------------------------------- |
| AC-001 | Differing module name creates a natural-language module |
| AC-002 | Equal module name adds tasks to the active module       |

### REQ-F-009: Record basic task lists as children of T-xx tasks

- EARS Type: Event-driven

```text
GIVEN a task file with T-xx tasks exists in tasks/ of a natural-language module
  WHEN the system decomposes a T-xx task
THEN the system SHALL create one or more basic task lists tasks/N-<xx>-<slug>.tasklist.md,
  and each list SHALL record its parent T-xx task in the frontmatter field `parent`.
  <slug> SHALL summarize the list in the form of REQ-C-006.
```

**Rationale**: Tests and commits refer to N-xx IDs.
The basic task list is the only record of what each ID means, so it is git tracked.
bdd-coder receives an N-xx ID, and `tasks.n-tasklist.index` assigns the number `<xx>`.

**Acceptance Criteria**:

| AC ID  | Scenario                                                 |
| ------ | -------------------------------------------------------- |
| AC-007 | Basic task lists are recorded as children of a T-xx task |

### REQ-F-010: Existing lists left unchanged

- EARS Type: Unwanted behavior

```text
GIVEN task lists already exist under <temp_dir>/tasklist/
  NOT DO migrate, move, or modify those task lists
THEN the system SHALL leave those task lists in place.
```

**Rationale**: Existing lists stay as they are.
New natural-language requests use the new path.

**Acceptance Criteria**:

| AC ID  | Scenario                                    |
| ------ | ------------------------------------------- |
| AC-005 | Existing temp task lists are left unchanged |

### REQ-F-011: Stop at the boundary

- EARS Type: Unwanted behavior

```text
GIVEN the natural-language path has recorded the task file and the basic task lists
  NOT DO write specifications or run the RGR implementation cycle
THEN the system SHALL stop after the tasks are recorded
  and leave implementation to the existing bdd-coder.
  The unit of an N-xx task is the Scenario, and each checklist item runs as one RGR cycle.
```

**Rationale**: The system boundary is the recording of the tasks.

**Acceptance Criteria**:

| AC ID  | Scenario                                              |
| ------ | ----------------------------------------------------- |
| AC-004 | New module contains only tasks/, temp/, and module.md |

### REQ-F-012: Detailed task lists in the module temp/

- EARS Type: Event-driven

```text
GIVEN a T-xx task or an N-<xx> basic task list is specified for implementation
  WHEN tasklist-builder creates the detailed task list
THEN the system SHALL create <slug>-<adjective>-<hash>.tasklist.md under <ns>/<module>/temp/
  of the module that holds the specified task or basic task list.
  <slug> SHALL be a summary in the form of REQ-C-006.
  <adjective> SHALL come from adjective_random, and <hash> SHALL be 4 hexadecimal characters of SHA-256.

  Every new run SHALL create a new list, and lists SHALL NOT be deleted automatically.
  When every specified Scenario is complete, the system SHALL report it and create no list.
  When a task of a request task file has no basic task list, the system SHALL stop with an error.
  The system SHALL NOT reuse or update an earlier detailed task list, even when the Scenario IDs are the same.

  A --resume run SHALL check the parent task first, and SHALL stop when it is superseded.
  A --resume run SHALL also stop and change nothing when tasks.md remains or the target task file is missing.
```

**Rationale**: The detailed list is temporary and feeds the checklist.
A per-module location avoids conflicts between modules.
The adjective and the hash keep the names of different runs apart.
A half-done implementation is not carried into a new run.
Resuming an interrupted session with `--resume` is not a new run.

**Acceptance Criteria**:

| AC ID  | Scenario                                             |
| ------ | ---------------------------------------------------- |
| AC-008 | Detailed task list is created under the module temp/ |

### REQ-F-013: N-xx and T-xx IDs resolved in the active module

- EARS Type: Event-driven

```text
GIVEN bdd-coder receives an N-xx or T-xx ID without a module argument
  WHEN the system looks for the task and the task list of that ID
THEN the system SHALL search only the active module read from session.json.
```

**Rationale**: N-xx numbers are assigned per module, so the same ID can exist in two modules.

**Acceptance Criteria**:

| AC ID  | Scenario                                               |
| ------ | ------------------------------------------------------ |
| AC-009 | An ID without a module argument uses the active module |

### REQ-F-014: Module argument of bdd-coder

- EARS Type: Optional feature

```text
GIVEN the user runs /bdd-coder [<module>] <ID> with an N-xx or T-xx ID
  WHERE the optional <module> argument is given
THEN the system SHALL search only that module for the task and the task list of the ID.
  The system SHALL stop with an error when the module does not exist.
  The system SHALL NOT create the module.
```

**Rationale**: The user can implement a task of a module that is not active.
The argument accepts the same forms as `/deckrd module` (`<ns>/<module>` or `<module>`).

**Acceptance Criteria**:

| AC ID  | Scenario                                       |
| ------ | ---------------------------------------------- |
| AC-010 | A module argument selects the module to search |
| AC-011 | An unknown module argument is an error         |

### REQ-F-015: Missing index files and temp/ created on demand

- EARS Type: State-driven

```text
GIVEN the target module lacks tasks/tasks.index, tasks/tasks.n-tasklist.index, tasks/tasks.t-id.index, or temp/
  WHILE the system is about to assign a number or write a temporary file in that module
THEN the system SHALL create the missing index file or directory first.
  The system SHALL set a new index value.
  The value is the highest number found in the existing files plus 1.
  The value is 1 when no existing file holds a number.
  Creating an index file SHALL NOT issue a number.
```

**Rationale**: An active module made by `/deckrd module` may not have them yet.
`/deckrd module` also creates them at module creation, as an early setup.

**Acceptance Criteria**:

| AC ID  | Scenario                                            |
| ------ | --------------------------------------------------- |
| AC-012 | Missing index files and temp/ are created on demand |

### REQ-F-016: T-xx numbers continue across task files

- EARS Type: Event-driven

```text
GIVEN a module holds one or more task files
  WHEN /deckrd tasks or the natural-language path creates tasks
THEN the system SHALL continue the T-xx numbers after the last T-xx of the module,
  and SHALL keep the next number in an index file under tasks/.
```

**Rationale**: T-xx must identify one task in a module.
The index file is git tracked and holds one natural number, like `tasks.index`.
Its name is `tasks/tasks.t-id.index`.
`/deckrd tasks` still stops when a deckrd task file exists and `--force` is not given.
With `--force` it adds new task files (REQ-F-023).
Its T-xx numbers come from the index, after the highest T-xx of the module.

**Acceptance Criteria**:

| AC ID  | Scenario                                |
| ------ | --------------------------------------- |
| AC-013 | T-xx numbers continue across task files |

### REQ-F-017: T-xx found in any task file of the module

- EARS Type: Event-driven

```text
GIVEN a module holds several task files
  WHEN bdd-coder receives a T-xx ID
THEN the system SHALL find the task in any task file under tasks/ of the target module.
```

**Rationale**: The user gives only the T-xx ID, not the file name.

**Acceptance Criteria**:

| AC ID  | Scenario                            |
| ------ | ----------------------------------- |
| AC-014 | A T-xx ID is found in any task file |

### REQ-F-018: Numbering function and wrapper script

- EARS Type: Event-driven

```text
GIVEN a module and an index kind (task-file, task-id, or n-id) are passed to the numbering function
  WHEN the function runs
THEN the system SHALL return the number to use in the ID,
  and SHALL add 1 to the value of that index file.

  The function SHALL exit with 0 on success, 1 on an invalid argument, and 2 on a failure of the numbering store.
  A failure of the numbering store is an ID duplicate, or a path that cannot be read, written, or created.
  The function SHALL NOT scan the file list on a normal call (DR-72).
  When the index file is missing or broken, the function SHALL correct it first.
  The correction sets the index to the highest existing number of that kind plus 1, or 1 when none exists.
  The correction SHALL print a message on standard error, and the call SHALL then continue.
  A number is an ID duplicate when a file with that number already exists at issue time.
  For an ID duplicate, the function SHALL return no number, SHALL exit with 2,
  and SHALL NOT change the index.
  The function SHALL NOT correct an ID duplicate automatically.

  The wrapper script SHALL pass <module> <kind> to the function.
  The wrapper SHALL return the output and the exit status of the function unchanged.
```

**Rationale**: One function does all the numbering.
The function is `get_reserved_id` in `scripts/libs/reserved-id.lib.sh`.
The library is in the deckrd plugin, the single source of truth.
The bdd-coder plugin keeps a copy, as with the other libs.
The wrapper is `scripts/get-reserved-id.sh` and replaces `reserve-n-id.sh`.
It exists in both plugins, so `/deckrd tasks` and the bdd-coder agents can call it.
The kinds map to `tasks.index`, `tasks.t-id.index`, and `tasks.n-tasklist.index`.
The returned number has the padded width of REQ-C-005.
The old behavior (a file per reserved ID under `<local_dir>/id-reservations/`) is replaced.

**Acceptance Criteria**:

| AC ID  | Scenario                                                              |
| ------ | --------------------------------------------------------------------- |
| AC-015 | The numbering function returns a number and adds 1 to the index       |
| AC-021 | The wrapper script returns the output and exit status of the function |
| AC-030 | An ID duplicate fails and leaves the index unchanged                  |
| AC-040 | A missing or broken index is corrected with a message                 |

### REQ-F-019: Existing natural-language module reused

- EARS Type: Event-driven

```text
GIVEN the inferred module already exists under docs/.deckrd/naturallanguage/
  WHEN a natural-language request is given to bdd-coder
THEN the system SHALL add a new task file to that module.
```

**Rationale**: `task-<xx>` numbers continue, so a new file never overwrites an old one.

**Acceptance Criteria**:

| AC ID  | Scenario                                      |
| ------ | --------------------------------------------- |
| AC-016 | An existing natural-language module is reused |

### REQ-F-020: No active module

- EARS Type: State-driven

```text
GIVEN session.json has no active module
  WHILE a natural-language request is given to bdd-coder
THEN the system SHALL use the module docs/.deckrd/naturallanguage/<inferred name>/.
```

**Rationale**: The old path under `<temp_dir>/tasklist/` is not used for new requests.

**Acceptance Criteria**:

| AC ID  | Scenario                                                     |
| ------ | ------------------------------------------------------------ |
| AC-017 | Without an active module the natural-language module is used |

### REQ-F-021: Invalid or missing module name

- EARS Type: Unwanted behavior

```text
GIVEN module-builder infers a module name
  NOT DO create a module when the name is invalid after normalization
THEN the system SHALL normalize the name to lowercase,
  SHALL replace every character other than a-z, 0-9, hyphen, and underscore with a hyphen,
  and SHALL merge repeated hyphens and trim them at both ends.
  The system SHALL report an error and ask the user for a name when it is still invalid.
```

**Rationale**: REQ-C-003 limits the characters of a module name.

**Acceptance Criteria**:

| AC ID  | Scenario                                  |
| ------ | ----------------------------------------- |
| AC-018 | An invalid name is normalized or rejected |

### REQ-F-022: Switch to the new module after confirmation

- EARS Type: Event-driven

```text
GIVEN module-builder has created or selected a module that differs from the active module
  WHEN the natural-language path finishes
THEN the system SHALL output the module name,
  and SHALL ask the user whether to switch to it.
  On consent, the system SHALL register the module in session.json and make it active,
  and SHALL change only session.json.
  The system SHALL warn first when bdd_coder.status in session.json is not "done".
  The system SHALL NOT switch when the user declines or the question cannot be asked.
```

**Rationale**: A natural-language request is a change of task.
A later `/bdd-coder N-xx` then resolves in the new module by default (REQ-F-013).
When the module equals the active one, the system does not ask.

**Acceptance Criteria**:

| AC ID  | Scenario                                  |
| ------ | ----------------------------------------- |
| AC-019 | The user is asked to switch and consents  |
| AC-024 | Without consent the active module is kept |

### REQ-F-023: /deckrd tasks --force adds tasks and deletes nothing

- EARS Type: Event-driven

```text
GIVEN a deckrd task file of a module already exists
  WHEN the user runs /deckrd tasks --force
THEN the system SHALL write the new tasks to new task files with new T-xx numbers from the T-xx index,
  and SHALL mark the earlier tasks of every deckrd task file as superseded,
  and SHALL NOT delete any task, task list, checklist, or task file.

  The system SHALL put the marker on the line directly under each task heading.

  It SHALL clear the bdd-coder progress record only when the parent task of the task list that the record points to is superseded.
  When that cannot be judged, it SHALL keep the bdd-coder progress record and warn the user.
```

**Rationale**: Tests and commits refer to T-xx IDs, so an ID must never change its meaning.
The earlier tasks stay with their detailed task lists and checklists.
Task files and basic task lists of natural-language requests are not touched.
The marker is defined in `specifications-numbering.md` R-011 and DR-50.

**Acceptance Criteria**:

| AC ID  | Scenario                                   |
| ------ | ------------------------------------------ |
| AC-020 | --force adds new tasks and deletes nothing |

### REQ-F-024: Duplicate file numbers detected by a check

- EARS Type: Event-driven

```text
GIVEN task files or basic task lists of one module carry the same number in their file names
  WHEN the quality gates run
THEN the system SHALL report the duplicate and fail the check.
```

**Rationale**: Branches that number in parallel can write the same number without a git conflict.
The index files change identically, and the file names differ by slug.
The check reads only the IDs in the file names (`task-<xx>`, `N-<xx>`).
It does not read the T-xx numbers inside the files.

**Acceptance Criteria**:

| AC ID  | Scenario                                 |
| ------ | ---------------------------------------- |
| AC-022 | The check reports duplicate file numbers |

### REQ-F-025: Duplicate ID is an error at resolution

- EARS Type: Unwanted behavior

```text
GIVEN bdd-coder receives an N-xx or T-xx ID
  NOT DO pick one of several matches
THEN the system SHALL stop with an error that lists every match.
```

**Rationale**: The check of REQ-F-024 can be missed.
The error stops a wrong task from being implemented.

**Acceptance Criteria**:

| AC ID  | Scenario                                    |
| ------ | ------------------------------------------- |
| AC-023 | A duplicate ID stops with a list of matches |

### REQ-F-026: Duplicates renumbered on the user instruction

- EARS Type: Event-driven

```text
GIVEN the check reported a duplicate file number, or ID resolution reported a duplicate ID
  WHEN the user instructs the AI to renumber the files
THEN the system SHALL leave the current number as a gap,
  and SHALL give the files new numbers from the index files.
  For a task file, the system SHALL give each of its T-xx tasks its own new number from the T-xx index.
  The system SHALL update the parent field of the basic task lists that refer to them.
  The system SHALL NOT reuse the old number.
  When the old T-xx is duplicated, the system SHALL ask the user which basic task lists follow the renumbered task.
  When one task file holds the same T-xx twice, the system SHALL renumber only the second and later tasks.
  It SHALL NOT rename that file.
  When the named file has no reported duplicate, the system SHALL change nothing.
```

**Rationale**: The user chooses which files to renumber.
A good choice is files that tests and commits do not refer to yet.

**Acceptance Criteria**:

| AC ID  | Scenario                                      |
| ------ | --------------------------------------------- |
| AC-025 | A duplicate file is renumbered on instruction |

### REQ-F-027: add-gaps takes T-xx numbers from the index

- EARS Type: Event-driven

```text
GIVEN id-manager add-gaps adds a T-xx task for a gap
  WHEN it assigns the number
THEN the system SHALL take the number from the T-xx index,
  and SHALL append the task to the task file that holds the Target of the gap.
```

**Rationale**: The old rule (highest number in `tasks_md` plus 1) can repeat a T-xx of another task file.

**Acceptance Criteria**:

| AC ID  | Scenario                               |
| ------ | -------------------------------------- |
| AC-026 | add-gaps numbers a T-xx from the index |

### REQ-F-028: A module name without namespace is searched in two places

- EARS Type: Event-driven

```text
GIVEN the user runs /bdd-coder <module> <ID> with a <module> that has no namespace
  WHEN the system looks for the module
THEN the system SHALL search the default namespace and naturallanguage,
  and SHALL stop with an error that lists the candidates when both hold the module.
```

**Rationale**: `/deckrd module` resolves a bare module name to the default namespace only.
That would never reach `naturallanguage/<module>`.
The form `<ns>/<module>` stays available to name one module exactly.

**Acceptance Criteria**:

| AC ID  | Scenario                                           |
| ------ | -------------------------------------------------- |
| AC-027 | A bare module name finds a natural-language module |

### REQ-F-029: Task list scope and checklist location

- EARS Type: Event-driven

```text
GIVEN tasklist-builder creates a task list for a module
  WHEN it sets the Scope of each item
THEN the system SHALL use the real module name as the Scope,
  and SHALL NOT use "-".
  The checklist of that task list SHALL be written under <ns>/<module>/temp/.
```

**Rationale**: Modules of the same name in different namespaces must not share checklists.
`checklist-path.md` needs the change.
The old template used "-" for natural language.

**Acceptance Criteria**:

| AC ID  | Scenario                                    |
| ------ | ------------------------------------------- |
| AC-029 | The Scope of a task list is the module name |

### REQ-F-033: Numbering is exclusive

- EARS Type: Event-driven

```text
GIVEN several numbering calls run at the same time in one working tree
  WHEN they use the same index file
THEN the system SHALL NOT return the same number twice,
  and SHALL correct the file first when the index is not one natural number (REQ-F-018).
  The system SHALL wait at most 3 minutes for exclusive access, and then fail with exit code 2.
```

**Rationale**: The old script reserved a number exclusively.
The index files need the same guarantee.
The method is defined in `specifications-numbering.md` R-004.

**Acceptance Criteria**:

| AC ID  | Scenario                                      |
| ------ | --------------------------------------------- |
| AC-028 | Concurrent calls never return the same number |

### REQ-F-034: Unique test scope of a new module

- EARS Type: Event-driven

```text
GIVEN the module-builder agent creates a new natural-language module
  WHEN it derives the test scope of the module
THEN the system SHALL record the scope in workspaces/module/module.md and show it.
  When the derived scope is in use, the system SHALL append the smallest unused number, starting at 2,
  and SHALL keep the result within 4 characters.
  A scope is in use when a module.md or session.json holds it.
  A name that yields no scope of at least 2 characters is invalid (REQ-F-021).
```

**Rationale**: Test IDs of different modules must not clash, and the scope must survive a clone.

**Acceptance Criteria**:

| AC ID  | Scenario                             |
| ------ | ------------------------------------ |
| AC-031 | A colliding test scope gets a suffix |

### REQ-F-035: Existing input forms within one module

- EARS Type: Event-driven

```text
GIVEN bdd-coder receives an existing N- or T- input form, such as T01-02, a range, or a wildcard
  WHEN the system resolves it
THEN the system SHALL accept T01-02, T01-01..03, T01-*, N-007-01..03, and N-007-*,
  SHALL run nothing when any ID of a range fails to resolve,
  SHALL apply the module selection, duplicate, and superseded rules to each resolved ID,
  and SHALL NOT search <temp_dir>/tasklist/.
```

**Rationale**: Current commands keep working, and every ID is resolved by one set of rules.

**Acceptance Criteria**:

| AC ID  | Scenario                                 |
| ------ | ---------------------------------------- |
| AC-032 | An existing input form is still accepted |

### REQ-F-036: The deckrd task files and the rename of tasks.md

- EARS Type: Event-driven

```text
GIVEN a module of deckrd
  WHEN /deckrd tasks or /deckrd rev --to tasks writes its tasks
THEN the system SHALL write task-<xx>-<slug>.tasks.md with source: deckrd in the frontmatter,
  and SHALL split the tasks into one or more such files by module or function unit.
  A file SHOULD hold at most 100 cases, and a test target SHALL NOT be split across files.
  The system SHALL generate each file on its own.
  When a deckrd task file exists and /deckrd rev --to tasks --force runs, the system SHALL stop and change nothing.
  <slug> SHALL be built from the name of the file's module or function unit in the form of REQ-C-006.
  The system SHALL record the file name in documents.tasks of session.json.
  When /deckrd update --update finds tasks.md, the system SHALL rename it to that form in every module.
  The rename SHALL set source: deckrd and SHALL NOT change any T-xx.
  When any module also holds a deckrd task file, the system SHALL rename no module and show every conflict.
  /deckrd update without --update SHALL only list what would be renamed.
  When another command finds tasks.md, with or without a script, the system SHALL stop
  and name /deckrd update --update.
```

**Rationale**: One file form lets one numbering and repair rule cover every task.

**Acceptance Criteria**:

| AC ID  | Scenario                                |
| ------ | --------------------------------------- |
| AC-033 | An existing tasks.md is renamed         |
| AC-034 | A remaining tasks.md stops with a guide |

### REQ-F-037: Numbers only after the generated tasks pass

- EARS Type: Event-driven

```text
GIVEN /deckrd tasks or /deckrd rev --to tasks has generated tasks with provisional numbers
  WHEN the output passes every check
THEN the system SHALL take the numbers, replace every provisional number at once,
  and write the task file in one atomic step.
  When a check fails or a number cannot be taken, the system SHALL write no task file.
  A failed check SHALL take no number.
```

**Rationale**: A failed output leaves no record, and the command can run again (DR-42).

**Acceptance Criteria**:

| AC ID  | Scenario                                    |
| ------ | ------------------------------------------- |
| AC-035 | A failed check leaves no file and no number |

### REQ-F-038: No detailed task list from /deckrd tasks

- EARS Type: Unwanted behavior

```text
GIVEN /deckrd tasks writes its tasks
  NOT DO create a detailed task list
THEN the system SHALL leave detailed task lists to each bdd-coder run.
```

**Rationale**: No run would use a list made in advance (DR-52).

**Acceptance Criteria**:

| AC ID  | Scenario                                  |
| ------ | ----------------------------------------- |
| AC-036 | /deckrd tasks makes no detailed task list |

### REQ-F-039: Unfinished record on rename

- EARS Type: Event-driven

```text
GIVEN bdd_coder.status is not "done" and the recorded list names tasks.md
  WHEN /deckrd update --update renames that file
THEN the system SHALL warn with the list path and the new file name,
  and SHALL NOT change the bdd-coder progress record or the list.
```

**Rationale**: Existing lists stay unchanged, so the user has to finish or restart the run (DR-54).

**Acceptance Criteria**:

| AC ID  | Scenario                                    |
| ------ | ------------------------------------------- |
| AC-037 | The rename warns about an unfinished record |

## 5. Non-Functional Requirements

### REQ-NF-002: Testability

Implementation MUST be testable (see REQ-C-002).
Every change to a script MUST be covered by shellspec tests.

### REQ-NF-003: Portability

Implementation MUST support UTF-8 input.
Scripts MUST run on Windows (Git Bash) and on Linux and macOS (bash).

### REQ-NF-004: Reproducible file changes

Every change to a file or record of this feature MUST be made by a function or script (DR-46).
The same input MUST give the same result, and values that vary MUST be fixable in tests.
The agent and the skill MUST NOT edit those files directly.

## 6. Constraints

### REQ-C-001: Bash and cross-platform

Scripts MUST be Bash (.sh) and MUST work cross-platform, including Windows.

### REQ-C-002: Shellspec tests required

Script changes MUST be accompanied by shellspec tests.
Unit and integration specs exist under `scripts/__tests__/`.

### REQ-C-003: Module name characters

Each part of a module name, `<namespace>` and `<module>`, MUST start with a lowercase letter a-z.
The later characters MUST be only lowercase a-z, digits, hyphen, or underscore (DR-70).

### REQ-C-004: Git tracking

Files under `tasks/` of the module MUST be git tracked.
This includes task files, task lists, and index files.
`<temp_dir>` and the module `temp/` stay git-ignored.

### REQ-C-005: ID number format

The number of an ID MUST come from the index file, left-padded with 0 to the existing width.
The widths are 2 digits for `T-xx` and `task-<xx>`, and 3 digits for `N-xx`.
A number wider than the width MUST keep all its digits.

### REQ-C-006: Slug form

Every `<slug>` in a file name of this feature MUST be kebab-case.
Where kebab-case is not permitted, it MUST be snake_case.
It MUST have at most 4 words and at most 40 characters.
A longer source is cut after the last whole word that fits both limits.

## 7. User Stories

| Story ID | Role                 | Goal                                                                  | Reason                                                     | Related Requirements |
| -------- | -------------------- | --------------------------------------------------------------------- | ---------------------------------------------------------- | -------------------- |
| US-001   | bdd-coder user       | have my natural-language request turned into tasks in a deckrd module | I can implement from plain instructions with tracked tasks | REQ-F-001, REQ-F-006 |
| US-002   | bdd-coder user       | keep using the active module when my request is about that module     | existing behavior must not change                          | REQ-F-002, REQ-F-008 |
| US-003   | bdd-coder user       | get the module name inferred from my request                          | I do not have to create the module by hand                 | REQ-F-003, REQ-F-004 |
| US-004   | deckrd maintainer    | keep natural-language N-xx basic task lists out of existing modules   | existing modules stay uncontaminated                       | REQ-F-001, REQ-F-010 |
| US-005   | bdd-coder maintainer | have N-xx IDs numbered per module and a clear module-builder agent    | the numbering and handoff are easy to test and maintain    | REQ-F-005, REQ-F-007 |
| US-006   | bdd-coder maintainer | stop the natural-language path at the tasks                           | implementation stays with the existing bdd-coder           | REQ-F-011            |

## 8. Acceptance Criteria

```gherkin
# AC-001: Differing module name creates a natural-language module
# Requirement: REQ-F-001, REQ-F-006, REQ-F-007, REQ-F-008
Scenario: Differing module name creates a natural-language module
  Given the active module in session.json is "alpha"
  And   a natural-language request whose inferred module name is "beta"
  When  the request is given to bdd-coder
  Then  docs/.deckrd/naturallanguage/beta/ is created
  And   the T-xx tasks are recorded in docs/.deckrd/naturallanguage/beta/tasks/task-<xx>-<slug>.tasks.md
  And   tasklist-builder, id-manager, and tasklist-builder are invoked in this order by bdd-coder after module-builder returns

# AC-002: Equal module name adds tasks to the active module
# Requirement: REQ-F-002, REQ-F-008
Scenario: Equal module name adds tasks to the active module
  Given the active module in session.json is "alpha"
  And   a natural-language request whose inferred module name is "alpha"
  When  the request is given to bdd-coder
  Then  tasks/task-<xx>-<slug>.tasks.md is created in module "alpha"
  And   the basic task lists are created in tasks/ of module "alpha"
  And   no module is created under docs/.deckrd/naturallanguage/

# AC-003: N-xx IDs are numbered per module
# Requirement: REQ-F-005, REQ-F-007, REQ-C-005
Scenario: N-xx IDs are numbered per module
  Given two natural-language modules "beta" and "gamma" exist
  When  tasks are added to each module
  Then  each module keeps its own tasks.index, tasks.t-id.index, and tasks.n-tasklist.index under its tasks/
  And   each index file holds one natural number such as 1, 2, or 3
  And   the number 7 is written as N-007 in an N-xx ID
  And   the index files are git tracked
  And   N-xx numbering in "beta" does not affect numbering in "gamma"

# AC-004: New module contains only tasks/, temp/, and module.md
# Requirement: REQ-F-004, REQ-F-011
Scenario: New module contains only tasks/, temp/, and module.md
  Given the module-builder agent creates a new natural-language module
  When  creation completes
  Then  the module contains only tasks/, temp/, and workspaces/module/module.md
  And   no requirements, specifications, or implementation documents exist
  And   no RGR cycle has been run

# AC-005: Existing temp task lists are left unchanged
# Requirement: REQ-F-010
Scenario: Existing temp task lists are left unchanged
  Given task lists already exist under <temp_dir>/tasklist/
  When  a new natural-language request is processed
  Then  the existing lists are not moved, migrated, or modified

# AC-006: Inferred name with invalid characters is not used
# Requirement: REQ-F-003
Scenario: Inferred name with invalid characters is not used
  Given a natural-language request from which module-builder infers a name with uppercase letters or spaces
  When  module-builder produces the module name
  Then  the name starts with a lowercase letter a-z
  And   it consists only of lowercase a-z, digits, hyphen, and underscore
  And   no module with an invalid name is created

# AC-007: Basic task lists are recorded as children of a T-xx task
# Requirement: REQ-F-009, REQ-C-004
Scenario: Basic task lists are recorded as children of a T-xx task
  Given a task file with T-01 exists in tasks/ of the natural-language module "beta"
  When  the system decomposes T-01
  Then  one or more tasks/N-<xx>-<slug>.tasklist.md are created in module "beta"
  And   each basic task list has "parent: T-01" in its frontmatter
  And   tasks/tasks.n-tasklist.index holds the next number
  And   the basic task lists are git tracked

# AC-008: Detailed task list is created under the module temp/
# Requirement: REQ-F-012
Scenario: Detailed task list is created under the module temp/
  Given the task T-12 exists in the natural-language module "beta"
  And   a detailed task list from an earlier run for T-12 exists
  When  tasklist-builder creates the detailed task list for T-12
  Then  a new <slug>-<adjective>-<hash>.tasklist.md is created under docs/.deckrd/naturallanguage/beta/temp/
  And   nothing is created under another module
  And   the file is git-ignored
  And   the earlier list is not reused or changed

# AC-009: An ID without a module argument uses the active module
# Requirement: REQ-F-013
Scenario: An ID without a module argument uses the active module
  Given the active module is "alpha"
  And   N-001 exists in both "alpha" and "beta"
  When  the user runs /bdd-coder N-001
  Then  the N-001 of "alpha" is used
  And   "beta" is not searched

# AC-010: A module argument selects the module to search
# Requirement: REQ-F-014
Scenario: A module argument selects the module to search
  Given the active module is "alpha"
  And   N-001 exists in "beta"
  When  the user runs /bdd-coder beta N-001
  Then  the N-001 of "beta" is used
  And   "alpha" is not searched

# AC-011: An unknown module argument is an error
# Requirement: REQ-F-014
Scenario: An unknown module argument is an error
  Given no module "delta" exists
  When  the user runs /bdd-coder delta N-001
  Then  the system reports that the module does not exist
  And   no module is created

# AC-012: Missing index files and temp/ are created on demand
# Requirement: REQ-F-015
Scenario: Missing index files and temp/ are created on demand
  Given the active module "alpha" has task files but no index files or temp/
  When  a natural-language request for "alpha" is given to bdd-coder
  Then  the index files and temp/ are created in "alpha"
  And   each index continues after the highest number in the existing files
  And   an index starts at 1 when no existing file holds a number

# AC-013: T-xx numbers continue across task files
# Requirement: REQ-F-016
Scenario: T-xx numbers continue across task files
  Given the module "alpha" has task-01-alpha.tasks.md with T-01 to T-05
  When  a natural-language request adds a task file to "alpha"
  Then  the tasks of the new file start at T-06
  And   the T-xx index holds the next number
  And   /deckrd tasks --force numbers its new T-xx after the highest T-xx of the module

# AC-014: A T-xx ID is found in any task file
# Requirement: REQ-F-017
Scenario: A T-xx ID is found in any task file
  Given the module "alpha" has task-01-alpha.tasks.md and task-02-foo.tasks.md
  And   T-06 is in task-02-foo.tasks.md
  When  the user runs /bdd-coder T-06
  Then  the task T-06 of task-02-foo.tasks.md is used

# AC-015: The numbering function returns a number and adds 1 to the index
# Requirement: REQ-F-018
Scenario: The numbering function returns a number and adds 1 to the index
  Given the N-xx index in module "alpha" holds 7
  When  the numbering function is called with "alpha" and the kind n-id
  Then  the function returns 007
  And   the index file holds 8

# AC-016: An existing natural-language module is reused
# Requirement: REQ-F-019
Scenario: An existing natural-language module is reused
  Given docs/.deckrd/naturallanguage/beta/ has task-01-foo.tasks.md
  When  a request whose inferred module name is "beta" is given
  Then  task-02-<slug>.tasks.md is added to "beta"
  And   task-01-foo.tasks.md is unchanged

# AC-017: Without an active module the natural-language module is used
# Requirement: REQ-F-020
Scenario: Without an active module the natural-language module is used
  Given session.json has no active module
  When  a request whose inferred module name is "beta" is given
  Then  the tasks are recorded in docs/.deckrd/naturallanguage/beta/
  And   nothing is written under <temp_dir>/tasklist/

# AC-018: An invalid name is normalized or rejected
# Requirement: REQ-F-021, REQ-C-003
Scenario: An invalid name is normalized or rejected
  Given module-builder infers the name "My Feature"
  When  the name is normalized
  Then  the module name is "my-feature"
  And   when the name is still invalid, no module is created and the user is asked for a name

# AC-019: The user is asked to switch and consents
# Requirement: REQ-F-022
Scenario: The user is asked to switch and consents
  Given the active module in session.json is "alpha"
  When  module-builder creates the module "beta"
  Then  the output contains "beta"
  And   the user is asked whether to switch to "beta"
  And   when the user agrees, "beta" is registered in session.json and is active
  And   a warning is shown first when bdd_coder.status in session.json is not "done"

# AC-020: --force adds new tasks and deletes nothing
# Requirement: REQ-F-023
Scenario: --force adds new tasks and deletes nothing
  Given the module "alpha" has task-01-alpha.tasks.md with T-01 to T-05
  And   it has task-02-foo.tasks.md and N-001-bar.tasklist.md
  And   it has a detailed task list for T-03
  When  the user runs /deckrd tasks --force for "alpha"
  Then  new tasks are written to a new deckrd task file, numbered after the highest T-xx of the module
  And   T-01 to T-05 are marked superseded and remain
  And   the detailed task list for T-03 remains
  And   task-02-foo.tasks.md and N-001-bar.tasklist.md are unchanged

# AC-021: The wrapper script returns the output and exit status of the function
# Requirement: REQ-F-018
Scenario: The wrapper script returns the output and exit status of the function
  Given the wrapper script of the numbering function
  When  it is run with an unknown kind
  Then  it prints the error of the function
  And   its exit status is 1

# AC-022: The check reports duplicate file numbers
# Requirement: REQ-F-024
Scenario: The check reports duplicate file numbers
  Given two branches added task-07-foo.tasks.md and task-07-bar.tasks.md to module "alpha"
  And   both were merged
  When  the quality gates run
  Then  the check reports the number 07 as a duplicate
  And   the check fails
  And   the T-xx numbers inside the files are not checked

# AC-023: A duplicate ID stops with a list of matches
# Requirement: REQ-F-025
Scenario: A duplicate ID stops with a list of matches
  Given N-007-foo.tasklist.md and N-007-bar.tasklist.md exist in module "alpha"
  When  the user runs /bdd-coder N-007
  Then  the system stops with an error
  And   the error lists both files
  And   no task is implemented

# AC-024: Without consent the active module is kept
# Requirement: REQ-F-022
Scenario: Without consent the active module is kept
  Given the active module in session.json is "alpha"
  When  module-builder creates the module "beta"
  And   the user declines, or the question cannot be asked
  Then  the output contains "beta"
  And   the active module in session.json is still "alpha"

# AC-025: A duplicate file is renumbered on instruction
# Requirement: REQ-F-026
Scenario: A duplicate file is renumbered on instruction
  Given task-07-foo.tasks.md and task-07-bar.tasks.md exist in module "alpha"
  And   the T-xx index holds 20
  When  the user instructs the AI to renumber task-07-bar.tasks.md
  Then  the file is renamed with a new number from tasks.index, such as task-09-bar.tasks.md
  And   the number 07 stays used by task-07-foo.tasks.md only
  And   the T-xx tasks inside the file are renumbered from T-20
  And   the T-xx index holds the next number after the last one used
  And   the `parent` of the basic task lists that referred to the old T-xx is updated

# AC-026: add-gaps numbers a T-xx from the index
# Requirement: REQ-F-027
Scenario: add-gaps numbers a T-xx from the index
  Given module "alpha" has task-01-alpha.tasks.md and task-02-foo.tasks.md, and the T-xx index holds 12
  And   checklist-builder reports a gap whose Target is in task-02-foo.tasks.md
  When  id-manager runs add-gaps
  Then  the new task is T-12
  And   it is appended to task-02-foo.tasks.md
  And   the T-xx index holds 13

# AC-027: A bare module name finds a natural-language module
# Requirement: REQ-F-028
Scenario: A bare module name finds a natural-language module
  Given docs/.deckrd/naturallanguage/beta/ exists and no module "beta" exists in the default namespace
  When  the user runs /bdd-coder beta N-001
  Then  the N-001 of naturallanguage/beta is used
  And   when both namespaces hold "beta", the system stops with an error that lists both

# AC-028: Concurrent calls never return the same number
# Requirement: REQ-F-033
Scenario: Concurrent calls never return the same number
  Given the N-xx index holds 7
  When  two numbering calls run at the same time
  Then  the calls return 007 and 008
  And   the index file holds 9
  And   an index file that is not one natural number is corrected first (AC-040)

# AC-029: The Scope of a task list is the module name
# Requirement: REQ-F-029
Scenario: The Scope of a task list is the module name
  Given the natural-language module "beta" holds the task T-12
  When  tasklist-builder creates the detailed task list for T-12
  Then  the Scope of each item is the module name of "beta"
  And   the Scope is not "-"
  And   the checklist is created under docs/.deckrd/naturallanguage/beta/temp/

# AC-030: An ID duplicate fails and leaves the index unchanged
# Requirement: REQ-F-018
Scenario: An ID duplicate fails and leaves the index unchanged
  Given the N-xx index of module "alpha" holds 7
  And   N-007-foo.tasklist.md exists in "alpha"
  When  the numbering function is called for n-id
  Then  the call fails with exit code 2 and returns no number
  And   the index still holds 7
  And   the error names the duplicate number

# AC-040: A missing or broken index is corrected with a message
# Requirement: REQ-F-018
Scenario: A missing or broken index is corrected with a message
  Given the N-xx index of module "alpha" is missing or holds "abc"
  And   N-007-foo.tasklist.md exists in "alpha"
  When  the numbering function is called for n-id
  Then  the index is first corrected to 8
  And   a message about the correction is printed on standard error
  And   the call returns 008
  And   the index holds 9

# AC-031: A colliding test scope gets a suffix
# Requirement: REQ-F-034
Scenario: A colliding test scope gets a suffix
  Given an existing module declares the test scope "BE"
  When  module-builder creates a module that derives "BE"
  Then  its module.md declares "BE2"
  And   the output shows "BE2"

# AC-032: An existing input form is still accepted
# Requirement: REQ-F-035
Scenario: An existing input form is still accepted
  Given module "alpha" holds N-007-01 to N-007-03
  When  the user runs /bdd-coder N-007-01..03
  Then  the three Scenarios of "alpha" are resolved
  And   nothing under <temp_dir>/tasklist/ is searched

# AC-033: An existing tasks.md is renamed
# Requirement: REQ-F-036
Scenario: An existing tasks.md is renamed
  Given the module "alpha" has tasks.md with T-01 to T-05
  When  the user runs /deckrd update --update
  Then  the file is renamed to task-<xx>-<slug>.tasks.md
  And   it still holds T-01 to T-05

# AC-034: A remaining tasks.md stops with a guide
# Requirement: REQ-F-036
Scenario: A remaining tasks.md stops with a guide
  Given the module "alpha" has tasks.md
  When  the user runs /bdd-coder T-01
  Then  the system stops with an error that names /deckrd update --update

# AC-035: A failed check leaves no file and no number
# Requirement: REQ-F-037
Scenario: A failed check leaves no file and no number
  Given the module "alpha" has no deckrd task file
  When  /deckrd tasks generates output that fails a check
  Then  no task file is written
  And   no index file changes

# AC-036: /deckrd tasks makes no detailed task list
# Requirement: REQ-F-038
Scenario: /deckrd tasks makes no detailed task list
  Given the module "alpha" has an implementation plan
  When  the user runs /deckrd tasks
  Then  the task file is written
  And   no detailed task list is created

# AC-037: The rename warns about an unfinished record
# Requirement: REQ-F-039
Scenario: The rename warns about an unfinished record
  Given bdd_coder.status is not "done" and the recorded list names tasks.md
  When  the user runs /deckrd update --update
  Then  the warning shows the list path and the new file name
  And   the record and the list are unchanged

# AC-038: Every slug has one form
# Requirement: REQ-C-006
Scenario: Every slug has one form
  Given the module "my_new_feature_for_task_lists"
  When  /deckrd tasks builds the slug of the task file from the module name
  Then  the slug is "my-new-feature-for"

# AC-039: Many tasks are split into several files
# Requirement: REQ-F-036
Scenario: Many tasks are split into several files
  Given the implementation plan of "alpha" leads to about 250 cases
  When  the user runs /deckrd tasks
  Then  several deckrd task files are written
  And   each test target is in one file
  And   the T-xx numbers are unique across the files
```

## 9. Open Questions

None.

## 10. Traceability

| REQ ID     | AC IDs                         | Type           |
| ---------- | ------------------------------ | -------------- |
| REQ-F-001  | AC-001                         | Functional     |
| REQ-F-002  | AC-002                         | Functional     |
| REQ-F-003  | AC-006                         | Functional     |
| REQ-F-004  | AC-004                         | Functional     |
| REQ-F-005  | AC-003                         | Functional     |
| REQ-F-006  | AC-001                         | Functional     |
| REQ-F-007  | AC-001, AC-003                 | Functional     |
| REQ-F-008  | AC-001, AC-002                 | Functional     |
| REQ-F-009  | AC-007                         | Functional     |
| REQ-F-010  | AC-005                         | Functional     |
| REQ-F-011  | AC-004                         | Functional     |
| REQ-F-012  | AC-008                         | Functional     |
| REQ-F-013  | AC-009                         | Functional     |
| REQ-F-014  | AC-010, AC-011                 | Functional     |
| REQ-F-015  | AC-012                         | Functional     |
| REQ-F-016  | AC-013                         | Functional     |
| REQ-F-017  | AC-014                         | Functional     |
| REQ-F-018  | AC-015, AC-021, AC-030, AC-040 | Functional     |
| REQ-F-019  | AC-016                         | Functional     |
| REQ-F-020  | AC-017                         | Functional     |
| REQ-F-021  | AC-018                         | Functional     |
| REQ-F-022  | AC-019, AC-024                 | Functional     |
| REQ-F-023  | AC-020                         | Functional     |
| REQ-F-024  | AC-022                         | Functional     |
| REQ-F-025  | AC-023                         | Functional     |
| REQ-F-026  | AC-025                         | Functional     |
| REQ-F-027  | AC-026                         | Functional     |
| REQ-F-028  | AC-027                         | Functional     |
| REQ-F-029  | AC-029                         | Functional     |
| REQ-F-033  | AC-028                         | Functional     |
| REQ-F-034  | AC-031                         | Functional     |
| REQ-F-035  | AC-032                         | Functional     |
| REQ-F-036  | AC-033, AC-034, AC-039         | Functional     |
| REQ-F-037  | AC-035                         | Functional     |
| REQ-F-038  | AC-036                         | Functional     |
| REQ-F-039  | AC-037                         | Functional     |
| REQ-NF-002 | shellspec suite                | Non-Functional |
| REQ-NF-003 | CI on each OS                  | Non-Functional |
| REQ-NF-004 | shellspec suite                | Non-Functional |
| REQ-C-001  | N/A                            | Constraint     |
| REQ-C-002  | N/A                            | Constraint     |
| REQ-C-003  | AC-018                         | Constraint     |
| REQ-C-004  | AC-007                         | Constraint     |
| REQ-C-005  | AC-003                         | Constraint     |
| REQ-C-006  | AC-038                         | Constraint     |

## 11. Change History

<!-- SemVer: MAJOR = requirement removed / approach discarded,
     MINOR = requirement / AC / DR added, PATCH = clarification only.
     Keep frontmatter `version` equal to the newest row below.
     See docs/.deckrd/rules/deckrd-rule-document-versioning.md -->

| Date       | Version | Description                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| ---------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-12-17 | 1.0.0   | Initial release                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| 2026-12-17 | 1.1.0   | Use task-<xx>-<slug>.tasks.md and tracked index files; track N-xx task lists; add REQ-F-012 to 014, DR-06 to DR-08; define task file and basic and detailed task lists; equal name adds to the active module; add REQ-F-015 to 017, DR-09; add work split; index file format and ID padding (REQ-C-005); numbering function in `scripts/libs/` with a wrapper script (REQ-F-018, DR-10); REQ-F-019 to 029, 033, DR-11; /deckrd tasks --force adds tasks, module-builder returns to the orchestrator; ask to switch module (REQ-F-022) |
| 2026-12-17 | 2.0.0   | Detailed task lists are named `<slug>-<adjective>-<hash>` and are new on every run; drop reuse by ID (REQ-F-012, AC-008, DR-12); list the T-xx index in scope                                                                                                                                                                                                                                                                                                                                                                         |
| 2026-12-17 | 3.0.0   | Apply DR-13 to DR-28: module.md in a new module, stale index error, wider renumbering, checklists in the module temp/; add REQ-F-034, 035 and AC-030 to 032                                                                                                                                                                                                                                                                                                                                                                           |
| 2026-12-17 | 4.0.0   | Apply DR-29 to DR-38: drop tasks.md, fix the call order and the list naming; add REQ-F-036 and AC-033, 034                                                                                                                                                                                                                                                                                                                                                                                                                            |
| 2026-12-17 | 5.0.0   | Apply DR-39 to DR-41; restore the T01-02 form in REQ-F-035                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| 2026-12-17 | 6.0.0   | Apply DR-42 to DR-54; add REQ-F-037 to 039, REQ-NF-004, and AC-035 to 037                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| 2026-12-17 | 6.1.0   | Apply the fix review findings; add the DR-55 and DR-56 behaviors                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| 2026-12-17 | 6.2.0   | Add REQ-C-006, AC-038, and DR-57; state the unit of an N-xx task                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| 2026-12-17 | 7.0.0   | Allow several deckrd task files (DR-58); add AC-039                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| 2026-12-18 | 7.1.0   | Allow digits after the first letter of a module name (DR-70)                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| 2026-12-21 | 8.0.0   | Make numbering index-first (DR-72): correct a missing or broken index with a message, fail on an ID duplicate and leave the index unchanged; replace AC-030, add AC-040                                                                                                                                                                                                                                                                                                                                                               |
