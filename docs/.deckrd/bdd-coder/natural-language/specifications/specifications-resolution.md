---
title: "Design Specification: Task ID Resolution and Duplicate Numbers"
based-on: requirements.md v7.1.0
dictionary: universal-dictionary.md v1.1.0
status: Draft
version: 4.2.1
created: "2026-12-17"
---

> Part of split specification. See `specifications-index.md` for full scope.

## 1. Overview

### 1.1 Purpose

This specification defines how bdd-coder finds the work that a task ID names.
Each module holds its own numbering.
It also defines how duplicate file numbers and duplicate IDs are detected and repaired.
Last, it defines how a task added for a gap is numbered.

### 1.2 Scope

It covers REQ-F-013, 014, 017, 024 to 028 and 035.

This specification defines **behavioral rules** and **classification semantics**.
Its subject is task ID resolution and duplicate numbers.

It covers:

- Selection of the module to search
- Resolution of `T-xx`, `N-xx`, and `N-xx-yy` IDs
- Detection of duplicate file numbers, and renumbering on user instruction
- Numbering of a task added for a gap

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

| UD-ID      | Term                    |
| ---------- | ----------------------- |
| UD-CON-002 | Natural-language module |
| UD-CON-003 | Active module           |
| UD-CON-004 | Basic requirement task  |
| UD-CON-005 | Scenario                |
| UD-ART-001 | Task file               |
| UD-ART-002 | Basic task list         |
| UD-ART-003 | Detailed task list      |
| UD-ART-005 | Index file              |
| UD-ST-001  | Superseded              |
| UD-CON-006 | Target                  |
| UD-CON-008 | Gap                     |

---

## 2. Design Principles

### 2.1 Classification Philosophy

- An ID is meaningful only within one module. The module is settled before the ID is searched.
- An ambiguous ID is never resolved by choosing. It is reported to the user.
- A number that has been used keeps its history. Repair assigns new numbers and leaves number gaps.

### 2.2 Design Assumptions

- Numbers are assigned per module, so the same ID can exist in two modules.
- Branches that number in parallel can produce the same number without a merge conflict.
- The behavior of an index file (UD-ART-005) is defined in `specifications-numbering.md`.
- The record of the active module (UD-CON-003) is available to ID resolution.

### 2.3 External Design Summary

> **Source**: External design dialogue (Phase E) and confirmed design direction (Phase D).
> Neither is recorded as a document.

#### Feature Decomposition

| Unit             | Responsibility                                                         | REQ Coverage                               |
| ---------------- | ---------------------------------------------------------------------- | ------------------------------------------ |
| Module Selection | Settle the one module to search                                        | REQ-F-013, REQ-F-014, REQ-F-028            |
| ID Resolution    | Find the single item that an ID names                                  | REQ-F-013, REQ-F-017, REQ-F-025, REQ-F-035 |
| Duplicate Check  | Report duplicate file numbers at the quality gate                      | REQ-F-024                                  |
| Renumbering      | Give duplicate files new numbers on user instruction                   | REQ-F-026                                  |
| Gap Addition     | Number and place a basic requirement task (UD-CON-004) added for a gap | REQ-F-027                                  |

#### Unit Interaction Map

```text
+------------------+     +------------------+
| Module Selection | --> |  ID Resolution   |
+------------------+     +------------------+

+------------------+     +------------------+
| Duplicate Check  | --> |   Renumbering    |
+------------------+     +------------------+
                                  |
                                  v
                         +------------------+
                         |   Index files    |
                         +------------------+
                                  ^
                                  |
                         +------------------+
                         |   Gap Addition   |
                         +------------------+
```

The user's instruction stands between Duplicate Check and Renumbering. Renumbering does not start by itself.

#### Data Flow Diagram

```text
[ID + optional module] --> [Select Module] --> [Search by ID Kind] --> [Single Item]
                                 |                      |
                                 v                      v
                           [Module Error]     [No Match / Duplicate /
                                               Superseded Error]
```

### 2.4 Non-Goals

> **Derivation**: All items come from REQUIREMENTS "Out of Scope".

- Spec writing ← REQ: Out of Scope #1
- Implementation (RGR) ← REQ: Out of Scope #2
- Existing lists under `<temp_dir>/tasklist/` ← REQ: Out of Scope #3

### 2.5 Behavioral Design Decisions

