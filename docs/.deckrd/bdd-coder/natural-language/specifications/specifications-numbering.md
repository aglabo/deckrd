---
title: "Design Specification: Per-Module ID Numbering and Task Addition"
based-on: requirements.md v8.0.0
dictionary: universal-dictionary.md v1.1.0
status: Draft
version: 5.0.0
created: "2026-12-17"
---

> Part of split specification. See `specifications-index.md` for full scope.

## 1. Overview

### 1.1 Purpose

This specification defines how numbers are assigned per module.
It also defines how tasks are added without changing the meaning of existing IDs.
It covers parts of two child issues, following section 1.3 of `requirements.md`:

- #416 (deckrd plugin):
  - REQ-F-016, 018, 023 and 033
  - REQ-F-036 to 039
  - the module creation part of REQ-F-015
- #417 (bdd-coder plugin): REQ-F-005 and the rest of REQ-F-015

### 1.2 Scope

This specification defines **behavioral rules** and **classification semantics**.
Its subject is per-module ID numbering and task addition.

It covers these requirements:

- REQ-F-005
- REQ-F-015 and REQ-F-016
- REQ-F-018
- REQ-F-023
- REQ-F-033
- REQ-F-036 to REQ-F-039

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
| UD-CON-004 | Basic requirement task   |
| UD-ART-001 | Task file                |
| UD-ART-002 | Basic task list          |
| UD-ART-003 | Detailed task list       |
| UD-ART-004 | Checklist                |
| UD-ART-005 | Index file               |
| UD-ST-001  | Superseded               |

---

## 2. Design Principles

### 2.1 Classification Philosophy

- An ID never changes its meaning. A basic requirement task (UD-CON-004) that is replaced stays on record.
- One numbering behavior serves every kind of ID. The index files (UD-ART-005) are the only source of numbers.
- Numbers belong to a module. Numbering in one module does not affect another.
- A gap in the numbers is acceptable. A repeated number is not.

### 2.2 Design Assumptions

- The module exists before a number is requested.
- Index files (UD-ART-005) are git tracked. The module's temporary area (`temp/`) is git-ignored.
- Exclusivity applies to calls within one working tree.
  Numbering on parallel branches is outside it.
  Duplicate detection is covered in `specifications-resolution.md`.
- Both the deckrd plugin and the bdd-coder plugin offer the same numbering behavior.
  The deckrd plugin is its source of truth.

### 2.3 External Design Summary

> **Source**: External design dialogue (Phase E) and confirmed design direction (Phase D).
> Neither is recorded as a document.

#### Feature Decomposition

| Unit          | Responsibility                                                           | REQ Coverage                               |
| ------------- | ------------------------------------------------------------------------ | ------------------------------------------ |
| Numbering     | Issue the next number of one kind in one module, exclusively             | REQ-F-005, REQ-F-015, REQ-F-018, REQ-F-033 |
| Module setup  | Prepare the index files and temporary area (`temp/`) at module creation  | REQ-F-015                                  |
| Task addition | Continue T-xx numbers across task files and perform forced task addition | REQ-F-016, REQ-F-023, REQ-F-036            |

#### Unit Interaction Map

```text
+----------------+     +----------------+
|  Task addition | --> |   Numbering    |
+----------------+     +----------------+
                             |
                             v
+----------------+     +----------------+
|  Module setup  | --> |  Index files   |
+----------------+     +----------------+
```

#### Data Flow Diagram

```text
[Module, Kind] --> [Validate arguments] --> [Take exclusive access] --> [Read index]
                          |                          |                       |
                          v                          v                       v
                     [Status 1]                 [Status 2]          [Seed if missing]
                                                                             |
                                                                             v
                                                               [Fix if broken; Status 2 on duplicate; else add 1]
                                                                             |
                                                                             v
                                                                      [Padded number]
```

### 2.4 Non-Goals

> **Derivation**: All items come from REQUIREMENTS "Out of Scope".

- Spec writing ← REQ: Out of Scope #1
- Implementation (RGR) ← REQ: Out of Scope #2
- Existing lists under `<temp_dir>/tasklist/` ← REQ: Out of Scope #3

### 2.5 Behavioral Design Decisions

