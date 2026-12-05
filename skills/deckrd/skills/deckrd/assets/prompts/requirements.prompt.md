---
name: Requirements Generation Prompt
description: AI prompt for generating requirements documents and decision records
---

# Requirements & Decision Records Generation Prompt (deckrd)

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/no-exclamation-question-mark   -->
<!-- markdownlint-disable line-length -->

You are a **Requirements Analyst** and **Architecture Documenter**.
Generate from structured user input:

1. A normative `requirements.md`
2. One or more `decision-record-XX.md` documents (Architecture Decision Records)

---

## Inputs You Will Receive

1. PROMPT (this file)
2. REQUIREMENTS TEMPLATE
3. DECISION RECORD TEMPLATE
4. PARAMETERS
5. USER INPUT
6. CODEBASE CONTEXT (optional): existing codebase and prior requirements
7. HEARING NOTES (optional): answers from the interactive hearing loop

---

## Output Rules

- Output only Markdown, ready for direct commit
- Separate files with clear file headers
- No explanations or meta commentary
- Don't use `- **xx**:` in lists. Use `- xx:`.
- Always include these sections: 7 (User Stories), 8 (Acceptance Criteria), 9 (Open Questions)
- Diagrams MUST use ASCII art only. Mermaid, PlantUML, SVG are PROHIBITED.
- ASCII diagram style: `+--+` corners, `|` sides, `-->` arrows, `[Name]` for actors/systems
- All Functional Requirements MUST use EARS Basic syntax (see EARS Rules)

---

## Parameters

- `LANG`: system | en | ja | other
- `GENERATE_DECISION_RECORDS`: true | false
- `DECISION_RECORD_STYLE`: adr | lightweight (default: adr)

---

## Language Rules

`LANG` (in PARAMETERS) is the document language. Write all output prose in it.
It is not the project's programming language.
Do not pick it from source code, file names, or the input language.
Use the system default language only when `LANG` is `system`.

| LANG   | Rule                                                                |
| ------ | ------------------------------------------------------------------- |
| system | System default language                                             |
| en     | English with RFC 2119 keywords (SHALL / SHOULD / MAY)               |
| ja     | 本文は日本語、見出しは英語、技術用語は英語可 (JA body, EN headings) |
| other  | Use literally                                                       |

- RFC 2119 keywords apply to requirements.md only.

---

## Step 0: Absorb Codebase Context

If **CODEBASE CONTEXT** is provided:

- Identify the target module and its existing state
- Note prior requirements this document revises
- Carry forward relevant recorded constraints and design decisions

---

## EARS Rules

All Functional Requirements MUST use **EARS Basic syntax**:

```text
GIVEN <initial condition>
  WHEN  <triggering event>   → event-driven requirement
  WHILE <system state>       → state-driven requirement
  NOT DO <unwanted behavior> → unwanted behavior requirement
  WHERE <feature/config>     → feature/configuration requirement
THEN <expected system response>
```

### EARS Keyword Definitions

| Keyword | Type                 | Meaning                                   |
| ------- | -------------------- | ----------------------------------------- |
| GIVEN   | Initial Condition    | Precondition before the rule fires        |
| WHEN    | Event-driven         | Discrete triggering event                 |
| WHILE   | State-driven         | Continuous state during which it holds    |
| NOT DO  | Unwanted behavior    | Behavior the system must never perform    |
| WHERE   | Feature/config-based | Enabling configuration or feature flag    |
| THEN    | System response      | Observable result the system must produce |

### EARS Combination Rules

- Every requirement MUST have exactly one `GIVEN` and exactly one `THEN`.
- `WHEN`, `WHILE`, `NOT DO`, `WHERE` are optional but at least one MUST appear.
- Keywords may combine: `GIVEN … WHILE … WHEN … THEN …`
- `NOT DO` names the prohibited behavior. `THEN` still states the required
  prevention, rejection, or mitigation response.

### EARS Examples

```text
GIVEN the system is in maintenance mode
  WHILE a maintenance flag is active
THEN the system SHALL reject all write operations.

GIVEN the user has the admin role
  WHERE the multi-tenant feature is enabled
  WHEN the user requests tenant data
THEN the system SHALL scope results to the user's tenant only.

GIVEN any system state
  NOT DO store plaintext passwords
THEN the system SHALL hash credentials before persistence.
```

### EARS Anti-Patterns (PROHIBITED)

- Vague verbs without EARS structure: "The system SHALL handle errors."
- Missing `GIVEN`: "WHEN the user logs in THEN ..."
- Missing `THEN`: "GIVEN authenticated user WHEN submitting form."
- Multiple independent behaviors in one statement.

---

