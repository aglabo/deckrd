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
For a spec gap, take them from the spec, and choose its `[<category>]` from the [5 categories](build.md#wbs-100-ルールと-mece-原則)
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

- 重複検出: `tasks_md` から取り込んだ Case は、統合と再採番の対象にしない。
- 漏れ検出: `tasks_md` にある元の Target 全体で件数を数える。
  別の Target にある Case でも、元の Target を補完すると記録されたものは件数に含める。
  必須カテゴリが 0 件でも Case を追加せず、[Gaps of a `T-` Task](#gaps-of-a-t--task) に従って抜けとして報告する。
- 入力表の行数チェック: 2 行以上の Case は [Multiple Inputs](#multiple-inputs) に従う。

### Adjustments for an `N-` Task

- 漏れ検出: 必須カテゴリを確認せず、Case も追加しない ([Gaps of an `N-` Task](#gaps-of-an-n--task))。`GAPS` は出さない。
- `N-XX-YY-ZZ` の項目の入力表の行数チェック: 2 行以上の Case は [Multiple Inputs](#multiple-inputs) に従う。
- `N-XX-YY` の項目の入力表の行数チェック: Case の表が 2 行以上なら、入力ごとに Case を分け、次の空き Case ID を振る。Case を分けるのは、この項目だけとする。