| ID    | Decision                                                                                   | Rationale                                    | Affected Rules | Status                                  |
| ----- | ------------------------------------------------------------------------------------------ | -------------------------------------------- | -------------- | --------------------------------------- |
| DD-01 | An ID is searched in the active module (UD-CON-003), or in the module given as an argument | The same ID can exist in two modules         | R-001 to R-006 | Promoted → DR-08                        |
| DD-02 | A check reports duplicate file numbers, and a duplicate ID stops ID resolution             | A parallel branch produces no merge conflict | R-010, R-012   | Promoted → DR-11                        |
| DD-03 | `T-xx` IDs are numbered across all task files (UD-ART-001) of a module                     | The user gives only the ID, not the file     | R-007, R-019   | Promoted → DR-09 (partially superseded) |

**Status Values:**

- `Active` — Currently in effect within this specification
- `Promoted → DR-xx` — Elevated to formal Decision Record (see Section 2.6)

### 2.6 Related Decision Records

> **Reference**: Formal DRs affecting this specification.
> `decision-records.md` is authoritative.

| DR-ID | Title                                                                                                  | Phase          | Impact on This Spec                                                                             |
| ----- | ------------------------------------------------------------------------------------------------------ | -------------- | ----------------------------------------------------------------------------------------------- |
| DR-04 | Git-tracked index files for numbering                                                                  | req            | Numbers are per module; renumbering and gap addition take numbers from index files (UD-ART-005) |
| DR-06 | Track basic task lists in tasks/                                                                       | req            | An `N-xx` ID names a basic task list (UD-ART-002) with a parent                                 |
| DR-08 | Resolve IDs in the active module or the module argument                                                | req            | Defines module selection                                                                        |
| DR-09 | Support several task files per module with continuing T-xx numbers (partially superseded)              | req            | `T-xx` search spans all task files; governs gap addition and superseded tasks                   |
| DR-11 | Detect duplicate numbers by a check and at ID resolution                                               | req            | Defines the duplicate check, the resolution error, and renumbering                              |
| DR-12 | Name detailed task lists `<slug>-<adjective>-<hash>` and make a new one on every run                   | req            | A detailed task list (UD-ART-003) is never a target of ID resolution                            |
| DR-22 | Stop ID resolution when no module can be selected                                                      | review-harden  | No active module                                                                                |
| DR-23 | Repair every duplicate ID by user-directed renumbering without guessing parents (partially superseded) | review-harden  | Renumbering preconditions and parents                                                           |
| DR-24 | Add no gap task unless its Target is in exactly one task file                                          | review-harden  | Gap addition                                                                                    |
| DR-25 | Run work only under exactly one parent task that is not superseded                                     | review-harden  | Parent check                                                                                    |
| DR-28 | Keep the existing N- and T- input forms within one module                                              | review-harden  | Input forms                                                                                     |
| DR-29 | Store every task in task-<xx> files and drop tasks.md                                                  | review-harden  | One task file form (partially superseded)                                                       |
| DR-30 | Accept only the existing range forms and renumber only reported files                                  | review-harden  | Range forms and unreported files                                                                |
| DR-39 | Renumber only the later duplicates inside a task file                                                  | review-explore | Renumbering inside one file                                                                     |
| DR-46 | Change files with scripts that can be tested                                                           | review-harden  | Renumbering and gap addition by scripts                                                         |
| DR-50 | Put the superseded marker directly under the task heading                                              | review-harden  | Where the superseded marker is read                                                             |
| DR-64 | Fix the interfaces of resolution and detailed task list scripts                                        | review-harden  | Script statuses and forms                                                                       |
| DR-65 | Fix the outcomes of duplicate check, renumbering, and gap addition                                     | review-harden  | Duplicate check, renumbering, and gap addition                                                  |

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

| Item                 | Class    | Description                                                                                                                               |
| -------------------- | -------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| Invocation form      | Contract | `/bdd-coder [<module>] <ID>`. The module argument is optional                                                                             |
| `T-xx` ID            | Contract | Names a basic requirement task (UD-CON-004)                                                                                               |
| `T-xx-yy` ID         | Contract | Names an item of a task in a task file, such as `T01-02` or `T-01-02`                                                                     |
| `N-xx` ID            | Contract | Names a basic task list (UD-ART-002)                                                                                                      |
| `N-xx-yy` ID         | Contract | Names a Scenario (UD-CON-005) inside a basic task list                                                                                    |
| Existing input forms | Contract | `T01-02`, `T01-01..03`, `T01-*`, `N-007-01..03`, and `N-007-*` are accepted                                                               |
| Module argument      | Contract | `<namespace>/<module>` or a bare `<module>`, the same forms that `/deckrd module` accepts                                                 |
| Renumber instruction | Contract | The user's instruction naming which duplicate files to renumber                                                                           |
| Gap                  | Contract | A missing item reported during checklist building, with a Target. R-027 covers a Target that is not in exactly one task file (UD-ART-001) |

