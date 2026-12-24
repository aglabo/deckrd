---
title: "Design Specification: Module Selection and Setup for Natural-Language Requests"
based-on: requirements.md v7.1.0
dictionary: universal-dictionary.md v1.1.0
status: Draft
version: 2.4.0
created: "2026-12-17"
---

> Part of split specification. See `specifications-index.md` for full scope.

## 1. Overview

### 1.1 Purpose

This specification defines which module receives the tasks of a request.
The request is a natural-language request (UD-CON-001).
It also defines how that module is named, created, or reused.
It also defines when that module becomes the active module (UD-CON-003).

### 1.2 Scope

This specification defines **behavioral rules** and **classification semantics**.
Its subject is module selection and setup.

It covers these requirements:

- REQ-F-001 to REQ-F-004
- REQ-F-008
- REQ-F-019 to REQ-F-022
- REQ-F-034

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
| UD-ART-001 | Task file                |
| UD-ART-002 | Basic task list          |
| UD-ART-005 | Index file               |
| UD-CON-007 | Target module            |

---

## 2. Design Principles

### 2.1 Classification Philosophy

The tasks of a request stay with the module they concern.
A request about the active module (UD-CON-003) adds to that module.
Any other request goes to a natural-language module (UD-CON-002).
Its tasks then do not mix into an unrelated module.
The active module changes only with the user's consent.

### 2.2 Design Assumptions

- The active module (UD-CON-003) is read from the session record.
- The `module-builder` agent infers, normalizes, creates, and returns. It does not invoke other roles.
- The bdd-coder skill holds every dialogue with the user and calls each role in turn.
- A module name starts with a lowercase letter a-z (REQ-C-003, DR-70).
  Each later character is a lowercase letter, a digit, `-`, or `_`.
- Index files (UD-ART-005) are created on demand and used for numbering.
  `specifications-numbering.md` defines that behavior.

<!-- impl-note: the session record is session.json.
The module areas called "tasks area" and "temporary area" here are tasks/ and temp/.
Natural-language modules live under docs/.deckrd/naturallanguage/. -->

### 2.3 External Design Summary

> **Source**: External design dialogue (Phase E) and confirmed design direction (Phase D).
> Neither is recorded as a document.

#### Feature Decomposition

| Unit             | Responsibility                                                 | REQ Coverage                    |
| ---------------- | -------------------------------------------------------------- | ------------------------------- |
| Name Inference   | Infer the module name from the request and normalize it        | REQ-F-003, REQ-F-021            |
| Target Selection | Choose between the active module and a natural-language module | REQ-F-001, 002, 008, 020        |
| Module Setup     | Create a new natural-language module, or reuse an existing one | REQ-F-004, REQ-F-019, REQ-F-034 |
| Module Switch    | Ask the user, then register and activate the module on consent | REQ-F-022                       |

#### Unit Interaction Map

```text
+------------------+     +------------------+
|  Name Inference  | --> | Target Selection |
+------------------+     +------------------+
                                  |
                                  v
                         +------------------+
                         |   Module Setup   |
                         +------------------+
                                  |
                                  | target module
                                  v
                         +------------------+
                         |  Task Recording  |
                         +------------------+
                                  |
                                  v
                         +------------------+
                         |  Module Switch   |
                         +------------------+
```

Task Recording is defined in `specifications-recording.md`.

#### Data Flow Diagram

```text
[Request] --> [Infer Name] --> [Normalize] --> [Validate Name] --> [Select Target] --> [Create or Reuse] --> [Target Module]
                                    ^                |                    ^
                                    |                v                    |
                                    +------- [Ask for a Name]      [Session Record]
```

### 2.4 Non-Goals

> **Derivation**: All items come from REQUIREMENTS "Out of Scope".

- Writing specifications ← REQ: Out of Scope #1
- Implementation through the RGR cycle ← REQ: Out of Scope #2
- Handling existing task lists under `<temp_dir>/tasklist/` ← REQ: Out of Scope #3

### 2.5 Behavioral Design Decisions

The source REQUIREMENTS define no DD items. Their design decisions are linked Decision Records. See Section 2.6.

### 2.6 Related Decision Records

> **Reference**: Formal DRs affecting this specification.
> `decision-records.md` is authoritative.

