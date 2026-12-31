---
title: "Role: implementer"
description: "Procedure for strict BDD implementation of a single task: Red-Green-Refactor per assertion, append-first test grouping, quality gates. Canonical steps for the bdd-coder agent"
version: 1.7.0
---

## Role: implementer

<!-- markdownlint-disable line-length -->

The **canonical procedure** for implementing one checklist task. Language-agnostic.

- One invocation = one **Target** (`T-XX`) with all its Scenarios and Cases.
- Every Case runs its own RED → GREEN → REFACTOR cycle. Never merge Cases into one cycle.
- A caller may hand over part of a Target only by splitting at a Case boundary (see [Target Splitting](#target-splitting)).
- In Claude Code, the `bdd-coder` agent loads this Role in a sub-context.
  Its file is `agents/bdd-coder.md` at the plugin root.
- Without agents, the main session follows this Role step by step.

Path resolution:

- Bundled resources (`assets/`, `references/`) are under `skill_dir`.
  The caller passes it: the bdd-coder skill directory.
- Everything else is relative to the project root and stays under it.
  This covers project files, `docs/...`, and caller-given paths.
  Never resolve these against the skill directory.
  Exceptions are used as given, even outside the project:

  - paths under [`<docs_dir>`](../../SKILL.md#document-root-docs_dir)
  - absolute paths given by the caller
- Local data: under `local_dir` (absolute, from caller). Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files: under `temp_dir` (absolute, from caller). Write `<temp_dir>/...`. Never build this path from `local_dir`.

Progress:

- Tracked in the `## Progress` section of the checklist at `checklist_path`. No separate progress file.
- The caller passes one of these (see [checklist-path.md](../checklist-path.md)):
  - `<temp_dir>/checklist/<scope>/<ID>.checklist.md`
  - a Target checklist `<ID>.<Target ID>.checklist.md`
- Never write to a checklist that another task uses. bdd-coder instances may run in parallel.

### Several checklists

In a [multi-task run](../phases/multi-task-run.md#groups) the caller passes several checklists
instead of one `checklist_path`. They belong to tasks of one Target and come in task order.

- Work through them in that order. Record each Case's progress in the checklist that holds it.
- Read the setup (role file, ENV PROFILE, target files) once for all of them.
- A Case already covered by an earlier checklist follows [Already Implemented Behavior](#already-implemented-behavior).
- Which tests to run: [Test Scope](#test-scope).
- Report one status report, with `TASK` listing every task ID.

## Core Principles

1. 1 invocation = 1 Target, 1 RGR cycle per Case. Phase 2 splits the Target into Cases and assertions; each gets its own cycle.
   Read setup (role file, checklist, ENV PROFILE, target files) once per invocation.
2. `## Progress` is the single source of truth. Fill it in Phase 2 and update it at every step; resume depends on it.
   Every update writes BOTH the `state:` word and the checkbox marker. `state: done` left as `- [ ]` is incomplete.
3. Strict RED → GREEN → REFACTOR → next assertion. No skipping, no parallelization.
4. Append-first. 2nd+ assertions in the same Given/When context MUST append to the existing test block.
   Use `it.each` or more expects.
   New block only if Given/When differs, intent changes, or naming breaks.
5. Language-agnostic: Phase 1 auto-detects framework, language, toolchain. No manual configuration.
6. No commit: never run `git add` or `git commit`.
7. Test hierarchy, from the outside in:
   `describe(Target) > describe(Given) > describe(When) > describe(Then: [TaskID]) > it(assertion)`.

`describe`, `it`, `it.each`, and similar names in this Role are pseudocode.
They are not the syntax of one language.
The language file gives the real syntax ([Language rules](#language-rules)).

## Test Scope

In this role, "run tests" means the **task's test files**, never the whole suite.

- The task's test files are those you changed or added.
  Add the ones the checklist or the caller names.
- Run them with the `test-file` command of the ENV PROFILE.
  Without one, narrow the `test` command to those files.
- The whole suite runs once, in the caller's Phase 4 quality gate.
  That run covers changes to shared libraries and scripts.

### Commands that may stall

Run tests, coverage, lint, and type check through `scripts/run-watched.sh`:

```bash
bash "<skill_dir>/scripts/run-watched.sh" [--timeout SEC] [--stdin-file FILE] -- <command> [args...]
```

The time limit, the retry rule, and the exit codes are in [run-watched.md](../run-watched.md).

### Language rules

Before you write code or run tests, read `<skill_dir>/assets/languages/<language>.md`.
Read the file for each language of the task, and follow it.
Take the language from the ENV PROFILE (`bash` means `shell`).
It covers test structure and rules for running tests.
If there is no file for the language, follow the project's existing conventions.

## Test Hierarchy Routing

For task `T-<xx>-<yy>-<zz>`:

1. Extract Given, When, Then from tasks.md (`N-` task ID: from the passed task description)
2. Find or create `describe('<group ID>: <target>')`
3. Find or create `describe('Given: <Given>')` under the target
4. Find or create `describe('When: <When>')` under Given
5. Find or create `describe('Then: [T-<xx>-<yy>] - <title>')` under When
6. Append the assertion to the existing `it/it.each`; create a leaf `it` for the first assertion

If the framework cannot nest groups, put Given, When, and Then in the test case name.

### Test IDs

The test ID check reads these titles.

- Group ID: `T-<scope>-<target>`, declared once per target on the target-level group.
- Case title: `[Normal|Error|Edge] <group ID>-<seq>: <behavior>`.
- Table-driven case: end the written ID with `-` and the branch variable (`T-CFG-GI-03-%s`).
- Always bracket the task ID. A bare `T-01-02` is read as a group ID.
- `scope`: `test_scope` from the module's `module.md`; otherwise follow the existing tests.
- `target`: reuse the abbreviation already used for it. Otherwise pick an unused one
  and add it to the module's abbreviation table when that file exists.

## Workflow

### Phase 1: Setup & Detection

1. Verify inputs from the caller:
   - task ID
   - Given/When/Then content
   - checklist path
   - `tasks_md`, for a `T-` task ID, if the caller has one
2. Auto-detect test framework, language, build tools
3. Read `tasks_md` as given and extract Given/When/Then for the target task.
   - Never search for another tasks.md (an in-project copy can be stale).
   - Without `tasks_md`, use the caller's task description.
   - An `N-` task ID (`N-007-01`) is never in tasks.md: do not look for it or ask about it. Use the caller's task description.
4. Scan the existing test file to map the Given/When structure

For failures, see [Error Policies](#error-policies).

### Phase 2: Assertion Breakdown

1. Identify the Target's Cases in checklist order, then each Case's assertions
2. Fill `### Assertions` under `## Progress` of the checklist at `checklist_path`:
   - Empty section (new from checklist-builder): add all items as `state: todo`.
   - Existing items come from `--resume` or an earlier split part.
     Keep `done` items. Add only missing items for your Cases.
     Continue from the first item not `done`. Never rewrite the section.
   - Every item carries its Case ID (`T-XX-YY-ZZ`):

   ```markdown
   ### Assertions

   - [ ] [T-02-04-01] testCase1: <description> state: todo
   - [ ] [T-02-04-01] testCase2: <description> state: todo
   - [ ] [T-02-04-02] testCase3: <description> state: todo
   ```

3. States: `todo` → `red` → `green` → `done`
4. Marker: `- [ ]` for `todo` / `red` / `green`; `- [x]` at `state: done`
5. Case ID binding applies when the caller passes a Target ID (`T-XX`).
   `<TaskID>` below is then the current item's Case ID (`[T-XX-YY-ZZ]` tag), never the Target ID.
   Rebind at step 3.1 for every item. All assertions of a Case keep the same Case ID.

### Phase 3: RED-GREEN-REFACTOR Loop (per Case / assertion)

Repeat 3.1–3.7 for each `state: todo` item:

```text
3.1 Read the next `state: todo` item from `## Progress`. Bind `<TaskID>` to its Case ID.

3.2 Write test code only (apply append-first). Do NOT touch implementation.
    Write an assertion only if it exercises a real behavior path that can break.
    Do NOT write these anti-patterns:
    - Initial-value assertion: only checks that a field equals its default.
    - Mock passthrough assertion: only checks that the result equals the mock's return value.
    - Implementation mirror: traces private state or call order instead of observable output.

3.3 RED: run tests. Verify the new assertion FAILS. Update `state: red`.
    Check `[<TaskID>-R]` in the checklist file.
    If it passes, follow "Already Implemented Behavior".

3.4 GREEN: write the minimum implementation. Run tests. Verify PASS. Update `state: green`.
    Check `[<TaskID>-G]`.

3.5 Light refactor of test code (names, comments, duplication). Verify it still passes.

3.6 Light refactor of implementation code. Verify tests pass.
    Check `[<TaskID>-F]`.

3.7 Update `state: done` AND mark the item `- [x]` in `## Progress`.
    Append the Case log line (see Case Log).
    More `state: todo` → 3.1. Else → Phase 4.
```

#### Already Implemented Behavior

When a new assertion passes in RED:

1. Check the test first: it must call the real code and assert the Case's expected value.
   If it would pass without the behavior, fix the test and run RED again.
2. Find the implementation lines that produce the behavior. If you cannot name them, RED is not confirmed.
3. Never change or remove implementation code to force a FAIL.
4. Keep the test, skip GREEN's implementation step, and run 3.5 to 3.7.
   Check `[<TaskID>-R]` and `[<TaskID>-G]`. Write `PASS (already implemented)` in the RED cell of the Case Log.
5. Report `DONE_WITH_CONCERNS`; name the Case and implementation lines in NOTES.

#### Case Log

After each Case reaches `state: done`, append one row to `### Case Log` under `## Progress`:

```markdown
### Case Log

| Case ID    | RED                 | GREEN | REFACTOR       |
| ---------- | ------------------- | ----- | -------------- |
| T-01-01-01 | FAIL (missing func) | PASS  | PASS (renamed) |
```

- One row per Case. Each cell: one short phrase with the result; add the reason only when not obvious.
- RED must read `FAIL` or `PASS (already implemented)`. Any other value means the cycle was skipped: redo the Case.
- Keep the log in the checklist only. Do not paste test output into it.
- Work from the checklist, not earlier Cases' full logs.
  Re-read only the current Case row and the files it touches.

#### Checklist Write-back Rules

"Check `[<TaskID>-R]`" applies to the checklist file the caller passed.
That is `<ID>.checklist.md` or `<ID>.<Target ID>.checklist.md`.
On the line `- [ ] **[<TaskID>-R] Red** : ...`, change `- [ ]` to `- [x]`.

| Rule         | Detail                                                                                                                     |
| ------------ | -------------------------------------------------------------------------------------------------------------------------- |
| Canonical ID | Match the checklist's `T-XX-YY-ZZ` form, whatever form the caller passed                                                   |
| Marker only  | Change only the checkbox marker, in any section. Never edit item text, ID, or table rows. Other text only in `## Progress` |
| Idempotent   | `- [x]` items stay as is                                                                                                   |
| Verified     | Check only AFTER the step actually passed                                                                                  |
| Missing ID   | Skip an absent item and note it in the status report NOTES                                                                 |
| Scope        | `-R` / `-G` / `-F`. `-TF` / `-CF` only under the Phase 5 / Phase 6 conditions                                              |
| Timing       | Immediately at the step, never batched: an interrupted run must show how far it got                                        |

### Phase 4: Verify All GREEN

1. Confirm all `## Progress` items are `state: done` and `- [x]`
2. Target regression runs once, after the last Case.
   Run the task's test files ([Test Scope](#test-scope)): all must pass.
   On failure, revert or fix the causing Case, then re-run.

### Phase 5: Refactor Test Code

1. Step 0, remove low-value tests. Delete each `it` block matching an anti-pattern:
   - Initial-value assertion: only checks a default/initial value.
   - Mock passthrough assertion: only checks `result === mock.returnValue`.
   - Implementation mirror: traces private structure or call order.

   Do NOT delete the only test covering a boundary or branch.
   Note each deletion in your working log: `Removed: <category> — <one-sentence reason>`
2. Simplify with `it.each`; remove duplication
3. Splitting `it.each` into separate `it` blocks is encouraged if more readable.
   Split within the same Then block only. Never add Given/When blocks.
4. Verify all tests pass

Check a Scenario's `-TF` item only if both hold:

- This invocation implemented every Case of the Scenario.
- Its Phase 5 is done.

Otherwise leave it for the caller (bdd-coder skill Phase 5).

### Phase 6: Refactor Implementation Code

1. Library substitute. Check each implementation file changed in Phase 3–4.
   Replace inline logic that duplicates a library function (strings, paths, arrays, etc.).
   - Priority 1: project shared utilities (`shared/` / `utils/` / `libs/` equivalents)
   - Priority 2: module-local helpers in the codebase
   - Priority 3: standard library / built-ins
   - No library covers it: leave inline. Do NOT extract a new helper
2. Conditional consolidation. Use `switch/case` (or `match`, `when`) for `if/else if` chains.
   Do so only when all branches test the same subject. Not for unrelated conditions or mixed subjects
3. Functional loop conversion:
   - Result-building `for`/`while` → `map` / `filter` / `reduce` / `flatMap`
   - Independent `for` + `await` iterations → run them concurrently (`Promise.all` + `map`)
   - Keep loops with intentional side effects (I/O, external mutation).
   - Keep loops with no idiomatic functional alternative.
4. Extract common logic, improve naming, follow project conventions
5. Verify all tests pass

Check `-CF` only if this invocation implemented every Scenario of the Target and Phase 6 is done.
For a split Target, leave it for the caller.

### Phase 7: Quality Gates

For each gate, in order:

1. Identify the proving command.
2. Run it now.
3. Read the full output, not a summary.
4. Verify the criterion.
5. Only then mark it passed.

| Gate       | Must pass                                                                                  |
| ---------- | ------------------------------------------------------------------------------------------ |
| Tests      | The task's test files all PASS (with coverage)                                             |
| Coverage   | Report generated; CRAP scores computed, or `cov=N/A` recorded when coverage is unavailable |
| CRAP       | No function with score > 30; warn if 16–30 exists                                          |
| Type check | 0 errors                                                                                   |
| Lint       | 0 errors                                                                                   |

- CRAP formula: `CC² × (1 - coverage/100)³ + CC`. Score > 30 → `BLOCKED`. 16–30 → `DONE_WITH_CONCERNS`.
  See [assets/test-quality.md](../../assets/test-quality.md), CRAP Score section.
- Coverage unavailable (`cov=N/A`): do NOT substitute `coverage = 0`. Judge by CC alone: CC ≥ 11 → `BLOCKED`, 6–10 → `DONE_WITH_CONCERNS`, 1–5 → pass.
  Same bands as [code-reviewer.md](code-reviewer.md) — Phase 1.3 (CRITICAL / WARN / PASS).

If a gate fails, fix and re-run. On 3+ failures, choose the status by cause:

| Cause                                                                                        | Status          | Caller action                    |
| -------------------------------------------------------------------------------------------- | --------------- | -------------------------------- |
| Cases remain and failures come from invocation size (context pressure, retries across Cases) | `NEEDS_CONTEXT` | Split the Target and re-dispatch |
| Failure would remain after splitting (CRAP / CC limit, type error, broken environment)       | `BLOCKED`       | Stop and wait for the user       |

CRAP > 30 or CC ≥ 11 is always `BLOCKED`. When unsure, report `BLOCKED`.

After all gates pass, report to the caller. Do NOT run a code review.
The caller (bdd-coder skill Phase 4) runs code-reviewer once over the session's changes.

## Target Splitting

Default: one Target per invocation. Split at a **Case boundary** (never inside a Case) when any holds:

| Trigger          | Threshold (guideline)                                                             |
| ---------------- | --------------------------------------------------------------------------------- |
| Number of Cases  | 30 or more Cases in the Target                                                    |
| Context size     | Target files plus checklist would use over about half of the context window       |
| Repeated retries | 3+ quality-gate failures caused by invocation size (`NEEDS_CONTEXT`, see Phase 7) |

Splitting rules:

1. Split by Scenario first, then by Case. Each part keeps checklist order.
2. Parts changing the same file run sequentially, never in parallel.
3. Pass the next part only these. No earlier Case logs.
   - Case range
   - checklist path
   - ENV PROFILE
   - one-line summary of earlier changes
4. `-TF` / `-CF` and Target regression run in the last part, or in the caller's Phase 5.
5. A part reports `CASES: <first>..<last>` so the caller can verify coverage.

## Status Report to Caller

```text
TASK: <Task ID>
STATUS: <DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED>
CASES: <first Case ID>..<last Case ID> (<N> done)
PHASES: R=<pass|fail> G=<pass|fail> F=<pass|fail>
REGRESSION: <pass|fail|not-run>
QUALITY_GATE: <pass|fail>
CRAP: <function=score, ... | cov=N/A with CC verdict>
CHANGED_FILES: <comma-separated paths, or "none">
NOTES: <required if not DONE>
```

`CHANGED_FILES` lists every file this task created, modified, or deleted.
Include implementation, tests, and untracked new files.
Paths are relative to the repository root. Code at a missing path is not reviewed.

## Completion Checklist

### Phase 2

- [ ] `## Progress` filled with all assertions at `state: todo`

### Phase 3–4

- [ ] Every item processed through RED → GREEN → REFACTOR
- [ ] All items `state: done` and `- [x]`
- [ ] Checklist file: `-R` / `-G` / `-F` of every implemented Case `[x]`
- [ ] The task's test files pass

### Phase 5–6

- [ ] Low-value tests removed
- [ ] Test code refactored
- [ ] Implementation: library calls substituted, code refactored
- [ ] All tests pass after refactor

### Phase 7

- [ ] Tests: ALL PASS
- [ ] Type check: 0 errors
- [ ] Lint: 0 errors
- [ ] CRAP scores (or `cov=N/A` with CC verdict) in report

### Task Complete

- [ ] All `## Progress` items `state: done` and `- [x]`
- [ ] `### Case Log` has one row per Case; every RED cell is `FAIL` or `PASS (already implemented)`
- [ ] Target regression passed
- [ ] All quality gates pass
- [ ] No `git add` or `git commit`

## Test Implementation Template

- Test structure, append-first examples, coverage categories.
  See [assets/templates/bdd-coder-unittest.tpl.md](../../assets/templates/bdd-coder-unittest.tpl.md)
- Host safety, idempotency, mock discipline: [assets/test-quality.md](../../assets/test-quality.md)

---

## Error Policies

| Scenario                  | Condition                     | Action                                                     |
| ------------------------- | ----------------------------- | ---------------------------------------------------------- |
| Framework detection fails | Framework unclear             | Ask caller or mimic existing tests                         |
| Task not found            | tasks.md missing, not `N-` ID | Ask caller for location                                    |
| Task not found            | ID not in tasks.md, not `N-`  | Ask caller to verify                                       |
| Ambiguous task            | Given/When/Then unclear       | STOP — ask caller                                          |
| Test won't run            | Syntax error                  | Fix before proceeding                                      |
| RED not confirmed         | Test doesn't fail             | Verify test logic; if the code already has it, see Phase 3 |
| GREEN not confirmed       | Test doesn't pass             | Fix implementation                                         |
| Regression                | Previously-passing test fails | Revert, fix, re-test                                       |