<!-- impl-note: find-task.sh <ID> [<module>] replaces find-n-tasklist.sh.
It finds T and N IDs among the tracked task records of the module.
-->

### 3.2 Output Semantics

| Item                   | Class     | Description                                                                                                                                         |
| ---------------------- | --------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| Resolved item          | Contract  | For each ID, exactly one basic requirement task (UD-CON-004), `T-xx-yy` item of a task file, basic task list (UD-ART-002), or Scenario (UD-CON-005) |
| Unknown module error   | Contract  | States that the module does not exist                                                                                                               |
| Ambiguous module error | Contract  | Lists every candidate module                                                                                                                        |
| No match error         | Contract  | States that the ID is not found in the searched module                                                                                              |
| Duplicate ID error     | Contract  | Lists every match of the ID                                                                                                                         |
| Superseded error       | Contract  | States that the task is superseded (UD-ST-001). The task is not run                                                                                 |
| Duplicate check report | Contract  | Reports each duplicate file number with all files that carry it, and fails the quality gate                                                         |
| Renumbering result     | Contract  | Renamed files with new numbers, renumbered tasks, and updated parent references                                                                     |
| Gap task               | Contract  | A new `T-xx` task appended to the task file (UD-ART-001) that holds the Target of the gap                                                           |
| No side effect         | Guarantee | Resolution and the duplicate check create and change nothing                                                                                        |
| No number reuse        | Guarantee | A number released by renumbering is never assigned again                                                                                            |
| Scripted changes       | Guarantee | Every change to a file or record is made by a function or script. The same input gives the same result                                              |

<!-- impl-note: the duplicate check has the CLI entry check-dup-ids.sh and runs in the bdd-coder quality gate only. -->

<!-- impl-note: renumbering is renumber-ids.sh, and gap addition is append-gap-task.sh. -->

<!-- impl-note: scripts exit 0 on success, 1 when the input or a record rule rejects the call, and 2 when a module or file
cannot be read or written. A leftover tasks.md gives 1 and an unknown module 2.
find-task.sh <ID> [<module>] prints `TASK: <ID> | <ns>/<module> | <path>` per item.
create-tasklist.sh <ID> <ns>/<module> <summary> prints `TASKLIST: <path>`, or `STATUS: complete`.
create-checklist.sh <tasklist> <ID> reads content from stdin and prints `CHECKLIST: <path>`.
mark-done.sh <record> <Scenario ID> [--run-done] reads `<Case ID> <status>` lines.
check-resume.sh prints `TASKLIST:` and `CHECKLIST:` lines, or `STATUS: nothing`.
renumber-ids.sh <ns>/<module> <file>... reads the FOLLOW lines from stdin. -->

<!-- impl-note: append-gap-task.sh <ns>/<module> reads the GAPS: lines from stdin (DR-67). -->

---

## 4. Decision Rules

Each group below is evaluated in the order shown. No reordering is permitted.

### 4.1 Module Selection and ID Resolution

A rule whose condition does not hold is skipped. An error ends the evaluation.