| ID    | Decision                                                                              | Rationale                                                   | Affected Rules             | Status                                  |
| ----- | ------------------------------------------------------------------------------------- | ----------------------------------------------------------- | -------------------------- | --------------------------------------- |
| DD-01 | Keep the next number of each kind in a tracked index file (UD-ART-005) per module     | Numbers are per module and survive a clone or branch switch | R-005, R-006, R-007, R-013 | Promoted → DR-04                        |
| DD-02 | A module holds several task files (UD-ART-001), and T-xx numbers continue across them | A T-xx stays unique in a module without naming a file       | R-009, R-010, R-011, R-012 | Promoted → DR-09 (partially superseded) |
| DD-03 | One numbering behavior serves all kinds, with one command entry point                 | Two sources of numbers can disagree                         | R-001 to R-008             | Promoted → DR-10                        |

> **Note**: These derive from REQUIREMENTS Design Decisions.
> To promote one to a Decision Record, use `/deckrd dr --add`.

**Status Values:**

- `Active` — Currently in effect within this specification
- `Promoted → DR-xx` — Elevated to formal Decision Record (see Section 2.6)

### 2.6 Related Decision Records

> **Reference**: Formal DRs affecting this specification.
> `decision-records.md` is authoritative.

| DR-ID | Title                                                                                     | Phase         | Impact on This Spec                                                     |
| ----- | ----------------------------------------------------------------------------------------- | ------------- | ----------------------------------------------------------------------- |
| DR-04 | Git-tracked index files for numbering                                                     | req           | Defines the three kinds, the stored value, and the ID widths            |
| DR-09 | Support several task files per module with continuing T-xx numbers (partially superseded) | req           | Defines T-xx continuation and forced task addition                      |
| DR-10 | Implement numbering as a library function with a wrapper script                           | req           | Defines the exit statuses and leaves the exclusion method to this phase |
| DR-11 | Detect duplicate numbers by a check and at ID resolution                                  | req           | Numbers left as gaps are never reused                                   |
| DR-13 | Numbering stops with an error instead of guessing or repairing                            | review-harden | Index validity, store failures, and stale index                         |
| DR-14 | Forced task addition is all-or-nothing and ends progress on superseded work               | review-harden | Partial failure and the progress record                                 |
| DR-29 | Store every task in task-<xx> files and drop tasks.md                                     | review-harden | One task file form, and the rename of `tasks.md` (partially superseded) |
| DR-33 | Show the lock file path when exclusive access is not obtained                             | review-harden | Content of the access error                                             |
| DR-42 | Assign numbers only after the generated tasks pass every check                            | review-harden | Order of checks, numbering, and writing                                 |
| DR-43 | Judge a superseded progress record from the task list content                             | review-harden | How the progress record is judged                                       |
| DR-44 | Identify task file kinds and task states from the file content                            | review-harden | Rename of `tasks.md` and the unit of the marker (partially superseded)  |
| DR-46 | Change files with scripts that can be tested                                              | review-harden | Changes are made by scripts                                             |
| DR-47 | Use one task file form in every command that writes tasks                                 | review-harden | Writers of the deckrd task file                                         |
| DR-48 | Rename all modules at once with `update --update`                                         | review-harden | Conditions and scope of the rename                                      |
| DR-50 | Put the superseded marker directly under the task heading                                 | review-harden | Position of the marker                                                  |
| DR-51 | Create index files without issuing a number                                               | review-harden | Index creation at module setup                                          |
| DR-52 | Make no detailed task list in `/deckrd tasks`                                             | review-harden | No detailed task list                                                   |
| DR-53 | Build the deckrd task file slug from the module name                                      | review-harden | Slug of the deckrd task file (partially superseded)                     |
| DR-54 | Warn and keep an unfinished record on rename                                              | review-harden | Warning on rename                                                       |
| DR-55 | Stop `rev --to tasks --force` on an existing task file                                    | review-fix    | `rev` with `--force`                                                    |
| DR-56 | Bound the lock wait at 3 minutes                                                          | review-fix    | Lock wait limit                                                         |
| DR-57 | Use one form for every slug                                                               | review-fix    | Form of every slug                                                      |
| DR-58 | Split the deckrd tasks into several task files                                            | review-harden | Several deckrd task files, and `--force`                                |
| DR-59 | Create the task files on `--force` when none exists                                       | tasks         | `--force` without a task file                                           |
| DR-60 | Name the scripts and share the module functions in a library                              | tasks         | Script and function names                                               |
| DR-61 | Fix the contracts of module setup, request records, and slugs                             | review-harden | Slug failures and ignored names                                         |
| DR-62 | Keep index creation and the module library minimal                                        | review-harden | Index creation, seeding, and the check                                  |
| DR-63 | Fix the outcomes of task generation and rename                                            | review-harden | Generation failure, retry, and rename                                   |
| DR-70 | Allow digits after the first letter of a module name and reject `.`                       | tasks         | Form of the module argument                                             |
| DR-71 | Reject an invalid `DECKRD_LOCK_WAIT` value at startup with status 1                       | tasks         | Lock wait setting and R-001                                             |
| DR-72 | Make numbering index-first and fail on a duplicate ID without changing the index          | tasks         | R-005, R-006, R-014, R-028 and the index failure status                 |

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

