---
title: "Design Specification: Natural-Language Task Recording"
based-on: requirements.md v7.1.0
dictionary: universal-dictionary.md v1.1.0
status: Draft
version: 4.5.1
created: "2026-12-17"
---

> Part of split specification. See `specifications-index.md` for full scope.

## 1. Overview

### 1.1 Purpose

This specification defines how a natural-language request (UD-CON-001) is recorded.
The records are a task file (UD-ART-001) and basic task lists (UD-ART-002).
It also defines how a detailed task list (UD-ART-003) is made when implementation starts.

### 1.2 Scope

This specification defines **behavioral rules** and **classification semantics**.
Its subject is natural-language task recording.
It covers these requirements:

- REQ-F-006 and REQ-F-007
- REQ-F-009 to REQ-F-012
- REQ-F-029

Implementation details are explicitly out of scope.

Every item in Sections 3–5 carries one `Class`:

| Class       | Meaning                                                                                    |
| ----------- | ------------------------------------------------------------------------------------------ |
| `Contract`  | External interface observable from outside the module. Changing it is a breaking change    |
| `Guarantee` | Property the implementation always upholds without appearing in the interface shape        |
| `Extension` | Future extension. Not implemented now; records only what the current design must not block |

### 1.3 Terminology

Terms follow `universal-dictionary.md`. Their definitions live only there.
This specification cites them by UD-ID and does not redefine them.

| UD-ID      | Term                     |
| ---------- | ------------------------ |
| UD-CON-001 | Natural-language request |
| UD-CON-002 | Natural-language module  |
| UD-CON-003 | Active module            |
| UD-CON-004 | Basic requirement task   |
| UD-CON-005 | Scenario                 |
| UD-ART-001 | Task file                |
| UD-ART-002 | Basic task list          |
| UD-ART-003 | Detailed task list       |
| UD-ART-004 | Checklist                |
| UD-ART-005 | Index file               |
| UD-CON-007 | Target module            |

---

## 2. Design Principles

### 2.1 Classification Philosophy

The records have three levels, and each level has its own lifetime:

| Level                               | Record                          | Lifetime                   |
| ----------------------------------- | ------------------------------- | -------------------------- |
| Basic requirement task (UD-CON-004) | Task file (UD-ART-001)          | Tracked                    |
| Scenario (UD-CON-005)               | Basic task list (UD-ART-002)    | Tracked, holds progress    |
| One implementation run              | Detailed task list (UD-ART-003) | Temporary, one per new run |

What an ID means is kept only in tracked records.
Temporary records are never the source of an ID's meaning.

### 2.2 Design Assumptions

- The target module is already decided before recording starts.
  It is either a natural-language module (UD-CON-002) or the active module (UD-CON-003).
- Both kinds of target module use the same record scheme.
- ID numbers come from index files (UD-ART-005). `specifications-numbering.md` defines their behavior.
- The bdd-coder skill coordinates every step. The steps do not invoke each other.
- The order is decomposition, ID assignment, and then writing.

### 2.3 External Design Summary

> **Source**: External design dialogue (Phase E) and confirmed design direction (Phase D).
> Neither is recorded as a document.

#### Feature Decomposition

| Unit                   | Responsibility                                                                   | REQ Coverage                  |
| ---------------------- | -------------------------------------------------------------------------------- | ----------------------------- |
| Decomposition          | Turns the request into basic requirement tasks and their Scenarios, or questions | REQ-F-007, REQ-F-009          |
| ID Assignment          | Gives IDs to the decomposed items                                                | REQ-F-007                     |
| Recording              | Writes the task file and the basic task lists, then stops                        | REQ-F-006, 009, 010, 011, 029 |
| Detailed List Creation | Makes a new detailed task list for an implementation run                         | REQ-F-012, REQ-F-029          |

#### Unit Interaction Map

```text
+----------------+     +----------------+     +----------------+
| Decomposition  | --> | ID Assignment  | --> |   Recording    |
+----------------+     +----------------+     +----------------+
                                                      |
                                                      | tracked records
                                                      v  (later, separate run)
                                              +----------------+
                                              | Detailed List  |
                                              |    Creation    |
                                              +----------------+
```

#### Data Flow Diagram

```text
[Request + Target Module] --> [Decomposition] --> [ID Assignment] --> [Recording] --> [Task File + Basic Task Lists]
                                    |
                                    v
                        [Questions / No Tasks]

[Task or Basic Task List ID] --> [Detailed List Creation] --> [Detailed Task List] --> [Checklist]
```

