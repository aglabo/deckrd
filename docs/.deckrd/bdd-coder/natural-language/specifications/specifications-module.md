---
title: "Design Specification: Module Selection and Setup for Natural-Language Requests"
based-on: requirements.md v2.0.0
dictionary: universal-dictionary.md v1.0.0
status: Draft
version: 1.0.0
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
- The module builder infers, normalizes, creates, and returns. It does not invoke other roles.
- The bdd-coder skill holds every dialogue with the user and calls each role in turn.
- A module name consists only of lowercase a-z, hyphen, and underscore (REQ-C-003).
- Index files (UD-ART-005) are numbered and created on demand.
  `specifications-numbering.md` defines that behavior.

<!-- impl-note: the session record is session.json.
The module areas called "task area" and "temporary area" here are tasks/ and temp/.
Natural-language modules live under docs/.deckrd/naturallanguage/. -->

### 2.3 External Design Summary

> **Source**: External design dialogue (Phase E) and confirmed design direction (Phase D).

#### Feature Decomposition

| Unit             | Responsibility                                                 | REQ Coverage             |
| ---------------- | -------------------------------------------------------------- | ------------------------ |
| Name Inference   | Infer the module name from the request and normalize it        | REQ-F-003, REQ-F-021     |
| Target Selection | Choose between the active module and a natural-language module | REQ-F-001, 002, 008, 020 |
| Module Setup     | Create a new natural-language module, or reuse an existing one | REQ-F-004, REQ-F-019     |
| Module Switch    | Ask the user, then register and activate the module on consent | REQ-F-022                |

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
[Request] --> [Infer Name] --> [Normalize] --> [Select Target] --> [Create or Reuse] --> [Target Module]
                                    |                 ^
                                    v                 |
                             [Validate Name]   [Session Record]
                                    |
                                    v
                             [Ask for a Name]
