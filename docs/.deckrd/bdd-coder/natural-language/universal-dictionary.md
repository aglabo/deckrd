---
title: "Universal Dictionary: bdd-coder/natural-language"
module: "bdd-coder/natural-language"
status: Draft
version: 1.1.0
created: "2026-12-17"
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> **Position of this document**
> The single canonical source of the terms and concepts of bdd-coder/natural-language, shared by every design phase
> (requirements, decision records, specifications, implementation, tasks).
> It does not replace design decisions: DRs own decisions, requirements and specifications own
> requirements, guarantees, and behavior, implementation and tasks own realization and verification.

## 1. Rules of this Dictionary

### 1.1 Scope

- Defines concepts, their identity, relations, and perspective, and assigns stable UD-IDs.
- Does not define obligations (MUST / SHOULD), behavioral conditions, guarantee scopes, or concrete values such as start points and durations.
  The documents listed under **Related rules** are canonical for those.
- The essential properties that identify a concept stay in its definition.
- Other documents cite terms by UD-ID and do not redefine them. No document may use a term with a meaning different from this dictionary.
- When a definition here conflicts with an Accepted DR, verify which side is wrong and resolve it case by case.
  Do not silently reinterpret the DR because this dictionary is canonical (see the Inconsistencies section).
- Do not fix only the dictionary. Align referencing documents in the same change.

### 1.2 Items

Each term has a heading `UD-<CODE>-NNN <term>` (`<CODE>` is the chapter code in 1.5, NNN is a 3-digit sequence per chapter code) followed by its definition paragraph, then the items below.

| Item             | 項目       | Meaning                                                                                 |
| ---------------- | ---------- | --------------------------------------------------------------------------------------- |
| Abstraction      | 抽象度     | One of the levels in 1.3                                                                |
| Perspective      | 立場       | Whose viewpoint the concept belongs to (client / server / common)                       |
| Settlement       | 確定状況   | One of the values in 1.4                                                                |
| Broader concept  | 上位概念   | The concept this term is a kind of, or a value of                                       |
| Components       | 構成要素   | Concepts that make up this concept                                                      |
| States           | 状態       | Concepts that represent states this concept takes                                       |
| Distinguish from | 対立・区別 | Concepts with a different meaning that are easy to confuse. Not for banning synonyms    |
| Related          | 関連       | Related concepts not covered above                                                      |
| Evidence         | 定義根拠   | The passage that grounds the meaning of the definition                                  |
| Related rules    | 関連規則   | DR decisions, requirements, or rules that use this concept to set obligations or values |

- Broader concept, Components, and States are written only from this term toward the other. Do not write the reverse relation.
  For example, a state value lists the state concept as its broader concept; the state concept does not enumerate its values.
- Broader concept, Components, States, Distinguish from, Related, and Related rules are omitted when they do not apply.
- The UD-ID leads the heading. Numbers are never renumbered, and deprecated IDs are never reused.
  The numeric order does not have to match the order of the headings.
- Moving a term to another chapter does not change its ID. The chapter code shows the chapter at the time the ID was issued.

### 1.3 Abstraction Levels

| Level          | Meaning                                       |
| -------------- | --------------------------------------------- |
| Concept        | Artifacts, actors, units of operation         |
| State/Decision | States, classifications, results of decisions |

### 1.4 Settlement

| Value                              | Meaning                                                                       |
| ---------------------------------- | ----------------------------------------------------------------------------- |
| Confirmed                          | The meaning is settled                                                        |
| Confirmed (feasibility unverified) | The meaning is settled, but feasibility against sibling issues is not checked |
| Unsettled                          | The meaning or content is not yet decided                                     |
| Deprecated                         | The term is no longer used. The heading and UD-ID stay                        |

### 1.5 Chapter Codes

Each term chapter has one code: 2-6 characters, an uppercase letter first, then uppercase letters or digits. Codes are unique in the module.
A term ID is `UD-<CODE>-NNN`. To issue a new ID: choose the chapter that fits the term, use that chapter's code, then use the highest existing number of that code plus one as NNN.

| Code | Chapter   |
| ---- | --------- |
| CON  | Concepts  |
| ART  | Artifacts |
| ST   | States    |

---

## 2. Concepts

### UD-CON-001 Natural-language request

A request that a user gives to bdd-coder in natural language, as opposed to naming a recorded task by its ID. It is the origin from which tasks are derived.

- Abstraction: Concept
- Perspective: client
- Settlement: Confirmed
- Related: UD-CON-004 Basic requirement task
- Evidence: requirements.md v2.0.0 §1.1 Purpose
- Related rules: REQ-F-001 / REQ-F-002 / REQ-F-006 / REQ-F-020 / DR-01

### UD-CON-002 Natural-language module

A deckrd module that belongs to the namespace `naturallanguage`, which holds modules for natural-language requests. The namespace is what identifies it.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Related: UD-CON-001 Natural-language request, UD-CON-003 Active module
- Evidence: requirements.md v2.0.0 §2 Terms "Natural-language module"; DR-01
- Related rules: REQ-F-001 / REQ-F-004 / REQ-F-019 / REQ-F-028 / DR-01 / DR-02 / DR-03

### UD-CON-003 Active module

The module that the current session record points to as the module being worked on.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Evidence: requirements.md v2.0.0 §2 Assumptions; REQ-F-008
- Related rules: REQ-F-002 / REQ-F-013 / REQ-F-020 / REQ-F-022 / DR-02 / DR-08

