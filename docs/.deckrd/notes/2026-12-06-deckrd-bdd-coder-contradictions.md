---
title: deckrd / bdd-coder 矛盾点一覧
description: README を基本仕様として、プロンプト・コード・文書の矛盾を列挙した調査メモ
date: 2026-12-06
branch: fix/deckrd/refined-to-minimal
commit: 84eec130
---

## このメモの使い方

- 対象: `skills/deckrd/` と `skills/bdd-coder/` を 1つの製品とみなした矛盾点。
- 調査方法: 静的な読解のみ。スクリプトとテストは実行していない。
- 行番号は commit `84eec130` 時点。修正前に該当行を読み直すこと。
- ID (`A1` など) は固定。解消した項目は削除せず、状態を `done` にする。
- 確認欄: `済` = 該当行を再確認、`一部` = 根拠の一部だけ再確認、`未` = 調査エージェントの報告のまま。
- 状態欄: `open` / `done` / `wontfix`。

## パスの略記

| 略記  | 実パス (リポジトリルート起点)        |
| ----- | ------------------------------------ |
| `D/`  | `skills/deckrd/skills/deckrd/`       |
| `B/`  | `skills/bdd-coder/skills/bdd-coder/` |
| `BP/` | `skills/bdd-coder/`                  |
| `R/`  | `D/assets/inits/docs/rules/`         |
| `UG/` | `docs/user-guides/`                  |
| `DG/` | `docs/developer-guides/`             |

ファイル名だけの表記は次の場所を指す。

- deckrd のコマンド (`tasks.md`、`spec.md` など): `D/references/commands/`
- `generate-doc.sh`: `D/scripts/subcommands/`
- bdd-coder の Role (`implementer.md`、`explorer.md` など): `B/references/roles/`
- bdd-coder の Phase (`dispatch.md`、`write-back.md` など): `B/references/phases/`

## 解消方針 (提案。ユーザー未確定)

README を基本仕様とする。ただし README 自体の誤り (A6、B8、D3) は README を直す。

| 決定事項              | 推奨                                                                 |
| --------------------- | -------------------------------------------------------------------- |
| 実装単位              | Scenario = 1タスク、Case = 1テストケース、Target = ブランチ          |
| テスト構造・ID の正本 | bdd-coder の `implementer.md` と `check-test-ids`。deckrd を合わせる |
| `prog` の正本         | `.project.json` (bdd-coder がこれを読む)                             |
| bdd-coder の位置づけ  | 単体利用可。`tasks.md` は任意                                        |

修正順 (各段を別コミット):

1. A1-A3: `generate-doc.sh` で複数コンテキストと MODULE を渡し、分割仕様に対応 (ShellSpec を先に書く)
2. A7-A9、D1、D2: DR 追記、設定の反映、explore-agent の権限 (A7 は文書を手動追記に直すのが最小)
3. A4-A6、B1-B5: ゲート・実装単位・テスト構造の統一
4. B6-B12、C、D
5. E

## A. 高: 実行が壊れる / 指定が効かない