### 2.4 Non-Goals

> **Derivation**: All items come from REQUIREMENTS "Out of Scope".

- Spec writing ← REQ: Out of Scope #1
- Implementation (RGR) ← REQ: Out of Scope #2
- Handling of existing lists under `<temp_dir>/tasklist/` ← REQ: Out of Scope #3

### 2.5 Behavioral Design Decisions

| ID    | Decision                                                                                      | Rationale                                                | Affected Rules      | Status                                  |
| ----- | --------------------------------------------------------------------------------------------- | -------------------------------------------------------- | ------------------- | --------------------------------------- |
| DD-01 | One task file (UD-ART-001) per request                                                        | Later requests do not overwrite or mix with earlier ones | R-004               | Promoted → DR-01                        |
| DD-02 | The natural-language path ends at the recorded tasks                                          | Implementation stays with the existing flow              | R-007               | Promoted → DR-03 (partially superseded) |
| DD-03 | The skill invokes each step in order                                                          | Steps never invoke each other                            | R-001, R-003        | Promoted → DR-05 (partially superseded) |
| DD-04 | Basic task lists (UD-ART-002) are tracked children of one basic requirement task (UD-CON-004) | The list is the only record of what an ID means          | R-005               | Promoted → DR-06                        |
| DD-05 | Detailed task lists (UD-ART-003) go to the temporary area of their own module                 | Modules do not conflict                                  | R-009               | Promoted → DR-07 (partially superseded) |
| DD-06 | Every new run makes a new detailed task list                                                  | A half-done implementation is not carried over           | R-008, R-009, R-010 | Promoted → DR-12                        |

> **Note**: These derive from REQUIREMENTS Design Decisions. All are promoted to Decision Records.

**Status Values:**

- `Active` — Currently in effect within this specification
- `Promoted → DR-xx` — Elevated to formal Decision Record (see Section 2.6)

### 2.6 Related Decision Records

> **Reference**: Formal DRs affecting this specification.
> `decision-records.md` is authoritative.

| DR-ID | Title                                                                                | Phase          | Impact on This Spec                                                        |
| ----- | ------------------------------------------------------------------------------------ | -------------- | -------------------------------------------------------------------------- |
| DR-01 | Record natural-language tasks as task files in a deckrd module                       | req            | One tracked task file (UD-ART-001) per request                             |
| DR-02 | Add tasks to the active module when the inferred name equals it                      | req            | The active module (UD-CON-003) uses the same record scheme                 |
| DR-03 | A natural-language module contains only tasks/ and temp/ (partially superseded)      | req            | The path records tasks only                                                |
| DR-05 | Add a module-builder agent (partially superseded)                                    | req            | The skill invokes the steps in order                                       |
| DR-06 | Track basic task lists in tasks/                                                     | req            | Basic task lists (UD-ART-002) are tracked and name their parent            |
| DR-07 | Write detailed task lists to the module temp/ (partially superseded)                 | req            | Location, git-ignored state, and Scope of detailed task lists (UD-ART-003) |
| DR-12 | Name detailed task lists `<slug>-<adjective>-<hash>` and make a new one on every run | req            | Naming and no-reuse rule of detailed task lists                            |
| DR-19 | Keep implementation progress in tracked records                                      | review-harden  | Where finished Scenarios are recorded (partially superseded)               |
| DR-20 | Resume only from the recorded detailed task list                                     | review-harden  | Resume failure and retention                                               |
| DR-21 | Report every recording outcome and keep partial records                              | review-harden  | No task and failed writes                                                  |
| DR-27 | Keep checklists in the module temp/                                                  | review-harden  | Checklist location                                                         |
| DR-31 | End normally when decomposition questions cannot be asked                            | review-harden  | Questions that cannot be asked                                             |
| DR-32 | Judge completion by case results and an unfinished run by session status             | review-harden  | Completion and unfinished runs                                             |
| DR-34 | Decompose a request before assigning its IDs                                         | review-harden  | Order of the steps                                                         |
| DR-35 | Name detailed task lists from the existing helpers and keep them                     | review-harden  | Naming and retention of detailed task lists                                |
| DR-37 | Repair partial records by hand                                                       | review-harden  | Partial records                                                            |
| DR-40 | Report and end when nothing is left to implement                                     | review-explore | Nothing left to implement                                                  |
| DR-41 | Do not run a request task that has no basic task list                                | review-explore | Request task without a list                                                |
| DR-43 | Judge a superseded progress record from the task list content                        | review-harden  | Check of the parent task at resume                                         |
| DR-44 | Identify task file kinds and task states from the file content                       | review-harden  | `source` value and slug of a request task file                             |
| DR-46 | Change files with scripts that can be tested                                         | review-harden  | Records are written by scripts                                             |
| DR-49 | Check the write-back target before a resumed run implements                          | review-harden  | Task file check at resume                                                  |
| DR-57 | Use one form for every slug                                                          | review-fix     | Form of every slug                                                         |
| DR-61 | Fix the contracts of module setup, request records, and slugs                        | review-harden  | Record format, checks, and names                                           |
| DR-64 | Fix the interfaces of resolution and detailed task list scripts                      | review-harden  | Detailed task list scripts and record                                      |
| DR-63 | Fix the outcomes of task generation and rename                                       | review-harden  | No automatic retry                                                         |