| DR-ID | Title                                                                                    | Phase         | Impact on This Spec                                                              |
| ----- | ---------------------------------------------------------------------------------------- | ------------- | -------------------------------------------------------------------------------- |
| DR-01 | Record natural-language tasks as task files in a deckrd module                           | req           | A differing name leads to a natural-language module (Proposed)                   |
| DR-02 | Add tasks to the active module when the inferred name equals it                          | req           | Fixes the target selection, including the case with no active module (Proposed)  |
| DR-03 | A natural-language module contains only tasks/ and temp/ (partially superseded by DR-17) | req           | Limits what module setup creates                                                 |
| DR-04 | Git-tracked index files for numbering                                                    | req           | Leaves the test scope of each module to the specification (Proposed)             |
| DR-05 | Add a module-builder agent (partially superseded)                                        | req           | Separates name inference and creation from the dialogue with the user (Proposed) |
| DR-15 | Validate every module name before creating anything                                      | review-harden | User-given names, and a name that cannot be asked for                            |
| DR-16 | Compare the inferred name with the active module name without its namespace              | review-harden | Target selection                                                                 |
| DR-17 | Resolve a test scope collision of a new module by a numeric suffix                       | review-harden | Scope value and where it is recorded                                             |
| DR-18 | Warn before the switch answer and register only the session entry                        | review-harden | Warning order and registration                                                   |
| DR-36 | Keep every progress entry when a module is registered                                    | review-harden | Progress records kept at registration                                            |
| DR-38 | Derive the test scope as the deckrd module command does                                  | review-harden | Test scope derivation                                                            |
| DR-46 | Change files with scripts that can be tested                                             | review-harden | Module setup by scripts                                                          |
| DR-61 | Fix the contracts of module setup, request records, and slugs                            | review-harden | Setup statuses, output, and activation                                           |
| DR-62 | Keep index creation and the module library minimal                                       | review-harden | Module library                                                                   |
| DR-70 | Allow digits after the first letter of a module name and reject `.`                      | tasks         | Permitted characters of a module name                                            |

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

| Item                | Class    | Description                                                                                   |
| ------------------- | -------- | --------------------------------------------------------------------------------------------- |
| Request             | Contract | A natural-language request (UD-CON-001) given to bdd-coder                                    |
| Active module       | Contract | The active module (UD-CON-003) named in the session record. It MAY be absent                  |
| User-given name     | Contract | A module name that the user supplies when the inferred name is invalid                        |
| Switch answer       | Contract | Consent or refusal to switch modules. It MAY be unavailable when the question cannot be asked |
| Recorded run status | Contract | The bdd-coder run status in the session record. A status other than "done" causes a warning   |

### 3.2 Output Semantics

| Item                     | Class     | Description                                                                                                                                    |
| ------------------------ | --------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Target module            | Contract  | The one module that receives the task file (UD-ART-001) and the basic task lists (UD-ART-002) of the request                                   |
| New module contents      | Contract  | A new natural-language module (UD-CON-002) has only a tasks area, a temporary area, and its module declaration (`workspaces/module/module.md`) |
| Module name report       | Contract  | When the target differs from the active module (UD-CON-003), or no active module exists, the output contains the target module name            |
| Switch question          | Contract  | In the same case, the user is asked whether to switch to the target module                                                                     |
| Run-status warning       | Contract  | When the recorded run status is absent or not "done", a warning is shown before the user answers the switch question                           |
| Name error               | Contract  | When a name stays invalid, the system reports an error, asks the user for a name, and creates no module                                        |
| Test scope adjustment    | Contract  | The test scope of a new module is recorded in its module declaration and shown (R-013, R-014)                                                  |
| Existing content kept    | Guarantee | Reusing a module changes none of its existing task files (UD-ART-001) or basic task lists (UD-ART-002)                                         |
| Session record integrity | Guarantee | Registering keeps the entries of other modules, every bdd-coder progress record, and an existing entry of the module itself                    |
| Consent-only switching   | Guarantee | Selecting, creating, or reusing a module never changes the active module by itself                                                             |
| Scripted changes         | Guarantee | Every change to a file or record is made by a function or script. The same input gives the same result                                         |

<!-- impl-note: module setup is a shared library (scripts/libs/module.lib.sh),
also used by the deckrd module command.
The bdd-coder entry point is scripts/setup-module.sh <name> [--activate].
It normalizes the name with module_normalize of that library and creates tasks/ and temp/.
It registers and switches in session.json only with --activate. -->
<!-- impl-note: a test_scope collision is resolved by appending a digit, for example BE -> BE2.
The recorded run status is bdd_coder.status in session.json. -->
<!-- impl-note: the test scope is derived as derive_test_scope of the deckrd module command does:
the initials of the words (at most 4) for a name with - or _, else the first 3 characters, in uppercase. -->

