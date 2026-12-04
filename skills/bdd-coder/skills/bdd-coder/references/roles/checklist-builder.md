---
title: "Role: checklist-builder"
description: "Procedure for translating a natural-language request or a Task ID into a BDD implementation checklist. Canonical steps for the checklist-builder agent"
version: 1.5.2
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
  Two kinds of path are used as given, also when they are outside the project: paths under [`<docs_dir>`](../../SKILL.md#document-root-docs_dir), and absolute paths given by the caller.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Responsibility

Analyze a natural-language implementation request, decompose it into BDD tasks,
generate an implementation checklist at `checklist_path`,
and report it to the caller.
Do not start bdd-coder or any other agent: only the orchestrator spawns them.
Always build the checklist again, with every Case unchecked. Overwrite a file that already exists at the path.

## Inputs

| Parameter        | Description                                                                                                   |
| ---------------- | ------------------------------------------------------------------------------------------------------------- |
| `skill_dir`      | Absolute path of the skill directory (where `SKILL.md` is)                                                    |
| `local_dir`      | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                                                  |
| `temp_dir`       | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                                                |
| `checklist_path` | Absolute path of the checklist file, given by the caller (see [checklist-path.md](../checklist-path.md))      |
| `instruction`    | Natural-language instruction OR Task ID (`T01-02`, `T01-02-03`)                                               |
| `task_id`        | `N-` ID of the task (e.g. `N-007-01`), given by the caller (required only for a natural-language instruction) |
| `tasks_md`       | Path to tasks.md (required only when instruction is a Task ID)                                                |
| `directory`      | Repository root (default: current working directory)                                                          |

Check the inputs first. A required parameter is missing in any of these cases:

- There is no `checklist_path`. Do not derive the path.
- A natural-language instruction has no `task_id`. Do not make up an ID (such as a slug or a random word) in its place.
- A Task ID instruction has no `tasks_md`. Do not search for one.

Then write no file, stop, and report one `BLOCKED:` line that names the missing parameter (see Output Summary).

## Workflow

### Phase 1: Analyze Request

Determine input type, then extract task information:

**If input is a Task ID (Scenario ID `T01-02` or Case ID `T01-02-03`):**

1. Read `tasks_md` (path provided by caller).
2. Extract the matching task entry (Target, Scenario, Given/When/Then).
3. If the task's Scenario lists more than one input (e.g. "A or B", "any of A / B"),
   do NOT expand it into a multi-row Input/Expected table.
   You write only `checklist_path`, so you cannot split it in `tasks.md` yourself:
   write no checklist, stop, and report `BLOCKED` to the caller (see Output Summary).
4. Use the task entry as the source for checklist generation.

A Case ID input builds a checklist of that one Case only. Do not include the other Cases of its Scenario.
Phase 3.6 adds no Case to it.

**If input is a natural-language instruction:**

The instruction is the `Handoff` of one Scenario: other items of the same request implement the rest.
The checklist covers only what the instruction asks for. Phase 3.5 and 3.6 add no Case beyond it.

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

Do not ask the user: asking is the job of the orchestrator.
If target or behaviors are ambiguous, write no checklist, stop,
and report `BLOCKED` with ONE clarifying question (see Output Summary).

### Phase 2: Checklist Path

Output path: `checklist_path`, exactly as received. Never derive or change it.
Phase 4 creates its parent directory and writes exactly this path.

`<ID>` is the ID of the task (see [checklist-path.md](../checklist-path.md)):

- Scenario ID input: `<ID>` is the canonical Scenario ID (`T01-02` → `T-01-02`).
- Case ID input: `<ID>` is the canonical Case ID (`T01-02-03` → `T-01-02-03`), not its Scenario ID.
- Natural-language input: `<ID>` is the `N-` ID of `task_id`, as received.
  Numbers over 999 take more digits (`N-1000-01`), so never cut them to 3 digits.
  Never build or reserve an ID yourself: the `assign` operation of [id-manager.md](id-manager.md) does that.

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

- Generate as many Scenarios and Cases as needed to cover the request fully, and none beyond it.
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

   - `<docs_dir>/<namespace>/<module>/specifications/specifications.md`
     ([`<docs_dir>`](../../SKILL.md#document-root-docs_dir) is defined in `SKILL.md`)
   - If no spec exists, skip this phase.

2. Extract spec-defined edge cases:
   Read the spec and collect:

   - All entries in the **Edge Cases** table (Section 5 or equivalent)
   - Any `Condition → Outcome` rules in the Decision Rules section that are not yet covered (judged as in step 3)

   Skip every row whose `Class` is `Extension`, for every input type. It is a future extension:
   it is not a gap, gets no Case, and gets no `GAPS:` line.

3. Gap analysis:
   For each spec-defined case, check whether the checklist already has a corresponding test.
   For a Task ID input (Scenario ID or Case ID), a spec case is covered when any Case of `tasks_md` has it,
   whichever Target or Scenario that Case is in. The checklist holds only part of `tasks_md`, so do not judge by it alone.
   For a Case ID input, take only the spec cases of its Scenario.

   - Match by: input value, boundary condition, or rule ID (e.g. R-003)
   - Task ID input: if a spec case has NO matching Case in `tasks_md` → it is a **gap**
   - Natural-language input: if a spec case has NO matching checklist item → it is a **gap**.
     When the instruction asks for that case, it is not a gap: add it to the draft as a Case.

4. Handle each gap by the input type:

   - Every input: add no Case to the checklist for a gap.
   - Task ID input (Scenario ID or Case ID): the gap is implemented later,
     after the `add-gaps` operation of [id-manager.md](id-manager.md#operation-add-gaps) has added it to `tasks.md`.
     Phase 3.6 does not add it back as a Case either.
   - Natural-language input: there is no `tasks.md`, so the gap is only reported to the user.

   For every gap, take concrete Input / Expected values from the spec.
   Record them for the `GAPS:` lines of the Output Summary, with the origin ID and category.

   The origin ID of a Task ID input is always the Target ID (`T-01`) of the Target that owns the behavior of the gap,
   never a Scenario ID or a Case ID. `add-gaps` takes the new Case's `Target:` from it.
   Find the owner first: the function that the spec case describes, then the `## T-XX:` Target of `tasks_md`
   whose Cases name that function in `Target:` (or whose heading names it).

   - The owner may be a Target other than the input's: the origin is still the owner's Target ID (`T-02`).
   - No Target of `tasks_md` owns it, or you cannot tell which one does: write no `GAPS:` line.
     Report a `NO-OWNER:` line instead (see Output Summary). Never file it under the input's Target.

   For a natural-language input, the origin is the `N-` ID (`N-007-01`). Report its line too, although `add-gaps` skips `N-` origins.

   If no gaps are found, proceed to Phase 3.6 without changes.

### Phase 3.6: MECE Review

チェックリスト草稿を MECE (漏れなし・ダブり無し) の観点で検証する。

1. 重複検出 (ME チェック)

   各 Target の Case 一覧を走査し、**同じ同値クラスを指す Case が複数ないか** を確認する。

   - 同じ入力域を分割して 2 件以上に書いている場合 → 代表 1 件に統合し、残りを削除する
   - 異なる Task ID でも Expected 値と入力の意味が同じ場合 → 統合する
   - 統合後は次の空き Case ID を振り直す

2. 漏れ検出 (CE チェック)

   Case ID 入力ではこのチェックを行わない (Case を追加しない) 。

   5 カテゴリ基準で、必須カテゴリが 0 件の Target を次の表に従い検出する。

   | カテゴリ         | 必須 | 補う Case の内容                         |
   | ---------------- | ---- | ---------------------------------------- |
   | `[正常]`         | 必須 | happy path の最小 Case                   |
   | `[異常]`         | 必須 | 最も起こりやすい無効入力 Case            |
   | `[エッジケース]` | 必須 | 境界値 (空入力 or 最大値) の Case        |
   | `[FN確認]`       | 任意 | 実装を破壊したとき RED になるか確認 Case |
   | `[状態遷移]`     | 任意 | 状態変化を伴う振る舞いの Case            |

   欠けたカテゴリの扱いは入力の種類で変わる。いずれも具体的な Input / Expected を持たせる (抽象プレースホルダー禁止) 。

   - 自然言語入力: 指示が求める振る舞いの Case が欠けていれば、チェックリストに追加する。新しい Case ID は対象 Scenario 内の次の空き番号を割り当てる。他のカテゴリはタスクリストの別項目が担当するため、不足として数えず、`GAPS:` 行にもしない。
   - Scenario ID 入力: チェックリストには追加しない。仕様の gap と同じく `GAPS:` 行にする (origin は Target ID) 。

   Scenario ID 入力の件数は、チェックリストではなく `tasks_md` で、入力の Target 全体について数える。

   - その Target のカテゴリ見出し下にある Case を数える。
   - この実行の Phase 3.5 で記録した、入力の Target が持ち主の同じカテゴリの仕様 gap も数える (他の Target の gap と `NO-OWNER:` は数えない) 。同じ不足を 2 行にしないためである。
   - `Origin:` がその Target (または配下の Scenario) と同じカテゴリを指す Case も数える。追加済みの gap を再報告しないためである。
   - 入力の Target の Case が `Origin:` を持つ (gap から作られた Target である) 場合、このチェックを行わない。

   1. で統合した Case がある場合は、Task ID Mapping テーブルも更新する。

3. 入力表の行数チェック

   各 Case の Input/Expected 表が 1 行であることを確認する。

   - 自然言語の指示から作った Case が 2 行以上 → 入力ごとに Case を分け、次の空き Case ID を振る
   - Task ID 入力の Case が 2 行以上 → 黙って展開しない。チェックリストを書かずに停止し、`BLOCKED` を報告する

   必須カテゴリの確認が上の規則で済み (自然言語入力は指示の範囲内の Case が揃い、Scenario ID 入力は不足を `GAPS:` 行に記録済み) 、重複がなく、全 Case の入力表が 1 行なら Phase 4 に進む。

### Phase 4: Write Checklist

1. Create the parent directory of `checklist_path` if it does not exist.
2. Write the filled checklist (including the cases of the instruction added in Phase 3.5 and 3.6) to exactly `checklist_path`.
   Overwrite the file if it exists. Keep the empty `## Progress` section of the template as is.
3. Report the checklist path to the caller.

## Constraints

- MUST NOT write implementation code.
- MUST NOT run tests.
- MUST NOT create or modify any file other than `checklist_path`.
- MUST NOT edit `tasks.md` to record a gap: only the `add-gaps` operation of [id-manager.md](id-manager.md) does that.
- Checklist items MUST use concrete values — no `{{...}}` placeholders in the output file.
- One checklist per invocation. Do not merge multiple requests into one checklist.

## Output Summary

After writing the checklist, report to the caller:

```bash
CHECKLIST: <checklist_path>
TASKS: <count> targets, <count> scenarios, <count> cases
COVERAGE: spec gaps found=<N>, category gaps found=<N>
GAPS: <Target ID or N- ID> [<category>] <Input> -> <Expected>
NO-OWNER: <function> [<category>] <Input> -> <Expected>
HANDOFF: /bdd-coder --checklist <checklist_path>
```

In addition to the `COVERAGE:` count, report one `GAPS:` line per gap: each spec gap of Phase 3.5 (except those reported as `NO-OWNER:`) and each Scenario ID category gap of Phase 3.6.
`spec gaps found` counts every spec gap, `NO-OWNER:` ones included.
Write it in the form that the [`add-gaps`](id-manager.md#operation-add-gaps) operation reads.
For example: `GAPS: T-01 [異常] "" -> error "empty path"`.
With no gap to report, write no `GAPS:` line at all, not even `GAPS: none`.

Report one `NO-OWNER:` line per spec gap of a Task ID input that has no owner Target (Phase 3.5). With none, write no `NO-OWNER:` line.

Write the values so that `add-gaps` reads them as meant:

- Input must not contain `->` (reword it): the line is split at the first `->`. Expected may contain it.
- Input and Expected must be non-empty after trimming, so write the empty string as `""`.
- Each gap is one physical line: write a newline as `\n`.

If stopped, report instead only the one matching line:

```bash
# a task lists multiple inputs in one Case
BLOCKED: <Task ID> has <N> inputs in one Case — split it in tasks.md (/deckrd tasks --force) before implementing
# a required parameter is missing
BLOCKED: missing parameter <name>
# the target or behaviors of the instruction are ambiguous
BLOCKED: ambiguous instruction — <one question for the user>
```
