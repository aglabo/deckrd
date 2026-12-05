---
title: deckrd コマンドガイド
description: deckrd の全コマンドを図解で解説するユーザーガイド
type: userguide
scope: deckrd
audience:
  - 新規ユーザー
  - 開発者
purpose:
  - 各コマンドの役割・入出力・フローを視覚的に把握する
  - コマンド選択の判断基準を理解する
meta:
  author: atsushifx
  version: 0.1.0
---

<!--textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

## deckrd コマンドガイド

このガイドでは、deckrd の全コマンドを図解付きで解説します。

---

## ワークフロー全体図

deckrd は **Goals → Requirements → Specifications → Implementation → Tasks** の順に
ドキュメントを導出するフレームワークです。各コマンドが 1 つのステップに対応しています。

```text
       【プロジェクト準備】
              |
    /deckrd init <project> <type>
              |
              v
     .local/deckrd/.project.json
     .local/deckrd/session.json
              |
    /deckrd module <ns>/<mod>
              |
              v
docs/.deckrd/<ns>/<mod>/  (ディレクトリ作成)
              |
              |
       【ドキュメント導出ループ】
              |
              v
    /deckrd req  (要件導出)
              |
              v
     requirements/requirements.md
              |
     (任意) /deckrd review req
     (任意) /deckrd dr --add
              |
              v
    /deckrd spec  (仕様導出)
              |
              v
   specifications/specifications.md
              |
     (任意) /deckrd review spec
              |
              v
    /deckrd impl  (実装計画)
              |
              v
    implementation/implementation.md
              |
              v
    /deckrd tasks  (タスク生成)
              |
              v
     tasks/tasks.md
              |
              |
       【BDD 実装フェーズ】
              |
              v
    /bdd-coder:bdd-coder <task-id>
              |
              v
          実装完了
```

---

## コマンド一覧

| コマンド | 役割                     | 入力                 | 出力                                            |
| -------- | ------------------------ | -------------------- | ----------------------------------------------- |
| `init`   | プロジェクト初期化       | project名・type      | `.project.json`, `session.json`                 |
| `module` | モジュール作成           | namespace/module 名  | `docs/.deckrd/<ns>/<mod>/` ディレクトリ         |
| `req`    | 要件導出                 | ユーザーの目標・制約 | `requirements.md`                               |
| `spec`   | 仕様導出                 | `requirements.md`    | `specifications.md`                             |
| `impl`   | 実装計画導出             | `specifications.md`  | `implementation.md`                             |
| `tasks`  | タスク生成               | `implementation.md`  | `tasks.md`                                      |
| `review` | ドキュメントレビュー     | 任意のドキュメント   | レビュー結果（任意: DR追記）                    |
| `dr`     | 決定記録追加             | 設計判断の文脈       | `decision-records.md` (追記)                    |
| `status` | 進捗確認                 | —                    | 現在ステップ・完了状況の表示                    |
| `update` | 同梱ルールの更新         | —                    | 古い配置済みファイルの一覧（`--update` で反映） |
| `rev`    | リバースエンジニアリング | 既存コード           | 指定フェーズのドキュメント                      |

---

## init — プロジェクト初期化

```bash
/deckrd init <project> <project-type> [OPTIONS]
```

### 入出力図

```text
ユーザー入力
┌─────────────────────────────────┐
│ project:      myapp             │
│ project-type: webapp            │
│ --prog:       typescript        │  (省略時: typescript)
│ --lang:       ja                │  (省略時: system)
│ --ai-model:   sonnet            │  (省略時: sonnet)
└─────────────────────────────────┘
             |
             v
/deckrd init myapp webapp --prog typescript --lang ja
             |
             v
┌─────────────────────────────────────────────────┐
│ 生成ファイル                                     │
│                                                 │
│  .local/deckrd/                                 │
│  ├── .project.json  ← プロジェクト設定           │
│  ├── session.json   ← セッション状態             │
│  ├── temp/          ← 一時作業 (追跡外)          │
│  └── workspaces/    ← 共通メモ (追跡)            │
│                                                 │
│  docs/.deckrd/                                  │
│  ├── notes/                                     │
│  ├── temp/                                      │
│  └── rules/         ← deckrd ルール本体          │
│                                                 │
│  .claude/rules/deckrd-rules/                    │
│  └── deckrd-rules-index.md ← ルールの目次        │
│                                                 │
│  .claude/rules/claude-rules/                    │
│  └── claude-rule-command-execute.md              │
└─────────────────────────────────────────────────┘
```

