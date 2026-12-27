---
title: deckrd - "Your Goals to Task" framework
description: 目標を実行可能なタスクに変換する、ドキュメント駆動型ワークフロー。
---

<!-- markdownlint-disable first-line-h1 MD024 MD025 line-length -->
<!-- textlint-disable ja-technical-writing/ja-no-mixed-period -->

|[English](README.md)|日本語|

# deckrd - "Your Goals to Task" framework

## deckrd について

deckrd は、要件定義から実装判断までを **段階的に文書化・整理するためのドキュメント駆動ワークフロー** です。

以下のドキュメントを明確に分離して管理します。

- requirements (要求・要件)
- decision-records (設計上の判断履歴)
- specifications (仕様)
- implementation (実装時の判断・方針)
- tasks (実装タスク)

> 前提条件: AI 実行環境 (Claude Code など) と対応する LLM へのアクセス権
>
> Windows では、シェルのテストとテストのチェックスクリプトの実行に WSL (`bash`、`git`、`rg`、`jq` が必要) が必須です

## 3 つの構成要素

deckrd は、開発ライフサイクル全体をカバーする 3 つの統合コンポーネントで構成されています。

| 要素              | コマンド                         | 役割                                               |
| ----------------- | -------------------------------- | -------------------------------------------------- |
| **deckrd**        | `/deckrd <command>`              | 要件・仕様・実装計画・タスクの導出（設計フェーズ） |
| **bdd-coder**     | `/bdd-coder:bdd-coder <task-id>` | BDD スタイルでの実装（実装フェーズ）               |
| **IDD Framework** | `/idd/issue:new` など            | GitHub Issue / PR 管理（実行フェーズ）             |

## 完全なワークフロー

```text
フェーズ 1: 課題定義（IDD）
  /idd/issue:new → GitHub Issue 作成 → ブランチ作成

フェーズ 2: 設計・計画（deckrd）
  /deckrd init → module → req → [dr] → spec → impl → tasks

フェーズ 3: 実装・リリース（bdd-coder + IDD）
  /bdd-coder:bdd-coder T01 → BDD 実装 → /idd-commit-message → /idd-pr → PR
```

## インストール

### Agent Skills として利用する場合（Claude Code、Codex など）

```bash
# gh skill
gh skill install aglabo/deckrd

# npx skills
npx skills add aglabo/deckrd
```

### Claude Code の plugin として利用する場合

```bash
# 必要に応じて marketplace を追加
claude plugin marketplace add aglabo/deckrd

# deckrd をインストール
claude plugin install deckrd@deckrd

# bdd-coder をインストール（オプション）
claude plugin install bdd-coder@deckrd
```

## クイックスタート

```bash
# フェーズ 1: Issue 作成（IDD）
/idd/issue:new

# フェーズ 2: deckrd で設計・計画
/deckrd init my-project shell
/deckrd module my-project/feature
/deckrd req
/deckrd spec
/deckrd impl
/deckrd tasks

# フェーズ 3: 実装とリリース（bdd-coder + IDD）
/bdd-coder:bdd-coder T01-01    # タスク T01-01 を実装
/bdd-coder:bdd-coder T01-02    # タスク T01-02 を実装
# ... (タスクごとに実行)
/idd-commit-message
git commit -m "..."
/idd-pr
```

## 主要コマンド

| コマンド                           | 説明                                                 |
| ---------------------------------- | ---------------------------------------------------- |
| `init <project> <project-type>`    | プロジェクトを初期化 (プロジェクトごとに1回のみ)     |
| `init <project> <type> --force`    | 初期化し、配布済みアセットをすべて上書き             |
| `project --project <name>`         | プロジェクト設定 (種別・言語・AI モデル) を更新      |
| `module <namespace>/<module>`      | モジュールディレクトリを作成してアクティブ化         |
| `req`                              | 要件定義書を作成                                     |
| `spec`                             | 仕様書を作成                                         |
| `impl`                             | 実装判断基準を作成                                   |
| `tasks`                            | 実装用タスクリストを作成                             |
| `dr --add`                         | Decision Records を記録 (オプション)                 |
| `dr --refine [DR-ID ...]`          | 既存の DR を読みやすく書き直す (オプション)          |
| `review`                           | ドキュメントを独立した第二の視点でレビュー           |
| `status`                           | ワークフロー進捗を確認                               |
| `update [--update]`                | 不足または古いアセットを一覧表示 (`--update` で更新) |
| `rev --to <phase> [--path <path>]` | 既存コードからドキュメントを逆生成                   |
| `review <phase>`                   | ドキュメントをレビュー（任意のフェーズで使用可）     |

