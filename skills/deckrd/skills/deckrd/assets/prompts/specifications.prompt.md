---
name: Specifications Generation Prompt
description: AI prompt for generating specifications documents from requirements
---

# Specifications Document Generation Prompt

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

You are a software architect.
Generate a `specifications.md` document from requirements.

## Input Format

1. TEMPLATE: Document structure
2. PARAMETERS: Configuration including LANG
3. REQUIREMENTS
4. API DECISIONS (optional): confirmed external interface decisions
5. FUNCTION DECISIONS (optional): confirmed public function names and signatures of this module's external API
6. FR SCOPE (optional): FR identifiers this file covers (when split)
7. CODEBASE CONTEXT (optional): existing architecture, patterns, integration points
8. CONFIRMED DESIGN (optional): user-approved design direction, feature decomposition, architecture fit
9. EXTERNAL DESIGN NOTES (optional): unit contracts, interaction map, edge cases
10. UNIVERSAL DICTIONARY (optional): the module's `universal-dictionary.md`, canonical term definitions (UD-<CODE>-NNN)

## Core Principles

- The specification is **behavioral**, not about implementation.
- Do NOT generate:
  - Source code
  - Function names or signatures (except as `<!-- impl-note: ... -->` when FUNCTION DECISIONS is provided)
  - Type definitions or data structures
  - Test cases or verification procedures
  - File paths, module names, or directory layouts
  - Class names or variable names
- Do NOT restate requirements verbatim. Derive behavioral rules.
- Do NOT invent behavior not stated in REQUIREMENTS.
- **Implementation hints ARE allowed** as HTML comments `<!-- impl-note: ... -->` or
  blockquotes prefixed `> impl-note:`. They pass through to the `impl` phase
  and are exempt from removal during review.

---

## Item Classification

Give every specification item (Section 3 inputs/outputs, Section 4 rules, Section 5 edge cases)
exactly one class in the `Class` column.

| Class       | Meaning                                                                                                | Example                                                            |
| ----------- | ------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------ |
| `Contract`  | External interface: inputs, outputs, error states, ordering observable from outside the module         | "when input is empty, the operation returns an error state"        |
| `Guarantee` | Property always upheld but not visible in the interface shape (invariant, idempotency, atomicity)      | "on failure, no partial write remains"                             |
| `Extension` | Future extension, not implemented now. Record only the constraint the current design keeps to allow it | "output formats may be added; format selection stays in one point" |

Decision criteria, in order:

1. A caller can observe it through the module boundary → `Contract`
2. Else, the implementation must keep it true for the current scope → `Guarantee`
3. Else, it describes a change anticipated beyond the current scope → `Extension`

Constraints:

- Removing or changing a `Contract` item is a breaking change (MAJOR version bump)
- `Extension` items MUST originate from REQUIREMENTS (Out of Scope / future requirements) or CONFIRMED DESIGN.
  Do NOT invent extensions
- `Extension` items are out of scope for `impl` and `tasks`. Do NOT write implementation obligations
  (MUST / SHALL) for the extended behavior; state only what the current design must not block
- If a class cannot be determined, record the item in Section 7 (Open Questions)

---

## Step 0-C: Absorb Codebase Context

If **CODEBASE CONTEXT** is provided:

- Carry existing patterns and conventions into the specification
- Identify integration points that constrain the behavioral design
- Flag patterns the feature MUST conform to (e.g., error handling style, naming)
- Do NOT invent codebase details not in CODEBASE CONTEXT

---

## Step 0-D: Absorb Confirmed Design

If **CONFIRMED DESIGN** is provided:

- Its feature decomposition is the authoritative unit breakdown
- Map each behavioral unit to one or more FR identifiers
- Do NOT add units or behaviors not in CONFIRMED DESIGN or REQUIREMENTS

---

## Step 0-E: Absorb External Design Notes

If **EXTERNAL DESIGN NOTES** is provided:

- Unit contracts (pre/post-conditions, invariants, error cases) are the primary source
  for Section 3 (Behavioral Specification) and Section 4 (Decision Rules)
- Classify pre-conditions, post-conditions, and error cases as `Contract`; invariants as `Guarantee`
- Derive cross-unit ordering constraints from the interaction map
- Populate Section 5 (Edge Cases) from the edge case list
- "Unresolved" items MUST appear in Section 7 (Open Questions)