| Item                            | Class     | Description                                                                                                                                                                                                                                                                                         |
| ------------------------------- | --------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Module                          | Contract  | A numbering call MUST name an existing module in the `<namespace>/<module>` form. A `\` is read as `/`. Each part satisfies REQ-C-003                                                                                                                                                               |
| Lock wait setting               | Contract  | `DECKRD_LOCK_WAIT` is unset, empty, `0`, or digits that do not start with `0`. A value above 180 counts as 180. Any other value ends the startup of a command with status 1 and an error that names it                                                                                              |
| Kind                            | Contract  | A numbering call MUST name one kind: `task-file` (task-<xx>), `task-id` (T-xx), or `n-id` (N-xx)                                                                                                                                                                                                    |
| Forced task addition            | Contract  | `/deckrd tasks` accepts `--force` to add tasks when a deckrd task file of the module already exists                                                                                                                                                                                                 |
| Index file (UD-ART-005) content | Contract  | A valid index file holds one natural number, written without padding                                                                                                                                                                                                                                |
| Existing numbers                | Guarantee | For the correction of a missing or broken index (R-005, R-006) and the duplicate check (R-014), numbers come from task file names (`task-file`), from T-xx tasks in all task files (UD-ART-001) and in a remaining `tasks.md` (`task-id`), or from basic task list (UD-ART-002) file names (`n-id`) |

### 3.2 Output Semantics

| Item                     | Class     | Description                                                                                                                                                                  |
| ------------------------ | --------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Issued number            | Contract  | The number to use in the ID, left-padded with zeros to 2 digits (`task-file`, `task-id`) or to 3 digits (`n-id`). A wider number keeps all its digits                        |
| Success status           | Contract  | Exit status 0, with the issued number as output                                                                                                                              |
| Invalid argument status  | Contract  | Exit status 1, with an error message                                                                                                                                         |
| Index failure status     | Contract  | Exit status 2, with an error message that names the path. The index is unchanged                                                                                             |
| Command entry point      | Contract  | The command entry point returns the output and exit status of the numbering behavior unchanged                                                                               |
| Added tasks              | Contract  | New basic requirement tasks (UD-CON-004) are added with numbers that follow the module's T-xx index                                                                          |
| Superseded marker        | Contract  | A task in the superseded state (UD-ST-001) carries `status: superseded`. The marker belongs to each task, not to the file. It is on the line directly under the task heading |
| Tracking                 | Contract  | Index files (UD-ART-005) can be tracked by git. Ignore rules of the repository do not exclude them                                                                           |
| Uniqueness               | Guarantee | While an index file is kept, the same number of one kind in one module is never issued twice in one working tree                                                             |
| Module independence      | Guarantee | Numbering in one module never changes the index files (UD-ART-005) of another                                                                                                |
| Atomic update            | Guarantee | An index file (UD-ART-005) holds either its old value or its new value, never a partial one                                                                                  |
| Single numbering source  | Guarantee | Numbers come only from index files (UD-ART-005). No separate per-ID reservation record is written                                                                            |
| Same behavior per plugin | Guarantee | The deckrd and bdd-coder plugins behave identically for the same numbering call                                                                                              |
| Scripted changes         | Guarantee | Every change to a file or record is made by a function or script. The same input gives the same result                                                                       |

<!-- impl-note: function `get_reserved_id <ns>/<module> <kind>` in
`scripts/libs/reserved-id.lib.sh`, synchronous.
Success: padded number on stdout, exit 0.
Failure: exit 1 (argument) or 2 (index or exclusive access).
The wrapper `scripts/get-reserved-id.sh` adds no logic, resolves the docs directory, exists in both
plugins, and replaces `reserve-n-id.sh`.
The deckrd plugin is the source of truth;
bdd-coder keeps a copy of the lib.
-->

<!-- impl-note: index files are `tasks/tasks.index` (task-file), `tasks/tasks.t-id.index` (task-id),
and `tasks/tasks.n-tasklist.index` (n-id).
The root `.gitignore` currently ignores `docs/**/*.index`;
this must change.
The library function create_index_files creates them without issuing a number. -->

<!-- impl-note: exclusion by a noclobber lock file in the module `temp/` with bounded retry;
rewrite the index by mktemp + mv.
Do not use mkdir as a lock (unreliable under uutils, #405).
-->

<!-- impl-note: module setup shares `scripts/libs/module.lib.sh`.
`generate-doc.sh --force` currently overwrites `tasks.md` and deletes T- lists, checklists, and
`bdd_coder`;
this must change.
-->

<!-- impl-note: task files are written by finalize-tasks.sh, also for --force.
The tasks.md check is libs/tasks-md.lib.sh with check-tasks-md.sh, and the rename is rename_tasks_md in update.sh.
The progress record is cleared by clear_superseded_record in libs/session.lib.sh. -->

---

## 4. Decision Rules

### 4.1 Numbering

Evaluation MUST follow this order:

| Rule ID | Step | Class     | Condition                                                                                                                           | Outcome                                                                                                                                                                                                    |
| ------- | ---: | --------- | ----------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-001   |    1 | Contract  | An argument is missing or the kind is unknown, or the module name is malformed or names no module, or `DECKRD_LOCK_WAIT` is invalid | MUST fail with status 1. Nothing is created or changed                                                                                                                                                     |
| R-002   |    2 | Guarantee | The module lacks its `tasks/` or temporary area (`temp/`)                                                                           | MUST create the missing directory                                                                                                                                                                          |
| R-003   |    3 | Guarantee | The arguments are valid                                                                                                             | MUST take exclusive access to the index file (UD-ART-005) before reading or seeding it, and keep it until the update ends                                                                                  |
| R-004   |    4 | Contract  | Exclusive access is not obtained within a bounded wait of at most 3 minutes                                                         | MUST fail with status 2, name the index file and the lock file path, and leave the index file unchanged. The lock is never cleared automatically                                                           |
| R-005   |    5 | Contract  | The index file is missing                                                                                                           | MUST correct it: set it to one more than the highest existing number of that kind, or 1 when none exists. Print a message on standard error that names the index file and the value, then continue (DR-72) |
| R-006   |    6 | Contract  | The index content is not a decimal number of 1 or more, without leading zero, followed by at most one LF or CRLF                    | MUST correct it as in R-005, print the message on standard error, then continue (DR-72)                                                                                                                    |
| R-014   |    7 | Contract  | A file with the number to be issued already exists (ID duplicate)                                                                   | MUST fail with status 2, name the number and the file, issue no number, and leave the index unchanged. Never correct it automatically (DR-72)                                                              |
| R-007   |    8 | Guarantee | The value is valid                                                                                                                  | MUST replace the value atomically with the value plus 1                                                                                                                                                    |
| R-008   |    9 | Contract  | The update succeeded                                                                                                                | MUST return the earlier value, padded, with status 0                                                                                                                                                       |
| R-015   |    — | Contract  | A required directory cannot be created, or the index cannot be read or written                                                      | MUST fail with status 2, name the path, issue no number, and keep an existing value                                                                                                                        |

No reordering is permitted.
R-015 applies at whichever step the failure occurs.

### 4.2 Task Addition

Evaluation MUST follow this order:

| Rule ID | Step | Class     | Condition                                                                                                                          | Outcome                                                                                                                                                                                                                                                                                                                                                                                 |
| ------- | ---: | --------- | ---------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-020   |    1 | Contract  | A module command other than `/deckrd update`, whether or not it runs a script, finds `tasks.md`                                    | MUST stop with an error that names `/deckrd update --update`                                                                                                                                                                                                                                                                                                                            |
| R-009   |    2 | Contract  | `/deckrd tasks` or `/deckrd rev --to tasks` runs, a deckrd task file exists, and `--force` is not given                            | MUST stop. No file changes and no number is taken                                                                                                                                                                                                                                                                                                                                       |
| R-026   |    3 | Contract  | `/deckrd rev --to tasks` runs with `--force` and a deckrd task file exists                                                         | MUST stop with an error. No file changes and no number is taken                                                                                                                                                                                                                                                                                                                         |
| R-021   |    4 | Contract  | `/deckrd tasks` or `/deckrd rev --to tasks` generates tasks                                                                        | MUST take numbers and write the deckrd task files only after the output passes every check of the generated output. On failure, every file stays unchanged and no number is taken. The command replaces every provisional number at once and writes the file atomically. When a number cannot be taken, no file is written                                                              |
| R-010   |    5 | Contract  | `/deckrd tasks`, `/deckrd rev --to tasks`, or a natural-language request (UD-CON-001) creates basic requirement tasks (UD-CON-004) | Each new task MUST take its T-xx number from the T-xx index, after the module's existing T-xx                                                                                                                                                                                                                                                                                           |
| R-011   |    6 | Contract  | `/deckrd tasks --force` runs and a deckrd task file exists                                                                         | MUST write the new tasks to new deckrd task files and mark the earlier tasks of every deckrd task file superseded (UD-ST-001). Request task files are not changed                                                                                                                                                                                                                       |
| R-027   |    7 | Contract  | `/deckrd tasks --force` runs and no deckrd task file exists                                                                        | MUST write new deckrd task files as without `--force`. No task is marked superseded                                                                                                                                                                                                                                                                                                     |
| R-012   |    8 | Guarantee | Any forced task addition                                                                                                           | MUST NOT delete any task, basic task list (UD-ART-002), detailed task list (UD-ART-003), checklist (UD-ART-004), or task file (UD-ART-001)                                                                                                                                                                                                                                              |
| R-016   |    9 | Contract  | Forced task addition fails before all new tasks are recorded                                                                       | Every task file stays unchanged, and no new file remains. Numbers already taken stay as gaps                                                                                                                                                                                                                                                                                            |
| R-017   |   10 | Contract  | Forced task addition supersedes tasks, and a bdd-coder progress record exists                                                      | The record is judged by the parent task of the task list items it points to. It is cleared when that task is superseded (UD-ST-001). When that cannot be judged, the record is kept and the user is warned. A record that points elsewhere is kept. Task lists and checklists are kept                                                                                                  |
| R-018   |   11 | Contract  | `/deckrd tasks` or `/deckrd rev --to tasks` writes its tasks                                                                       | MUST write `task-<xx>-<slug>.tasks.md` with `source: deckrd` in the frontmatter. The tasks are split into one or more such files by module or function unit. A file SHOULD hold at most 100 cases, a test target is never split, and each file is generated on its own. The slug comes from the name of that unit in the form of REQ-C-006, and `documents.tasks` records the file name |
| R-024   |   12 | Contract  | `/deckrd tasks` writes its tasks                                                                                                   | MUST NOT create a detailed task list                                                                                                                                                                                                                                                                                                                                                    |
| R-023   |   13 | Contract  | `/deckrd update` without `--update` finds `tasks.md`                                                                               | MUST list what would be renamed. No file changes                                                                                                                                                                                                                                                                                                                                        |
| R-022   |   14 | Contract  | `/deckrd update --update` finds `tasks.md` and any deckrd task file in the same module                                             | MUST show every conflict with both paths. No module is renamed and no number is taken. The script exits with status 1                                                                                                                                                                                                                                                                   |
| R-019   |   15 | Contract  | `/deckrd update --update` finds `tasks.md` and no module has a conflict                                                            | MUST rename it in every module to the form of R-018 and set `source: deckrd`, taking the file number from the `task-file` index. No `T-xx` changes. Only the frontmatter `source:` value changes, and it is added when absent. The body stays byte-identical. `documents.tasks` records the new name (R-039)                                                                            |
| R-025   |   16 | Contract  | The rename runs, `bdd_coder.status` is not `done`, and the recorded list names `tasks.md`                                          | MUST warn with the list path and the new file name. The record and the list stay unchanged                                                                                                                                                                                                                                                                                              |
| R-030   |   17 | Contract  | Numbering seeds the `task-id` index                                                                                                | Only headings `## T-XX:` and `#### T-XX-YY:` and Case lines, checked or not, count as `T-xx`                                                                                                                                                                                                                                                                                            |
| R-031   |   18 | Contract  | The `tasks.md` check runs without a module argument                                                                                | The active module is checked. With no active module, it succeeds with status 0 and no output. `init` and `project` run no check                                                                                                                                                                                                                                                         |
| R-032   |   19 | Contract  | Generated tasks are checked before numbering                                                                                       | The script checks unique Case IDs, the Target, Scenario, and Expected of each Case, category headings, the three categories, and at most 40 Scenarios per Test Target. The agent checks single input and traceability                                                                                                                                                                   |
| R-033   |   20 | Contract  | An AI call of the generation fails                                                                                                 | No automatic retry. The command ends with an error. Nothing is written under `tasks/` and no number is taken. Passed outputs and the failed unit list stay in the temporary directory. The report names each failed unit, its reason, and the retry command                                                                                                                             |
| R-034   |   21 | Contract  | `/deckrd tasks --retry` runs after a failed run                                                                                    | Only the failed units are generated. All outputs are then checked, and written only when all pass                                                                                                                                                                                                                                                                                       |
| R-035   |   22 | Contract  | `--retry` runs, and a specification or implementation plan changed after the failed run                                            | MUST fail with an error. No file changes and no number is taken                                                                                                                                                                                                                                                                                                                         |
| R-036   |   23 | Contract  | A run without `--retry` follows a failed run                                                                                       | The kept outputs are discarded and every unit is generated                                                                                                                                                                                                                                                                                                                              |
| R-037   |   24 | Contract  | A generated file holds an ID                                                                                                       | It is provisional only when a defining line of the same file holds it. Every other ID stays unchanged                                                                                                                                                                                                                                                                                   |
| R-038   |   25 | Contract  | A rename fails partway                                                                                                             | Earlier renames stay, with status 1. The report names renamed and remaining modules, and a rerun renames the rest                                                                                                                                                                                                                                                                       |
| R-039   |   26 | Contract  | Task file names are recorded in `documents.tasks`                                                                                  | It is a list. A rename turns a string into a list with the new name. `--force` appends and keeps earlier names. A failed write leaves it unchanged                                                                                                                                                                                                                                      |
| R-040   |   27 | Contract  | A recorded task list is judged for `tasks.md` (R-025)                                                                              | It names `tasks.md` when the file name in its `tasks_md` is `tasks.md`                                                                                                                                                                                                                                                                                                                  |
| R-041   |   28 | Contract  | A slug is made, and no slug character remains                                                                                      | MUST fail with status 1. No file is written. A first word over 40 characters is cut at 40                                                                                                                                                                                                                                                                                               |
| R-042   |   29 | Contract  | The ignore rules match the name of a new task file, except in R-043                                                                | MUST fail with status 1 and write nothing. The caller gives another name, and the frontmatter `summary` keeps the lost meaning. The ignore rules get no exception                                                                                                                                                                                                                       |
| R-043   |   30 | Contract  | `/deckrd update --update` renames `tasks.md`, and the ignore rules match the new file name                                         | MUST use the slug `tasks` and keep the module name in the frontmatter `summary`                                                                                                                                                                                                                                                                                                         |

