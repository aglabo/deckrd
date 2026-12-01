---
title: "checklist-builder: Task"
description: "Task analysis, Case IDs, identification keys, gaps, and MECE adjustments of the checklist-builder Role"
---

## Task

<!-- textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

The prefix of `task_id` is `T-` (a task in `tasks_md`) or `N-` (a natural-language task).
Where the two differ, a section below has one part for each.

## Analyze

Stop on any condition of [Invalid Input](io.md#invalid-input).

### Analyze a `T-` Task

1. Read `tasks_md` (path provided by caller).
2. Extract the matching task entry (Target, Scenario, Given/When/Then).
3. Check each Case for [Multiple Inputs](#multiple-inputs).
4. Use the task entry as the source for checklist generation.

### Analyze an `N-` Task

1. Read the instruction carefully.
2. Identify:
   - Target: function, class, or module to implement
   - Behaviors: normal cases, error cases, edge cases
   - Constraints: language, framework, existing code to extend
3. For an `N-XX-YY-ZZ` item, check the Case for [Multiple Inputs](#multiple-inputs).
4. If the instruction mentions extending or modifying existing code,
   use a semantic code search tool if available (otherwise Grep / Glob) to locate relevant implementations:
   - query: `"<Target> implementation"`
   - query: `"<Target> related functions patterns"`
     Use results to refine Behaviors and Constraints (concrete function names, signatures, edge cases).
     If the target is purely new (no existing code to extend), skip this step.

## Case IDs

`task_id` fixes the Cases of the checklist.

| `task_id`    | Cases of the checklist                                                  |
| ------------ | ----------------------------------------------------------------------- |
| `T-XX-YY`    | Every Case of that Scenario in `tasks_md`, with the same IDs            |
| `T-XX-YY-ZZ` | Only that Case, taken from `tasks_md`                                   |
| `N-XX-YY`    | Numbered within that Scenario: `N-XX-YY-01` onward, sequential          |
| `N-XX-YY-ZZ` | Only that Case, with `task_id` as its ID: do not number again from `01` |

## Multiple Inputs

This section applies to every Case of a `T-` task and to the Case of an `N-XX-YY-ZZ` item.
Such a Case has multiple inputs in either case:

- The [id-manager multi-input check](../id-manager.md#status) matches it.
- Its Input/Expected table would have 2 or more rows.

Do not add a Case, split the Case, or expand it into a multi-row table.
You cannot split a `T-` Case, because that means editing `tasks.md`.
You cannot split the Case of an `N-XX-YY-ZZ` item either, because the item fixes a single Case.
In both situations, write no file, stop, and report `BLOCKED` to the caller (see [Output Summary](io.md#output-summary)).

## Identification Keys

| Placeholder      | `T-` `task_id`      | `N-` `task_id` |
| ---------------- | ------------------- | -------------- |
| `{{ TASK_ID }}`  | `task_id`           | `task_id`      |
| `{{ TASKS_MD }}` | The `tasks_md` path | `-`            |

## Gaps

### Gaps of a `T-` Task

Do not add a [gap](review.md#gaps) to the checklist, and do not edit `tasks_md`. Report it under `GAPS` in the [Output Summary](io.md#output-summary), with the Scenario ID of `task_id`.
[id-manager `add-gaps`](../id-manager.md#add-gaps) adds tasks to `tasks_md`, so the caller passes the `GAPS` lines to it.
A case that any Case of `tasks_md` already covers is not a gap.

Give each gap a concrete Input and Expected, with no abstract placeholder.
For a spec gap, take them from the spec, and choose its `[<category>]` from the [5 categories](build.md#wbs-100-rule-and-mece-principle)
by the nature of the Input, such as `[異常]` for an invalid input.
For a category gap, choose the happy path for `[正常]`, the most likely invalid input for `[異常]`,
and a boundary value (empty input or maximum) for `[エッジケース]`.
A spec gap in a required category that has no Case in the original Target is one gap, not also a category gap:
write one `GAPS` line for it, and count it in `spec gaps` of `COVERAGE`, not in `category gaps`.
For example, when it is the only gap, report `spec gaps=1, category gaps=0`.

### Gaps of an `N-` Task

An `N-` task has no [gaps](review.md#gaps): neither the Spec Coverage Review nor the CE check applies to it.
Do not add a Case. Splitting a Scenario is the job of the orchestrator.

## MECE Review Adjustments

Apply these to the [MECE Review](review.md#mece-review).

### Adjustments for a `T-` Task

- Duplicate detection: do not merge or renumber Cases taken from `tasks_md`.
- Missing-case detection: count over the whole original Target in `tasks_md`.
  Also count a Case in another Target when it is recorded as supplementing the original Target.
  That record is the `Source:` line that [id-manager `add-gaps`](../id-manager.md#add-gaps) writes under a Case.
  A Target whose Cases have `Source:` lines is a gap Target: do not check its categories on their own.
  Its original Target is the one that the source ID belongs to. When that is also a gap Target, follow its
  `Source:` lines until you reach a Target without them.
  Do not add a Case, even when a required category has 0 Cases. Report it as a gap as [Gaps of a `T-` Task](#gaps-of-a-t--task) says.
- Input table row check: a Case with 2 or more rows follows [Multiple Inputs](#multiple-inputs).

### Adjustments for an `N-` Task

- Missing-case detection: do not check the required categories, and do not add Cases ([Gaps of an `N-` Task](#gaps-of-an-n--task)). Do not output `GAPS`.
- Input table row check for an `N-XX-YY-ZZ` item: a Case with 2 or more rows follows [Multiple Inputs](#multiple-inputs).
- Input table row check for an `N-XX-YY` item: when the table of a Case has 2 or more rows, split it into one Case per input, and assign the next free Case IDs. Only this item splits Cases.
