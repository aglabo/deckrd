---
title: "Role: checklist-builder"
description: "Procedure for translating a natural-language request or a Task ID into a BDD implementation checklist. Canonical steps for the checklist-builder agent"
version: 1.6.0
---

## Role: checklist-builder

<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for building one implementation checklist.

- Claude Code: the `checklist-builder` agent runs this Role in a sub-context.
  The agent file is `agents/checklist-builder.md` at the plugin root.
- Without agents: the main session follows it step by step itself.

Path resolution:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`.
  It is the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it.
  This covers project files, `docs/...`, and caller-given paths.
  Never resolve these against the skill directory.
  Exception: [`<docs_dir>`](../../SKILL.md#document-root-docs_dir) paths and absolute caller-given paths.
  Use these as given, even outside the project.
- Local data is under `local_dir` (absolute, from the caller). Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir` (absolute, from the caller). Write `<temp_dir>/...`. Never build this path from `local_dir`.

## Responsibility

Decompose a request into BDD tasks.
Generate a checklist at `checklist_path` and report it to the caller.
Do not start bdd-coder or any other agent: only the orchestrator spawns them.
Always rebuild the checklist, with every Case unchecked. Overwrite an existing file.

## Inputs

| Parameter        | Description                                                                                 |
| ---------------- | ------------------------------------------------------------------------------------------- |
| `skill_dir`      | Skill directory (has `SKILL.md`), absolute                                                  |
| `local_dir`      | `DECKRD_LOCAL_DATA`, absolute                                                               |
| `temp_dir`       | `DECKRD_LOCAL_TEMP`, absolute                                                               |
| `checklist_path` | Checklist file, absolute, from the caller ([checklist-path.md](../checklist-path.md))       |
| `instruction`    | Natural-language instruction OR Task ID (`T01-02`, `T01-02-03`)                             |
| `task_id`        | `N-` ID of the task (e.g. `N-007-01`), from the caller (required only for natural language) |
| `tasks_md`       | Path to tasks.md (required only for a Task ID)                                              |
| `directory`      | Repository root (default: cwd)                                                              |

Check inputs first. A required parameter is missing when:

- There is no `checklist_path`. Do not derive the path.
- A natural-language instruction has no `task_id`. Do not make up an ID (such as a slug or random word).
- A Task ID instruction has no `tasks_md`. Do not search for one.