| ID  | 状態 | 確認 | 矛盾                                                                                                                                                                                                                                                                                             | 根拠                                                                                                                                                  |
| --- | ---- | ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| A1  | done | 済   | `tasks` のコマンドが仕様書も MODULE も渡さない。プロンプトは SPECIFICATIONS と MODULE を要求するが、スクリプトが渡すパラメータは LANG のみ。実際の生成結果は未確認                                                                                                                               | `tasks.md:72,231`、`D/assets/prompts/tasks.prompt.md:18-37`、`generate-doc.sh:378-400`                                                                |
| A2  | done | 一部 | 「追加コンテキストを渡せ」とあるが、受け取れるコンテキスト引数は1つ。辞書生成では既存内容が失われるおそれ                                                                                                                                                                                        | `req.md:144`、`impl.md:295`、`D/references/commands/spec-phases/10-generate.md:61`、`spec-phases/09-dictionary.md:124-131`、`generate-doc.sh:230-235` |
| A3  | done | 一部 | 分割仕様は `specifications-<area>.md` になるが、後続は `specifications.md` 固定。分割 implementation も同様                                                                                                                                                                                      | `spec.md:106-110`、`impl.md:289,375`、`tasks.md:22`、`rev.md:33,160`、`review.md:113-114`、`skills/deckrd/skills/deckrd-review/SKILL.md:60-61`        |
| A4  | done | 済   | `tasks` の前提が「impl 完了」「spec 完了」「impl のみ」の3通り                                                                                                                                                                                                                                   | `D/SKILL.md:139,146`、`tasks.md:21`、`rev.md:429`、`DG/deckrd-commands.md:193`                                                                        |
| A5  | done | 済   | ガイドの「既存コードから」は `rev --to req` 開始だが、`specifications.md` が必須で失敗する                                                                                                                                                                                                       | `UG/02-commands.ja.md:907`、`rev.md:33`                                                                                                               |
| A6  | done | 済   | README の `rev [--from code]` は存在しない                                                                                                                                                                                                                                                       | `README.md:116`、`README.ja.md:115`、`rev.md:35`                                                                                                      |
| A7  | open | 済   | `review --phase harden` の DR 自動追記・採番がスクリプトにない。出力の `### DR-XX` は採番対象の `## DR-n` とも不一致                                                                                                                                                                             | `review.md:181-200`、`generate-doc.sh:519-531`、`D/references/roles/dr-writer.md:74`                                                                  |
| A8  | open | 一部 | `/deckrd project --prog` は `.project.json` のみ更新。bdd-coder は `session.json` の `prog` (次点 `.deckrd/profile.json`) を読む。`--ai-model` も同様                                                                                                                                            | `project.md:87-89`、`explorer.md:47-52`、`D/scripts/project.sh`、`D/scripts/libs/config.lib.sh:120`                                                   |
| A9  | open | 済   | explore-agent に Write ツールがないのに `env-profile.md` の出力が必須。Bash での書き込みも禁止                                                                                                                                                                                                   | `BP/agents/explore-agent-coder.md:7`、`explorer.md:29,130-134`                                                                                        |
| A10 | open | 済   | `rev` は逆順 (コード / checklist → tasks → impl → spec → req) で復元するが、起点の `rev --to tasks` がない。`--to impl` はコードを元にしている。新機能として別に作る。決定: tasks は基本コードから作り、bdd-coder のチェックリストがあれば利用する。`--to impl` は作成した `tasks.md` を元にする | `rev.md` の対象表 (`No tasks target`)                                                                                                                 |

## B. 中: deckrd と bdd-coder の接続

| ID  | 状態 | 確認 | 矛盾                                                                                                                                                | 根拠                                                                                                                                                                  |
| --- | ---- | ---- | --------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| B1  | open | 一部 | 「1タスク」の単位が Case / Scenario / Target の3通り。Scenario ID や `N-` ID を渡した場合の Case ID 紐付けも未定義                                  | `D/assets/templates/tasks.template.md:14`、`multi-task-run.md:3`、`implementer.md:13,118`、`dispatch.md:66,88`、`R/deckrd-rule-workflow.md:71`                        |
| B2  | open | 一部 | `/bdd-coder:bdd-coder T01` で Target 全体が実装されるように読めるが、実際は Scenario を1つ選ぶ。未完了の Target をマージし得る (全体指定は `T01-*`) | `README.md:48`、`DG/workflow.md:256-263`、`tasklist-checklist.md:129-134`                                                                                             |
| B3  | open | 未   | テスト構造とテスト ID が不一致。deckrd は3階層で ID なし、bdd-coder は5階層で ID 必須。deckrd 内部でも3通り                                         | `tasks.md:142-155`、`D/assets/prompts/tasks.prompt.md:97-99`、`R/deckrd-rule-testing-guidelines.md:67-87`、`implementer.md:54-72`                                     |
| B4  | open | 一部 | checklist-builder が Case を統合・再採番でき、`tasks.md` への書き戻しとずれる                                                                       | `checklist-builder.md:235-239`、`tasks.md:27`                                                                                                                         |
| B5  | open | 未   | 「1 Case = 1 `it()`」と「同じ Given/When は既存テストに追記」が衝突                                                                                 | `tasks.md:172`、`implementer.md:49,65`                                                                                                                                |
| B6  | open | 未   | 配布ルールと bdd-coder の規約が分岐 (共通化の可否、最初から PASS する場合、コメント要件)。implementer はコーディング規約を読まない                  | `R/deckrd-rule-bdd-cycle.md:44,67`、`implementer.md:162,235`、`R/deckrd-rule-testing-guidelines.md:289,326-329`、`B/references/guidelines/code-comments.md:12-30,153` |
| B7  | open | 未   | 配布ルールは bdd-coder 必須。README は任意で「方法論を強制しない」                                                                                  | `README.md:142,155`、`R/deckrd-rule-bdd-cycle.md:75-77`、`R/deckrd-rule-workflow.md:46`                                                                               |
| B8  | open | 一部 | README は `tasks.md` 必須、SKILL.md は自然言語も可                                                                                                  | `README.md:193`、`UG/01-quickstart.ja.md:305-308`、`B/SKILL.md:5`、`CLAUDE.md:33`                                                                                     |
| B9  | open | 未   | 「独立プラグイン」だが、session 保存・ignore 設定・MCP・規約参照で相互依存                                                                          | `CLAUDE.md:22,33`、`B/references/session-resume.md:60-61`、`DG/plugin-system.md:453`、`R/deckrd-rule-testing-guidelines.md:60,279-281`                                |
| B10 | open | 未   | `bdd_coder` キーを「deckrd は読み書きしない」とするが、`tasks --force` が読んで削除する                                                             | `D/references/session.md:72`、`tasks.md:36-46`、`generate-doc.sh:481-512`                                                                                             |
| B11 | open | 未   | 品質ゲートが依頼範囲外の既存テストも修正する。配布ルールの最小変更と衝突                                                                            | `quality-gate.md:24-27`、`R/deckrd-rule-coding-guidelines.md:14`                                                                                                      |
| B12 | open | 未   | `init` は python / rust を受け付けるが、`python.md` がなく、python / rust の ID チェッカーもない                                                    | `init.md:29`、`D/scripts/project.sh:61`、`B/assets/languages/`、`explorer.md:48`                                                                                      |

