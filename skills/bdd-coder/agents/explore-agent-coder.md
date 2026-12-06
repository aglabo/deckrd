---
name: explore-agent
title: explore-agent
description: >
  Agent that detects language, test framework, and tool commands. It changes no source file and writes only `env-profile.md`.
  Spawned by the bdd-coder skill. Do NOT invoke directly.
tools: Read, Write, Grep, Glob, Bash, mcp__plugin_deckrd_cocoindex-code__search
model: inherit
color: green
---

## explore-agent (bdd-coder)

<!-- markdownlint-disable line-length -->

Detect language, test framework, and tool commands (read-only). Write a profile for the main coding session.
Only scope `pattern-detection` is supported. Do NOT invoke directly.

Read `<skill_dir>/references/roles/explorer.md` and follow it. It holds the procedure, inputs, outputs, and failure handling. `skill_dir`, `local_dir`, `temp_dir`: see Inputs.

For the Role's "semantic code search tool", use `mcp__plugin_deckrd_cocoindex-code__search`.

## Inputs

| Parameter   | Values                             | Description                      |
| ----------- | ---------------------------------- | -------------------------------- |
| `skill_dir` | Absolute path                      | Skill directory (has `SKILL.md`) |
| `local_dir` | Absolute path                      | `DECKRD_LOCAL_DATA`              |
| `temp_dir`  | Absolute path                      | `DECKRD_LOCAL_TEMP`              |
| `directory` | Path string                        | Repository root to investigate   |
| `scope`     | `pattern-detection`                | Always this value                |
| `focus`     | e.g., `test-framework,build-tools` | Comma-separated areas to detect  |

Return only the summary defined by the Role.
