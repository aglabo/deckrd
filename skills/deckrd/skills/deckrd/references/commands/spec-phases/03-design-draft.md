---
title: "spec Phase 3: Design Direction Drafting"
description: Draft a design direction from requirements, codebase context, and prior art
---

<!-- textlint-disable
    ja-technical-writing/no-exclamation-question-mark,
    ja-technical-writing/sentence-length,
    ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## Phase 3: Design Direction Drafting

## Standalone Invocation

```bash
/deckrd spec --phase design-draft
```

## Preconditions

| Required input   | Produced by | If missing                                            |
| ---------------- | ----------- | ----------------------------------------------------- |
| REQ SUMMARY      | Phase 1     | Read from the Context Ledger. If missing, run Phase 1 |
| CODEBASE CONTEXT | Phase 1     | Read from the Context Ledger. If missing, run Phase 1 |
| PRIOR ART        | Phase 2     | Read from the Context Ledger. If missing, run Phase 2 |

Do not read `<temp_dir>/deckrd-work/codebase-context.md` or `prior-art.md`, because all modules share them.
After the active module is switched, the survey results of the previous module remain in them.

## Steps

Using REQ SUMMARY + CODEBASE CONTEXT + PRIOR ART, draft a design direction:

1. Feature decomposition — break the requirements into distinct behavioral units
2. Architecture fit — how the feature maps onto the existing structure
3. Interface design — what inputs, outputs, and side effects each unit has
4. Constraint mapping — which NFRs / DRs constrain the design
5. Risk / ambiguity list — unclear points that need user input
6. ASCII diagram — draw an initial component diagram showing unit relationships:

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

   ASCII diagrams ONLY — Mermaid, PlantUML, and SVG are PROHIBITED.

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