```

### 2.4 Non-Goals

> **Derivation**: All items come from REQUIREMENTS "Out of Scope".

- Writing specifications ← REQ: Out of Scope #1
- Implementation through the RGR cycle ← REQ: Out of Scope #2
- Handling existing task lists in the temporary directory ← REQ: Out of Scope #3

### 2.5 Behavioral Design Decisions

> "No Design Decisions defined in source REQUIREMENTS."

The design decisions of the source requirements are all linked Decision Records. See Section 2.6.

### 2.6 Related Decision Records

> **Reference**: Formal DRs affecting this specification.
> `decision-records.md` is authoritative.

| DR-ID | Title                                                           | Phase | Impact on This Spec                                                              |
| ----- | --------------------------------------------------------------- | ----- | -------------------------------------------------------------------------------- |
| DR-01 | Record natural-language tasks as task files in a deckrd module  | —     | A differing name leads to a natural-language module (Proposed)                   |
| DR-02 | Add tasks to the active module when the inferred name equals it | —     | Fixes the target selection, including the case with no active module (Proposed)  |
| DR-03 | A natural-language module contains only tasks/ and temp/        | —     | Limits what module setup creates (Proposed)                                      |
| DR-04 | Git-tracked index files for numbering                           | —     | Leaves the test scope of each module to the specification (Proposed)             |
| DR-05 | Add a module-builder agent                                      | —     | Separates name inference and creation from the dialogue with the user (Proposed) |

`—` means that the record states no phase.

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

| Item               | Class    | Description                                                                                   |
| ------------------ | -------- | --------------------------------------------------------------------------------------------- |
| Request            | Contract | A natural-language request (UD-CON-001) given to bdd-coder                                    |
| Active module      | Contract | The active module (UD-CON-003) named in the session record. It MAY be absent                  |
| User-given name    | Contract | A module name that the user supplies when the inferred name is invalid                        |
| Switch answer      | Contract | Consent or refusal to switch modules. It MAY be unavailable when the question cannot be asked |
| Recorded run state | Contract | The bdd-coder run status in the session record. A status other than "done" causes a warning   |

### 3.2 Output Semantics

| Item                     | Class     | Description                                                                                                             |
| ------------------------ | --------- | ----------------------------------------------------------------------------------------------------------------------- |
| Target module            | Contract  | The one module that receives the task file (UD-ART-001) and the basic task lists (UD-ART-002) of the request            |
| New module contents      | Contract  | A new natural-language module (UD-CON-002) has only a task area and a temporary area, and no other design documents     |
| Module name report       | Contract  | When the target differs from the active module (UD-CON-003), the output contains the target module name                 |
| Switch question          | Contract  | In the same case, the user is asked whether to switch to the target module                                              |
| Run-state warning        | Contract  | When the recorded run status is not "done", a warning precedes any change of the active module                          |
| Name error               | Contract  | When a name stays invalid, the system reports an error, asks the user for a name, and creates no module                 |
| Test scope adjustment    | Contract  | When the test scope of a new module collides with an existing one, a digit is appended and the resulting scope is shown |
| Existing content kept    | Guarantee | Reusing a module changes none of its existing task files (UD-ART-001) or basic task lists (UD-ART-002)                  |
| Session record integrity | Guarantee | Registering a module keeps the entries of other modules and the recorded bdd-coder run state                            |
| Consent-only switching   | Guarantee | Selecting, creating, or reusing a module never changes the active module by itself                                      |

<!-- impl-note: module setup is a shared library (scripts/libs/module-setup.lib.sh),
also used by the deckrd module command.
The bdd-coder entry point is scripts/setup-module.sh <name> [--activate].
It normalizes the name and creates tasks/ and temp/.
It registers and switches in session.json only with --activate. -->
<!-- impl-note: a test_scope collision is resolved by appending a digit, for example BE -> BE2.
The recorded run status is bdd_coder.status in session.json. -->

---

## 4. Decision Rules

Evaluation MUST follow this order:

| Rule ID | Step | Class    | Condition                                                                                                    | Outcome                                                                                                                                              |
| ------- | ---: | -------- | ------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| R-001   |    1 | Contract | A module name is inferred from a natural-language request (UD-CON-001)                                       | Convert to lowercase. Replace each character other than a-z, hyphen, and underscore with a hyphen. Merge repeated hyphens. Trim hyphens at both ends |
| R-002   |    2 | Contract | The normalized name is empty or does not start with a letter                                                 | MUST report an error and ask the user for a name. MUST NOT create a module                                                                           |
| R-003   |    3 | Contract | A valid name exists                                                                                          | MUST read the active module (UD-CON-003) from the session record and compare names                                                                   |
| R-004   |    4 | Contract | An active module exists and its name equals the inferred name                                                | The target is the active module. No natural-language module (UD-CON-002) is created. No switch is asked                                              |
| R-005   |    5 | Contract | No active module exists, or the names differ, and the natural-language module of that name exists            | The target is that module. It is reused, and a new task file (UD-ART-001) is added to it                                                             |
| R-006   |    6 | Contract | No active module exists, or the names differ, and no such natural-language module exists                     | MUST create it with only a task area and a temporary area. MUST NOT create requirements, specifications, or implementation documents                 |
| R-007   |    7 | Contract | The natural-language path finishes, and the target differs from the active module or no active module exists | MUST output the target module name and ask whether to switch to it                                                                                   |
| R-008   |    8 | Contract | R-007 applies and the recorded bdd-coder run status is not "done"                                            | MUST warn before the active module changes                                                                                                           |
| R-009   |    9 | Contract | The user consents                                                                                            | MUST register the module in the session record and make it active, by the same process as the deckrd module command                                  |
| R-010   |   10 | Contract | The user declines, or the question cannot be asked                                                           | MUST NOT switch. The recorded tasks stay in the target module                                                                                        |

No reordering is permitted.

Numbering adds files to the task area, such as index files (UD-ART-005).
Those files follow `specifications-numbering.md`.

---

## 5. Edge Cases

| Input                                                                       | Class     | Classification                                                                   | REQ                  | Rationale                                                   |
| --------------------------------------------------------------------------- | --------- | -------------------------------------------------------------------------------- | -------------------- | ----------------------------------------------------------- |
| Inferred name "My Feature"                                                  | Contract  | Normalized to "my-feature"                                                       | REQ-F-021            | Uppercase letters and spaces are not valid in a name        |
| Inferred name with no valid letter, such as digits only                     | Contract  | Error, and the user is asked for a name                                          | REQ-F-021            | Nothing valid remains after normalization                   |
| Inferred name that starts with an underscore after normalization            | Contract  | Error, and the user is asked for a name                                          | REQ-F-021            | A module name must start with a letter                      |
| Inferred name equals the active module (UD-CON-003)                         | Contract  | Active module is the target, with no switch question                             | REQ-F-002, REQ-F-022 | The tasks concern that module                               |
| No active module                                                            | Contract  | Natural-language module (UD-CON-002) is the target, and the switch is asked      | REQ-F-020, REQ-F-022 | The target differs from the recorded state                  |
| A module of the same name exists in another namespace and is not active     | Contract  | Natural-language module is the target                                            | REQ-F-001            | Only equality with the active module selects another target |
| The natural-language module of that name already exists                     | Contract  | Module is reused                                                                 | REQ-F-019            | A new task file never replaces an old one                   |
| An earlier run created the module but recorded no tasks                     | Contract  | The next run reuses the module                                                   | REQ-F-019            | The module already exists                                   |
| Decomposition asks questions or yields no task after the module was created | Contract  | The empty module remains, and the next run reuses it                             | REQ-F-019            | An empty module is harmless                                 |
| The recorded bdd-coder run status is not "done" and the user consents       | Contract  | Warning first, then switch                                                       | REQ-F-022            | An unfinished run belongs to the earlier module             |
| The user declines the switch                                                | Guarantee | Active module is unchanged, and the recorded files stay in the unselected module | REQ-F-022            | Recording does not depend on the switch                     |

---

## 6. Requirements Traceability

| Requirement ID | Spec Rule                  | Notes                                      |
| -------------- | -------------------------- | ------------------------------------------ |
| REQ-F-001      | R-005, R-006               | Differing name                             |
| REQ-F-002      | R-004                      | Equal name                                 |
| REQ-F-003      | R-001                      | Characters of the inferred name            |
| REQ-F-004      | R-006                      | Contents of a new module                   |
| REQ-F-005      | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-006      | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-007      | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-008      | R-003                      | Source of the active module                |
| REQ-F-009      | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-010      | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-011      | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-012      | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-013      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-014      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-015      | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-016      | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-017      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-018      | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-019      | R-005                      | Reuse of an existing module                |
| REQ-F-020      | R-005, R-006               | No active module                           |
| REQ-F-021      | R-001, R-002               | Normalization and rejection                |
| REQ-F-022      | R-007, R-008, R-009, R-010 | Switch after confirmation                  |
| REQ-F-023      | —                          | Covered in: `specifications-numbering.md`  |
| REQ-F-024      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-025      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-026      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-027      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-028      | —                          | Covered in: `specifications-resolution.md` |
| REQ-F-029      | —                          | Covered in: `specifications-recording.md`  |
| REQ-F-033      | —                          | Covered in: `specifications-numbering.md`  |

---

## 7. Open Questions

> **Status**: COMPLETE

| # | Question                                                                                                                                                   | Source               | Impact                                                                  |
| - | ---------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------- | ----------------------------------------------------------------------- |
| 1 | Is a user-given name normalized and checked again by R-001 and R-002? What happens when the user cannot be asked for a name?                               | REQ-F-021            | Retry and stop behavior of name errors                                  |
| 2 | Is only the module name, without its namespace, compared with the inferred name?                                                                           | REQ-F-002, REQ-F-008 | Target selection for an active module (UD-CON-003) in any namespace     |
| 3 | An existing active module name may contain characters that R-001 replaces, such as digits. Such a name can never equal an inferred name. Is that intended? | REQ-F-002, REQ-C-003 | Requests about that module go to a natural-language module (UD-CON-002) |
| 4 | Does the warning apply when the session record holds no bdd-coder run status?                                                                              | REQ-F-022            | Whether a warning appears before the first run                          |
| 5 | Dictionary candidate: Target module                                                                                                                        | REQ-F-001, REQ-F-002 | The term is used across the split files without a canonical definition  |

---

## 8. Change History

| Date       | Version | Description           |
| ---------- | ------- | --------------------- |
| 2026-12-17 | 1.0.0   | Initial specification |