### Options

| オプション                    | デフォルト   | 説明                                                                         |
| ----------------------------- | ------------ | ---------------------------------------------------------------------------- |
| `--prog <lang>`, `--language` | `typescript` | プログラミング言語: `typescript`, `go`, `python`, `rust`, `shell`            |
| `--lang <lang>`               | `system`     | ドキュメントを書く言語: `system`, `en`, `ja` など。指定時だけ session に保存 |
| `--ai-model <model>`          | `sonnet`     | 使用するAIモデル                                                             |
| `--force`                     | —            | 配置済みアセットをすべて同梱版で上書きする                                   |

`--force` を付けると、`.gitignore` やユーザーが編集したファイルも含め、すべてのアセットを上書きします。
既存の `session.json` は保持されます。

### 実行例

```bash
/deckrd init myapp webapp                              # 最小構成
/deckrd init myapp lib --prog go                       # Go プロジェクト
/deckrd init myapp lib --prog go --lang ja             # ドキュメントは日本語
/deckrd init myapp webapp --prog typescript --ai-model claude-sonnet-4-5
/deckrd init myapp webapp --force                      # アセットを同梱版に戻す
```

> 注意:
> 通常はリポジトリごとに 1 回実行します。再実行すると未配置のアセットだけを追加します。
> 配置済みのアセットを同梱版に戻すときは `--force` を付けて再実行します。

### ルールの置き場所と読み込み

`.claude/rules/` に置いたファイルは、Claude Code がサブディレクトリまで再帰的に探索し、全文をそのまま毎セッションのコンテキストへ注入します。ルールが増えるほど固定コストが積み上がるため、deckrd は
本体を `docs/.deckrd/rules/` に置き、`.claude/rules/deckrd-rules/` には目次
`deckrd-rules-index.md` 1 本だけを配置します。エージェントは目次を見て、必要なルールだけを読み込みます。

### 既存プロジェクトの移行

旧構成（ルール本体が `.claude/rules/` にある）から移行する場合、**この手順を踏まないと
コンテキスト削減の効果は出ません**。`init` は同梱から削除されたファイルを消さないため、
再実行しただけでは旧ファイルが残り、全文注入も続きます。

**順序が重要です。** 逆順や削除を先に行うとルールを失います。

1. 対象プロジェクトで `/deckrd init` を再実行する
2. `docs/.deckrd/rules/` に本体が、
   `.claude/rules/deckrd-rules/deckrd-rules-index.md` に目次が
   置かれたことを目視で確認する
3. **確認できてから** `.claude/rules/deckrd-rule-*.md` を削除する
4. **旧構成の目次 `.claude/rules/deckrd-rules.md` も削除する**

   手順 3 のワイルドカードは `deckrd-rule-*.md` であり、旧目次の
   `deckrd-rules.md` にはマッチしません。`init` は既存ファイルを削除しないため、
   放置すると新旧 2 つの目次が同時に注入されます。

5. **旧構成の `.claude/rules/.gitignore` を削除する**

   旧 `init` が配置したこのファイルには `deckrd-*` の 1 行が入っており、
   新目次のディレクトリ `deckrd-rules/` ごと git から除外してしまいます。
   目次が追跡されないと、チームの他のメンバーに遅延ロードの入口が渡りません。

   git は除外された親ディレクトリの中身を再包含できないため、
   `.claude/rules/deckrd-rules/.gitignore` に `!deckrd-rules-index.md` を書いても
   救えません。**親側のファイルを消すのが唯一の解決策です。**

