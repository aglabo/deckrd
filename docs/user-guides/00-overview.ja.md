---
title: deckrd オーバービュー
description: deckrd フレームワークの全体像を図解で示すリファレンス図集
type: userguide
scope: deckrd, bdd-coder
audience:
  - 初めて deckrd を使うユーザー
  - 全体像を把握したい開発者
purpose:
  - deckrd の構成・ワークフロー・コマンド関係を一目で把握する
meta:
  author: atsushifx
  version: 0.1.0
---

<!--textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

## deckrd オーバービュー

---

## 図 1: deckrd とは

```text
   アイデア・目標
         │
         ▼
┌────────────────┐
│  /deckrd req   │  → requirements.md   何を作るか
├────────────────┤
│  /deckrd spec  │  → specifications.md どう動くべきか
├────────────────┤
│  /deckrd impl  │  → implementation.md どう作るか
├────────────────┤
│  /deckrd tasks │  → tasks.md          何をするか (BDD)
└────────────────┘
         │
         ▼
/bdd-coder:bdd-coder <task-id>   ← コードを書く
         │
         ▼
      実装完了
```

---

## 図 2: 全体構成

```text
┌─────────────────────────────────────────────────────────────────┐
│                         Claude Code CLI                         │
│                                                                 │
│  ┌──────────────────────┐   ┌────────────────────────────────┐  │
│  │   deckrd             │   │   bdd-coder                    │  │
│  │                      │   │                                │  │
│  │  init / module       │   │ /bdd-coder:bdd-coder <task-id> │  │
│  │  req / spec          │   │                                │  │
│  │  impl / tasks        │   │  Red → Green → Refactor        │  │
│  │  review / dr / rev   │   │                                │  │
│  └──────────────────────┘   └────────────────────────────────┘  │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  IDD Framework (外部)                                    │   │
│  │  /idd/issue:new   /idd-commit-message   /idd-pr          │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  MCP サーバー                                            │   │
│  │  cocoindex-code (コード検索)   filesystem (ファイル操作) │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

---

## 図 3: プラグインの役割分担

```text
           deckrd                        bdd-coder
┌────────────────────────┐     ┌────────────────────────┐
│                        │     │                        │
│  /deckrd req           │     │ /bdd-coder:bdd-coder   │
│  /deckrd spec          │────▶│                        │──▶ 実装完了
│  /deckrd impl          │tasks│  Red   (テスト失敗)    │
│  /deckrd tasks         │     │  Green (実装)          │
│                        │     │  Refactor (整理)       │
└────────────────────────┘     └────────────────────────┘
     設計・文書化                      BDD 実装
```

---

## 図 4: 標準ワークフロー

```text
┌─────────────────────────────────────────────────────────────┐
│ フェーズ 1: IDD — 課題定義                                  │
│   /idd/issue:new  →  GitHub Issue 作成  →  ブランチ作成     │
└───────────────────────────────┬─────────────────────────────┘
                                │
┌───────────────────────────────▼─────────────────────────────┐
│ フェーズ 2: deckrd — 設計・計画                             │
│                                                             │
│  /deckrd init                                               │
│       │                                                     │
│       ▼                                                     │
│  /deckrd module <ns>/<mod>                                  │
│       │                                                     │
│       ▼                                                     │
│  /deckrd req  ──────────────▶  requirements.md              │
│       │  (任意) /deckrd review req                          │
│       │  (任意) /deckrd dr --add                            │
│       ▼                                                     │
│  /deckrd spec  ─────────────▶  specifications.md            │
│       │  (任意) /deckrd review spec                         │
│       ▼                                                     │
│  /deckrd impl  ─────────────▶  implementation.md            │
│       ▼                                                     │
│  /deckrd tasks ─────────────▶  tasks.md                     │
└───────────────────────────────┬─────────────────────────────┘
                                │
┌───────────────────────────────▼─────────────────────────────┐
│ フェーズ 3: bdd-coder + IDD — 実装・PR                      │
│                                                             │
│  /bdd-coder:bdd-coder T01 → BDD 実装 → /idd-commit-message  │
│  /bdd-coder:bdd-coder T02 → BDD 実装 → /idd-commit-message  │
│         :                               ▼                   │
│                               /idd-pr  →  GitHub PR 作成    │
└─────────────────────────────────────────────────────────────┘
```

---

## 図 5: rev パス（既存コードから）

```text
既存コード
     │
     ▼