No reordering is permitted.

### 4.3 Module Creation

Evaluation MUST follow this order:

| Rule ID | Step | Class    | Condition                                                                                                    | Outcome                                                                                                                                                                                                                                        |
| ------- | ---: | -------- | ------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-013   |    1 | Contract | `/deckrd module` creates a module                                                                            | MUST create the three index files (UD-ART-005) and the temporary area (`temp/`). A new value is computed as in R-005, and the creation prints no correction message. An existing value is never reset. Creating an index file issues no number |
| R-028   |    2 | Contract | Index creation finds an existing index file with a broken value or one not above the highest existing number | The file stays unchanged and creation succeeds. A later numbering call applies R-006 or R-014                                                                                                                                                  |
| R-029   |    3 | Contract | Index creation fails during `/deckrd module`                                                                 | MUST fail with status 1. The module is not registered in the session record                                                                                                                                                                    |

---

## 5. Edge Cases

| Input                                                                      | Class     | Classification                                                 | REQ                  | Rationale                                              |
| -------------------------------------------------------------------------- | --------- | -------------------------------------------------------------- | -------------------- | ------------------------------------------------------ |
| Unknown kind                                                               | Contract  | Status 1                                                       | REQ-F-018            | It is an invalid argument                              |
| Empty index file (UD-ART-005), or non-numeric text                         | Contract  | Corrected as in R-005 with a message, then the call continues  | REQ-F-033            | The content is not one natural number                  |
| N-xx index holds 7                                                         | Contract  | Returns `007`; the file then holds 8                           | REQ-F-018, REQ-C-005 | The stored value has no padding, the ID is padded      |
| T-xx index holds 100                                                       | Contract  | Returns `100`; the file then holds 101                         | REQ-C-005            | A wider number keeps all its digits                    |
| T-xx index missing, existing task files (UD-ART-001) hold tasks up to T-05 | Contract  | Returns `06`                                                   | REQ-F-015            | Numbering continues after the highest existing number  |
| Missing index, no existing number                                          | Contract  | Returns the padded form of 1                                   | REQ-F-015            | Initial value                                          |
| `--force` on a document that already holds superseded tasks (UD-ST-001)    | Contract  | Earlier superseded tasks stay as they are; new tasks are added | REQ-F-023            | Nothing is deleted or renumbered                       |
| Deckrd task file absent, other task files (UD-ART-001) present             | Contract  | The new file continues the module's T-xx numbers               | REQ-F-016            | T-xx identifies one task in a module                   |
| Two numbering calls at the same time, N-xx index holds 7                   | Guarantee | One gets `007`, the other `008`; the file holds 9              | REQ-F-033            | Exclusive access                                       |
| Exclusive access left over from an interrupted call                        | Guarantee | Bounded wait, then status 2 as in R-004                        | REQ-F-033            | A call never waits forever and never risks a duplicate |
| Task writing fails after a number was taken                                | Guarantee | The number stays a gap and is not reused                       | REQ-F-033            | A gap is safe; a reused number is not                  |
| N-xx index holds 7 and a basic task list (UD-ART-002) numbered 7 exists    | Contract  | Status 2, the error names 007; the file still holds 7          | REQ-F-018            | An ID duplicate is an error and is not repaired        |
| N-xx index holds 3 and a basic task list (UD-ART-002) numbered 7 exists    | Contract  | Returns `003`; the file then holds 4                           | REQ-F-018            | No file has 003, so it is no duplicate (DR-72)         |
| Index file holds `008`                                                     | Contract  | Corrected as in R-005 with a message, then the call continues  | REQ-F-033            | A padded value is not valid                            |
| A module still holds `tasks.md`                                            | Contract  | Error that names `/deckrd update --update`                     | REQ-F-036            | Only one file form is read                             |
| The generated tasks fail a check                                           | Contract  | No file change and no number; the command can run again        | REQ-F-016            | A failed output leaves no record                       |
| `tasks.md` and a deckrd task file both exist at `/deckrd update`           | Contract  | Error that shows both paths                                    | REQ-F-036            | A merge would have to guess `T-xx` numbers             |