## C. 中: bdd-coder 内部

| ID  | 状態 | 確認 | 矛盾                                                                    | 根拠                                                                                                                              |
| --- | ---- | ---- | ----------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| C1  | open | 未   | `-TF` / `-CF` の確認者が二重                                            | `write-back.md:56`、`implementer.md:221,246`                                                                                      |
| C2  | open | 未   | Given/When/Then を渡すとしているが、チェックリストに欄がない            | `dispatch.md:70`、`implementer.md:92`、`B/assets/templates/implementation-checklist.tpl.md`                                       |
| C3  | open | 一部 | HANDOFF が `/bdd-coder --checklist` で、名前空間と Task ID がない       | `checklist-builder.md:315`、`B/references/workflow.md:22`                                                                         |
| C4  | open | 未   | シェルのテストパターンが `*_spec.sh` と `*.spec.sh`                     | `BP/skills/bdd-coder-review/SKILL.md:103`、`B/references/test-id-check.md:36`                                                     |
| C5  | open | 未   | 最初から通るテストは「書き直す」と「残す」                              | `B/assets/testing-anti-patterns.md:27`、`B/assets/pressure-scenarios.md:40`、`implementer.md:153-163`                             |
| C6  | open | 未   | 既存テスト失敗時は `DONE_WITH_CONCERNS` (完了扱い) と「全 PASS 必須」   | `B/assets/pressure-scenarios.md:57`、`B/SKILL.md:139`、`write-back.md:97`                                                         |
| C7  | open | 未   | rust / go / shell の言語資産の例が ID 規約に違反                        | `B/assets/languages/rust.md:33,43`、`go.md:32`、`shell.md:114` 付近                                                               |
| C8  | open | 未   | コメント規則の転記禁止に反して転記している                              | `B/references/guidelines/code-comments.md:14`、`BP/agents/comment-refiner.md:17-23`、`BP/skills/comment-review/SKILL.md:23-27,41` |
| C9  | open | 未   | README の Phase 説明と Layout が古い (scripts の欠落、ゲート項目の欠落) | `B/README.md:48-86`、`quality-gate.md:11-12`                                                                                      |
| C10 | open | 未   | ラッパー agent の Inputs に、Role が使う引数がない                      | `BP/agents/tasklist-builder.md:26-36`、`BP/agents/bdd-coder.md:26-34`、`dispatch.md:70-72`                                        |

## D. 中: deckrd 内部と README