| Rule ID | Step | Class    | Condition                                                                                                    | Outcome                                                                                                                                 |
| ------- | ---: | -------- | ------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------- |
| R-001   |    1 | Contract | The module argument has the form `<namespace>/<module>`                                                      | Only that module is selected                                                                                                            |
| R-002   |    2 | Contract | The module argument is a bare name                                                                           | The default namespace and the namespace of natural-language modules (UD-CON-002) are both searched for it                               |
| R-003   |    3 | Contract | No module argument is given                                                                                  | Only the active module (UD-CON-003) is selected                                                                                         |
| R-021   |    4 | Contract | No module argument is given, and the active module is either not recorded or does not exist                  | Not recorded: error that asks for a module argument. Does not exist: unknown module error                                               |
| R-004   |    5 | Contract | `<namespace>/<module>` does not exist, or a bare name exists in neither searched namespace                   | Unknown module error. No module is created                                                                                              |
| R-005   |    6 | Contract | A bare name exists in both searched namespaces                                                               | Ambiguous module error listing both. No ID is searched                                                                                  |
| R-006   |    7 | Contract | One module is selected                                                                                       | No other module is searched for the ID                                                                                                  |
| R-022   |    8 | Contract | The input is `T01-02`, `T01-01..03`, `T01-*`, `N-007-01..03`, or `N-007-*`                                   | Each ID it names follows R-007 to R-012, R-023, and the module selected above. Task lists under `<temp_dir>/tasklist/` are not searched |
| R-007   |    9 | Contract | The ID is `T-xx` or `T-xx-yy`                                                                                | All task files (UD-ART-001) of the selected module are searched                                                                         |
| R-008   |   10 | Contract | The ID is `N-xx` or `N-xx-yy`                                                                                | Only the basic task lists (UD-ART-002) of the selected module are searched                                                              |
| R-009   |   11 | Contract | There is no match                                                                                            | No match error                                                                                                                          |
| R-010   |   12 | Contract | There are two or more matches                                                                                | Duplicate ID error listing every match. None is picked and nothing is implemented                                                       |
| R-023   |   13 | Contract | The `parent` of the matched basic task list or Scenario does not identify exactly one basic requirement task | A duplicated parent gives the duplicate ID error. A missing parent gives a no match error that names it                                 |
| R-011   |   14 | Contract | The single match is a superseded (UD-ST-001) basic requirement task (UD-CON-004), or belongs to one          | Superseded error                                                                                                                        |
| R-012   |   15 | Contract | There is a single match and R-011 does not apply                                                             | The match is the resolved item                                                                                                          |
| R-029   |   16 | Contract | Any ID of a range or wildcard ends in an error, or the input matches nothing                                 | The error is reported, and nothing of the input is run                                                                                  |

A detailed task list (UD-ART-003) is never searched.

### 4.2 Duplicate Check

| Rule ID | Step | Class     | Condition                                                                                                                      | Outcome                                                                                                      |
| ------- | ---: | --------- | ------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------ |
| R-013   |    1 | Contract  | The quality gate runs                                                                                                          | Every module is examined, each one separately                                                                |
| R-014   |    2 | Contract  | Two or more task files (UD-ART-001), or basic task lists (UD-ART-002), of one module carry the same number in their file names | The duplicate is reported and the check fails                                                                |
| R-015   |    3 | Guarantee | A number is judged for duplication                                                                                             | Only file names are read, not the `T-xx` numbers inside files                                                |
| R-032   |    4 | Contract  | The duplicate check ends                                                                                                       | Status 0 with no duplicate or no module, 1 for a duplicate or a leftover `tasks.md`, and 2 on a read failure |

### 4.3 Renumbering

| Rule ID | Step | Class    | Condition                                                                                         | Outcome                                                                                                                                                                                           |
| ------- | ---: | -------- | ------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-028   |    1 | Contract | The instruction names a file that has no reported duplicate                                       | No file changes and no number is taken                                                                                                                                                            |
| R-025   |    2 | Contract | The old `T-xx` is duplicated and basic task lists name it as their parent basic requirement task  | The user is asked which lists follow the renumbered basic requirement task. No file changes before the answer, or when the question cannot be asked                                               |
| R-016   |    3 | Contract | The user names a file with a duplicate file number, or with a `T-xx` that another file also holds | Only that file takes a new number from its index file (UD-ART-005). The old number stays a number gap                                                                                             |
| R-017   |    4 | Contract | A renumbered file is a task file (UD-ART-001)                                                     | Each of its `T-xx` tasks takes its own new number from the `T-xx` index file                                                                                                                      |
| R-018   |    5 | Contract | The old `T-xx` identified exactly one basic requirement task                                      | Every parent reference that names it is updated to the new number                                                                                                                                 |
| R-024   |    6 | Contract | A basic task list (UD-ART-002) is renumbered                                                      | The `N-xx` part of its Scenario IDs changes to the new list number                                                                                                                                |
| R-030   |    7 | Contract | The named task file holds the same `T-xx` twice, and its file number is not duplicated            | Only the second and later tasks take new numbers, and the IDs under them follow. The file name does not change                                                                                    |
| R-031   |    8 | Contract | The user has answered which lists follow the renumbered task                                      | The parent of those lists changes to the new number. Other lists keep theirs                                                                                                                      |
| R-033   |    9 | Contract | Renumbering reads which lists follow a task                                                       | A line `FOLLOW: T-01 N-001 N-002` names them, and `FOLLOW: T-01 -` means none. A missing needed line gives `ASK: T-01 N-001 N-002`                                                                |
| R-034   |   10 | Contract | A renumbering or gap request is rejected                                                          | MUST fail with status 1 and change nothing                                                                                                                                                        |
| R-035   |   11 | Contract | Renumbering needs several numbers                                                                 | Every number is taken before a file changes. When one fails, status 2 and no file changes. Taken numbers stay as gaps                                                                             |
| R-036   |   12 | Contract | The named file has a duplicate file number and holds the same `T-xx` twice                        | The file is renamed and every task takes its own number. The user is asked which lists follow the later task, and the others follow the first                                                     |
| R-037   |   13 | Contract | A file is renumbered                                                                              | A renamed file gets the new IDs in its Task Summary rows and `Origin:` lines. When the name stays, only the later task and its row change. The n-th row of an ID belongs to the n-th task with it |
| R-038   |   14 | Contract | Renumbering renames a file                                                                        | `documents.tasks` takes the new name. The `bdd_coder` record stays, with a warning when it is unfinished and uses a renamed file or renumbered ID                                                 |