### 2.7 DD to DR Promotion Criteria

> **Purpose**: When to promote a DD to a formal DR.
> Promotion is a **human judgment**; these criteria do not automate it.

**Consider promoting a DD when:**

1. Cross-specification Impact — The decision affects multiple specifications or modules
2. Architectural Significance — The decision constrains future design choices
3. Non-trivial Alternatives — Multiple viable options existed
4. Stakeholder Visibility Required — The decision should be reviewable by external parties

**Keep as DD when:**

- Decision is local to this specification only
- No significant alternatives existed
- Rationale is self-evident from context

> **Action**: To promote, run `/deckrd dr --add` with the DD context,
> then update DD Status to `Promoted → DR-xx`.

---

## 3. Behavioral Specification

### 3.1 Input Domain

| Item                    | Class     | Description                                                                                                                                                         |
| ----------------------- | --------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Request text            | Contract  | A natural-language request (UD-CON-001)                                                                                                                             |
| Target module           | Contract  | A natural-language module (UD-CON-002) or the active module (UD-CON-003)                                                                                            |
| Specified item          | Contract  | A basic requirement task (UD-CON-004), a basic task list (UD-ART-002), or a single Scenario (UD-CON-005, see R-015), specified by its ID for detailed list creation |
| Resume request          | Contract  | `--resume`, which continues an interrupted session and is not a new run                                                                                             |
| Target module readiness | Guarantee | The tasks area and the temporary area exist before anything is written to them                                                                                      |

### 3.2 Output Semantics

| Item                      | Class     | Description                                                                                                                                                                                                       |
| ------------------------- | --------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Task file                 | Contract  | `task-<xx>-<slug>.tasks.md` (UD-ART-001) in the tasks area of the target module. It is git tracked and holds the basic requirement tasks (UD-CON-004) of one request                                              |
| Basic task list           | Contract  | `N-<xx>-<slug>.tasklist.md` (UD-ART-002) in the same tasks area. It is git tracked, names its parent in the frontmatter field `parent`, and holds progress. Its slug summarizes the list in the form of REQ-C-006 |
| Scenario                  | Contract  | Each item of a basic task list is a Scenario (UD-CON-005) with an `N-xx-yy` ID                                                                                                                                    |
| Detailed task list        | Contract  | `<slug>-<adjective>-<hash>.tasklist.md` (UD-ART-003) in the temporary area of the module. It is git-ignored and its name holds no task or list ID. R-019 defines the parts                                        |
| Item Scope                | Contract  | The Scope of each task list item is the module name, never `-`. The checklist (UD-ART-004) is written under the temporary area of that module                                                                     |
| Questions                 | Contract  | Decomposition may return questions instead of tasks                                                                                                                                                               |
| Preservation of old lists | Guarantee | Task lists already under `<temp_dir>/tasklist/` are not migrated, moved, or modified                                                                                                                              |
| No overwrite              | Guarantee | Creating a detailed task list never replaces an existing file                                                                                                                                                     |
| Gap tolerance             | Guarantee | A failure after ID assignment may leave a number gap. The skipped number is not assigned again                                                                                                                    |
| Scripted changes          | Guarantee | Every change to a file or record is made by a function or script. The same input gives the same result                                                                                                            |

<!-- impl-note: the bdd-coder skill runs module-builder, then tasklist-builder (decompose),
id-manager (assign), and tasklist-builder (write).
id-manager takes numbers through get_reserved_id <ns>/<module> <kind>
(kind: task-file | task-id | n-id; exit 0/1/2), exposed by the wrapper get-reserved-id.sh.
-->