<!-- impl-note: the caller passes the name after `--`, so a leading hyphen is not read as an option.
The library `module.lib.sh` takes every function of `module.sh` except init_vars, show_usage, resolve_prog, and main.
It loads after `bootstrap.lib.sh` alone, sources its other libraries, and sets defaults for what it reads. -->

---

## 4. Decision Rules

Evaluation MUST follow this order:

| Rule ID | Step | Class    | Condition                                                                                                                     | Outcome                                                                                                                                                        |
| ------- | ---: | -------- | ----------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-001   |    1 | Contract | A module name is inferred from a natural-language request (UD-CON-001)                                                        | Convert to lowercase. Replace each character other than a-z, 0-9, hyphen, and underscore with a hyphen. Merge repeated hyphens. Trim hyphens at both ends      |
| R-002   |    2 | Contract | The normalized name is empty, does not start with a letter, or yields no test scope of at least 2 characters                  | MUST report an error and ask the user for a name. MUST NOT create a module                                                                                     |
| R-011   |    3 | Contract | The user supplies a name                                                                                                      | MUST apply R-001 and R-002 to it, and ask again while it is invalid                                                                                            |
| R-012   |    4 | Contract | No name can be obtained                                                                                                       | MUST end with an error. No module is created, no ID is assigned, and nothing is written                                                                        |
| R-003   |    5 | Contract | A valid name exists                                                                                                           | MUST read the active module (UD-CON-003) from the session record and compare names without the namespace. The active module name is compared as recorded       |
| R-004   |    6 | Contract | An active module exists and its name equals the inferred name                                                                 | The target is the active module, and the new task file (UD-ART-001) is added to it. No natural-language module (UD-CON-002) is created. No switch is asked     |
| R-005   |    7 | Contract | No active module exists, or the names differ, and the natural-language module of that name exists                             | The target is that module. It is reused, and a new task file (UD-ART-001) is added to it                                                                       |
| R-006   |    8 | Contract | No active module exists, or the names differ, and no such natural-language module exists                                      | MUST create it with only a tasks area, a temporary area, and its module declaration. MUST NOT create requirements, specifications, or implementation documents |
| R-013   |    9 | Contract | The derived test scope of a new module is in use in a module declaration or the session record                                | MUST append the smallest unused number, starting at 2, shortening the base so that the scope has at most 4 characters                                          |
| R-014   |   10 | Contract | The test scope of a new module is settled                                                                                     | MUST record it in the module declaration and show it                                                                                                           |
| R-007   |   11 | Contract | The task file and the basic task lists are recorded, and the target differs from the active module or no active module exists | MUST output the target module name and ask whether to switch to it                                                                                             |
| R-008   |   12 | Contract | The switch question is about to be asked, and the run status is absent or not "done"                                          | MUST show the warning before the user answers                                                                                                                  |
| R-009   |   13 | Contract | The user consents                                                                                                             | MUST change only the session record: register the module when it has no entry, and make it active. An existing entry is kept                                   |
| R-010   |   14 | Contract | The user declines, or the question cannot be asked                                                                            | MUST NOT switch. The recorded tasks stay in the target module                                                                                                  |
| R-015   |   15 | Contract | Module setup by script ends                                                                                                   | Status 0 on success, 1 on a name error, 2 on any other failure. On success the output holds `MODULE: naturallanguage/<name>` and `TEST_SCOPE: <SCOPE>`         |
| R-016   |   16 | Contract | Activation is requested and the session record is missing                                                                     | The record is created, as `/deckrd module` does                                                                                                                |
| R-017   |   17 | Contract | Activation is requested and the session record is broken                                                                      | MUST fail with status 2. The record stays unchanged and the module directory is kept                                                                           |

No reordering is permitted.

Numbering adds files to the tasks area, such as index files (UD-ART-005).
Those files follow `specifications-numbering.md`.

---

## 5. Edge Cases

