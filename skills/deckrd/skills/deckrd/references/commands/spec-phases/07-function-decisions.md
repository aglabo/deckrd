---
title: "spec Phase 7: Public Function Interface Decision Loop"
description: Confirm the public functions this module exposes as its external API
---

<!-- markdownlint-disable line-length -->

## Phase 7: Public Function Interface Decision Loop (max 3 rounds)

## Standalone Invocation

```bash
/deckrd spec --phase function-decisions
```

## Preconditions

| Input                 | Source  | If missing                                 |
| --------------------- | ------- | ------------------------------------------ |
| CONFIRMED DESIGN      | Phase 4 | Read from Context Ledger; else run Phase 4 |
| EXTERNAL DESIGN NOTES | Phase 5 | Read from Context Ledger; else run Phase 5 |

## Steps

Before generating specifications, identify and confirm the public functions.
They are the module's external API.

### Step 7-1: Extract Public Function Candidates

From CONFIRMED DESIGN and Phase 5 (Component Boundary Analysis), identify:

- Entry points called by other modules or users
- Command/subcommand handlers exposed as CLI
- Callback or event handler signatures required by callers
- Functions that form the module's contract boundary

### Step 7-2: Ask Function Interface Questions

Ask the user to confirm or decide each candidate.

**Rules**:

- Ask **at most 3 questions per round**
- Prefer concrete naming proposals or Yes/No
- Accumulate confirmed decisions as **FUNCTION DECISIONS**

Example:

```bash
[Function Interface] The spec identifies one main entry point for processing.
Q1. What should the public function be named?
    A) process_input  B) run  C) execute  D) Let me name it myself

Q2. Should the function accept options as a separate parameter?
    Yes (options object) / No (embed in main parameter)

Q3. What should the function return on success?
    A) Result object  B) Exit code (integer)  C) Boolean
```

**Termination conditions** (stop when either is met):

1. User responds with "十分" (enough) / "以上です" (that is all) / "OK" / "done" or equivalent
2. All identified entry points have confirmed names and signatures

### Step 7-3: Summarize Function Decisions

Compile as a **FUNCTION DECISIONS** block:

```text
FUNCTION DECISIONS:
- process_requirements(input_path, options): entry point for processing; returns Result
- validate_input(content): validates raw input; returns ValidationResult or error
- format_output(result, lang): formats result for display; non-fatal on unsupported lang
```

## Output

Append **FUNCTION DECISIONS** to the Context Ledger.

## Next Phase

[Phase 8: Split Assessment](08-split-assessment.md)