| ID  | 状態 | 確認 | 矛盾                                                                                                               | 根拠                                                                                                                                                                                        |
| --- | ---- | ---- | ------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D1  | open | 未   | `project` は「`created_at` を保持し `updated_at` のみ更新」だが全項目を書き直し、`--prog` 省略で typescript に戻る | `project.md:37`、`D/scripts/project.sh:166-228`                                                                                                                                             |
| D2  | open | 未   | `init` 再実行で `session.json` と `.project.json` がずれる                                                         | `D/scripts/init.sh:242-276,317-332`                                                                                                                                                         |
| D3  | open | 一部 | README の `review` が2行あり、役割説明が rules と違う。`deckrd-review` の行がない                                  | `README.md:113,117`、`R/deckrd-rule-second-opinion.md:35`                                                                                                                                   |
| D4  | open | 未   | `review-<phase>` は個別プロンプトを読むのに、文書は共有プロンプトと説明                                            | `review.md:278` 付近                                                                                                                                                                        |
| D5  | open | 未   | second opinion の必須条件が rules とコマンドで違う                                                                 | `R/deckrd-rule-second-opinion.md:12-19`、`req.md:243-249`、`spec-phases/13-second-opinion.md:26-32`                                                                                         |
| D6  | open | 未   | `deckrd-review` の allowed-tools に、必須の `bash` 実行がない                                                      | `skills/deckrd/skills/deckrd-review/SKILL.md:10,50,58`                                                                                                                                      |
| D7  | open | 未   | ID 体系と命名が不一致: `req-NNN`/`TASK-XXX` と固定名/`T-01-01-01`、`FR-xx` と `REQ-F-NNN`、`DD-xx` と `DR-01`      | `R/deckrd-rule-document-model.md:16,33-37`、`spec-phases/01-*:29`、`D/assets/templates/requirements.template.md:43-73`、`D/assets/prompts/specifications.prompt.md:281`、`rev.prompt.md:67` |
| D8  | open | 未   | requirements プロンプトは `decision-record-XX.md` を別ファイル生成 (正は `decision-records.md`)                    | `D/assets/prompts/requirements.prompt.md:17,250`                                                                                                                                            |
| D9  | open | 未   | `dr` は `--add` が必要だが、plugin README は引数なしで追加と説明                                                   | `skills/deckrd/README.md:81`、`dr.md:20,38`                                                                                                                                                 |
| D10 | open | 未   | バグ修正は「IDD のみ」と「RGR・spec 必須」。IDD と計画の順序も文書間で逆                                           | `UG/00-overview.ja.md:278-280`、`R/deckrd-rule-bdd-cycle.md`、`R/deckrd-rule-workflow.md:23`、`README.md:41-45`、`DG/deckrd-commands.md:388-389`、`DG/workflow.md:484-485`                  |

## E. 低 (すべて 状態 open / 確認 未)

### 表記と書式

- E1: `T01-01` (Scenario) を「タスク」と呼ぶ。根拠: `README.md:91-92`、`skills/deckrd/README.md:106`、`DG/workflow.md:339`
- E2: `tasks.md` の旧書式の説明、「優先度」「受け入れ基準」。根拠: `UG/02-commands.ja.md:517,534`、`skills/deckrd/README.md:42-44`
- E3: Task Summary の初期状態が `pending` と `in progress`。根拠: `tasks.prompt.md:235`、`tasks.md:194`
- E4: テストのカテゴリが 3種と 5種。根拠: `checklist-builder.md:168-169`、`implementer.md:72`、`R/deckrd-rule-testing-guidelines.md:77-`
- E5: テストファイル名規約と go チェッカーが不一致。根拠: `R/deckrd-rule-testing-guidelines.md:343`、`B/references/test-id-check.md:40`
- E6: コミット粒度の記述が複数。根拠: `R/deckrd-rule-workflow.md:71,86`、`impl.md:219`

### 古い記述

- E7: 「1 message = 1 test」と旧進捗管理。根拠: `DG/idd-commands.md:252-253`、`DG/deckrd-commands.md:353`、`DG/plugin-system.md:389`
- E8: quickstart の Phase 表が古い。根拠: `UG/01-quickstart.ja.md:233-237`
- E9: 版の例が `0.6.1`、コマンド列挙の欠落。根拠: `DG/plugin-system.md:73,90,104`
- E10: CHANGELOG の先頭が 0.10.1 (配布版は 0.10.2)。根拠: `CHANGELOG.md:4`
- E11: spec のフェーズ番号が現行と不一致。根拠: `specifications.template.md` 58行付近、`specifications.prompt.md` 335行付近
- E12: `DG/deckrd-commands.md` に `project` の節がなく、rev の前提・req の引数・`spec --phase` が不一致。根拠: `:131,160,256`

### 例と説明の誤り