### 4.4 Gap Addition

| Rule ID | Step | Class    | Condition                                                                         | Outcome                                                                                                                                                                                                        |
| ------- | ---: | -------- | --------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-027   |    1 | Contract | The Target of the gap is not in exactly one task file (UD-ART-001)                | The matching files, or none, are reported. No task is added and no number is taken                                                                                                                             |
| R-019   |    2 | Contract | A basic requirement task (UD-CON-004) is added for a gap                          | It takes its number from the `T-xx` index file (UD-ART-005), which advances                                                                                                                                    |
| R-020   |    3 | Contract | The number is assigned                                                            | The task is appended to the task file (UD-ART-001) that holds the Target of the gap                                                                                                                            |
| R-039   |    4 | Contract | A gap matches an existing Case in origin ID, category, input, and expected result | It reports `STATUS: reused`, succeeds with status 0, and takes no number                                                                                                                                       |
| R-040   |    5 | Contract | The Target of a gap is determined                                                 | It is the first `Target:` value under the origin task, else the heading name. A task file matches on the exact name, with surrounding spaces and backticks removed. Case matters. Superseded tasks are ignored |
| R-041   |    6 | Contract | One gap line is invalid, unmatched, or ambiguous                                  | The whole call fails with status 1 and adds nothing. Lines with an `N-` origin are skipped and the others are added                                                                                            |
| R-042   |    7 | Contract | Gap tasks are added                                                               | Each destination file gets one new task in the block format and summary row of the id-manager role                                                                                                             |

---

## 5. Edge Cases

| Input                                                                                    | Class     | Classification                                               | REQ                  | Rationale                                            |
| ---------------------------------------------------------------------------------------- | --------- | ------------------------------------------------------------ | -------------------- | ---------------------------------------------------- |
| The same `N-xx` exists in the active module (UD-CON-003) and another module; no argument | Contract  | The item of the active module is resolved                    | REQ-F-013            | Numbers are per module                               |
| The ID exists only in a module that is not active; no argument                           | Contract  | No match error                                               | REQ-F-013            | Other modules are not searched                       |
| The argument names an unknown module                                                     | Contract  | Unknown module error; nothing is created                     | REQ-F-014            | Resolution never creates a module                    |
| A bare name exists only as a natural-language module (UD-CON-002)                        | Contract  | That module is selected                                      | REQ-F-028            | A default-namespace-only lookup would never reach it |
| A bare name exists in both searched namespaces                                           | Contract  | Ambiguous module error                                       | REQ-F-028            | `<namespace>/<module>` names one exactly             |
| A `T-xx` ID recorded in the second or a later task file (UD-ART-001)                     | Contract  | Resolved from that file                                      | REQ-F-017            | The user does not give the file name                 |
| Two files share a basic task list (UD-ART-002) number                                    | Contract  | Duplicate ID error listing both                              | REQ-F-025            | The check may have been missed                       |
| The same `T-xx` in two task files whose file numbers differ                              | Contract  | Passes the duplicate check; duplicate ID error at resolution | REQ-F-024, REQ-F-025 | The check reads only file names                      |
| The same `T-xx` twice in one task file                                                   | Contract  | Duplicate ID error; renumbering repairs the later task       | REQ-F-026            | Valid references stay valid                          |
| Two matching tasks, one of them superseded (UD-ST-001)                                   | Contract  | Duplicate ID error                                           | REQ-F-025            | No match is picked among several                     |
| An `N-xx` or `N-xx-yy` ID whose parent basic requirement task is superseded (UD-ST-001)  | Contract  | Superseded error; nothing is implemented                     | DR-25                | Superseded work is not implemented                   |
| A task file and a basic task list with the same numeric value                            | Contract  | Not a duplicate                                              | REQ-F-024            | The two kinds are numbered separately                |
| The same file number in two different modules                                            | Contract  | Not a duplicate                                              | REQ-F-024            | Numbering is per module                              |
| A module with no tracked task records, during the check                                  | Contract  | Skipped                                                      | REQ-F-024            | There is nothing to compare                          |
| A renumbered basic task list contains Scenarios (UD-CON-005)                             | Contract  | Their `N-xx-yy` IDs follow the new list number               | REQ-F-026            | A Scenario ID stands under the ID of its list        |
| Tests or commits that cite a renumbered ID                                               | Guarantee | Not rewritten by renumbering                                 | REQ-F-026            | The user chooses which files to renumber             |
| A number wider than the standard width                                                   | Guarantee | All digits are kept in the ID                                | REQ-C-005            | Truncation would change the identity                 |