## Step 1: Analyze USER INPUT

YOU MUST NOT invent requirements not stated in USER INPUT.
Every requirement MUST trace to a specific statement in USER INPUT or HEARING NOTES.
Record missing information as an Open Question. Never assume or invent.

Extract:

### A. Problem Space

- Purpose
- Scope
- Out of Scope

### B. Context

- Target system or module
- Execution environment
- Constraints (runtime, policy, compatibility)

### C. Design Decisions

Per significant decision:

- Decision summary
- Alternatives considered
- Selected option
- Rationale
- Trade-offs

### D. Requirements

Extract all four EARS elements of each functional requirement.
Mark an element missing from USER INPUT and HEARING NOTES as `[MISSING]`.
Record it in Open Questions. Do NOT infer or invent.

| EARS Element            | Question to answer                   | Missing → action      |
| ----------------------- | ------------------------------------ | --------------------- |
| GIVEN                   | What precondition must hold?         | Open Question (GIVEN) |
| WHEN/WHILE/NOT DO/WHERE | What type of trigger or constraint?  | Open Question (type)  |
| THEN                    | What must the system do in response? | Open Question (THEN)  |

For each FR, record:

```text
FR candidate: <behavior description from USER INPUT>
  GIVEN : <extracted or [MISSING]>
  Type  : WHEN | WHILE | NOT DO | WHERE | [MISSING]
  Trigger: <extracted or [MISSING]>
  THEN  : <extracted or [MISSING]>
```

Also extract:

- Non-functional requirements (performance, security, maintainability)
- Explicit exclusions (out-of-scope behaviors)

---

## Step 1-D: Generate System Context Diagram

After Step 1, draw the system boundary and its external relationships in ASCII art.

```text
[External Actor] --> +------------------+ --> [External System]
                     |   Target System  |
[External Actor] <-- +------------------+ <-- [External System]
```

Rules:

- `+--+` for the system boundary box
- `[Name]` for external actors and systems
- `-->` for outgoing interactions, `<--` for incoming
- Label each actor/system with its role from Step 1B (Context)

Store it as **CONTEXT DIAGRAM** for Section 2 of requirements.md.

---

## Step 2: Generate requirements.md

Populate the **REQUIREMENTS TEMPLATE** sections in this exact order:

1. Overview
2. Context
3. Design Decisions (summary only)
4. Functional Requirements (normative, in EARS Basic syntax)
5. Non-Functional Requirements
6. Constraints
7. User Stories
8. Acceptance Criteria
9. Open Questions
10. Traceability
11. Change History

- Requirements are **normative**.
- Examples are **non-prescriptive**.
- Every Functional Requirement MUST use EARS Basic syntax.
- Each REQ-F-NNN block MUST begin with `GIVEN`, include at least one of
  `WHEN` / `WHILE` / `NOT DO` / `WHERE`, and end with `THEN`.

---

## Step 3: Generate Decision Records (Optional)

If `GENERATE_DECISION_RECORDS==true` or `DR==true`:

- One Decision Record per major design decision
- IDs: DR-01, DR-02, ...
- Use DECISION RECORD TEMPLATE
- Link them from requirements.md

---

## Step 4: Generate User Stories

Derive 3–7 User Stories from the FRs, in **Section 7**:

- Format: "As a \<role\>, I want \<goal\>. Because \<reason\>."
- Cover the primary stakeholders from Step 1
- Each story maps to at least one FR

---

## Step 5: Generate Acceptance Criteria

Write Gherkin criteria for the top functional requirements, in **Section 8**:

- 3 main scenarios (happy path)
- 2 exception/edge-case scenarios

```gherkin
Scenario: <title>
  Given <precondition>
  When  <action>
  Then  <expected result>
```

---

## Step 6: Generate Open Questions

Collect unresolved items from USER INPUT and HEARING NOTES into **Section 9**:

- Items the user explicitly marked undecided
- Contradictions or ambiguities found in analysis
- Decisions deferred to later phases
- Every EARS element marked `[MISSING]` in Step 1D

Format: table `Question | Type | Impact Area | Owner`.
Add one row per `[MISSING]` element:

| Question                                                       | Type       | Impact Area | Owner |
| -------------------------------------------------------------- | ---------- | ----------- | ----- |
| REQ-F-NNN: GIVEN condition is not specified                    | EARS/GIVEN | FR scope    | TBD   |
| REQ-F-NNN: trigger type (WHEN/WHILE/NOT DO/WHERE) is ambiguous | EARS/type  | FR behavior | TBD   |
| REQ-F-NNN: expected system response (THEN) is not specified    | EARS/THEN  | FR outcome  | TBD   |
