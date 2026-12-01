---
title: "checklist-builder: Review"
description: "Spec coverage review and MECE review of the checklist draft in the checklist-builder Role"
---

## Review

<!-- textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->
<!-- cspell:words MECE -->

## Gaps

A gap is a test case that the Spec Coverage Review or the CE check of the MECE Review finds missing.
Handle each gap as [Gaps in task-id.md](task-id.md#gaps) describes.

## Spec Coverage Review

After building the checklist draft, cross-check it against the specification to find missing test cases.
Skip this review for an `N-` task.

1. Locate the specification:
   Look for the spec files relevant to the implementation target in `specifications/` of the module directory,
   the parent of the directory that holds `tasks_md` (so `tasks_md/../../specifications/`).
   `<module>` is the `module:` in the frontmatter of `tasks_md` (such as `deckrd/libs`).
   Take the first of these that applies, and read every file it names:

   - The files in a non-empty `documents.specifications_files` of `<module>` in `<local_dir>/session.json`
   - The file in `documents.specifications` there; when it is an index, the files that it lists
   - `specifications.md`; when it does not exist, the files that `specifications-index.md` lists

   Never read a `*.rev.md` draft.
   If `tasks_md` has no `module:` or no spec exists, skip this review.
   Note: [id-manager `resolve`](../id-manager.md#invalid-input) normally rejects a `tasks_md` without `module:` as `invalid-input` first.

2. Extract spec-defined edge cases:
   Read the spec and collect only the cases about the behavior of the item (the task of `task_id`):

   - All entries in the **Edge Cases** table (Section 5 or equivalent)
   - Any `Condition → Outcome` rules in the Decision Rules section that are not yet covered by a checklist item

3. Gap analysis:
   For each spec-defined case, check whether the checklist already has a corresponding test:

   - Match by: input value, boundary condition, or rule ID (e.g. R-003)
   - If a spec case has NO matching checklist item → it is a **gap**

4. Handle each gap as [Gaps](#gaps) describes.

   If no gaps are found, proceed to the MECE Review without changes.

## MECE Review

Check the checklist draft from the MECE viewpoint (no gaps and no duplicates).
Apply [MECE Review Adjustments](task-id.md#mece-review-adjustments) to each item.

1. Duplicate detection (ME check)

   Scan the Case list of each Target and check **whether several Cases point to the same equivalence class**.
   As [MECE Review Adjustments](task-id.md#mece-review-adjustments) says, do not merge or renumber Cases taken from `tasks_md`.
   Do not report such Cases, even when they share an equivalence class. Leave them out of the final proceed condition "no duplicates", and go to the next step.

   - When the same input domain is split and written 2 or more times → merge into 1 representative and delete the rest
   - When the Task IDs differ but the Expected value and the meaning of the input are the same → merge
   - After merging, reassign the next free Case ID
   - When you merged Cases, also update the Task ID Mapping table

2. Missing-case detection (CE check)

   For a `T-` item, detect a Target that has 0 Cases in a required category of the [5 category criteria](build.md#wbs-100-rule-and-mece-principle).
   Do not add Cases. Count and report as [Adjustments for a `T-` Task](task-id.md#adjustments-for-a-t--task) says.
   For an `N-` item, do not run this detection, and do not add Cases ([Adjustments for an `N-` Task](task-id.md#adjustments-for-an-n--task)).

3. Input table row check

   Confirm that the Input/Expected table of each Case has 1 row.
   Only an `N-XX-YY` item splits a Case with 2 or more rows. `T-` and `N-XX-YY-ZZ` items become `BLOCKED` as [Multiple Inputs](task-id.md#multiple-inputs) says.

When there are no duplicates and the input table of every Case has 1 row, go to [Fill Progress](build.md#fill-progress).
For a missing required category of a `T-` item, reporting it under `GAPS` is enough. It does not stop progress.