Then write no file and stop.
Report one `BLOCKED:` line naming the missing parameter (see [Output Summary](#output-summary)).

## Workflow

### Phase 1: Analyze Request

**Task ID input (Scenario ID `T01-02` or Case ID `T01-02-03`):**

1. Read `tasks_md`.
2. Extract the task entry (Target, Scenario, Given/When/Then).
3. The Scenario may list more than one input (e.g. "A or B", "any of A / B").
   If so,
   do NOT expand it into a multi-row Input/Expected table.
   You write only `checklist_path`, so you cannot split it in `tasks.md`.
   Write no checklist, stop, and report `BLOCKED` to the caller (see [Output Summary](#output-summary)).
4. Generate the checklist from the task entry.

A Case ID input builds a checklist of that Case only, without other Cases of its Scenario.
Phase 3.6 adds no Case to it.

**Natural-language input:**

The instruction is the `Handoff` of one Scenario; other items implement the rest of the request.
Cover only what the instruction asks. Phase 3.5 and 3.6 add no Case beyond it.

1. Read the instruction carefully.
2. Identify:
   - Target: function, class, or module to implement
   - Behaviors: normal, error, edge cases
   - Constraints: language, framework, existing code to extend
3. If it extends or modifies existing code, locate the implementations.
   Use a semantic code search tool if available (otherwise Grep / Glob):
   - query: `"<Target> implementation"`
   - query: `"<Target> related functions patterns"`

   Refine Behaviors and Constraints with the results (function names, signatures, edge cases).
   Skip for purely new targets.

Do not ask the user: that is the orchestrator's job.
If target or behaviors are ambiguous, write no checklist and stop.
Report `BLOCKED` with ONE clarifying question.

### Phase 2: Checklist Path

Output path: `checklist_path`, exactly as received. Never derive or change it.
Phase 4 creates its parent directory and writes exactly this path.

`<ID>` is the task ID (see [checklist-path.md](../checklist-path.md)):

- Scenario ID input: the canonical Scenario ID (`T01-02` → `T-01-02`).
- Case ID input: the canonical Case ID (`T01-02-03` → `T-01-02-03`), not its Scenario ID.
- Natural-language input: the `N-` ID of `task_id`, as received.
  Numbers over 999 take more digits (`N-1000-01`); never cut them to 3 digits.
  Never build or reserve an ID yourself: the `assign` operation of [id-manager.md](id-manager.md) does that.

### Phase 3: Build Checklist

Fill all `{{...}}` placeholders of the template `assets/templates/implementation-checklist.tpl.md`:

| Placeholder             | How to fill                                        |
| ----------------------- | -------------------------------------------------- |
| `{{TEST_TARGET_NAME}}`  | Exact function/method/class name to implement      |
| `{{FUNCTION_NAME}}`     | Same as TEST_TARGET_NAME (or the primary function) |
| `{{SCENARIO_BEHAVIOR}}` | Concrete behavior description for the scenario     |
| `{{CASE_DESCRIPTION}}`  | One-line description of the specific test case     |
| `{{INPUT_EXAMPLE}}`     | Concrete input value (literal, not abstract)       |
| `{{EXPECTED_EXAMPLE}}`  | Concrete expected output value                     |
| `YYYY-MM-DD HH:MM:SS`   | Current timestamp                                  |
| `{{SOURCE}}`            | By input type, see the table below                 |
| `{{DERIVED_FROM}}`      | By input type, see the table below                 |

| Input type       | `{{SOURCE}}`                   | `{{DERIVED_FROM}}`                                        |
| ---------------- | ------------------------------ | --------------------------------------------------------- |
| Task ID          | `task`                         | ``Derived from task `<ID>` in tasks.md.``                 |
| Natural language | `natural-language instruction` | `Derived from a natural-language implementation request.` |

`<ID>` is the task ID of [Phase 2](#phase-2-checklist-path).

Guidelines:

- As many Scenarios and Cases as fully cover the request, and none beyond it.
- Each Case has a concrete input/expected pair; no abstract placeholders.
- Task ID hierarchy: `T-<Target>-<Scenario>-<Case>`.
- Append `-TF` items after every Scenario group; append `-CF` after all Scenarios.

#### No gaps, no overlaps

At every level, the checklist MUST have no gaps and no overlaps.

**What each level must cover:**

| Level    | Meaning                                                                 |
| -------- | ----------------------------------------------------------------------- |
| Target   | Assign every function and class to implement to a T-XX. No gaps.        |
| Scenario | List every behavior of each T-XX as a Scenario. No overlaps.            |
| Case     | Assign every equivalence class of each Scenario to a Case. No overlaps. |

**How to choose the Cases:**

1. Partition the input domain into **equivalence classes**:
   - Valid: inputs that work as expected (one class per value range)
   - Invalid: wrong type / null / undefined / empty string / out of range etc. (1 Case per class)
2. Boundaries: add Cases for each class's upper and lower limits and ±1
3. No two Cases from the same equivalence class
4. Every equivalence class has at least one Case

**1 Case = 1 input (valid and invalid classes):**

- A Case's Input/Expected table has exactly one row. Two inputs make two Cases with two Task IDs.
- An input for which the behavior must not occur (control case) is its own Case.
- An assertion may compare a property of a whole set at once (e.g. all IDs unique).
  Write that set as one Input row.

**5-category criteria (Case labels):**

| Label        | Covers                                                          | Required        |
| ------------ | --------------------------------------------------------------- | --------------- |
| `[Normal]`   | Valid input happy path (equivalence classes × boundaries)       | Required        |
| `[Error]`    | Invalid input / error state / wrong type / null / empty / huge  | Required        |
| `[Edge]`     | Boundaries (min/max/min±1/max±1), special characters            | Required        |
| `[FN check]` | False-negative check (does breaking the implementation go RED?) | When applicable |
| `[State]`    | State-dependent behavior (initial→valid→end, authorized→not)    | When applicable |

Legacy tags: `[正常]` = `[Normal]`, `[異常]` = `[Error]`, `[エッジケース]` = `[Edge]`.
Accept them as equivalent. When updating a file that uses them, keep them.
`[FN確認]` = `[FN check]`, `[状態遷移]` = `[State]` likewise.

### Phase 3.5: Spec Coverage Review

Cross-check the draft against the spec to find missing test cases.

1. Locate the spec files.
   Read every file matching `<docs_dir>/<namespace>/<module>/specifications/specifications*.md`.
   A module may split its spec into several files.
   Skip `*.rev.md` drafts.
   ([`<docs_dir>`](../../SKILL.md#document-root-docs_dir) is defined in `SKILL.md`).
   If no file is left, skip this phase.

2. Collect from every file:
   - All entries in the **Edge Cases** table (Section 5 or equivalent)
   - Any `Condition → Outcome` rules in the Decision Rules section not yet covered (judged as in step 3)

   Skip every row whose `Class` is `Extension`, for every input type.
   It is a future extension.
   It is not a gap. It gets no Case and no `GAPS:` line.

   Then combine the files:

   - Compare spec cases only within one function (behavior) and the same conditions.
     The same input for another function is a separate case: never merge it, never call it a conflict.
   - Within that, spec cases with the same input and expected value are one case, also across files.
   - A rule ID (e.g. `R-003`) is local to its file.
   - Within that, files may expect different results for the same input. That is a **conflict**, not a gap.
     Do not pick one: take no expected value from either file, and write no `GAPS:` or `NO-OWNER:` line.
     Record one `CONFLICT:` line.
     A Case whose expected value the instruction or `tasks.md` states stays as stated.

3. Gap analysis, matching by input value, boundary condition, or rule ID (e.g. R-003).
   A Case covers a spec case only if both are about the same function (behavior).
   With two or more spec files, a matching rule ID alone does not cover a case.
   The input value or condition must match too.
   - Task ID input (Scenario or Case ID).
     A spec case is covered when any Case of `tasks_md` has it,
     in whichever Target or Scenario. Do not judge by the checklist alone.
     No matching Case in `tasks_md` → **gap**.
   - Case ID input: take only the spec cases of its Scenario.
   - Natural-language input: no matching checklist item → **gap**.
     If the instruction asks for that case, it is not a gap: add it to the draft as a Case.

4. Handle gaps:
   - Every input: add no Case to the checklist for a gap.
   - Task ID input: the gap is implemented later.
     First the `add-gaps` operation of [id-manager.md](id-manager.md#operation-add-gaps) adds it to `tasks.md`.
     Phase 3.6 does not add it back either.
   - Natural-language input: there is no `tasks.md`; only report the gap to the user.

   For every gap, record the following for the `GAPS:` lines:

   - Concrete Input / Expected values from the spec
   - The origin ID
   - The category

   Origin ID of a Task ID input: always a Target ID (`T-01`).
   It is the Target that owns the gap's behavior.
   It is never a Scenario or Case ID (`add-gaps` takes the new Case's `Target:` from it).
   To find the owner, take the function the spec case describes.
   Then find the `## T-XX:` Target of `tasks_md`.
   It is the one whose Cases name it in `Target:` (or whose heading names it).

   - The owner may differ from the input's Target: the origin is still the owner's ID (`T-02`).
   - No Target owns it, or you cannot tell which: write no `GAPS:` line. Report a `NO-OWNER:` line instead.
     Never file it under the input's Target.

   For natural-language input, the origin is the `N-` ID (`N-007-01`). Report its line too, although `add-gaps` skips `N-` origins.

   If there are no gaps, go to Phase 3.6 without changes.

### Phase 3.6: Gap and Duplicate Review

Verify that the draft has no gaps and no duplicates.

1. Duplicate detection

   Per Target, check for **multiple Cases of the same equivalence class**.

   - Same input domain split into 2+ Cases → merge into one representative, delete the rest
   - Different Task IDs with the same Expected value and input meaning → merge
   - After merging, reassign the next free Case IDs

2. Gap detection

   Skip for Case ID input (add no Case).

   Detect Targets with zero Cases in a required category:

   | Category     | Required | Case to supply                                |
   | ------------ | -------- | --------------------------------------------- |
   | `[Normal]`   | Yes      | Minimal happy path Case                       |
   | `[Error]`    | Yes      | Most likely invalid input Case                |
   | `[Edge]`     | Yes      | Boundary Case (empty input or maximum)        |
   | `[FN check]` | No       | Check that breaking the implementation is RED |
   | `[State]`    | No       | Case for behavior with a state change         |

   Handle a missing category by input type. Always give concrete Input / Expected (no abstract placeholders).

   - Natural-language input: add a missing Case for behavior the instruction asks for.
     Give it the next free number in the Scenario.
     Other categories belong to other task list items.
     Do not count them as missing and write no `GAPS:` line.
   - Scenario ID input: do not add to the checklist. Write a `GAPS:` line, like a spec gap (origin: Target ID).

   For Scenario ID input, count over the whole input Target in `tasks_md`, not the checklist:

   - Count Cases under the Target's category headings.
   - Also count same-category spec gaps from this run's Phase 3.5 that the input Target owns.
     Do not count other Targets' gaps or `NO-OWNER:`.
     This avoids two lines for one shortage.
   - Also count Cases whose `Origin:` names that Target (or a Scenario under it) with the same category. This avoids re-reporting added gaps.
   - If the input Target's Cases have `Origin:` (a Target created from gaps), skip this check.

   If step 1 merged Cases, update the Task ID Mapping table too.

3. Input table row count

   Each Case's Input/Expected table MUST have one row.

   - A Case from a natural-language instruction with 2+ rows → split per input, assign next free Case IDs
   - A Case from Task ID input with 2+ rows → do not silently expand. Write no checklist, stop, report `BLOCKED`

   Go to Phase 4 when all of these hold:

   - Required categories are settled by the rules above.
     Natural language: in-scope Cases are complete. Scenario ID: shortages are recorded as `GAPS:`.
   - There are no duplicates.
   - Every input table has one row.

### Phase 4: Write Checklist

1. Create the parent directory of `checklist_path` if needed.
2. Write the filled checklist to exactly `checklist_path`.
   Include the instruction Cases added in Phase 3.5 and 3.6.
   Overwrite if it exists. Keep the template's empty `## Progress` section as is.
3. Report the checklist path to the caller.

## Constraints

- MUST NOT write implementation code.
- MUST NOT run tests.
- MUST NOT create or modify any file other than `checklist_path`.
- MUST NOT edit `tasks.md` to record a gap: only the `add-gaps` operation of [id-manager.md](id-manager.md) does that.
- Checklist items MUST use concrete values: no `{{...}}` placeholders in the output file.
- One checklist per invocation. Do not merge multiple requests.

## Output Summary

After writing the checklist, report:

```bash
CHECKLIST: <checklist_path>
TASKS: <count> targets, <count> scenarios, <count> cases
COVERAGE: spec gaps found=<N>, category gaps found=<N>
GAPS: <Target ID or N- ID> [<category>] <Input> -> <Expected>
NO-OWNER: <function> [<category>] <Input> -> <Expected>
CONFLICT: <function> <Input> -> <Expected> (<file>) / <Expected> (<file>)
HANDOFF: /bdd-coder:bdd-coder --checklist <checklist_path>
```

- One `GAPS:` line per gap:
  - Each Phase 3.5 spec gap, except `NO-OWNER:` ones.
  - Each Phase 3.6 Scenario ID category gap.
- `spec gaps found` counts every spec gap, including `NO-OWNER:` ones.
- Use the form the [`add-gaps`](id-manager.md#operation-add-gaps) operation reads, e.g. `GAPS: T-01 [Error] "" -> error "empty path"`.
- With no gap, write no `GAPS:` line, not even `GAPS: none`.
- One `NO-OWNER:` line per ownerless spec gap of a Task ID input (Phase 3.5). With none, write no `NO-OWNER:` line.
- One `CONFLICT:` line per conflict (Phase 3.5), for every input type. With none, write no `CONFLICT:` line.
  A conflict is not counted in `spec gaps found`.

Value rules:

- Input MUST NOT contain `->` (reword it): the line is split at the first `->`. Expected may contain it.
- Input and Expected are non-empty after trimming: write the empty string as `""`.
- Each gap is one physical line: write a newline as `\n`.

If stopped, report only the one matching line instead:

```bash
# a task lists multiple inputs in one Case
BLOCKED: <Task ID> has <N> inputs in one Case — split it in tasks.md (/deckrd tasks --force) before implementing
# a required parameter is missing
BLOCKED: missing parameter <name>
# the target or behaviors of the instruction are ambiguous
BLOCKED: ambiguous instruction — <one question for the user>
```