/deckrd init
     │
     ▼
/deckrd rev --to tasks --path <path>   (コード → tasks / module は自動推測)
     │
     ▼
/deckrd rev --to impl   (tasks → impl)
     │
     ▼
/deckrd rev --to spec   (impl → spec)
     │
     ▼
/deckrd rev --to req    (spec → req)
```

---

## 図 6: ドキュメント生成チェーン

```text
ユーザー入力（目標・制約）
        │
        ▼
┌─────────────┐
│ req         │  → requirements.md
│  (5 rounds) │     REQ-F-xxx / REQ-NF-xxx / Gherkin
└──────┬──────┘
       │ reads requirements.md
       ▼
┌─────────────┐
│ spec        │  → specifications.md
│             │     IF 定義 / 振る舞い仕様
└──────┬──────┘
       │ reads specifications.md
       ▼
┌─────────────┐
│ impl        │  → implementation.md
│             │     フェーズ分割 / コミット単位
└──────┬──────┘
       │ reads implementation.md + specifications.md
       ▼
┌─────────────┐
│ tasks       │  → tasks.md  (T-01-01-01 形式)
└─────────────┘
```

---

## 図 7: ディレクトリ構造

```text
プロジェクトルート/
├── .local/deckrd/
│   ├── .project.json         ← プロジェクト設定
│   ├── session.json          ← 進捗・アクティブモジュール
│   ├── temp/                 ← 一時作業ファイル (git 追跡外)
│   └── workspaces/           ← 共通メモ (git 追跡)
│
├── .claude/rules/deckrd-rules/
│   └── deckrd-rules-index.md ← ルールの目次 (常時ロード)
│
├── .claude/rules/claude-rules/
│   └── claude-rule-command-execute.md ← Claude Code 向け共通ルール
│
└── docs/.deckrd/
    ├── rules/                ← deckrd ルール本体 (必要時に読む)
    └── <namespace>/<module>/
        ├── requirements/
        │   └── requirements.md
        ├── specifications/
        │   └── specifications.md
        ├── implementation/
        │   └── implementation.md
        ├── tasks/
        │   └── tasks.md
        ├── workspaces/            ← モジュールの作業用ファイル
        │   └── module/
        │       └── module.md      ← モジュールメタデータ (test_scope / owns)
        └── decision-records.md   (任意)
```

---

## 図 8: アーキテクチャ層

```text
┌──────────────────────────────────────────────────────┐
│  Layer 1: Claude Code CLI  (/deckrd コマンド入力)    │
└──────────────────────┬───────────────────────────────┘
                       │
┌──────────────────────▼───────────────────────────────┐
│  Layer 2: プラグイン                                 │
│   deckrd (設計)   bdd-coder (実装)   IDD (GitHub)    │
└──────────────────────┬───────────────────────────────┘
                       │
┌──────────────────────▼───────────────────────────────┐
│  Layer 3: MCP サーバー                               │
│   cocoindex-code (検索)   filesystem (ファイル操作)  │
└──────────────────────┬───────────────────────────────┘
                       │
┌──────────────────────▼───────────────────────────────┐
│  Layer 4: 品質ゲート                                 │
│   dprint / markdownlint / textlint / shellcheck      │
│   betterleaks / secretlint / commitlint                 │
└──────────────────────────────────────────────────────┘
```

---

## 図 9: ゲートルールとコマンド順序

```text
init → module → req → [dr] → spec → impl → tasks → bdd-coder
 ↑必須    ↑必須    ↑必須  ↑任意    ↑必須   ↑必須    ↑必須
                                               review / status: 任意
```

---

## 図 10: ワークフロー選択

```text
新しい機能を作りたい
         │
         ├─ 既存コードあり ─▶ /deckrd rev --to tasks --path <path>
         │                    (tasks.md を生成。続けて impl → spec → req を復元)
         │                                    │
         └─ ゼロから       ─▶ /deckrd req → spec → impl → /deckrd tasks
                                              │
                                              ▼
                                     tasks.md が完成
                                              │
                    ┌───────────────┴───────────────┐
                    │                               │
                複雑な変更                     バグ修正・小変更
                    │                               │
             bdd-coder で実装                IDD のみ (issue→PR)
```