6. 目次が git 管理下にあることを確認する

   ```bash
   git add -An .claude/rules/deckrd-rules/
   ```

   `deckrd-rules-index.md` が出力されれば追跡されます。何も出ない場合はまだ
   ignore されています（`git check-ignore -v` は否定パターンにマッチした場合も
   終了コード 0 を返すため、追跡可否の判定には使えません）。

   `.claude/` を丸ごと ignore しているプロジェクトでは目次が配布されず、
   遅延ロードの入口が失われます。その場合は否定パターンを追加してください。
   git は除外された親ディレクトリの中身を再包含できないため、
   階層ごとに除外と再包含を並べる必要があります。

   ```gitignore
   .claude/*
   !.claude/rules/
   .claude/rules/*
   !.claude/rules/deckrd-rules/
   ```

---

## module — モジュール作成

```bash
/deckrd module <namespace>/<module> [--force] [--test-scope <SCOPE>]
/deckrd module <module> [--force] [--test-scope <SCOPE>]          # namespace を自動解決
/deckrd module create <namespace>/<module> [--force] [--test-scope <SCOPE>]
/deckrd module create <module> [--force] [--test-scope <SCOPE>]
```

| オプション             | 説明                                                                                                                                                                                                                |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `--force`              | 既存モジュールを切り替えずに再初期化する (既存ファイルは保持。セッションの進捗はリセットされる)                                                                                                                     |
| `--test-scope <SCOPE>` | テストスコープ (英大文字・数字 2〜4 文字、例: `NOR`)。`module.md` とセッションの `test_scope` に書く。省略時は既存の `module.md` の値、無ければモジュール名から導出する。既存モジュールへの切り替え時は指定できない |

### 既存モジュールへの切り替え

モジュールのディレクトリが既に存在し、`--force` を付けないときは、新規作成せずアクティブなモジュールだけを切り替えます。

- セッションの `active` と `updated_at` だけを更新する。進捗 (`current_step` / `completed` / `documents`) と `test_scope`、他モジュールのエントリは変わらない
- モジュールのディレクトリと `module.md` には触れない
- `--test-scope` は指定できない (終了コード 1)
- `session.json` が無い、またはそのモジュールのエントリが無いときは終了コード 1 になる。`--force` で登録する (進捗はリセットされる)

```bash
/deckrd module http/retry-client      # 既存なら active を切り替える
```

### 入出力図

```text
ユーザー入力
┌──────────────────────────────┐
│ namespace: http              │
│ module:    retry-client      │
└──────────────────────────────┘
             |
             v
/deckrd module http/retry-client
             |
             v
┌─────────────────────────────────────────────┐
│ 生成ディレクトリ                              │
│                                             │
│  docs/.deckrd/http/retry-client/            │
│  ├── requirements/                          │
│  ├── specifications/                        │
│  ├── implementation/                        │
│  ├── tasks/                                 │
│  └── workspaces/                            │
│      └── module/                            │
│          └── module.md                      │
│                                             │
│  session.json (active モジュール更新)         │
└─────────────────────────────────────────────┘
```

### module 名だけ指定した場合の AI 類推フロー

```text
/deckrd module user-login
             |
             v
AI が docs/.deckrd/ をスキャン
             |
        ┌────┴────────────────────────────┐
        │ 既存: auth/session, auth/token  │
        └────────────────────────────────┘
             |
             v
AI: "auth/user-login と推測しました。実行しますか？ (y/n)"
             |
        y ───┘
             v
bash module.sh auth/user-login
```

### namespace の解決順序

`<module>` だけを指定した場合、namespace は次の順で決まる。

```text
優先度 1: .local/deckrd/.project.json の project フィールド
優先度 2: git rev-parse --show-toplevel のディレクトリ名 (小文字化。remote は参照しない)
```

どちらも得られない場合はエラーになる。

### 命名規則

| ルール         | 詳細                                       |
| -------------- | ------------------------------------------ |
| 使用可能文字   | `a-z`、ハイフン `-`、アンダースコア `_`    |
| 大文字・小文字 | 小文字のみ（大文字は拒否）                 |
| フォーマット   | `namespace/module` 形式（`/` が 1 つ必須） |