<!-- impl-note: the scripts are write-tasks.sh, create-tasklist.sh, create-checklist.sh,
mark-done.sh, and check-resume.sh. -->

<!-- impl-note: write-tasks.sh <ns>/<module> reads stdin with one `=== <file name>` section per file (DR-67). -->

---

## 4. Decision Rules

Evaluation MUST follow the order within each table.

### 4.1 Recording a request

| Rule ID | Step | Class    | Condition                                                                                                                                          | Outcome                                                                                                                                                                                                                |
| ------- | ---: | -------- | -------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-001   |    1 | Contract | Decomposition returns questions                                                                                                                    | The questions go to the user, and decomposition runs again with the answers. No ID is assigned and nothing is written before that. When they cannot be asked, the path outputs the questions and ends without an error |
| R-002   |    2 | Contract | Decomposition yields no basic requirement task                                                                                                     | No ID is assigned and nothing is written. The user is told that nothing was recorded, and the path ends without an error                                                                                               |
| R-003   |    3 | Contract | Decomposition yields basic requirement tasks                                                                                                       | Every ID of the request is assigned before the task file or any basic task list is written                                                                                                                             |
| R-021   |    4 | Contract | Issuing a number fails during ID assignment                                                                                                        | The path stops before writing any record and reports the failure. Numbers already taken stay as gaps                                                                                                                   |
| R-004   |    5 | Contract | IDs are assigned                                                                                                                                   | All basic requirement tasks (UD-CON-004) of the request are recorded in one new task file                                                                                                                              |
| R-024   |    6 | Contract | The task file of a request is written                                                                                                              | Its frontmatter has `source: natural-language`. Its slug summarizes the request in the form of REQ-C-006                                                                                                               |
| R-005   |    7 | Contract | A basic requirement task is recorded in the task file                                                                                              | One or more basic task lists are created for it, and each names it in `parent`                                                                                                                                         |
| R-006   |    8 | Contract | An item is written to a task list                                                                                                                  | Its Scope is the module name                                                                                                                                                                                           |
| R-007   |    9 | Contract | The task file and the basic task lists are recorded                                                                                                | The path stops. It writes no specification, makes no checklist (UD-ART-004), and runs no RGR cycle                                                                                                                     |
| R-018   |   10 | Contract | A record write fails                                                                                                                               | The path stops and keeps the records already written. It reports the written files and the unwritten items, and does not report success. The user repairs them by hand                                                 |
| R-027   |   11 | Contract | IDs of a request are assigned (R-003)                                                                                                              | The `task-<xx>` number is taken first, then every `T-xx`, then every `N-xx`                                                                                                                                            |
| R-028   |   12 | Contract | A basic task list is written                                                                                                                       | Its frontmatter has `title`, `module`, and `parent`. Each item is a check box line with ID and title, followed by `Scope`, `Handoff` as a quoted block, and `Depends-on` with `N-xx-yy` IDs or `-`                     |
| R-029   |   13 | Contract | The content of a request fails a check before the first write: a missing or repeated ID, an unknown parent, an existing target file, or no content | MUST fail with status 1 and write nothing. An unknown module or a failed write gives status 2                                                                                                                          |
| R-030   |   14 | Contract | A record file name is ignored by the ignore rules, or no slug character remains                                                                    | MUST fail with status 1 and write nothing. The caller gives another name, and the frontmatter `summary` keeps the lost meaning. A first word over 40 characters is cut at 40                                           |

### 4.2 Creating a detailed task list

