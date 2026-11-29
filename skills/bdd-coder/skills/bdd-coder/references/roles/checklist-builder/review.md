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
   Look for a spec document relevant to the implementation target:

   - `docs/.deckrd/<module>/specifications/specifications.md`
   - `<module>` is the `module:` in the frontmatter of `tasks_md` (such as `deckrd/libs`).
   - If `tasks_md` has no `module:` or no spec exists, skip this review.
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

チェックリスト草稿を MECE (漏れなし・ダブり無し) の観点で検証する。
各項目には、[MECE Review Adjustments](task-id.md#mece-review-adjustments) を適用する。

1. 重複検出 (ME チェック)

   各 Target の Case 一覧を走査し、**同じ同値クラスを指す Case が複数ないか** を確認する。
   `tasks_md` から取り込んだ Case は、[MECE Review Adjustments](task-id.md#mece-review-adjustments) に従い、統合と再採番の対象にしない。
   その Case どうしが同じ同値クラスでも報告はせず、末尾の進行条件「重複がない」の対象から外して次の手順に進む。

   - 同じ入力域を分割して 2 件以上に書いている場合 → 代表 1 件に統合し、残りを削除する
   - 異なる Task ID でも Expected 値と入力の意味が同じ場合 → 統合する
   - 統合後は次の空き Case ID を振り直す
   - 統合した Case がある場合は、Task ID Mapping テーブルも更新する

2. 漏れ検出 (CE チェック)

   `T-` の項目では、[5 カテゴリ基準](build.md#wbs-100-ルールと-mece-原則) の必須カテゴリが 0 件の Target を検出する。
   Case は追加せず、件数の数え方と報告は [Adjustments for a `T-` Task](task-id.md#adjustments-for-a-t--task) に従う。
   `N-` の項目では漏れ検出をせず、Case も追加しない ([Adjustments for an `N-` Task](task-id.md#adjustments-for-an-n--task))。

3. 入力表の行数チェック

   各 Case の Input/Expected 表が 1 行であることを確認する。
   2 行以上の Case を分割するのは `N-XX-YY` の項目だけとする。`T-` と `N-XX-YY-ZZ` の項目は [Multiple Inputs](task-id.md#multiple-inputs) に従い `BLOCKED` にする。

重複がなく、全 Case の入力表が 1 行なら [Fill Progress](build.md#fill-progress) に進む。
`T-` の項目の必須カテゴリの抜けは、`GAPS` で報告すれば足り、進行を止めない。