### UD-CON-004 Basic requirement task

A task that states a basic requirement and is decomposed into basic task lists. It is identified by a T-xx ID.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- States: UD-ST-001 Superseded
- Distinguish from: UD-CON-005 Scenario (a unit of work inside a basic task list)
- Evidence: DR-12 Context "A T-xx task is a basic requirement."
- Related rules: REQ-F-016 / REQ-F-017 / REQ-F-027 / REQ-C-005 / DR-09

### UD-CON-005 Scenario

A single task inside a basic task list, identified by an N-xx-yy ID under the ID of that list.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Distinguish from: UD-CON-004 Basic requirement task
- Evidence: DR-12 Context "Each task in an N-xx basic task list is a Scenario."; confirmed design note (items are Scenarios N-xx-yy)
- Related rules: DR-12

### UD-CON-006 Target

A unit under implementation that tasks name. A basic task list covers one Target.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Evidence: requirements.md v4.0.0; DR-06
- Related rules: REQ-F-027 / DR-06 / DR-24

### UD-CON-007 Target module

The one module that receives the task file and the basic task lists of a natural-language request.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Evidence: DR-02
- Related rules: REQ-F-001 / REQ-F-002 / REQ-F-022 / DR-16

### UD-CON-008 Gap

A missing item that checklist building reports for a Target. It is added as a new basic requirement task.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Evidence: DR-24
- Related rules: REQ-F-027 / DR-24

---

## 3. Artifacts

### UD-ART-001 Task file

A tracked file of a module that records basic requirement tasks. It is made by `/deckrd tasks` or for a natural-language request, and a module can hold several.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Components: UD-CON-004 Basic requirement task
- Distinguish from: UD-ART-002 Basic task list
- Evidence: requirements.md v2.0.0 §2 Terms "Task file"
- Related rules: REQ-F-006 / REQ-F-016 / REQ-F-023 / REQ-F-024 / REQ-C-004 / DR-01 / DR-09

### UD-ART-002 Basic task list

A tracked list that is a child of one basic requirement task and covers one Target. It is identified by an N-xx ID and is the record of what that ID and its Scenarios mean, including their progress.

- Abstraction: Concept
- Perspective: common
- Settlement: Confirmed
- Components: UD-CON-005 Scenario
- Distinguish from: UD-ART-001 Task file, UD-ART-003 Detailed task list
- Related: UD-CON-004 Basic requirement task
- Evidence: requirements.md v2.0.0 §2 Terms "Basic task list"; DR-06; confirmed design note (one Target, holds progress)
- Related rules: REQ-F-009 / REQ-F-013 / REQ-F-025 / REQ-C-004 / REQ-C-005 / DR-06 / DR-08

### UD-ART-003 Detailed task list

A temporary, untracked task list made anew for one implementation run from a specified task or basic task list. It is not carried over to a later run.

- Abstraction: Concept
- Perspective: server
- Settlement: Confirmed
- Distinguish from: UD-ART-002 Basic task list, UD-ART-004 Checklist
- Related: UD-CON-004 Basic requirement task
- Evidence: requirements.md v2.0.0 §2 Terms "Detailed task list"; DR-12
- Related rules: REQ-F-012 / REQ-F-029 / DR-07 (parts not superseded) / DR-12

### UD-ART-004 Checklist

A temporary work file made from a detailed task list and used to carry out the implementation.

- Abstraction: Concept
- Perspective: server
- Settlement: Confirmed
- Distinguish from: UD-ART-003 Detailed task list (the source from which the checklist is made)
- Evidence: requirements.md v2.0.0 §2 Terms "Checklist"
- Related rules: REQ-F-011 / REQ-F-029 / DR-03 / DR-12

### UD-ART-005 Index file

A tracked file of a module that holds the next number to be assigned for one kind of ID in that module.

- Abstraction: Concept
- Perspective: server
- Settlement: Confirmed
- Related: UD-ART-001 Task file, UD-ART-002 Basic task list, UD-CON-004 Basic requirement task
- Evidence: DR-04 Decision
- Related rules: REQ-F-005 / REQ-F-015 / REQ-F-018 / REQ-F-033 / REQ-C-004 / REQ-C-005 / DR-04 / DR-09 / DR-10

---

## 4. States

### UD-ST-001 Superseded

The state of a basic requirement task that has been replaced by newer tasks through a forced task addition. The task and its ID remain on record.

- Abstraction: State/Decision
- Perspective: common
- Settlement: Confirmed
- Distinguish from: the superseded status of a decision record, which concerns a design decision and not a task
- Evidence: REQ-F-023; DR-09 Decision
- Related rules: REQ-F-023 / DR-09

---

## 5. Inconsistencies with DRs

The DR text was checked against `decision-records.md` v4.0.0.

None identified.

---

## 6. Change History

| Date       | Version | Description                                                                                                                                                                                                               |
| ---------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-12-17 | 1.0.0   | Initial release (UD-CON-001 to UD-CON-005, UD-ART-001 to UD-ART-005, UD-ST-001). Checked against requirements.md v2.0.0 and decision-records.md v2.0.0 (DR-07 read as partially superseded by DR-12): no conflicts found. |
| 2026-12-17 | 1.1.0   | Add UD-CON-006 to UD-CON-008 (Target, Target module, Gap); align UD-ART-001 and UD-ST-001 with DR-29                                                                                                                      |