### module.md の配置と移行

モジュールのメタデータ `module.md`（`test_scope` / `owns` の宣言）は
`docs/.deckrd/<namespace>/<module>/workspaces/module/module.md` に生成されます。
`--force` で再初期化しても、既存の `module.md` は上書きされず `test_scope` が保持されます。

旧バージョンはモジュールディレクトリ直下に `module.md` を生成していました。旧配置は
読まれないため、`/deckrd module` のスコープ衝突検出と `check:test-ids` から見えなくなります。
自動移行はないので、モジュールごとに手動で移してください。

```bash
mod=docs/.deckrd/<namespace>/<module>
mkdir -p "$mod/workspaces/module"
git mv "$mod/module.md" "$mod/workspaces/module/module.md"
```

---

## req — 要件導出

```bash
/deckrd req
```

### 実行フロー

```text
/deckrd req
     |
     v
Phase 0: コードベース調査
     |   └─ explore-agent に委譲
     |       └─ .local/deckrd/temp/deckrd-work/codebase-context.md 生成
     |
     v  (並行して)
Phase 1: ユーザー入力収集
     |   └─ 目標・制約・背景を自由記述で入力
     |
     v
Phase 1-D: システムコンテキスト図の生成 (ASCII)
     |
     v
Phase 2: ヒアリングループ (最大 5 ラウンド)
     |   └─ 1 ラウンドにつき質問 1 問
     |   └─ EARS 要素 (GIVEN/WHEN/WHILE/NOT DO) を確認
     |   └─ 終了条件: ユーザーが "OK" / 5 要件確認済み
     |
     v
Phase 3: ドキュメント生成
     |   └─ generate-doc.sh を実行
     |
     v
Phase 4: レビューループ (最大 3 ラウンド)
     |   └─ セルフレビュー → ユーザー確認 → 必要なら再生成
     |   └─ 承認で終了
     |
     v
requirements/requirements.md 生成
     |
     v
session.json 更新 (current_step: "req")
```

### 入出力

```text
 入力: ユーザーの目標・制約（自由記述）
       └─ 例: "HTTP クライアントにリトライ機能を追加したい"

 出力: docs/.deckrd/<ns>/<mod>/requirements/requirements.md
       └─ 機能要件 (REQ-F-xxx)
       └─ 非機能要件 (REQ-NF-xxx)
       └─ ユーザーストーリー
       └─ 受け入れ基準 (Gherkin 形式)
```

---

## spec — 仕様導出

```bash
/deckrd spec
```

### 実行フロー

```text
/deckrd spec
     |
     v
requirements.md を読み込み
     |
     v
コードベース調査 (既存実装の確認)
     |
     v
設計方針のドラフト提示
     |
     v
ユーザーレビュー・確定
     |
     v
specifications/specifications.md 生成
     |
     v
session.json 更新 (current_step: "spec")
```

### 入出力

```text
 入力: requirements/requirements.md

 出力: docs/.deckrd/<ns>/<mod>/specifications/specifications.md
       └─ インターフェース定義
       └─ 振る舞い仕様
       └─ 制約・前提条件
       └─ エラーハンドリング仕様
```

---

## impl — 実装計画導出

```bash
/deckrd impl
```

### 実行フロー

```text
/deckrd impl
     |
     v
specifications.md を読み込み
     |
     v
実装フェーズの分割
┌───────────────────────────────┐
│ Phase 1: インターフェース定義  │
│ Phase 2: コア実装             │
│ Phase 3: エラー処理           │
│ Phase 4: テスト               │
└───────────────────────────────┘
     |
     v
コミット単位への分解
     |
     v
ユーザー確認
     |
     v
implementation/implementation.md 生成
     |
     v
session.json 更新 (current_step: "impl")
```

> 注意:
> `impl` はコードを書かない。設計の文書化のみ (コード実装は `/bdd-coder:bdd-coder` が担当します)。

---