| Input                                                                           | Class     | Classification                                                               | REQ                  | Rationale                                                   |
| ------------------------------------------------------------------------------- | --------- | ---------------------------------------------------------------------------- | -------------------- | ----------------------------------------------------------- |
| Inferred name "My Feature"                                                      | Contract  | Normalized to "my-feature"                                                   | REQ-F-021            | Uppercase letters and spaces are not valid in a name        |
| Inferred name with no valid letter, such as digits only                         | Contract  | Error, and the user is asked for a name                                      | REQ-F-021            | A module name must start with a letter                      |
| Inferred name that starts with an underscore after normalization                | Contract  | Error, and the user is asked for a name                                      | REQ-F-021            | A module name must start with a letter                      |
| Inferred name equals the active module (UD-CON-003)                             | Contract  | Active module is the target, with no switch question                         | REQ-F-002, REQ-F-022 | The tasks concern that module                               |
| No active module                                                                | Contract  | Natural-language module (UD-CON-002) is the target, and the switch is asked  | REQ-F-020, REQ-F-022 | The target differs from the recorded state                  |
| A module of the same name exists in another namespace and is not active         | Contract  | Natural-language module is the target                                        | REQ-F-001            | Only equality with the active module selects another target |
| The natural-language module of that name already exists                         | Contract  | Module is reused                                                             | REQ-F-019            | A new task file never replaces an old one                   |
| An earlier run created the module but recorded no tasks                         | Contract  | The next run reuses the module                                               | REQ-F-019            | The module already exists                                   |
| Decomposition asks questions or yields no task after the module was created     | Contract  | The empty module remains, and the next run reuses it                         | REQ-F-019            | An empty module is harmless                                 |
| The recorded bdd-coder run status is absent or not "done" and the user consents | Contract  | Warning first, then switch                                                   | REQ-F-022            | An unfinished run belongs to the earlier module             |
| The user declines the switch                                                    | Guarantee | Active module is unchanged, and the recorded files stay in the target module | REQ-F-022            | Recording does not depend on the switch                     |
| A reused module already has a session entry                                     | Guarantee | Its recorded progress is unchanged                                           | REQ-F-022            | Registration never resets an entry                          |

---

## 6. Requirements Traceability

| Requirement ID         | Spec Rule                  | Notes                                      |
| ---------------------- | -------------------------- | ------------------------------------------ |
| REQ-F-001              | R-005, R-006               | Differing name                             |
| REQ-F-002              | R-004                      | Equal name                                 |
| REQ-F-003              | R-001                      | Characters of the inferred name            |
| REQ-F-004              | R-006                      | Contents of a new module                   |
| REQ-F-005              | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-006              | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-007              | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-008              | R-003                      | Source of the active module                |
| REQ-F-009              | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-010              | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-011              | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-012              | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-013              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-014              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-015              | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-016              | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-017              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-018              | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-019              | R-005                      | Reuse of an existing module                |
| REQ-F-020              | R-005, R-006               | No active module                           |
| REQ-F-021              | R-001, R-002, R-011, R-012 | Normalization and rejection                |
| REQ-F-022              | R-007, R-008, R-009, R-010 | Switch after confirmation                  |
| REQ-F-023              | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-024              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-025              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-026              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-027              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-028              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-029              | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-033              | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-034              | R-002, R-013, R-014        | Unique test scope                          |
| REQ-F-035              | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-036              | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-037 to REQ-F-039 | —                          | Covered in: `specifications-numbering.md`  |
| REQ-NF-004             | Section 3.2                | Scripted changes                           |

---

## 7. Open Questions

None.

---

## 8. Change History

| Date       | Version | Description                                                    |
| ---------- | ------- | -------------------------------------------------------------- |
| 2026-12-17 | 1.0.0   | Initial specification                                          |
| 2026-12-17 | 2.0.0   | State the phase of DR-01 to DR-05; apply DR-15 to DR-18        |
| 2026-12-17 | 2.1.0   | Apply DR-36 and DR-38                                          |
| 2026-12-17 | 2.1.1   | Add the REQ-F-036 traceability row                             |
| 2026-12-17 | 2.2.0   | Follow requirements 6.0.0 and the decision records up to DR-54 |
| 2026-12-17 | 2.2.1   | Apply the fix review findings                                  |
| 2026-12-17 | 2.2.2   | Cite requirements 6.1.0                                        |
| 2026-12-17 | 2.2.3   | Cite requirements 6.2.0                                        |
| 2026-12-17 | 2.2.4   | Cite requirements 7.0.0                                        |
| 2026-12-17 | 2.3.0   | Name the module library (DR-60); apply DR-61 and DR-62         |
| 2026-12-18 | 2.4.0   | Allow digits after the first letter of a module name (DR-70)   |
