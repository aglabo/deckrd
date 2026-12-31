---
title: "spec Phase 5: External Design Dialogue"
description: Formalize the external specification through a structured internal design dialogue
---

<!-- markdownlint-disable line-length -->

## Phase 5: External Design Dialogue

## Standalone Invocation

```bash
/deckrd spec --phase design-dialogue
```

## Preconditions

| Input            | Source  | If missing                                 |
| ---------------- | ------- | ------------------------------------------ |
| CONFIRMED DESIGN | Phase 4 | Read from Context Ledger; else run Phase 4 |

## Steps

Formalize the external specification by answering the questions below yourself.
Do not ask the user in this phase. Record what you cannot decide as "Unresolved" in Step 5-5.

### Step 5-1: Component Boundary Analysis

For each unit in CONFIRMED DESIGN:

- What is its single responsibility?
- What input must it receive (type, format, constraints)?
- What output must it produce (type, format, success/failure semantics)?
- What observable side effects does it have?

### Step 5-2: Interface Contract Definition

Per unit:

```bash
Unit: <name>
  Pre-conditions:  <what must be true before invocation>
  Post-conditions: <what is guaranteed after successful invocation>
  Invariants:      <what never changes>
  Error cases:     <what triggers failure and what is returned/thrown>
```

### Step 5-3: Cross-Unit Interaction Analysis

Identify:

- Data flow between units (output of A → input of B)
- Ordering constraints (B must run after A)
- Shared state or resources
- Failure propagation (if A fails, what happens to B?)

Express interactions as an ASCII component diagram:

```text
+----------+     +----------+     +----------+
|  Unit A  | --> |  Unit B  | --> |  Unit C  |
+----------+     +----------+     +----------+
                      |
                      v
                 +----------+
                 |  Unit D  |
                 +----------+
```

- Use `+--+` for box corners, `|` for vertical sides, `-` for horizontal sides
- Use `-->` for directed data flow
- Branch vertically with `|` pipe and `v` arrow
- ASCII diagrams ONLY. Mermaid, PlantUML, and SVG are PROHIBITED

### Step 5-4: Edge Case Enumeration

Per unit:

- Boundary values (empty input, maximum size, null)
- Concurrent access (if applicable)
- Partial failure scenarios
- State inconsistency scenarios

### Step 5-5: External Design Summary

Compile into **EXTERNAL DESIGN NOTES**:

```text
EXTERNAL DESIGN NOTES:
- Unit contracts: [structured list from Step 5-2]
- Interaction map: [data flow and ordering from Step 5-3]
- Edge cases: [enumerated list from Step 5-4]
- Unresolved: [items that could not be determined without user input]
```

## Output

Append **EXTERNAL DESIGN NOTES** to the Context Ledger.

## Next Phase

[Phase 6: External API Decision Loop](06-api-decisions.md)
