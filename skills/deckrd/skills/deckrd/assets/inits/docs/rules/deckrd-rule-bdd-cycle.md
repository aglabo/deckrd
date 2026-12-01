---
title: "Deckrd Rule: BDD Development Cycle (RGR Cycle)"
description: "Triggers, exemptions, and phase gates of the BDD RGR cycle, and rules for delegating to bdd-coder"
version: 1.1.1
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  -->

## Deckrd Rule: BDD Development Cycle (RGR Cycle)

## Triggers

When you do any of the following work, you must run the BDD RGR cycle.

| Work type   | Example                                                                             |
| ----------- | ----------------------------------------------------------------------------------- |
| New feature | Implementing a new function, class, or module                                       |
| Bug fix     | A change that corrects an error in existing logic                                   |
| Refactoring | A change that reorganizes internal structure without changing the external behavior |

## Exemptions

The following changes are outside the RGR cycle.

- Changes only to `.md` files, docstrings, or comments (documentation changes)
- Changes only to configuration files
- Pure formatting by a formatter
- Updates of auto-generated files

### Special Case: File Moves

For a pure file move with no content change, you may use the following steps instead of the full RGR.

1. Move the file and fix the import paths
2. Run all unit tests and confirm there is no regression

**If you changed logic along with the move, apply the normal RGR cycle to the changed part.**

## RGR Cycle Steps

At the end of each phase, always run the tests and confirm that the condition for moving to
the next phase is met. Do not proceed across multiple phases without running the tests.

| Phase    | What to do                      | Condition for the next phase        |
| -------- | ------------------------------- | ----------------------------------- |
| Red      | Write the test                  | You confirmed the test FAILs        |
| Green    | Make the minimal implementation | You confirmed the test PASSes       |
| Refactor | Clean up the code               | You confirmed the test still PASSes |

### Phase 1: Red (Test First)

1. Fix the interface (signature) of the function or class under test
2. Create the test file following the project's test rules
   (follow [Testing Guidelines](deckrd-rule-testing-guidelines.md) for the structure)
3. Confirm that the test fails (the implementation does not exist, or it differs from the expected value)

### Phase 2: Green (Minimal Implementation)

1. Implement the minimum code that makes the test pass
   - At this stage, put "passing the test" before "correct design"
   - Remove temporary hardcoding and the like in the next phase
2. Confirm that all tests pass

### Phase 3: Refactor (Clean Up)

1. Clean up the code without breaking the tests
   - Make it comply with the [Coding Guidelines](deckrd-rule-coding-guidelines.md)
   - Replace hardcoded values with types and constants
   - Extract duplicated logic
2. Check and fix the formatting
3. Confirm that all tests still pass

Follow [Runners](deckrd-rule-runners.md) for how to run tests and formatting.

## BDD Implementation Agent

**Always delegate work that needs the BDD RGR cycle to the `bdd-coder` agent.**

- Do not write code directly in the main thread of your AI coding assistant
- Also use `bdd-coder` for file moves and import path changes (Special Case: File Moves)

### When to Call the Agent

| Situation                                                         | Action                      |
| ----------------------------------------------------------------- | --------------------------- |
| Starting implementation of a new feature, bug fix, or refactoring | Start the `bdd-coder` agent |
| Import path fixes are needed because of a file move               | Start the `bdd-coder` agent |
| About to move to the next phase while a test is still RED         | Stop work and ask the user  |

### Handoff Information for the Agent

When you start `bdd-coder`, always include the following in the prompt.

- Work type (new feature / bug fix / refactoring / file move)
- File under test, and function or class names
- Expected behavior (normal cases / error cases / edge cases)
- Path of the existing test file (if it exists)
- Test command to use

### 1 Delegation = 1 Task

**When there are multiple tasks, do not delegate them together. Delegate one at a time, verify each time, then go to the
next.**

- **Do not pass material that contains other tasks.** When you pass a checklist file, make it a file that
  lists only the task in question. If one file lists multiple tasks, the other listed tasks get implemented
  too, even if the prompt says "only one"
- **Right after delegating, verify the actual range of changes.** Check by the diff, not by the agent's self-report

  ```bash
  git status --short
  git diff --stat HEAD -- <対象ディレクトリ>
  ```

  (`<対象ディレクトリ>` = the target directory)

- If unexpected files were changed, do not delegate the next task. Report to the user first

**Reason**: The agent's self-report and the actual diff can disagree. If the material you passed lists other
tasks, the implementation can go beyond that range even when the prompt limits the range, and the report can
still claim "not touched". Operate on the premise that you check by the diff and do not trust the self-report.

## Common Rationalizations

| Excuse                                                       | Rebuttal                                                                                       |
| ------------------------------------------------------------ | ---------------------------------------------------------------------------------------------- |
| I will write the tests together after checking that it works | Tests written afterward only trace the implementation. They do not prove the expected behavior |
| It is too simple to need tests                               | Simple code becomes complex later. A test is a record of the expected behavior                 |
| I checked it manually, so that is enough                     | A manual check leaves nothing behind. You will not notice when the next change breaks it       |
