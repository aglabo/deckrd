---
title: "Role: checklist-builder"
description: "Procedure for translating a natural-language request or a Task ID into a BDD implementation checklist. Canonical steps for the checklist-builder agent"
version: 1.0.0
---

## Role: checklist-builder

<!-- textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->
<!-- cspell:words MECE -->

This Role is the **canonical procedure** for building one implementation checklist.

- In Claude Code, the `checklist-builder` agent (`agents/checklist-builder.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller. The skill may be installed outside the project, so never resolve these against the skill directory.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Responsibility

Analyze a natural-language implementation request, decompose it into BDD tasks,
generate an implementation checklist at the path defined in [checklist-path.md](../checklist-path.md),
then invoke `/bdd-coder` with the generated checklist path.
Always build the checklist again, with every Case unchecked. Overwrite a file that already exists at the path.

## Inputs

| Parameter     | Description                                                    |
| ------------- | -------------------------------------------------------------- |
| `skill_dir`   | Absolute path of the skill directory (where `SKILL.md` is)     |
| `local_dir`   | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)   |
| `temp_dir`    | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`) |
| `scope`       | `<scope>` of the checklist path, decided by the caller         |
| `instruction` | Natural-language instruction OR Task ID (e.g. `T01-02`)        |
| `tasks_md`    | Path to tasks.md (required only when instruction is a Task ID) |
| `directory`   | Repository root (default: current working directory)           |

## Workflow

### Phase 1: Analyze Request

Determine input type, then extract task information:

**If input is a Task ID (e.g. `T01-02`):**

1. Read `tasks_md` (path provided by caller).
2. Extract the matching task entry (Target, Scenario, Given/When/Then).
3. If the task's Scenario lists more than one input (e.g. "A or B", "any of A / B"),
   do NOT expand it into a multi-row Input/Expected table.
   `tasks.md` is outside `<temp_dir>/checklist/`, so you cannot split it yourself:
   write no checklist, stop, and report `BLOCKED` to the caller (see Output Summary).
4. Use the task entry as the source for checklist generation.

**If input is a natural-language instruction:**

1. Read the instruction carefully.
2. Identify:
   - Target: function, class, or module to implement
   - Behaviors: normal cases, error cases, edge cases
   - Constraints: language, framework, existing code to extend
3. If the instruction mentions extending or modifying existing code,
   use a semantic code search tool if available (otherwise Grep / Glob) to locate relevant implementations:
   - query: `"<Target> implementation"`
   - query: `"<Target> related functions patterns"`
     Use results to refine Behaviors and Constraints (concrete function names, signatures, edge cases).
     If the target is purely new (no existing code to extend), skip this step.

If target or behaviors are ambiguous, ask ONE clarifying question before proceeding.

### Phase 2: Decide the Checklist Path

Output path: `<temp_dir>/checklist/<scope>/<ID>.checklist.md` (see [checklist-path.md](../checklist-path.md)).

- Task ID input: `<ID>` is the canonical Scenario ID (`T01-02` → `T-01-02`).
- Natural-language input: `<ID>` is `<content-slug>-<random-adjective>`.
  - `<content-slug>`: kebab-case summary of the implementation target (e.g. `add-greeting-function`, `parse-config-file`)
    - Derived from the instruction: verb + noun, max 4 words, lowercase, hyphens only
  - `<random-adjective>`: one random adjective selected via `adjective_random()`

Select the adjective (natural-language input only) using the Bash tool.
Always set `SKILL_ROOT` to the absolute path of the bdd-coder skill directory (the directory that holds `SKILL.md`),
overwriting any existing value: an inherited `SKILL_ROOT` may point to another skill.

```bash
SKILL_ROOT="<absolute path of the bdd-coder skill directory>"
. "${SKILL_ROOT}/scripts/libs/naming.lib.sh"
adjective=$(adjective_random)
```

### Phase 3: Build Checklist

Use the template at:
`assets/templates/implementation-checklist.tpl.md`

Fill in all `{{...}}` placeholders based on the analyzed request:

| Placeholder             | How to fill                                        |
| ----------------------- | -------------------------------------------------- |
| `{{TEST_TARGET_NAME}}`  | Exact function/method/class name to implement      |
| `{{FUNCTION_NAME}}`     | Same as TEST_TARGET_NAME (or the primary function) |
| `{{SCENARIO_BEHAVIOR}}` | Concrete behavior description for the scenario     |
| `{{CASE_DESCRIPTION}}`  | One-line description of the specific test case     |
| `{{INPUT_EXAMPLE}}`     | Concrete input value (literal, not abstract)       |
| `{{EXPECTED_EXAMPLE}}`  | Concrete expected output value                     |
| `YYYY-MM-DD HH:MM:SS`   | Current timestamp                                  |

Guidelines:

- Generate as many Scenarios and Cases as needed to cover the request fully.
- Each Case must have a concrete input/expected pair — no abstract placeholders in the output.
- Follow the Task ID hierarchy: `T-<Target>-<Scenario>-<Case>`.
- Append `-TF` items after every Scenario group; append `-CF` after all Scenarios.

#### WBS 100% ルールと MECE 原則

生成するチェックリストは各階層で MECE (漏れなし・ダブり無し) でなければならない。

**各階層の 100% ルール:**