| Rule ID | Step | Class     | Condition                                                                                                   | Outcome                                                                                                                                                                                       |
| ------- | ---: | --------- | ----------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-008   |    1 | Contract  | The run resumes an interrupted session (`--resume`)                                                         | The detailed task list (UD-ART-003) recorded for that session is used. No new list is made                                                                                                    |
| R-025   |    2 | Contract  | A `--resume` run is about to implement                                                                      | MUST check the parent task first. When it is superseded, stop and implement nothing                                                                                                           |
| R-026   |    3 | Contract  | A `--resume` run finds `tasks.md`, or the task file named by the recorded list is missing                   | MUST stop with an error and change nothing                                                                                                                                                    |
| R-009   |    4 | Contract  | A new run specifies a basic requirement task (UD-CON-004) or a basic task list (UD-ART-002)                 | A new detailed task list is created in the temporary area of the module that holds the specified item. Each item's Scope is that module name                                                  |
| R-010   |    5 | Contract  | An earlier detailed task list exists for the same specified item or Scenario (UD-CON-005) IDs               | The earlier detailed task list is neither reused nor updated                                                                                                                                  |
| R-011   |    6 | Contract  | The basic task list records some Scenarios as finished                                                      | The new run takes their finished state from the basic task list, not from an earlier detailed task list. A run of a basic requirement task or a basic task list does not implement them again |
| R-012   |    7 | Contract  | A new run makes a checklist (UD-ART-004)                                                                    | The checklist is built anew from the new detailed task list, under the temporary area of the module. An earlier checklist is not reused                                                       |
| R-013   |    8 | Contract  | Every Case in the checklist (UD-ART-004) for a Scenario (UD-CON-005) reports `DONE` or `DONE_WITH_CONCERNS` | It is marked finished in its basic task list                                                                                                                                                  |
| R-014   |    9 | Contract  | The specified item is a basic requirement task (UD-CON-004)                                                 | The run covers every basic task list that names it in `parent`. A task of a `source: deckrd` file without a list keeps its progress in its task file                                          |
| R-022   |   10 | Contract  | Every specified Scenario is already finished, and the run does not name one Scenario                        | Report that the work is complete and end without an error. No detailed task list is made                                                                                                      |
| R-023   |   11 | Contract  | A task of a task file with `source: natural-language` (request task file) has no basic task list            | MUST stop with an error that names the task. Nothing is implemented                                                                                                                           |
| R-015   |   12 | Contract  | A new run names one Scenario                                                                                | The detailed task list covers that Scenario only, even when it is finished                                                                                                                    |
| R-016   |   13 | Contract  | A `--resume` run cannot find the recorded detailed task list                                                | The run stops with an error that names the file. No replacement is made                                                                                                                       |
| R-017   |   14 | Guarantee | The status of a session that records a detailed task list is not `done`                                     | That list is not deleted automatically                                                                                                                                                        |
| R-019   |   15 | Contract  | A detailed task list is named                                                                               | The slug is a summary in the form of REQ-C-006. The adjective comes from `adjective_random`, and the hash is 4 hexadecimal characters of SHA-256, both from `naming.lib.sh`                   |
| R-020   |   16 | Guarantee | Detailed task lists exist after their runs                                                                  | They are not deleted automatically                                                                                                                                                            |
| R-031   |   17 | Contract  | One invocation resolves several items                                                                       | One detailed task list holds them all in order. A range or wildcard skips finished items, and one named item is kept even when finished                                                       |
| R-032   |   18 | Contract  | Some Cases of a target are finished                                                                         | Its Task Summary status is `in progress`                                                                                                                                                      |
| R-033   |   19 | Contract  | A run resumes                                                                                               | Every file in the `Task file` fields of the detailed task list is checked                                                                                                                     |
| R-034   |   20 | Contract  | A detailed task list is created, or the run is done                                                         | Creation replaces `bdd_coder` with the list path and status `in-progress`, other fields null. Completion of the run sets `done`. With no session record, both warn and continue               |
| R-035   |   21 | Contract  | An item is written to a detailed task list                                                                  | It keeps the existing item fields. `Target` holds the parent `T-xx`, `Record` the basic task list path or `-`, and `Task file` the file that holds the parent                                 |
| R-036   |   22 | Contract  | Completion or checklist creation names a missing file or an ID the file does not hold                       | MUST fail with status 2 for a missing file and 1 for an unknown ID. No file is changed or created                                                                                             |
| R-037   |   23 | Contract  | A Scenario or checklist fails in bdd-coder                                                                  | It stays in the progress record. It is not retried automatically, and `--resume` restarts it                                                                                                  |

---

## 5. Edge Cases

