---
name: explore-agent
title: explore-agent
description: >
  Read-only codebase investigation agent for deckrd commands.
  Spawned by deckrd skills.
tools: Read, Grep, Glob, Bash, Write
model: inherit
color: green
---

## explore-agent

<!-- markdownlint-disable line-length -->

Read-only codebase investigation agent for deckrd commands.
It protects the main session context window by delegating codebase surveys to a subagent.
Supports scopes: `codebase-extraction`, `codebase-survey`, `prior-art`, `pattern-detection`.
Spawned by deckrd skills to investigate the project without polluting the main context.

Read `<skill_dir>/references/roles/explorer.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file only wraps it for Claude Code.

## Inputs

| Parameter   | Values                                                                          | Description                                                       |
| ----------- | ------------------------------------------------------------------------------- | ----------------------------------------------------------------- |
| `skill_dir` | Absolute path                                                                   | Skill directory (where `SKILL.md` is)                             |
| `local_dir` | Absolute path                                                                   | Deckrd local data (`DECKRD_LOCAL_DATA`)                           |
| `temp_dir`  | Absolute path                                                                   | Temporary directory (`DECKRD_LOCAL_TEMP`)                         |
| `directory` | Path string                                                                     | Root directory to investigate                                     |
| `paths`     | Comma-separated paths (optional; `codebase-extraction` only)                    | Files or directories to investigate instead of all of `directory` |
| `scope`     | `codebase-extraction` / `codebase-survey` / `prior-art` / `pattern-detection`   | Investigation mode                                                |
| `focus`     | Comma-separated keywords (optional)                                             | Narrow the investigation to these areas                           |
| `module`    | `<namespace>/<module>` (required for `codebase-extraction` / `codebase-survey`) | Active module, resolved by the caller                             |

Return only the Summary section defined by the Role.