---

## 6. Requirements Traceability

| Requirement ID                                            | Spec Rule                                       | Notes                                            |
| --------------------------------------------------------- | ----------------------------------------------- | ------------------------------------------------ |
| REQ-F-005                                                 | R-005, R-007, R-008                             | Per-module numbering for three kinds             |
| REQ-F-015                                                 | R-002, R-005, R-013                             | On-demand creation and early setup               |
| REQ-F-016                                                 | R-009, R-010, R-021                             | T-xx continuation                                |
| REQ-F-018                                                 | R-001, R-004, R-005, R-006, R-008, R-014, R-015 | Numbering behavior and command entry point       |
| REQ-F-023                                                 | R-011, R-012, R-016, R-017, R-021, R-027        | Forced addition deletes nothing                  |
| REQ-F-033                                                 | R-003, R-004, R-006, R-007                      | Exclusivity                                      |
| REQ-F-036                                                 | R-018 to R-020, R-022, R-023, R-026             | The deckrd task file and the rename              |
| REQ-F-037                                                 | R-021                                           | Numbers after every check                        |
| REQ-F-038                                                 | R-024                                           | No detailed task list                            |
| REQ-F-039                                                 | R-025                                           | Unfinished record on rename                      |
| REQ-C-001                                                 | N/A                                             | Handled in later phases                          |
| REQ-C-002                                                 | N/A                                             | Verification obligation, handled in later phases |
| REQ-C-003                                                 | R-001                                           | Form of the module argument                      |
| REQ-C-004                                                 | Section 3.2 (Tracking)                          | Index files are tracked                          |
| REQ-C-005                                                 | R-008                                           | ID widths                                        |
| REQ-NF-002                                                | N/A                                             | Handled in later phases                          |
| REQ-NF-003                                                | N/A                                             | Handled in later phases                          |
| REQ-NF-004                                                | Section 3.2                                     | Scripted changes                                 |
| REQ-C-006                                                 | R-018                                           | Slug form                                        |
| REQ-F-001 to REQ-F-004, REQ-F-008, REQ-F-019 to REQ-F-022 | —                                               | Covered in: `specifications-module.md`           |
| REQ-F-006, REQ-F-007, REQ-F-009 to REQ-F-012, REQ-F-029   | —                                               | Covered in: `specifications-recording.md`        |
| REQ-F-013, REQ-F-014, REQ-F-017, REQ-F-024 to REQ-F-028   | —                                               | Covered in: `specifications-resolution.md`       |