## tasks — タスクリスト生成

```bash
/deckrd tasks
/deckrd tasks --force   # 既存の tasks.md を作り直す
```

`tasks.md` がある場合、作り直しには `--force` が必要です。
全体を上書きし、アクティブモジュールのタスクリストとチェックリスト (`T-*`) も削除します。
bdd-coder は最初からやり直しになります。

### 実行フロー

```text
/deckrd tasks
     |
     v
implementation.md + specifications.md を読み込み
     |
     v
BDD スタイルのタスクに分解
┌────────────────────────────────────────┐
│ T-01: [Target] - [Scenario] - [Case]  │
│ T-02: ...                             │
│ T-03: ...                             │
└────────────────────────────────────────┘
     |
     v
tasks/tasks.md 生成
     |
     v
session.json 更新 (current_step: "tasks")
```

### 出力ファイル

```text
tasks/
└── tasks.md
    └─ タスク一覧 (ID, 目的, 受け入れ基準)
```

### タスク ID 形式

```text
T-<Target>-<Scenario>-<Case>
例: T-01-01-01 (RetryClient, 正常リトライ, 3回成功)
```

---

## review — ドキュメントレビュー

```bash
/deckrd review                              # ヘルプ表示
/deckrd review <doc_phase> [--phase <p>]    # ドキュメントをレビュー
/deckrd review --phase <p> @<path>          # パス直接指定
```

### 3 つのレビューフェーズ

```text
┌─────────────────────────────────────────────────────────┐
│  explore (デフォルト)                                    │
│  ├─ ペルソナ: 設計レビュアー                             │
│  ├─ 目的: ギャップ・曖昧点・代替案の発見                 │
│  └─ 言語: SHOULD / MAY のみ（MUST / SHALL は禁止）       │
├─────────────────────────────────────────────────────────┤
│  harden                                                 │
│  ├─ ペルソナ: 規範的要件レビュアー                       │
│  ├─ 目的: SHOULD → MUST へ昇格・設計決定の確定           │
│  └─ 副作用: DR (Decision Record) を自動生成・追記        │
├─────────────────────────────────────────────────────────┤
│  fix                                                    │
│  ├─ ペルソナ: Spec 監査人                                │
│  ├─ 目的: 用語統一・テスト可能性確認・整合性チェック     │
│  └─ 言語: 新規要件追加は禁止（整理のみ）                 │
└─────────────────────────────────────────────────────────┘
```

### レビューフェーズの使い分け

```text
 req 直後 ─────────────────→ review req --phase explore
                               └─ 抜け漏れ・曖昧点を発見

 spec 前  ─────────────────→ review req --phase harden
                               └─ MUST/SHALL に昇格 + DR 生成

 spec 後  ─────────────────→ review spec --phase explore
                               └─ 仕様の網羅性を確認

 impl 前  ─────────────────→ review spec --phase fix
                               └─ 用語・整合性を統一してから次へ
```

### 実行例

```bash
/deckrd review req                            # 要件を explore でレビュー
/deckrd review req --phase harden             # 要件を harden (DR 生成)
/deckrd review spec --phase fix               # 仕様を fix でクリーンアップ
/deckrd review --phase explore @requirements/requirements.md
```

---

## dr — 決定記録 (Decision Records)

```bash
/deckrd dr --add
```

### 位置づけ

```text
 req / spec / impl / tasks の「任意のタイミング」で実行可能

 /deckrd req
      |
      ├──→ /deckrd dr --add  ← 設計判断が発生したときに随時追記
      |
 /deckrd spec
      |
      ├──→ /deckrd dr --add
      |
 /deckrd impl
      |
      ├──→ /deckrd dr --add
```

### 出力

```text
docs/.deckrd/<ns>/<mod>/decision-records.md (追記形式)
└─ DR-01: タイトル
└─ DR-02: タイトル
└─ ...
```

### 書き方