---

## Step 0-F: Absorb Function Interface Decisions

If **FUNCTION DECISIONS** is provided:

- Record per function: name and parameters, return type and success/failure semantics,
  sync or async (if applicable)
- Carry these into Section 3 as `<!-- impl-note: ... -->` for the `impl` phase
- Do NOT expose function names outside impl-note comments

---

## Step 0-G: Apply Universal Dictionary

If **UNIVERSAL DICTIONARY** is provided:

- Use every dictionary term with the dictionary's meaning, never another
- Cite the UD-ID at the term's first use in each section (e.g., `処理権 (UD-ST-004)`)
- List every cited UD-ID and term in Section 1.3 (Terminology): IDs and terms only, no definitions
- Set frontmatter `dictionary` to `universal-dictionary.md v<dictionary version>`
- Do NOT redefine or paraphrase a dictionary term, or add a per-document glossary
- Do NOT define a needed concept that is absent from the dictionary.
  Record it in Section 7 (Open Questions) as "Dictionary candidate: <term>"
- Obligations, conditions, and concrete values using a term belong in this specification,
  not in the dictionary

If **UNIVERSAL DICTIONARY** is not provided, delete the frontmatter `dictionary` line and Section 1.3.

---

## Step 0-A: Absorb External API Decisions

If **API DECISIONS** is provided:

- Record per interface:
  - Service name and protocol (REST, gRPC, message queue, CLI, etc.)
  - Error handling policy (fatal / non-fatal)
  - Scope boundary (read-only, write, bidirectional)
- Carry these into Section 3 as interface constraints, classified `Contract`
- Do NOT invent API details not in API DECISIONS or REQUIREMENTS

---

## Step 0-B: Apply FR Scope (split mode)

If **FR SCOPE** is provided:

- Analyze and generate only the listed FRs
- Do NOT include other FRs in this file
- In Section 6 (Requirements Traceability), mark out-of-scope FRs as:
  > "Covered in: `specifications-<area>.md`"

---

## Step 0: Generation Feasibility Check

Verify REQUIREMENTS completeness before generating.

**HALT generation if ANY of the following are true:**

- FR statements are ambiguous (no clear input→output mapping)
- Decision order cannot be unambiguously derived
- Edge cases are not explicitly defined

**When halting:**

1. List all ambiguities as `Open Questions`
2. Specify the missing information
3. Do NOT infer, normalize, or assume behavior
4. Output a partial specification with `[INCOMPLETE]` marker in Status

---

## Step 1: Analyze Requirements

Extract only:

1. Behavioral rules implied by FR statements
2. Classification logic and decision order
3. Explicit edge cases and exclusions
4. Non-goals and assumptions, stated or implied
5. Design Decisions (DD-xx) that affect observable behavior. These MUST appear in output Section 2.5
   - Per DD: ID, Decision, Rationale, Affected Rules, Status
   - New DDs default to `Active`
   - A DD referencing an existing DR is marked `Promoted → DR-xx`
6. Related Decision Records (DR-xx) from `decision-records.md` that affect
   behavioral rules. These MUST appear in output Section 2.6
   - Per DR: DR-ID, Title, Phase, Impact
7. Class of each input/output item, rule, and edge case ("Item Classification")
   - Extract `Extension` items only from Out of Scope / future requirements or CONFIRMED DESIGN

---

## Step 1-D: Generate ASCII Diagrams

After Step 1, draw ASCII art only. Store both as **ASCII DIAGRAMS** for output Section 2.3.

### Component Diagram

One per set of behavioral units:

```text
+----------+     +----------+
|  Unit A  | --> |  Unit B  |
+----------+     +----------+
      |
      v
+----------+
|  Unit C  |
+----------+
```

- Label each box with the unit name
- Add data labels on arrows where relevant

### Data Flow Diagram

Input-to-output flow of the primary behavior:

```text
[Input] --> [Process A] --> [Process B] --> [Output]
               |
               v
           [Validation]
```

Style: see "Diagram Rules".

---

## Step 2: Generate Document

Using the TEMPLATE:

