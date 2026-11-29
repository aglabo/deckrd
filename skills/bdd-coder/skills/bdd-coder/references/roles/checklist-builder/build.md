---
title: "checklist-builder: Build"
description: "Checklist draft, MECE rules, Progress section, and file writing of the checklist-builder Role"
---

## Build

<!-- textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->
<!-- cspell:words MECE -->

## Check the Existing Checklist

A checklist is not reused. The only checklist used again is one whose implementation was interrupted.

When a file already exists at `checklist_path`, check it before building.
The table in [One task, one checklist](../../checklist-paths.md#one-task-one-checklist) decides its handling.
For an interrupted one, also check whether it is [stale](../../checklist-paths.md#stale-checklist).

| Handling               | Action                                                                                                                                     |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Interrupted, not stale | Leave the file unchanged, stop, and report `INTERRUPTED` (see [Output Summary](io.md#output-summary)). The caller continues with that file |
| Interrupted, stale     | [Rebuild](#rebuild-a-stale-checklist) it: continue with the next steps, and replace the file                                               |
| Finished               | [Replace](#replace-a-finished-checklist) it: continue with the next steps                                                                  |
| Not started            | Build a new checklist and replace the file                                                                                                 |

## Replace a Finished Checklist

Build a new checklist and replace the file. Code for the old Cases already exists. So for each Case that the
old file holds and that is not `[x]` in `tasks_md`, end its Progress rows with `state: todo changed`.
[Checked Cases](#checked-cases) apply as in any build.

## Rebuild a Stale Checklist

Read the old checklist before you replace it. Build the draft, run the reviews, and fill Progress as for a new
checklist. The hierarchy, headings, check items, and Task ID Mapping then come from the current `tasks_md`.
Then take over the progress of the old file by the first row that matches each Case:

| Case in the current `tasks_md`                       | Progress in the new checklist                                          |
| ---------------------------------------------------- | ---------------------------------------------------------------------- |
| `[x]` in `tasks_md`                                  | [Checked Cases](#checked-cases), even when it is changed               |
| [Same](../../checklist-paths.md#stale-checklist)     | Keep its check items, Progress rows, and Case Log row                  |
| Changed                                              | Items unchecked, rows ending in `state: todo changed`, no Case Log row |
| Added                                                | Items unchecked, rows `state: todo`, no Case Log row                   |
| Any Case, when the old file has no `## Source` table | Items unchecked, rows ending in `state: todo changed`, no Case Log row |

- A removed Case has no part in the new checklist.
- Keep a `-TF` check only when every Case of its Scenario is same, and a `-CF` check only when every Case is same
  and none is added or removed.
- Carry over the `### Changed Files` section with every line. When the old file has no such section
  and has a `done` row or a checked item, write no section: its absence tells Phase 4 that the list is incomplete.
- Set `write_back: pending`.

## Checked Cases

A Case of a `T-` task whose line in `tasks_md` is `- [x]` is already complete. Write it as complete:

- Check its `-R`, `-G`, and `-F` items.
- Write each of its Progress rows as `- [x] ... state: done`.
- Add its Case Log row: RED `FAIL (earlier run)`, GREEN `PASS`, REFACTOR `PASS`.

In a rebuild, keep the Case Log row of the old file when it has one.

## Build the Draft

Use the template at:
`assets/templates/implementation-checklist.tpl.md`

Fill in all `{{...}}` placeholders based on the analyzed task:

| Placeholder             | How to fill                                        |
| ----------------------- | -------------------------------------------------- |
| `{{TEST_TARGET_NAME}}`  | Exact function/method/class name to implement      |
| `{{FUNCTION_NAME}}`     | Same as TEST_TARGET_NAME (or the primary function) |
| `{{SCENARIO_BEHAVIOR}}` | Concrete behavior description for the scenario     |
| `{{CASE_DESCRIPTION}}`  | One-line description of the specific test case     |
| `{{INPUT_EXAMPLE}}`     | Concrete input value (literal, not abstract)       |
| `{{EXPECTED_EXAMPLE}}`  | Concrete expected output value                     |
| `YYYY-MM-DD HH:MM:SS`   | Current timestamp                                  |

Fill the `## Source` table of a `T-` task with one row per Case of the checklist.
Each `{{CASE_*HASH}}` value is the output of [`case-hashes.sh`](../../checklist-paths.md#stale-checklist),
never a value that you compute or copy by hand. For an `N-` task, delete the whole `## Source` section.

Fill the identification keys in the frontmatter, `task_id` and `tasks_md`, which record the task of the file.
Take their values from [Identification Keys](task-id.md#identification-keys).

Replace every sample ID of the template (such as `T-01` and `T-01-01`) with an ID based on `task_id`.
This applies to the hierarchy diagram, headings, and check items.
It also applies to Task ID Mapping and Progress.
Delete the sample Scenarios and Cases that the task of `task_id` does not have.
The Target ID and the Scenario ID are the leading parts of `task_id`, also when it is a Case ID:
for both `T-03-02` and `T-03-02-04`, the Target is `T-03` and the Scenario is `T-03-02`.

Guidelines:

- Cover the task of `task_id` fully, within the Cases that [Case IDs](task-id.md#case-ids) allows.
- Each Case must have a concrete input/expected pair — no abstract placeholders in the output.
- Follow the ID hierarchy `<T or N>-<Target>-<Scenario>-<Case>`.
- Append `-TF` items after every Scenario group; append `-CF` after all Scenarios.
  `-TF` uses the same Scenario ID and `-CF` the same Target ID: in the example above, they are `T-03-02-TF` and `T-03-CF`.

## WBS 100% ルールと MECE 原則

生成するチェックリストは各階層で MECE (漏れなし・ダブり無し) でなければならない。

**各階層の 100% ルール:**

| 階層     | 100% ルールの意味                                                          |
| -------- | -------------------------------------------------------------------------- |
| Target   | 実装対象のすべての関数・クラスを T-XX または N-XX に割り当てる。漏れなし。 |
| Scenario | 各 T-XX または N-XX の全振る舞いを Scenario として列挙する。重複なし。     |
| Case     | 各 Scenario の全同値クラスを Case に割り当てる。重複なし。                 |

**同値分割 + 境界値分析 (Case の MECE 化手順):**

この手順で Case を作るのは `N-XX-YY` の項目だけとする。他の項目の Case は [Case IDs](task-id.md#case-ids) が決める。

1. 関数の入力ドメインを **同値クラス** に分割する:
   - 有効クラス: 期待どおりに動作する入力群 (複数の値域がある場合はクラスごとに分割)
   - 無効クラス: 型違い / null / undefined / 空文字 / 範囲外など (クラスごとに 1 Case)
2. 境界値: 各クラスの上限・下限・その±1 を Case として追加する
3. 同じ同値クラスから 2 つ以上の Case を作らない (ME の保証)
4. すべての同値クラスに Case が 1 つ以上あることを確認する (CE の保証)

**1 Case = 1 入力 (有効クラス・無効クラス共通):**

- 1 Case の Input/Expected 表は 1 行だけにする。入力が 2 つあれば、Case と Task ID を 2 つずつに分ける。
- 振る舞いが起きてはならない入力 (対照ケース) は、独立した Case にする。
- 集合全体の性質を 1 回で比べるアサーション (例: 全 ID が一意) は、その集合を 1 行の Input として書く。
- Case を分ける規則は `N-XX-YY` の項目だけに適用する。`T-` と `N-XX-YY-ZZ` の項目は [Multiple Inputs](task-id.md#multiple-inputs) に従う。

**5 カテゴリ基準 (Case の分類ラベル):**

| ラベル           | 対象                                                | 必須           |
| ---------------- | --------------------------------------------------- | -------------- |
| `[正常]`         | 有効入力の happy path (同値クラス × 境界値)         | 必須           |
| `[異常]`         | 無効入力 / エラー状態 / 型違い / null / 空 / 過大   | 必須           |
| `[エッジケース]` | 境界値 (min/max/min±1/max±1) 、特殊文字             | 必須           |
| `[FN確認]`       | False-negative 確認 (実装を壊したとき RED になるか) | 対象がある場合 |
| `[状態遷移]`     | 状態依存の振る舞い (初期→有効→終了、認可→非認可)    | 対象がある場合 |

`N-` の項目では必須カテゴリを確認せず、カテゴリを満たすための Case も追加しない。Scenario の分割は orchestrator が担当する。

## Fill Progress

Fill the `## Progress` section of the template after the cases are final.
Write rows for every Case, including the cases split off in the [MECE Review](review.md#mece-review): one row per assertion.
Each new row has this form:

```markdown
- [ ] [<Case ID>] testCaseN: <description> state: todo
```

- `<Case ID>` is `T-XX-YY-ZZ` or `N-XX-YY-ZZ`.
- A Case with several assertions has several rows with the same Case ID.
- `N` in `testCaseN` is a sequential number across the whole section; it does not restart for each Case.
- In a new checklist, `### Changed Files` has no entry, and `### Case Log` has no data rows.
  A row is added when a Case is completed.
- The exceptions are [checked Cases](#checked-cases), a [rebuild](#rebuild-a-stale-checklist),
  and the [replacement of a finished checklist](#replace-a-finished-checklist).

## Write the Checklist

1. Create the parent directory of `checklist_path` if it does not exist.
2. Write the filled checklist, as the [reviews](review.md) left it, to `checklist_path`.
3. Report the checklist path to the caller, in the [Output Summary](io.md#output-summary) format.