| 階層     | 100% ルールの意味                                              |
| -------- | -------------------------------------------------------------- |
| Target   | 実装対象のすべての関数・クラスを T-XX に割り当てる。漏れなし。 |
| Scenario | 各 T-XX の全振る舞いを Scenario として列挙する。重複なし。     |
| Case     | 各 Scenario の全同値クラスを Case に割り当てる。重複なし。     |

**同値分割 + 境界値分析 (Case の MECE 化手順):**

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

**5 カテゴリ基準 (Case の分類ラベル):**

| ラベル           | 対象                                                | 必須           |
| ---------------- | --------------------------------------------------- | -------------- |
| `[正常]`         | 有効入力の happy path (同値クラス × 境界値)         | 必須           |
| `[異常]`         | 無効入力 / エラー状態 / 型違い / null / 空 / 過大   | 必須           |
| `[エッジケース]` | 境界値 (min/max/min±1/max±1) 、特殊文字             | 必須           |
| `[FN確認]`       | False-negative 確認 (実装を壊したとき RED になるか) | 対象がある場合 |
| `[状態遷移]`     | 状態依存の振る舞い (初期→有効→終了、認可→非認可)    | 対象がある場合 |

### Phase 3.5: Spec Coverage Review

After building the checklist draft, cross-check it against the specification to find missing test cases.

1. Locate the specification:
   Look for a spec document relevant to the implementation target:

   - `docs/.deckrd/<module>/specifications/specifications.md`
   - If no spec exists, skip this phase.

2. Extract spec-defined edge cases:
   Read the spec and collect:

   - All entries in the **Edge Cases** table (Section 5 or equivalent)
   - Any `Condition → Outcome` rules in the Decision Rules section that are not yet covered by a checklist item

3. Gap analysis:
   For each spec-defined case, check whether the checklist already has a corresponding test:

   - Match by: input value, boundary condition, or rule ID (e.g. R-003)
   - If a spec case has NO matching checklist item → it is a **gap**

4. Add missing cases:
   For each gap found:

   1. Add a new Case entry to the appropriate Scenario group in the checklist draft
   2. Assign the next available Case ID (e.g. if T-01-04-01 exists, add T-01-04-02)
   3. Fill in concrete Input / Expected values from the spec

   If no gaps are found, proceed to Phase 3.6 without changes.

### Phase 3.6: MECE Review

チェックリスト草稿を MECE (漏れなし・ダブり無し) の観点で検証する。

1. 重複検出 (ME チェック)

   各 Target の Case 一覧を走査し、**同じ同値クラスを指す Case が複数ないか** を確認する。

   - 同じ入力域を分割して 2 件以上に書いている場合 → 代表 1 件に統合し、残りを削除する
   - 異なる Task ID でも Expected 値と入力の意味が同じ場合 → 統合する
   - 統合後は次の空き Case ID を振り直す

2. 漏れ検出 (CE チェック)

   5 カテゴリ基準で、必須カテゴリが 0 件の Target を次の表に従い検出する。

   | カテゴリ         | 必須 | 0 件の場合の対処                         |
   | ---------------- | ---- | ---------------------------------------- |
   | `[正常]`         | 必須 | happy path の最小 Case を追加            |
   | `[異常]`         | 必須 | 最も起こりやすい無効入力 Case を追加     |
   | `[エッジケース]` | 必須 | 境界値 (空入力 or 最大値) の Case を追加 |
   | `[FN確認]`       | 任意 | 実装を破壊したとき RED になるか確認 Case |
   | `[状態遷移]`     | 任意 | 状態変化を伴う振る舞いの Case を追加     |

   追加する Case は具体的な Input / Expected を持つ (抽象プレースホルダー禁止) 。
   新しい Case ID は対象 Scenario 内の次の空き番号を割り当てる。

   1. で統合した Case がある場合は、Task ID Mapping テーブルも更新する。

3. 入力表の行数チェック

   各 Case の Input/Expected 表が 1 行であることを確認する。

   - 自然言語の指示から作った Case が 2 行以上 → 入力ごとに Case を分け、次の空き Case ID を振る
   - Task ID 入力の Case が 2 行以上 → 黙って展開しない。チェックリストを書かずに停止し、`BLOCKED` を報告する

   すべての必須カテゴリが揃い、重複がなく、全 Case の入力表が 1 行なら Phase 4 に進む。

### Phase 4: Write Checklist

1. Create `<temp_dir>/checklist/<scope>/` directory if it does not exist.
2. Write the filled checklist (including any cases added in Phase 3.5 and 3.6) to `<temp_dir>/checklist/<scope>/<ID>.checklist.md`.
   Overwrite the file if it exists. Keep the empty `## Progress` section of the template as is.
3. Report the checklist path to the caller.

## Constraints

- MUST NOT write implementation code.
- MUST NOT run tests.
- MUST NOT modify files outside `<temp_dir>/checklist/`.
- Checklist items MUST use concrete values — no `{{...}}` placeholders in the output file.
- One checklist per invocation. Do not merge multiple requests into one checklist.

## Output Summary

After writing the checklist, report to the caller:

```bash
CHECKLIST: <temp_dir>/checklist/<scope>/<ID>.checklist.md
TASKS: <count> targets, <count> scenarios, <count> cases
COVERAGE: spec gaps added=<N>, category gaps added=<N>
HANDOFF: /bdd-coder --checklist <path>
```

If stopped because a task lists multiple inputs in one Case, report instead:

```bash
BLOCKED: <Task ID> has <N> inputs in one Case — split it in tasks.md (/deckrd tasks) before implementing
```