| Input                                                          | Class     | Classification                                           | REQ                  | Rationale                                          |
| -------------------------------------------------------------- | --------- | -------------------------------------------------------- | -------------------- | -------------------------------------------------- |
| The request needs several basic requirement tasks (UD-CON-004) | Contract  | One task file (UD-ART-001) holds all of them             | REQ-F-006            | The unit of a task file is the request             |
| The target module already holds task files                     | Contract  | A new task file is added, and earlier ones are unchanged | REQ-F-006            | Each request keeps its own record                  |
| The target is the active module (UD-CON-003)                   | Contract  | The same record scheme applies                           | REQ-F-006, REQ-F-009 | DR-02                                              |
| The specified item is in a module that is not active           | Contract  | The detailed task list (UD-ART-003) goes to that module  | REQ-F-012            | The holder of the target decides the location      |
| The same Scenario (UD-CON-005) IDs are run again               | Contract  | A new detailed task list is created                      | REQ-F-012            | No reuse between runs                              |
| An interrupted run is started again without `--resume`         | Contract  | It is a new run, with a new detailed task list           | REQ-F-012            | A half-done implementation is not carried over     |
| Lists already exist under `<temp_dir>/tasklist/`               | Guarantee | They stay unchanged                                      | REQ-F-010            | Existing lists are out of scope                    |
| Recording fails after IDs are assigned                         | Guarantee | A number gap may remain                                  | REQ-F-007            | A gap is harmless, but a reused ID changes meaning |
| A write fails after some records are written                   | Contract  | They are kept and reported                               | REQ-F-006            | The user sees the exact state                      |
| `--resume` with the recorded list removed                      | Contract  | Error; no new list                                       | REQ-F-012            | A resumed run is not a new run                     |
| Every Scenario of the specified list is finished               | Contract  | Reported as complete; no list                            | REQ-F-012            | There is nothing to implement                      |
| A request task without a basic task list                       | Contract  | Error                                                    | REQ-F-012            | It shows a partial record                          |
| `--resume` whose parent task is superseded                     | Contract  | Error; nothing is implemented                            | REQ-F-012            | A resumed run skips ID resolution                  |
| `--resume` whose task file was renamed                         | Contract  | Error; nothing is implemented                            | REQ-F-012            | The progress would be lost                         |

---

## 6. Requirements Traceability

| Requirement ID         | Spec Rule                                                | Notes                                                                 |
| ---------------------- | -------------------------------------------------------- | --------------------------------------------------------------------- |
| REQ-F-006              | R-004, R-018, R-021, R-024                               | One task file per request                                             |
| REQ-F-007              | R-001, R-002, R-003                                      | Order of steps after module setup                                     |
| REQ-F-009              | R-005                                                    | Parent relation of basic task lists                                   |
| REQ-F-010              | Section 3.2, Edge Cases                                  | Preservation guarantee                                                |
| REQ-F-011              | R-007                                                    | Stop boundary                                                         |
| REQ-F-012              | R-008 to R-017, R-019, R-020, R-022, R-023, R-025, R-026 | R-011 and R-013 to R-015: DR-19. R-012: DR-27. R-016 and R-017: DR-20 |
| REQ-F-029              | R-006, R-009, R-012                                      | Scope and checklist location                                          |
| REQ-F-001              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-002              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-003              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-004              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-005              | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-F-008              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-013              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-014              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-015              | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-F-016              | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-F-017              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-018              | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-F-019              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-020              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-021              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-022              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-023              | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-F-024              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-025              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-026              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-027              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-028              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-033              | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-F-034              | —                                                        | Covered in: `specifications-module.md`                                |
| REQ-F-035              | —                                                        | Covered in: `specifications-resolution.md`                            |
| REQ-F-036              | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-F-037 to REQ-F-039 | —                                                        | Covered in: `specifications-numbering.md`                             |
| REQ-NF-004             | Section 3.2                                              | Scripted changes                                                      |
| REQ-C-006              | R-019, R-024                                             | Slug form                                                             |

---

## 7. Open Questions

None.

---

## 8. Change History

| Date       | Version | Description                                                        |
| ---------- | ------- | ------------------------------------------------------------------ |
| 2026-12-17 | 1.0.0   | Initial specification                                              |
| 2026-12-17 | 2.0.0   | Apply DR-19 to DR-21 and DR-27                                     |
| 2026-12-17 | 3.0.0   | Apply DR-31, 32, 34, 35, and 37                                    |
| 2026-12-17 | 4.0.0   | Apply DR-40 and DR-41; add the numbering failure rule              |
| 2026-12-17 | 4.1.0   | Apply DR-43 and DR-44                                              |
| 2026-12-17 | 4.2.0   | Apply DR-49                                                        |
| 2026-12-17 | 4.3.0   | Follow requirements 6.0.0 and the decision records up to DR-54     |
| 2026-12-17 | 4.3.1   | Apply the fix review findings                                      |
| 2026-12-17 | 4.3.2   | Cite requirements 6.1.0                                            |
| 2026-12-17 | 4.4.0   | Apply DR-57                                                        |
| 2026-12-17 | 4.4.1   | Cite requirements 7.0.0                                            |
| 2026-12-17 | 4.5.0   | Name the scripts (DR-60); add R-027 to R-037 (DR-61, DR-63, DR-64) |
| 2026-12-18 | 4.5.1   | Cite requirements 7.1.0                                            |
