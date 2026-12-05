---
title: "spec Phase 4: User Review & Feedback Loop"
description: Present the design draft to the user and iterate until it is confirmed
---

<!-- markdownlint-disable line-length -->

## Phase 4: User Review & Feedback Loop (max 3 rounds)

## Standalone Invocation

```bash
/deckrd spec --phase user-review
```

## Preconditions

| Input        | Source  | If missing                                 |
| ------------ | ------- | ------------------------------------------ |
| DESIGN DRAFT | Phase 3 | Read from Context Ledger; else run Phase 3 |

## Steps

### Step 4-1: Present Summary

```bash
[Design Review]

Feature decomposition:
  1. <unit-1>: <one-line description>
  2. <unit-2>: <one-line description>

Architecture fit:
  <brief description>

Risks / open questions:
  - <risk-1>
  - <risk-2>

Does this direction look correct? (Y / feedback)
```

### Step 4-2: Collect Feedback

On feedback:

- Identify the part of DESIGN DRAFT to revise
- Ask EXACTLY 1 clarifying question per round. No exceptions.
- Apply confirmed changes
- Return to Step 4-1

**Termination conditions** (stop when either is met):

1. User approves with "Y" / "OK" / "承認" (approve) / "done" or equivalent
2. 3 rounds completed: record remaining disagreements in Open Questions

Store the confirmed state as **CONFIRMED DESIGN**.

## Output

Append **CONFIRMED DESIGN** to the Context Ledger.

## Next Phase

[Phase 5: External Design Dialogue](05-design-dialogue.md)
