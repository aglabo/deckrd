---
title: "Deckrd Rule: How to Run Tests and Lint"
description: "Run tests, lint, and format through the scripts the project defines"
version: 2.0.1
---

<!-- textlint-disable
  ja-technical-writing/ja-no-mixed-period,
  ja-technical-writing/max-comma,
  ja-technical-writing/sentence-length,
  -->

## Deckrd Rule: How to Run Tests and Lint

**Run tests, lint, and format through the scripts the project defines.
Do not start the underlying tools directly.**

Reason: Config file paths, arguments, environment variables, and target directories are built into the scripts.
If you run a tool directly, it runs without them, and the results differ from CI.
This is a typical cause of "it passed locally but fails in CI".

## Project Run Commands

Right after `init`, fill in how this project runs these commands.
Until it is filled in, always check the project's task definitions
(scripts in `package.json`, `Makefile`, `justfile`, `Taskfile`, and so on) before running tests or lint.

Columns: 用途 = purpose, 実行するコマンド = command to run, 直接叩いてはならないもの = what must not be run directly.
Rows: ユニットテスト = unit test, リント（コード） = lint (code), リント（文書） = lint (documents), フォーマット確認 = format check, フォーマット修正 =
format fix.

| 用途             | 実行するコマンド | 直接叩いてはならないもの |
| ---------------- | ---------------- | ------------------------ |
| ユニットテスト   |                  |                          |
| リント（コード） |                  |                          |
| リント（文書）   |                  |                          |
| フォーマット確認 |                  |                          |
| フォーマット修正 |                  |                          |

Example entries:

| 用途             | 実行するコマンド         | 直接叩いてはならないもの                |
| ---------------- | ------------------------ | --------------------------------------- |
| ユニットテスト   | `pnpm run test:sh`       | `shellspec`, `runners/run-shellspec.sh` |
| リント（文書）   | `pnpm run lint:markdown` | `markdownlint`, `runners/run-*.sh`      |
| フォーマット確認 | `dprint check`           | —                                       |

## Common Rationalizations

| Excuse                                                  | Rebuttal                                                                                          |
| ------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| It is only one file, so I will run the tool directly    | The run misses the settings and target range. Narrow down to one file with the script's arguments |
| The script is slow, so I will run its contents directly | Slowness is something to optimize, not a reason to bypass                                         |
| I read what the script does, so it is the same          | That is only the content at the time you read it. Scripts get updated                             |