DR 本文は `dr-writer` エージェントが [DR 作成ガイドライン](../../skills/deckrd/skills/deckrd/references/guidelines/decision-record-authoring.md) に従って書く。
流れは「決定内容を伝える → 下書きを確認する（yes / edit / no）→ 追記」の 3 段階で、承認するまで `decision-records.md` は変わらない。
情報が足りないとき（根拠や代替案がないなど）は、下書きの代わりに質問が返る。

> 注意:
> `tasks` 完了後の追加には確認が必要です。

### 既存 DR の書き直し（refine）

```bash
/deckrd dr --refine              # すべての DR を対象にする
/deckrd dr --refine DR-03 DR-05  # 指定した DR だけを対象にする
```

`dr-refiner` エージェントが、既存の DR をガイドラインと読みやすさの規約でレビューし、決定の意味を変えずに書き直す。
流れは「レビュー → 差分と指摘を確認する（yes / edit / no）→ 反映」の 3 段階で、承認するまで `decision-records.md` は変わらない。

- 書き直すと決定が変わる指摘は書き換えず、`/deckrd dr --add` で新しい DR を追加して置き換えるよう案内する
- 根拠や不採用理由など、DR に無い情報が要る指摘は質問として返る
- 1 回の refine で版を PATCH 1 つ上げ、Change History に 1 行追加する

`--add` と `--refine` は、`decision-records.md` への書き込みの後、プロジェクトのフォーマッタと文書リントを実行する。
今回書いた範囲（追加した DR、refine した DR）にリントのエラーが出たら、エージェントが言い回しを直して解消する。ほかの範囲のエラーは報告だけにする。

Related には、ID の前にその ID を定義しているファイルを書き、決定の出どころになった GitHub Issue・PR も載せる。

---

## status — 進捗確認

```bash
/deckrd status
```

### 表示内容

```text
DECKRD Status
=============

Active Module: http/retry-client
Current Step:  spec
Completed:     module, req, spec

Module Path:   docs/.deckrd/http/retry-client

Configuration:
  Language:    typescript
  AI Model:    sonnet

Session Info:
  Created:     2025-01-15T10:00:00Z
  Updated:     2025-01-15T14:30:00Z

Workflow Progress:
  [✓] module
  [✓] req
  [✓] spec
  [ ] impl
  [ ] tasks
```

`[✓]` は完了、`[•]` は現在のステップ、`[ ]` は未着手を表す。

---

## update — 同梱ルールの更新

```bash
/deckrd update            # 古くなった配置済みファイルを一覧表示する（変更しない）
/deckrd update --update   # 一覧に出たファイルを同梱ソースで置き換える
```

`init` と `update` は同じコピー処理を使います。
`--update` なしで実行すると、コピー対象の一覧を表示するだけでファイルは変更しません。
プラグイン更新で同梱ルールが変わったときは、`update` で確認・反映します。
`init` 実行後（`.local/deckrd/session.json` がある状態）ならいつでも実行できます。

### 対象と判定条件

`init` が配置するディレクトリ（`docs/.deckrd/rules/`、`.claude/rules/claude-rules/`、
`.claude/rules/deckrd-rules/`、`docs/.deckrd/`、`.local/deckrd/`、`.local/deckrd/workspaces/`）が対象です。
ソースのファイル名末尾の `.org` は外して扱います（`.gitignore.org` → `.gitignore`）。
次のどちらかに当てはまるファイルを一覧に出し、`--update` でコピーします。

- 配置先に存在しない
- 配置先に存在し、同梱ソースの方が新しく（更新日時）、内容が異なる

配置先の方が新しいファイルは、利用者が手元で編集したものとみなし、`--update` の対象にもなりません。

コピーしたファイルの更新日時は、同梱ソースの更新日時に揃えます。
同梱ソースより古くても内容が同じファイルは、一覧に出さず内容も変えません。
`--update` では更新日時だけを同梱ソースに揃えます。

`.local/deckrd/workspaces/README.md` もプラグインが管理するファイルです。`--update` で上書きされることがあるため、
メモは `workspaces/` 配下の別ファイルに書きます。