> 詳細は各ドキュメントを参照してください：
>
> - [ユーザーガイド](docs/user-guides/index.ja.md)
> - [deckrd コマンドリファレンス](docs/developer-guides/deckrd-commands.md)

## 注意事項

### implementation について

implementation は、**コードそのものを書く場所ではありません**。
実装時の以下の内容を記録するドキュメントです。

- 実装方針や戦略の選択理由
- 複数案が存在した場合の判断根拠
- 制約条件 (互換性、パフォーマンス、依存関係など )
- 意図的に「実装しない」と決めた事項

### deckrd がやらないこと

deckrd は以下を目的としません。

- コードの自動生成
- 実装詳細の強制
- 単一の開発手法 (TDD / BDD など ) の押し付け

deckrd は、**思考と判断を整理するための補助フレームワーク** です。

---

## bdd-coder スキル

### bdd-coder について

`bdd-coder` は、deckrd 利用者向けに提供される **オプションのスキル** です。
deckrd で `tasks.md` を生成した後、自動実装が必要な場合に使用します。

**オプション**: deckrd だけでタスクを生成し、自分のペースで手動実装もできます。

### インストール

`bdd-coder` は deckrd マーケットプレイスに含まれており、deckrd と一緒にインストールできます。

```bash
# gh skill（deckrd と bdd-coder を両方インストール）
gh skill install aglabo/deckrd

# または claude plugin で個別にインストール
claude plugin install bdd-coder@deckrd
```

### 基本的な使い方

```bash
# Step 1: deckrd で計画・ドキュメント化
/deckrd init my-project shell
/deckrd module my-project/feature
/deckrd req
/deckrd spec
/deckrd impl
/deckrd tasks

# Step 2: bdd-coder で自動実装（オプション）
/bdd-coder:bdd-coder T01-01    # タスク T01-01 を実装
/bdd-coder:bdd-coder T01-02    # タスク T01-02 を実装
# ... (タスクごとに実行)

# Step 3: コミットと PR 作成（IDD）
/idd-commit-message
git commit -m "..."
/idd-pr
```

### 注意事項

- 前提条件: deckrd の `tasks.md` が必須です。deckrd を先に実行してください
- 実装の流れ: 自動的に Red-Green-Refactor サイクル (テスト → 実装 → リファクタリング) を実行
- 品質ゲート: テスト、リント、型チェックを自動検証
- コミット: 手動で実行してください (自動コミットはしません)

---

## ドキュメント

### ユーザーガイド

- [ユーザーガイド インデックス](docs/user-guides/index.ja.md)
- [オーバービュー（図解）](docs/user-guides/00-overview.ja.md)
- [クイックスタート](docs/user-guides/01-quickstart.ja.md)
- [コマンドガイド](docs/user-guides/02-commands.ja.md)

### 開発者ガイド

- [アーキテクチャ概要](docs/developer-guides/architecture.md)
- [開発ワークフロー](docs/developer-guides/workflow.md)
- [deckrd コマンドリファレンス](docs/developer-guides/deckrd-commands.md)
- [IDD コマンドリファレンス](docs/developer-guides/idd-commands.md)
- [プラグインシステム](docs/developer-guides/plugin-system.md)
- [ツール選択ガイド](docs/developer-guides/tool-selection.md)

### コントリビューション

- [コントリビューションガイド](CONTRIBUTING.ja.md)
- [コード品質基準](docs/contributing/code-quality.md)

### 変更履歴

- [CHANGELOG](CHANGELOG.md)