---

## 6. Requirements Traceability

| Requirement ID                         | Spec Rule                                         | Notes                                                            |
| -------------------------------------- | ------------------------------------------------- | ---------------------------------------------------------------- |
| REQ-F-013                              | R-003, R-006, R-021                               | Default module                                                   |
| REQ-F-014                              | R-001, R-004, R-006                               | Module argument                                                  |
| REQ-F-017                              | R-007                                             | Search across task files                                         |
| REQ-F-024                              | R-013 to R-015                                    | Duplicate check                                                  |
| REQ-F-025                              | R-010                                             | Duplicate ID at resolution                                       |
| REQ-F-026                              | R-016 to R-018, R-024, R-025, R-028, R-030, R-031 | Renumbering                                                      |
| REQ-F-027                              | R-019, R-020, R-027                               | Gap addition                                                     |
| REQ-F-028                              | R-002, R-005                                      | Bare module name                                                 |
| REQ-F-035                              | R-022, R-029                                      | Existing input forms                                             |
| REQ-C-005                              | —                                                 | Covered in: `specifications-numbering.md` (R-008); see Section 5 |
| REQ-F-036                              | —                                                 | Covered in: `specifications-numbering.md`                        |
| REQ-F-005, 015, 016, 018, 023, 033     | —                                                 | Covered in: `specifications-numbering.md`                        |
| REQ-F-001 to 004, 008, 019 to 022, 034 | —                                                 | Covered in: `specifications-module.md`                           |
| REQ-F-006, 007, 009 to 012, 029        | —                                                 | Covered in: `specifications-recording.md`                        |
| REQ-F-037 to REQ-F-039                 | —                                                 | Covered in: `specifications-numbering.md`                        |
| REQ-NF-004                             | Section 3.2                                       | Scripted changes                                                 |

Some rules also derive from the confirmed design and the external interface decisions.
They are R-008 and R-009, R-011 and R-012, and R-023.
DR-25 is the source of R-011 and R-023.

---

## 7. Open Questions

None.

---

## 8. Change History

| Date       | Version | Description                                                     |
| ---------- | ------- | --------------------------------------------------------------- |
| 2026-12-17 | 1.0.0   | Initial specification                                           |
| 2026-12-17 | 2.0.0   | Apply DR-22 to DR-25 and DR-28                                  |
| 2026-12-17 | 3.0.0   | Apply DR-29 and DR-30                                           |
| 2026-12-17 | 4.0.0   | Apply DR-39; add T-xx-yy IDs, range failure, and parent updates |
| 2026-12-17 | 4.1.0   | Follow requirements 6.0.0 and the decision records up to DR-54  |
| 2026-12-17 | 4.1.1   | Apply the fix review findings                                   |
| 2026-12-17 | 4.1.2   | Cite requirements 6.1.0                                         |
| 2026-12-17 | 4.1.3   | Cite requirements 6.2.0                                         |
| 2026-12-17 | 4.1.4   | Cite requirements 7.0.0                                         |
| 2026-12-17 | 4.2.0   | Name the scripts (DR-60); add R-032 to R-042 (DR-64, DR-65)     |
| 2026-12-18 | 4.2.1   | Cite requirements 7.1.0                                         |