workspaces ディレクトリ導入前に `init` したプロジェクトでは、この README がありません。
ほかの未配置ファイルと同じく `[local-deckrd] workspaces/README.md` と表示し、`--update` でディレクトリを作ってコピーします。

各階層の `.gitignore` は利用者が編集する前提のため、既存なら上書きしません（未配置なら配置します）。
ただし古い版で `init` したプロジェクトでは、`workspaces/` を git 追跡する許可ルール（`!/workspaces/`）がありません。
`update` はこれを `[local-deckrd] .gitignore (workspaces rule)` と表示し、
`--update` でテンプレートの workspaces ルールを末尾に追記します。既存の行はそのまま残ります。

### 表示例

```text
$ /deckrd update
[docs] rules/deckrd-rule-workflow.md
[local-deckrd] workspaces/README.md
[local-deckrd] .gitignore (workspaces rule)

$ /deckrd update --update
Updated: [docs] rules/deckrd-rule-workflow.md
Updated: [local-deckrd] workspaces/README.md
Updated: [local-deckrd] .gitignore (workspaces rule)

$ /deckrd update
Assets are up to date.
```

---

## rev — リバースエンジニアリング

```bash
/deckrd rev --to tasks --path <path> [--path <path>]...
/deckrd rev --to impl|spec|req
```

### 用途

既存コードや PoC があり、ドキュメントが存在しない場合に使います。
`init` が済んだ状態で実行します。`--to` は必須です。

通常のフローとは逆に、コード → tasks → impl → spec → req の順に作ります。

コードが正本です。どの段階でもコードと照合し、元の文書と食い違う場合はコードに合わせて書きます。食い違いは報告されます。

### フロー

```text
既存コード
     |
     v
/deckrd rev --to tasks  → tasks.md            (コードが元)
     |
     v
/deckrd rev --to impl   → implementation.md   (tasks.md が元)
     |
     v
/deckrd rev --to spec   → specifications.md   (implementation.md が元)
     |
     v
/deckrd rev --to req    → requirements.md     (specifications.md が元)
```

各コマンドの中身は共通です。

```text
Phase 0: 元の収集 (tasks: コードを調査 / その他: 元の文書と、対応するコードを読む)
Phase 1: 内容の確認、不足情報の質問 (最大 3 回、1 回 1 問)
Phase 2: 標準テンプレートで文書を生成
Phase 3: セルフレビューと承認 (最大 3 回)
```

### 生成物の読み方

- 出力は通常フローと同じ標準テンプレートです。`REQ-F-001` などの ID、`version`、Change History を持ちます。
- 各項目に根拠行が付きます。`Source: path:line` はすべての段階に付き、impl、spec、req には元の `<文書>#<見出し>` も付きます。
- 根拠をコードから追えない項目には `[INFERRED]` が付きます。
- 判断できない点は Open Questions に残ります。

### レビューと `[INFERRED]` の扱い

Phase 3 で `[INFERRED]` の項目ごとに `keep` / `remove` / `custom` を選びます。

| 選択     | 結果                                                   |
| -------- | ------------------------------------------------------ |
| `keep`   | ラベルを残し、仮定として受け入れる                     |
| `remove` | 項目を削除する                                         |
| `custom` | 根拠を書き直す。`Source:` を足したときだけラベルを外す |

承認後も `status: Draft` のままです。残った `[INFERRED]` は、後続コマンドで確認すべき仮定として扱われます。

### 既存の文書がある場合

`rev` は、まだない文書を作るためのコマンドです。対象の文書がすでにある場合は、エラーで停止します。
`specifications-<area>.md` のような分割ファイルも対象です。`--force` を付けても上書きしません。
作り直すときは、先に対象のファイルを移動するか削除してください。

### 調査対象の指定

`--to tasks` では `--path` が必須です。指定したパス以下のコードだけを解析します。複数指定する場合は繰り返します。
bdd-coder のチェックリストがあれば、あわせて利用します。
`--to impl`、`spec`、`req` では指定できません。元の文書の `Source:` が指すコードを読みます。