---

## 7. Open Questions

None.

---

## 8. Change History

| Date       | Version | Description                                                                                                                 |
| ---------- | ------- | --------------------------------------------------------------------------------------------------------------------------- |
| 2026-12-17 | 1.0.0   | Initial specification                                                                                                       |
| 2026-12-17 | 2.0.0   | Correct the issue assignment; apply DR-13 and DR-14                                                                         |
| 2026-12-17 | 3.0.0   | Apply DR-29 and DR-33                                                                                                       |
| 2026-12-17 | 3.1.0   | Check for tasks.md first and count its T-xx                                                                                 |
| 2026-12-17 | 3.2.0   | Apply DR-42 to DR-44                                                                                                        |
| 2026-12-17 | 3.3.0   | Apply DR-47, DR-48, DR-50, and DR-51                                                                                        |
| 2026-12-17 | 3.4.0   | Follow requirements 6.0.0 and the decision records up to DR-54                                                              |
| 2026-12-17 | 3.5.0   | Apply the fix review findings and DR-55, DR-56                                                                              |
| 2026-12-17 | 3.5.1   | Cite requirements 6.1.0                                                                                                     |
| 2026-12-17 | 3.6.0   | Apply DR-57                                                                                                                 |
| 2026-12-17 | 4.0.0   | Apply DR-58                                                                                                                 |
| 2026-12-17 | 4.1.0   | Add R-027 (DR-59)                                                                                                           |
| 2026-12-17 | 4.2.0   | Name the scripts (DR-60); add R-028 to R-042 (DR-61 to DR-63)                                                               |
| 2026-12-18 | 4.3.0   | Add R-043 for the rename of an ignored name (DR-69)                                                                         |
| 2026-12-18 | 4.4.0   | Fix the form of the module argument (DR-70)                                                                                 |
| 2026-12-18 | 4.5.0   | Reject an invalid lock wait value (DR-71)                                                                                   |
| 2026-12-21 | 5.0.0   | Make numbering index-first (DR-72): correct a missing or broken index, fail on an ID duplicate (R-005, R-006, R-014, R-028) |