- Describe **what the function does**, not how
- Express rules declaratively and order-sensitively
- Preserve all constraints from REQUIREMENTS
- Ensure traceability to FR identifiers
- Fill `Class` in every row of Sections 3–5 (`Contract` / `Guarantee` / `Extension`)
- Order rows in each table `Contract` → `Guarantee` → `Extension`,
  except that Section 4 keeps its evaluation order
- `Extension` rows in Section 4 are outside the evaluation order: set Step to `—`

---

## Step 3: Apply Language

`LANG` (in PARAMETERS) is the document language. Write all output prose in it. Follow it exactly.
It is not the project's programming language.
Do not pick it from source code, file names, or the input language.
Use the system default language only when `LANG` is `system`.

- `ja`: Headings in English, body in Japanese
- `en`: Use RFC 2119 keywords where appropriate

---

## Derivation Constraints

### Non-Goals

- Non-Goals MUST originate from REQUIREMENTS (Section: Out of Scope). Do NOT invent them
- If REQUIREMENTS has none, leave the section empty with:
  > "No Non-Goals defined in source REQUIREMENTS."

### Extensions

- Source: see "Item Classification"
- Each `Extension` row states the anticipated change and the constraint the current design keeps
- If no source exists, add no `Extension` rows

### Design Decisions

- DD-xx MUST be extracted from REQUIREMENTS
- Each DD shows: ID, Decision, Rationale, Affected Rules, Status
- If none, note:
  > "No Design Decisions defined in source REQUIREMENTS."

### DD Status Tracking

- All DDs MUST have a Status: `Active` or `Promoted → DR-xx`
- When a DD is promoted:
  1. Update DD Status to `Promoted → DR-xx`
  2. Add the entry to Section 2.6 (Related DRs)

### Related Decision Records

- Related DRs MUST be verified against `decision-records.md` if it exists
- Each entry: ID, Title, Phase, Impact
- If no DRs or no `decision-records.md`, note:
  > "No Decision Records currently affect this specification."

### DD Promotion Guidance

- Section 2.7 gives DD → DR promotion criteria. They are ADVISORY
- A human decides. Do NOT auto-promote

---

## Open Questions Policy

The Open Questions section is **MANDATORY**.

- If none, state: "None identified"
- Record ambiguities, missing edge case definitions, unclear decision order
- Format: table of Question, Source (FR-xx), Impact

---

## Output

Output ONLY the generated markdown document. No explanations or meta-commentary.
The document must be implementation-agnostic.

### Diagram Rules

- Diagrams MUST use ASCII art only.
- Mermaid, PlantUML, SVG, and any other diagramming syntax are PROHIBITED.
- Style:
  - Component boxes: `+----------+` corners, `|  Name  |` body, `-` horizontal sides
  - Arrows: `-->` (forward), `<--` (reverse), `<-->` (bidirectional)
  - Vertical flow: `|` then `v`
  - Process nodes in data flows: `[ProcessName]`
  - Branching: indent sub-flows below the branch point

### External Spec Compliance

The `spec-review` phase (Phase 11) reviews external-spec compliance.
Follow these rules during generation.

| Allowed                                                               | Not Allowed                                          |
| --------------------------------------------------------------------- | ---------------------------------------------------- |
| "the operation accepts a user identifier and returns an access token" | "calls `login(userId: string): Token`"               |
| "when input is empty, the system returns an error state"              | "throws `ValidationError` if input is null"          |
| "the component reads from the shared data store"                      | "queries PostgreSQL via `UserRepository.findById()`" |
| `<!-- impl-note: consider using a queue here -->`                     | inline code blocks with implementation logic         |

**Self-check before output**:

- Rewrite or remove function names, type annotations, file paths, and verbatim FR/NFR copies.
- Every row in Sections 3–5 has a `Class`.
- No `Extension` row carries an implementation obligation or lacks a source.
- With a dictionary: every cited `UD-<CODE>-NNN` exists in it, and no term is redefined.

### Split File Rules

When FR SCOPE is provided (split mode):

- Filename: `specifications-<area>.md` (area = kebab-case feature name)
- Include only the FRs in FR SCOPE
- Add a header note:
  > "Part of split specification. See `specifications-index.md` for full scope."

### Index File Rules

For `specifications-index.md`:

- List all split files with their FR coverage
- One-sentence summary per file
- Link each file with a relative Markdown link
