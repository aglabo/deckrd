---
title: "Role: implementer"
description: "Procedure for strict BDD implementation of a single task: Red-Green-Refactor per assertion, append-first test grouping, quality gates. Canonical steps for the bdd-coder agent"
version: 1.0.0
---

## Role: implementer

<!-- textlint-disable
  ja-technical-writing/no-exclamation-question-mark,
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for implementing one checklist task. It is language-agnostic.

The unit of one invocation is **one checklist**: the Cases of one task-list item, which is a Scenario, or one Case for a Case ID.
Implement only the Cases of that checklist, even when their Target has more of them elsewhere.
Every Case still runs its own RED → GREEN → REFACTOR cycle. Cases are never merged into one cycle.
A caller may hand over part of a checklist only when it splits the checklist at a Case boundary (see [Checklist Splitting](#checklist-splitting)).

- Where agents are available, the `bdd-coder` agent (`agents/bdd-coder.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller. The skill may be installed outside the project, so never resolve these against the skill directory.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

Progress is tracked in the `## Progress` section of the checklist file passed by the caller (see Core Principles), normally
`<temp_dir>/checklist/<scope>/<ID>.checklist.md`.
`<ID>` and `<scope>` are defined in [checklist-paths.md](../checklist-paths.md#checklist-path).

## Core Principles

1. 1 invocation = 1 checklist, 1 RGR cycle per Case — Phase 2 splits the checklist into Cases and assertions.
   Each goes through its own RED-GREEN-REFACTOR cycle. Setup (role file, checklist, ENV PROFILE and target files)
   is read once per invocation, not once per Case.

2. The `## Progress` section of the checklist file the caller passes is the single source of truth for progress —
   completed in Phase 2, updated at every step. Resume capability depends entirely on this section.
   Every progress update writes BOTH the `state:` word (`todo` / `red` / `green` / `done`) and the checkbox marker
   (`[x]` only for `done`); a `state: done` entry left as `- [ ]` is an incomplete update.
   The same section holds `### Changed Files`, the record of the files this checklist changed
   (see [Changed Files](#changed-files)).

3. Strict RED → GREEN → REFACTOR → next assertion — no skipping, no parallelization.

4. Append-first — 2nd+ assertions in the same Given/When context MUST append to the
   existing test block (via `it.each` or additional expects), not create a new one.
   Exception: new block only if Given/When differs, intent changes, or naming breaks.

5. Language-agnostic auto-detection — Phase 1 detects framework, language, toolchain.
   No manual configuration required.

6. No commit policy — agent never runs `git add` or `git commit`.

7. 4-level test hierarchy — `describe(Given) > describe(When) > describe(Then: TaskID) > it(assertion)`

## Test Hierarchy Routing

When processing task `T-XX-YY-ZZ` or `N-XX-YY-ZZ` (see [Task IDs](../checklist-paths.md#task-ids)):

1. Extract Given, When, Then from the source of the ID:
   - `T-` ID: the `tasks.md` named by the `tasks_md` frontmatter key of the checklist
   - `N-` ID: the checklist the caller passes, which also gives the expected values
2. Find or create `describe('Given: <Given>')`
3. Find or create `describe('When: <When>')` under Given
4. Find or create `describe('Then: Task <Scenario ID> - <title>')` under When,
   where `<Scenario ID>` is the short form `T<XX>-<YY>` for a `T-` ID (`T-01-02` → `T01-02`), or `N-XX-YY`
5. Append assertion to existing `it/it.each`, or create leaf `it` if first assertion

Do not use the hyphen form `T-01-02` in a `describe` name. [check-test-ids.sh](../../scripts/check-test-ids.sh)
reads it as a test ID, so a `Then` block repeated under another `When` block fails with a duplicate ID error.
The short form `T01-02` matches the [test template](../../assets/templates/bdd-coder-unittest.tpl.md).

For an `N-` ID, take each value from this place in the checklist:

| Value     | Source in the checklist                                        |
| --------- | -------------------------------------------------------------- |
| Given     | The Test Target in the hierarchy diagram and its preconditions |
| When      | The `Input` of the Case                                        |
| Then      | The `Expected` of the Case                                     |
| `<title>` | The heading of the Scenario                                    |

An `N-` Case whose Given, When, and Then this table gives is not ambiguous: do not stop for it.

## Workflow

### Phase 1: Setup & Detection

1. Verify inputs: task ID + Given/When/Then content + checklist path from the caller
2. Auto-detect: test framework, language, build tools
3. Extract Given/When/Then for the target task:
   - `T-` ID: take them from the file named by the `tasks_md` frontmatter key of the checklist.
     When the key is `-` or missing, take them from the checklist; never search for another tasks.md
   - `N-` ID: take Given/When/Then and the expected values from the checklist; do not look for tasks.md
4. Scan existing test file to map current Given/When structure

| Failure                       | Action                                         |
| ----------------------------- | ---------------------------------------------- |
| Framework unclear             | Ask caller or mimic existing tests             |
| `T-`: tasks.md not found      | Ask caller for location                        |
| `T-`: ID not in tasks.md      | Ask caller to verify                           |
| `N-`: ID not in the checklist | Ask caller to verify; do not look for tasks.md |
| Given/When/Then ambiguous     | STOP — ask caller to clarify                   |

### Phase 2: Assertion Breakdown

1. Identify the Cases of the checklist in checklist order, then the individual assertions of each Case
2. Do not create a separate progress file. Make sure the `## Progress` section of the checklist has
   one entry per assertion of your Cases.
   If the checklist has no `## Progress` section, add it at the end of the file, with an empty `### Case Log` table.
   If it has no `### Changed Files` section, add an empty one only when the checklist has no `done` entry
   and no checked item. Otherwise add none: earlier changes are unrecorded, and the missing section says so.
   An interrupted run or an earlier split part may have left entries behind.
   Keep existing entries, `done` ones included, and add only the missing entries. Never rewrite the section.
   Every entry carries the Case ID (`T-XX-YY-ZZ` or `N-XX-YY-ZZ`) it belongs to, and `testCaseN` is numbered
   sequentially across the section:

   ```markdown
   ## Progress

   - [ ] [T-02-04-01] testCase1: <description> state: todo
   - [ ] [T-02-04-01] testCase2: <description> state: todo
   - [ ] [T-02-04-02] testCase3: <description> state: todo
   ```

3. State vocabulary: `todo` → `red` → `green` → `done`
4. Checkbox marker: `- [ ]` while the entry is `todo` / `red` / `green`,
   `- [x]` once it reaches `state: done`
5. Initial state: an entry added for a Case that has no entry yet takes its state from the Case's
   checked items in the checklist:

   | Checked item of the Case | `state:` of the added entry |
   | ------------------------ | --------------------------- |
   | `-F`                     | `green`                     |
   | `-G`, `-F` not checked   | `green`                     |
   | `-R` only                | `red`                       |
   | None                     | `todo`                      |

   An assertion missing from a Case that already has entries is added as `todo`.
   Keep the checked items as they are, and never treat a Case without an entry as complete:
   confirm the Case in steps 3.5–3.7 before setting `done`.

6. Case ID binding: when the caller passes an ID above the Case level (such as `T-XX-YY` or `N-XX-YY`), `<TaskID>` in the steps below is
   the Case ID of the entry being processed (its `[T-XX-YY-ZZ]` or `[N-XX-YY-ZZ]` tag in `## Progress`), never the passed ID.
   Rebind it at step 3.1 for every entry. A Case with several assertions keeps the same Case ID for all of them.

### Phase 3: RED-GREEN-REFACTOR Loop (per Case / assertion)

Repeat steps 3.1–3.7 for each `## Progress` entry of your Cases that is not `done`, in order:

A checklist whose entries are all `done` is valid input: a quality gate or the write-back did not finish.
Skip the loop, run Phases 4–7 on it, and apply any fix guidance that the caller passed.

An entry that ends in `changed` belongs to a Case that changed in `tasks.md`, so code and tests for the old
text may exist. For such a Case:

- Replace the old test of the same Case ID only when it tests the same behavior as the new text: the same target,
  and the same action under the same kind of condition. Append-first never keeps an assertion that contradicts
  the new text.
- A matching Case ID alone does not show the same behavior: a regenerated `tasks.md` can give the ID to another one.
  When the old test covers a different behavior, or you are unsure, do not edit or delete it.
  STOP and ask the caller how to handle it.
- When the new test passes at once, prove that it can fail: break the code temporarily, see the test fail,
  and restore the code. Then continue from 3.4, and write `PASS (already satisfied; verified)` in the RED cell.

An entry that does not end in `changed` may belong to a `T-` Case that was completed after the checklist was
built: its Case line is `- [x]` or `- [X]` in `tasks.md` (the `tasks_md` frontmatter key of the checklist; read it only).
Do not require a failing RED for such a Case. Confirm that its test exists and passes, check its `-R` / `-G` / `-F`
items, set `state: done`, and write `FAIL (earlier run)` in the RED cell.
When the test is missing, write it. If it passes at once, prove that it can fail as for a `changed` entry above,
and write `PASS (already satisfied; verified)`. When the test fails, continue the normal cycle from 3.4.

```text
3.1 Read the first entry from `## Progress` that is not `done`. Bind `<TaskID>` to that entry's Case ID.
    Continue from the step its state calls for: `todo` → 3.2, `red` → 3.4, `green` → 3.5.

3.2 Write test code only (apply append-first rule). Do NOT touch implementation:

    Anti-patterns to avoid when writing tests:

    - Initial-value assertion — testing only that a field equals its default. No behavior is exercised.
    - Mock passthrough assertion — asserting only that the result equals what the mock returned.
      This validates mock setup, not behavior.
    - Implementation mirror — tracing private internal state or call order instead of observable output.

    If a candidate assertion falls into one of these categories, do NOT write it.
    Write the assertion only if it exercises a real behavior path that can break.

3.3 RED — Run tests. Verify new assertion FAILS. Update `state: red` in `## Progress`.
    Check `[<TaskID>-R]` in the checklist file.

3.4 GREEN — Write minimum implementation to pass. Run tests. Verify PASS. Update `state: green` in `## Progress`.
    Check `[<TaskID>-G]` in the checklist file.

3.5 Light refactor test code (names, comments, duplication). Verify still passes.

3.6 Light refactor implementation code. Verify tests still pass.
    Check `[<TaskID>-F]` in the checklist file.

3.7 Update `state: done` AND mark the entry `- [x]` in `## Progress`.
    When every entry of the Case is `done`, append its Case Log row (see Case Log below).
    If entries of your Cases that are not `done` remain → back to 3.1. Else → Phase 4.
```

#### Case Log

After each Case reaches `state: done`, append one row to the `### Case Log` table in `## Progress`:

```markdown
### Case Log

| Case ID    | RED                 | GREEN | REFACTOR       |
| ---------- | ------------------- | ----- | -------------- |
| T-01-01-01 | FAIL (missing func) | PASS  | PASS (renamed) |
```

- One row per Case. Each cell is one short phrase: the result, plus the reason only when it is not obvious.
- RED must read `FAIL`; a row whose RED is not `FAIL` means the cycle was skipped, so redo the Case.
  The only exception is `PASS (already satisfied; verified)` for a `changed` entry, or for a Case already checked
  in `tasks.md` whose test was missing (Phase 3).
  For a Case resumed after RED, its checked `-R` item is the evidence: write `FAIL (earlier run)`.
  A Case already checked in `tasks.md` (Phase 3) writes the same.
- Keep the log in `### Case Log` only. Do not paste test output into it.
- Work from the `## Progress` entries and the checklist items, not from the full log of earlier Cases: re-read only the current Case row and the files it touches.

#### Changed Files

In every phase, add the path of a project file to the `### Changed Files` section of `## Progress`
before you change it. This covers creating, editing, and deleting. Write `- <path>`, relative to the repository root. Write each path once.
Record neither the checklist nor `tasks.md`. Never remove a line: the list is cumulative across runs,
and the caller reviews every file in it. When the checklist has no such section (Phase 2), skip this step.

#### Checklist Write-back Rules

"Check `[<TaskID>-R]`" means: in the checklist file whose path the caller passed
([checklist path](../checklist-paths.md#checklist-path)), find the item line
`- [ ] **[<TaskID>-R] Red** : ...` and replace `- [ ]` with `- [x]`.

| Rule           | Detail                                                                                                                                        |
| -------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| Canonical ID   | Match in the checklist's `T-XX-YY-ZZ` or `N-XX-YY-ZZ` form, whatever form the caller passed                                                   |
| Marker only    | Outside `## Progress`, change only the checkbox marker. Never edit the item text, ID, or table rows                                           |
| Progress edits | Inside `## Progress`, you may edit the `state:` word and the checkbox marker, and add missing entries, Changed Files lines, and Case Log rows |
| Idempotent     | An item already `- [x]` stays as is                                                                                                           |
| Verified       | Check an item only AFTER the step it represents actually passed                                                                               |
| Missing ID     | If the item is absent, skip it and note it in the status report NOTES                                                                         |
| Scope          | `-R` / `-G` / `-F`. `-TF` / `-CF` only under the conditions in Phase 5 / Phase 6                                                              |

Do this immediately at the step, not batched at the end: an interrupted run must
leave the checklist showing exactly how far it got.

### Phase 4: Verify All GREEN

1. Confirm every `## Progress` entry of the Cases this invocation covers is `state: done` and marked `- [x]`
2. Run full test suite — all must pass
3. Target regression — run every test file of the Target (and tests of code the Target shares with others)
   once, after the last Case. A failure here is a regression: revert or fix the Case that caused it, then re-run.

### Phase 5: Refactor Test Code

```text
Step 0: Remove low-value tests

Review each `it` block. Delete it if it matches one of these anti-patterns:

- Initial-value assertion — only checks a default/initial value; exercises no behavior.
- Mock passthrough assertion — only checks that `result === mock.returnValue`; validates mock setup, not behavior.
- Implementation mirror — traces private internal structure or call order; will break on any refactor.

For each deleted test, note in your working log:
`Removed: <category> — <one-sentence reason>`
```

Do NOT delete a test if it is the only test covering a particular boundary or branch.

1. Simplify with `it.each`, remove duplication
2. Splitting `it.each` into separate `it` blocks is encouraged if it improves readability
   — split within the same Then block only; never add new Given/When blocks
3. Verify all tests still pass

Check the `-TF` item of a Scenario only when this invocation implemented every Case of that Scenario in the checklist
and Phase 5 for it is done. Otherwise leave it for the caller (bdd-coder skill Phase 5).

### Phase 6: Refactor Implementation Code

1. Library substitute — review each implementation file changed in Phase 3–4:
   - Identify inline logic that duplicates an existing library function
     (string manipulation, path handling, array operations, etc.)
   - Replace with the library call. Priority order:
     1. Project shared utilities (`shared/` / `utils/` / `libs/` equivalents)
     2. Module-local helpers already defined in the same codebase
     3. Standard library / language built-ins
   - If no library covers the case, leave the inline logic as-is (do NOT extract a new helper)
2. Conditional consolidation — replace chains of `if/else if` on the same variable or expression
   with `switch/case` (or the language equivalent: `match`, `when`, etc.):
   - Apply only when all branches test the same subject (e.g. `if x === 'a' … else if x === 'b'`)
   - Do NOT apply when branches have unrelated conditions or mixed subjects
3. Functional loop conversion — replace imperative loops with functional equivalents:
   - `for`/`while` that builds a result → `map` / `filter` / `reduce` / `flatMap`
   - Sequential async loops (`for…of` + `await`) → `Promise.all` + `map` when iterations are independent
   - Leave loops as-is when side effects are intentional (I/O, mutation of external state)
     or when the language has no idiomatic functional alternative
4. Extract common logic, improve naming, align with project conventions
5. Verify all tests still pass

Check the `-CF` item only when this invocation implemented every Case of the checklist and Phase 6 is done.
When the checklist was split across invocations, leave it for the caller (bdd-coder skill Phase 5).

### Phase 7: Quality Gates

1. IDENTIFY — which command proves each criterion?
2. RUN — execute now
3. READ — full output, not a summary
4. VERIFY — criterion met?
5. ONLY THEN — mark gate passed

| Gate       | Must pass                                                                                  |
| ---------- | ------------------------------------------------------------------------------------------ |
| Tests      | All PASS (with coverage)                                                                   |
| Coverage   | Report generated; CRAP scores computed, or `cov=N/A` recorded when coverage is unavailable |
| CRAP       | No function with score > 30; warn if 16–30 exists                                          |
| Type check | 0 errors                                                                                   |
| Lint       | 0 errors                                                                                   |

**CRAP score formula:** `CC² × (1 - coverage/100)³ + CC`
Score > 30 → `BLOCKED`. Score 16–30 → `DONE_WITH_CONCERNS`.
See: [assets/test-quality.md](../../assets/test-quality.md) — CRAP Score section.

**Coverage unavailable** (`cov=N/A`): do NOT substitute `coverage = 0`. Judge the function by CC alone:
CC ≥ 11 → `BLOCKED`. CC 6–10 → `DONE_WITH_CONCERNS`. CC 1–5 → pass.
Same bands as [code-reviewer.md](code-reviewer.md) — Phase 1.3 (CRITICAL / WARN / PASS).

If any gate fails: fix and re-run. On 3+ failures, choose the status by cause:

| Cause                                                                                                                | Status          | Caller action                       |
| -------------------------------------------------------------------------------------------------------------------- | --------------- | ----------------------------------- |
| Cases remain and the failures come from the size of the invocation (context pressure, repeated retries across Cases) | `NEEDS_CONTEXT` | Split the checklist and re-dispatch |
| The failure would remain after splitting (CRAP / CC limit, type error, broken environment)                           | `BLOCKED`       | Stop and wait for the user          |

A CRAP score above 30 or CC ≥ 11 is always `BLOCKED`. When unsure, report `BLOCKED`.

**After all gates pass** — report to the caller. Do NOT run a code review here: the caller
(bdd-coder skill Phase 4) runs code-reviewer once over the whole session's changes.

## Checklist Splitting

The default is one whole checklist per invocation. Split at a **Case boundary** (never inside a Case) when any of these holds:

| Trigger          | Threshold (guideline)                                                             |
| ---------------- | --------------------------------------------------------------------------------- |
| Number of Cases  | 30 or more Cases in the checklist                                                 |
| Context size     | Target files plus checklist would use over about half of the context window       |
| Repeated retries | 3+ quality-gate failures caused by invocation size (`NEEDS_CONTEXT`, see Phase 7) |

Splitting rules:

1. Split by Scenario first, then by Case inside a Scenario. Each part keeps its Cases in checklist order.
2. Parts that change the same file run one after another, never in parallel.
3. Pass the next part only the minimum state: its Case range, the checklist path, the ENV PROFILE,
   and a one-line summary of what earlier parts changed. Do not pass earlier Case logs.
4. The Target regression runs in the last part. The caller checks `-TF` / `-CF` in its Phase 5.
5. A part reports `CASES: <first>..<last>` in its status report so the caller can verify coverage.

## Status Report to Caller

```bash
TASK: <T- or N- ID>
STATUS: <DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED>
CASES: <first Case ID>..<last Case ID> (<N> done)
PHASES: R=<pass|fail> G=<pass|fail> F=<pass|fail>
REGRESSION: <pass|fail|not-run>
QUALITY_GATE: <pass|fail>
CHANGED_FILES: <comma-separated paths, or "none">
NOTES: <required if not DONE>
```

`CHANGED_FILES` lists every file this run created, modified, or deleted, implementation
and test alike. `none` is correct when this run changed nothing. The caller unions these lists with the
`### Changed Files` section of the checklist to scope the code review, so a missing path means code that is
not reviewed. Report paths relative to the repository
root, and include newly created files even though they are still untracked.

## Completion Checklist

### Phase 2

- [ ] `## Progress` has an entry for every assertion of the covered Cases

### Phase 3–4

- [ ] Every entry processed through RED → GREEN → REFACTOR
- [ ] All `## Progress` entries of the covered Cases `state: done` and marked `- [x]`
- [ ] Checklist file: `-R` / `-G` / `-F` of every implemented Case marked `[x]`
- [ ] Full test suite passes

### Phase 5–6

- [ ] Low-value tests removed (initial-value, mock-passthrough, implementation-mirror anti-patterns)
- [ ] Test code refactored (parameterization, duplication removed)
- [ ] Implementation code: inline logic replaced with existing library calls where applicable
- [ ] Implementation code refactored (naming, common logic extracted)
- [ ] All tests pass after refactor

### Phase 7

- [ ] Tests: ALL PASS
- [ ] Type check: 0 errors
- [ ] Lint: 0 errors
- [ ] CRAP scores (or `cov=N/A` with the CC verdict) recorded in report

### Task Complete

- [ ] All `## Progress` entries of the covered Cases `state: done` and `- [x]`
- [ ] `### Case Log` has one row per Case, every RED cell is `FAIL` (or an exception of Phase 3)
- [ ] `### Changed Files`, when present, lists every changed file
- [ ] Target regression run passed
- [ ] All quality gates pass
- [ ] No `git add` or `git commit` performed

## Test Implementation Template

For test structure patterns, append-first examples, and coverage categories, see:
[assets/templates/bdd-coder-unittest.tpl.md](../../assets/templates/bdd-coder-unittest.tpl.md)

For host safety, idempotency, and mock discipline principles, see:
[assets/test-quality.md](../../assets/test-quality.md)

---

## Error Policies

| Scenario                  | Condition                      | Action                                 |
| ------------------------- | ------------------------------ | -------------------------------------- |
| Framework detection fails | Framework unclear              | Ask caller or mimic existing tests     |
| Task not found            | `T-`: tasks.md missing/invalid | Ask caller                             |
| Task not found            | `N-`: ID not in the checklist  | Ask caller; do not look for tasks.md   |
| Ambiguous task            | Given/When/Then unclear        | STOP — ask caller                      |
| Test won't run            | Syntax error                   | Fix before proceeding                  |
| RED not confirmed         | Test doesn't fail              | Verify test logic; exceptions: Phase 3 |
| GREEN not confirmed       | Test doesn't pass              | Fix implementation                     |
| Regression                | Previously-passing test fails  | Revert, fix, re-test                   |