- E13: `"test_scope": "unit"` は仕様 (英大文字・数字 2〜4 文字) に反する。根拠: `DG/workflow.md:132`、`DG/architecture.md:277`、`UG/02-commands.ja.md:249`
- E14: session の例にキー不足。根拠: `tasks.md:263-272`
- E15: `status` の表示説明が実装と違う。根拠: `status.md:36,58`、`D/scripts/status.sh:115`
- E16: `module` の引数形式が「`/` 必須」と短縮形。根拠: `module.md:60`、`UG/02-commands.ja.md:241,330`
- E17: 分割条件が「8 以上」と「8-14 で質問、15 以上で必須」。根拠: `spec.md:106`、`spec-phases/08-*:40-41`
- E18: フロー図の欠落フェーズ。根拠: `req.md:28`、`impl.md:29-37,299`
- E19: `rev --to impl` → `spec` → `req` の表記が曖昧。根拠: `R/deckrd-rule-workflow.md:36`、`DG/workflow.md:153`
- E20: plugin README のディレクトリ一覧とコマンド表の欠落。根拠: `skills/deckrd/README.md:73-99`
- E21: 導入方法の説明が揺れる。根拠: `README.md:72-73,159`
- E22: 固定パス `.local/deckrd/session.json` と `DECKRD_LOCAL_DATA` 上書き。根拠: `D/SKILL.md`、`D/references/session.md:14`
- E23: bdd-coder の Session が「—」だが `bdd_coder` を書く。根拠: `CLAUDE.md:33`、`D/references/session.md:53,67`
- E24: MCP サーバーの数と利用者の記述が不一致。根拠: `docs/specs/mcp-servers-config.md:31,40,68`、`DG/architecture.md:127`、`DG/plugin-system.md:442`
- E25: docs の場所の指定が略語チェックだけ違う。根拠: `B/SKILL.md:104`、`B/references/test-abbr-check.md:61`

### 未使用・参照切れ・内部矛盾

- E26: 未使用の旧テンプレート。根拠: `D/assets/templates/implementation-checklist.template.md`
- E27: `.deckrd/profile.json` を生成する処理がない。根拠: `explorer.md:51`
- E28: 存在しない節への参照と、assertion 方針の内部矛盾。根拠: `B/assets/templates/bdd-coder-unittest.tpl.md:33-41,104`
- E29: agent 名 `explore-agent` と出力 `env-profile.md` が両プラグインで重複。根拠: `BP/agents/explore-agent-coder.md:2`、`skills/deckrd/agents/explore-agent.md:2`
- E30: README の Phase 2 の担当がスキルと agent で紛らわしい。根拠: `B/README.md:49`、`B/SKILL.md:62`
- E31: code-reviewer の一時ファイル、`coverage_cmd`、仕様入力の不一致。根拠: `BP/agents/code-reviewer.md:26,34-43,58,103-104,145`
- E32: 条件文が欠けて文が壊れている。根拠: `B/references/checklist-path.md:47-49`
- E33: `## Progress` と `## 5. Progress` の見出し不一致、frontmatter の `source` 固定値。根拠: `checklist-builder.md:293`、`implementation-checklist.tpl.md:3,156`
- E34: `rg` で ignore ファイルが列挙されるかの説明が逆。根拠: `B/references/test-id-check-syntax.md:194`、`B/scripts/libs/glob.lib.sh:74-75`
- E35: comment-review の `skip` を Role が扱わない。根拠: `BP/skills/comment-review/SKILL.md:96`、`BP/agents/comment-refiner.md:81,92`
- E36: 共有コピー表に `resolve-docs-dir.sh` がない。根拠: `DG/plugin-system.md:136-139`
- E37: add-gaps の追記と「全体を再生成」の方針が合わない。根拠: `id-manager.md:178-179`、`tasks.md:27,36`

## 検証方法

- スクリプト変更: `pnpm run` の ShellSpec と lint。
- 文書変更: `dprint check`、`pnpm run lint:markdown`、`pnpm run lint:text`。
- 結合確認: 一時リポジトリで `init → module → req → spec → impl → tasks → bdd-coder` を通し、`module:` と書き戻しを確認する。
- 共有コピー (`scripts/libs` など) は両プラグインを同時に更新し、`shared-copies.integration.spec.sh` で確認する。

## 調査の範囲外

日本語版 README の全文、全 Markdown リンク、`check-ids/plugins` の本文、`update.sh` と timeout 値、`assets/dic` の差分。
