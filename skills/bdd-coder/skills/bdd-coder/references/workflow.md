---
title: WORKFLOW - Phase の遷移
description: bdd-coder の Phase ごとの実行内容、遷移条件、参照先
---

## WORKFLOW

手順は参照先が定める。**Phase の開始前に参照先を Read する。** 全体に効く規則は [SKILL.md](../SKILL.md)。

## Usage

```bash
/bdd-coder:bdd-coder "implement config file parser"  # 自然言語: N- ID のタスク一覧を表示して停止
/bdd-coder:bdd-coder N-007-02                        # 一覧の Scenario を実装
/bdd-coder:bdd-coder N-007-01..03                    # 範囲指定
/bdd-coder:bdd-coder 'N-007-*'                       # Target 配下の pending をすべて
/bdd-coder:bdd-coder N-007                           # Target の pending から 1 件選ぶ
/bdd-coder:bdd-coder T01                             # Target ID: Scenario ごとの項目から 1 件選ぶ
/bdd-coder:bdd-coder T01-02                          # Scenario ID
/bdd-coder:bdd-coder T01-02-03                       # Case ID: その Case だけ
/bdd-coder:bdd-coder T01-02 --checklist <path>       # 既存チェックリストを使う
/bdd-coder:bdd-coder T01-01..03                      # 範囲指定 (順に実行、fail-fast)
/bdd-coder:bdd-coder 'T01-*'                         # Target 配下の全 Scenario
/bdd-coder:bdd-coder --tasklist <path> [--item L-02] # 既存タスクリストを使う
/bdd-coder:bdd-coder --resume                        # 中断した作業を再開
```

## Flow

| Phase | 実行内容                     | 次へ進む条件              | 分岐                                                                           | 手順                                                  |
| ----- | ---------------------------- | ------------------------- | ------------------------------------------------------------------------------ | ----------------------------------------------------- |
| 0     | 環境検出と SESSION BASELINE  | ENV PROFILE を取得        | —                                                                              | 下の Phase 0                                          |
| 1     | 項目選択とチェックリスト生成 | CHECKLIST PATH がある     | `invalid-input` / `failed` / `BLOCKED` / 実行対象なし → 6 (例外は下の Phase 1) | [tasklist-checklist.md](phases/tasklist-checklist.md) |
| 2     | Target の依存関係分析        | 直列 / 並列グループを決定 | —                                                                              | 下の Phase 2                                          |
| 3     | bdd-coder に委譲             | 全 Target が完了          | `BLOCKED` → ユーザー判断                                                       | [dispatch.md](phases/dispatch.md)                     |
| 4     | 品質ゲートとコードレビュー   | 全ゲート合格              | 失敗は修正して再実行。3 回でユーザーに相談                                     | [quality-gate.md](phases/quality-gate.md)             |
| 5     | 完了判定と書き戻し           | レポート出力              | 複数タスク実行で次の項目がある → 1b                                            | [write-back.md](phases/write-back.md)                 |
| 6     | セッション終了               | —                         | —                                                                              | 下の Phase 6                                          |

- 範囲指定と `T01-*` / `N-007-*`: [multi-task-run.md](phases/multi-task-run.md)
- session.json の保存と `--resume`: [session-resume.md](session-resume.md)

よくある停止:

- Task ID を指定したが tasks.md がない: `/deckrd tasks` までを実行するか、自然言語で指示する
- Phase 4 でテストが失敗する: Phase 3 に戻って該当タスクを再委譲する。Phase 4 は飛ばさない
- アナウンスなしで Phase を飛ばした: アナウンスして最初からやり直す

## Phase 0: 環境検出

1. コードを書く前に **SESSION BASELINE** を記録する (Phase 4 のフォールバックで使う)。
   `git status --porcelain=v1 --untracked-files=all` の各行からパス (3 文字目以降) を取り出す。
   リネーム行は旧パスと新パスの両方を入れる。空でもよい。
2. **explore-agent** ([Role](roles/explorer.md)) を Spawn する。
   渡すパス: `skill_dir`, `local_dir`, `temp_dir`。
   ほかに渡す値: `scope: pattern-detection`,
   `directory` (リポジトリルート。monorepo はサブパッケージルート),
   `focus: test-framework,build-tools,lint,type-check`
3. 返された Commands 表を **ENV PROFILE** として保持する
   (`<temp_dir>/deckrd-work/env-profile.md`)。

## Phase 1: Role の順序

Task ID の入力は、orchestrator が id-manager、tasklist-builder、checklist-builder の順に起動する。
自然言語の入力は、tasklist-builder (`decompose`)、id-manager、tasklist-builder の順に起動し、タスク一覧を表示して停止する。

id-manager の operation は 3 つある。

| operation  | 実行する時点                                     | `invalid-input` / `failed` の扱い                                    |
| ---------- | ------------------------------------------------ | -------------------------------------------------------------------- |
| `resolve`  | Phase 1a: Task ID の入力、tasklist-builder の前  | `DETAIL` を報告して Phase 6                                          |
| `assign`   | Phase 1a: 自然言語の入力、tasklist-builder の前  | `DETAIL` を報告して Phase 6                                          |
| `add-gaps` | Phase 1b: Task ID の checklist に `GAPS:` がある | `DETAIL` を報告して続行。`tasks.md` を復元できなかった場合は Phase 6 |

tasklist-builder の `STATUS: questions` は、利用者に質問して `decompose` を再実行する。
曖昧な指示の `BLOCKED` は、利用者に質問して checklist-builder を再実行する。

id-manager、tasklist-builder、checklist-builder のすべてを飛ばす入力は、次の 2 つだけ。

- `--checklist <path>`
- checklist が記録済みの `--resume`

ほかの経路は [Input routing](phases/tasklist-checklist.md#input-routing) が定める。

## Phase 2: 依存関係分析

1. 各 Target が変更するファイルを特定する。
2. ファイルかチェックリストを共有する、または前段の出力に依存する Target は直列、それ以外は並列グループにする。
   implementer は進捗を `checklist_path` の `## Progress` に記録するため、同じチェックリストに同時に書くと記録が失われる。
   チェックリストの共有は、分割後に各 Target へ渡す `checklist_path` で判断する
   ([dispatch.md](phases/dispatch.md#one-checklist-per-target))。
3. 同じファイルを変更する Case は並列にしない。Target 内の Case は常に直列とする。

## Phase 6: セッション終了

- メモリ上のセッション情報 (ENV PROFILE、TASKLIST PATH など) を破棄する。
- session.json の `bdd_coder` は消さない。途中終了なら `in-progress` のまま残す (`--resume` で再開)。
- コミットはユーザーが行うよう伝える。
