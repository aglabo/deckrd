---
title: "spec Phase 3: Design Direction Drafting"
description: Draft a design direction from requirements, codebase context, and prior art
---

<!-- markdownlint-disable line-length -->

## Phase 3: Design Direction Drafting

## Standalone Invocation

```bash
/deckrd spec --phase design-draft
```

## Preconditions

| Input            | Source  | If missing                                 |
| ---------------- | ------- | ------------------------------------------ |
| REQ SUMMARY      | Phase 1 | Read from Context Ledger; else run Phase 1 |
| CODEBASE CONTEXT | Phase 1 | Read from Context Ledger; else run Phase 1 |
| PRIOR ART        | Phase 2 | Read from Context Ledger; else run Phase 2 |

Do not read `<temp_dir>/deckrd-work/codebase-context.md` or `prior-art.md`.
All modules share them, so after a module switch they hold the previous module's results.

## Steps

From REQ SUMMARY + CODEBASE CONTEXT + PRIOR ART, draft:

1. Feature decomposition: distinct behavioral units
2. Architecture fit: mapping onto the existing structure
3. Interface design: inputs, outputs, side effects per unit
4. Constraint mapping: NFRs / DRs that constrain the design
5. Risk / ambiguity list: points needing user input
6. ASCII diagram: initial component diagram of unit relationships:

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

   ASCII diagrams ONLY. Mermaid, PlantUML, and SVG are PROHIBITED.

Store as **DESIGN DRAFT**:

```text
DESIGN DRAFT:
- Behavioral units: [unit-1, unit-2, ...]
- Architecture fit: ...
- Interface sketch: ...
- Constraints: ...
- Risks / ambiguities: [list]
```

## Output

Append **DESIGN DRAFT** to the Context Ledger.

## Next Phase

[Phase 4: User Review & Feedback Loop](04-user-review.md)
