---
title: "Deckrd Rule: BDD Development Cycle (RGR Cycle)"
description: "Triggers, exemptions, and phase gates of the BDD RGR cycle, and delegation to the bdd-coder skill"
version: 1.4.0
---

## Deckrd Rule: BDD Development Cycle (RGR Cycle)

## Triggers

You MUST run the BDD RGR cycle for this work.

| Work type   | Examples                                        |
| ----------- | ----------------------------------------------- |
| New feature | New function, class, or module                  |
| Bug fix     | Error in existing logic                         |
| Refactoring | Internal restructuring, external spec unchanged |

## Exemptions

Outside the RGR cycle:

- Changes only to `.md` files, docstrings, or comments
- Changes only to configuration files
- Pure formatting by a formatter
- Updates to auto-generated files

### Special case: file moves

For a pure move with no content change, these steps may replace the full cycle.

1. Move the file and fix import paths.
2. Run the tests of the moved file and of its importers. Confirm there is no regression.

**Apply the normal RGR cycle to any logic changed during the move.**

## RGR cycle steps

Run tests at the end of each phase and confirm the condition to advance.
In these steps, run only the changed or added test files.
The whole suite runs once per run, in the Phase 4 quality gate of bdd-coder.
Never advance across multiple phases without running tests.

| Phase    | Action                           | Condition to advance      |
| -------- | -------------------------------- | ------------------------- |
| Red      | Write the test                   | Confirmed the test FAILs  |
| Green    | Write the minimal implementation | Confirmed the test PASSes |
| Refactor | Clean up the code                | Confirmed it still PASSes |

### Phase 1: Red (test first)

1. Fix the interface (signature) under test.
2. Create the test file per project conventions.
   Structure it per [Testing Guidelines](deckrd-rule-testing-guidelines.md).
3. Confirm the test fails (implementation missing or value differs).

### Phase 2: Green (minimal implementation)

1. Write the minimum code that passes the test.
   - Passing beats correct design here.
   - Remove temporary hardcoding and the like in the next phase.
2. Confirm the changed tests pass.

### Phase 3: Refactor (clean up)

1. Clean up without breaking tests.
   - Comply with [Coding Guidelines](deckrd-rule-coding-guidelines.md).
   - Replace hardcoded values with types and constants.
   - Extract duplicated logic.
2. Check and fix formatting.
3. Confirm the changed tests still pass.

Run tests and formatting per [Runners](deckrd-rule-runners.md).

## BDD implementation skill

**You MUST run any work that needs the RGR cycle through the `/bdd-coder:bdd-coder` skill.**

- Do not write code outside the skill.
- Also use the skill for file moves and import path changes (see the file move special case).
- Do not start the `bdd-coder` agent directly.
  The skill builds the checklist, starts the agent, and runs the code review.

### When to invoke the skill

| Situation                                              | Action                        |
| ------------------------------------------------------ | ----------------------------- |
| Starting a new feature, bug fix, or refactoring        | Invoke `/bdd-coder:bdd-coder` |
| A file move requires import path fixes                 | Invoke `/bdd-coder:bdd-coder` |
| About to advance to the next phase while tests are RED | Stop and ask the user         |

### Input to the skill

Pass a Task ID, or a natural-language instruction.

A natural-language instruction only produces a task list with `N-` IDs.
Run one of those IDs to implement it. Include in the instruction:

- Work type (new feature / bug fix / refactoring / file move)
- Target file and function or class names
- Expected behavior (Normal / Error / Edge cases)
- Existing test file path, if any
- Test command

### 1 delegation = 1 task

**Delegate one task, verify it, then delegate the next.**

Exception, several tasks in one run (`N-007-*`, `T01-01..03`): keep quality and cut the overhead.

| Step        | Rule                                                              |
| ----------- | ----------------------------------------------------------------- |
| Delegation  | One bdd-coder agent for the consecutive tasks of the same Target  |
| Checklist   | One checklist-builder call per task; pass them all to that agent  |
| RGR         | One Case at a time, RED confirmed. Never batch Cases              |
| Tests       | Changed test files per Case; whole suite once after the last one  |
| Gates       | Lint, type check, test ID and abbreviation checks once per Target |
| Code review | Once, after the last Target, over the whole diff                  |

Procedure: `references/phases/multi-task-run.md` of the bdd-coder skill.

- Do not pass material containing other tasks (in the exception above: other Targets).
  - A passed checklist file MUST list only the current task.
  - Otherwise bdd-coder implements them too, even when told "only one".
- Right after delegation, verify the actual change scope.
  Check the diff, not bdd-coder's self-report.

  ```bash
  git status --short
  git diff --stat HEAD -- <対象ディレクトリ>
  ```

- If unexpected files changed, report to the user before delegating the next task.

## Common Rationalizations

| Excuse                                                  | Rebuttal                                                                                 |
| ------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| I will write the tests together after checking behavior | Tests written afterward trace the implementation and do not prove the expected behavior  |
| Too simple to need a test                               | Simple code grows complex later. A test records the expected behavior                    |
| I checked it manually, so that is enough                | A manual check leaves nothing behind. You will not notice when the next change breaks it |