```bash
/deckrd rev --to tasks --path packages/@aglabo/core/src
/deckrd rev --to tasks --path packages/@aglabo/core/src --path shared/types
```

- パスはプロジェクトルートからの相対パスで指定します。
- 存在しないパスや、プロジェクト外のパスはエラーになります (黙ってスキップしません)。
- パスは解析する範囲だけでなく、出力先のモジュールも決めます (次節)。

### モジュールの自動推測

`--to tasks` は、`--path` のパスから `<namespace>/<module>` を推測し、そこに文書を作ります。先に `/deckrd module` を実行する必要はありません。

| `--path`                          | モジュール          |
| --------------------------------- | ------------------- |
| `packages/@aglabo/core/src`       | `hacker-names/core` |
| `packages/@aglabo/cli/src/run.ts` | `hacker-names/cli`  |

- モジュール名は、パスから `packages`、`src`、`@scope` などの汎用ディレクトリを除いた最後の名前です。
- namespace は `/deckrd module` と同じ規則です。既存の namespace、`.project.json` の `project`、git ルート名の順に決めます。
- 複数のパスで名前が分かれる場合は、どれを使うか質問します。
- 推測結果は Phase 1 の要約に表示します。承認するか、別の `<namespace>/<module>` を指定します。承認前にモジュールは作りません。
- 既存のモジュールなら、`active` を切り替えるだけです。進捗 (`completed`、`documents`) は消えません。
- `--to impl`、`spec`、`req` では、`active` なモジュールを使います。

### rev の対象フェーズ選択

```text
コード → tasks     : /deckrd rev --to tasks --path <path>   (元になる文書は不要)
tasks  → impl      : /deckrd rev --to impl   (tasks.md が必要)
impl   → spec      : /deckrd rev --to spec   (implementation.md が必要)
spec   → req       : /deckrd rev --to req    (specifications.md が必要)
```

元の文書がないときは、先にどの `rev --to` を実行するかが表示されます。

---

## ゲートルール（コマンド順序の制約）

deckrd のコマンドは、順序通りに実行してください。スキップはできません。

```text
init → module → req → [dr] → spec → impl → tasks → bdd-coder
 ↑必須   ↑必須    ↑必須  ↑任意    ↑必須   ↑必須   ↑必須
```

| 現在のステップ | 次に実行できるコマンド           |
| -------------- | -------------------------------- |
| (none)         | `init`                           |
| init 完了      | `module`                         |
| module 完了    | `req`                            |
| req 完了       | `spec`（または `dr`）            |
| spec 完了      | `impl`（または `dr`）            |
| impl 完了      | `tasks`（または `dr`）           |
| tasks 完了     | `/bdd-coder:bdd-coder <task-id>` |
| 任意           | `review`, `status`, `dr`         |

---

## ワークフロー選択ガイド

### 新規機能開発

```text
/deckrd init <project> <type>
/deckrd module <ns>/<mod>
/deckrd req
/deckrd spec
/deckrd impl
/deckrd tasks
/bdd-coder:bdd-coder <task-id>
```

### 既存コードからドキュメント生成

```text
/deckrd init <project> <type>
/deckrd module <ns>/<mod>
/deckrd rev --to tasks --path <path>   ← ここから開始 (コード → tasks)
/deckrd rev --to impl         (tasks → impl)
/deckrd rev --to spec         (impl → spec)
/deckrd rev --to req          (spec → req)
```

### ドキュメント品質を高めてから次フェーズへ

```text
/deckrd req
/deckrd review req                  ← explore で抜け漏れチェック
/deckrd review req --phase harden   ← MUST/SHALL 昇格 + DR 生成
/deckrd spec
/deckrd review spec --phase fix     ← 用語・整合性の統一
/deckrd impl
/deckrd tasks
```

---

## 関連ドキュメント

- [クイックスタートガイド](01-quickstart.ja.md)
- [アーキテクチャ概要](../developer-guides/architecture.md)
- [開発ワークフロー](../developer-guides/workflow.md)
- [deckrd コマンドリファレンス](../developer-guides/deckrd-commands.md)
