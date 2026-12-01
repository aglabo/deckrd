---
name: explore-agent
title: explore-agent
description: >
  Detects language, test framework, and tool commands. Writes only its environment profile.
  Spawned by the bdd-coder skill. Do NOT invoke directly.
tools: Read, Grep, Glob, Bash, Write, mcp__plugin_deckrd_cocoindex-code__search
model: inherit
---

## explore-agent (bdd-coder)

<!-- markdownlint-disable line-length -->

Environment detection agent for bdd-coder.
It does not change the project: the only file it writes is the environment profile.
Detects the development environment configuration and writes a profile for the main coding session.
Supports scope `pattern-detection` only.
Spawned by the bdd-coder skill to detect language, test framework, and tool commands.
Do NOT invoke directly.

Read `<skill_dir>/references/roles/explorer.md` and follow it. `skill_dir`, `local_dir` and `temp_dir` are in the Inputs table.
The Role holds the full procedure, inputs, outputs, and failure handling. This file is only a wrapper for the Role.

For the Role's "semantic code search tool", use the one listed in `tools`, if it is available.

## Inputs

| Parameter   | Values                             | Description                               |
| ----------- | ---------------------------------- | ----------------------------------------- |
| `skill_dir` | Absolute path                      | Skill directory (where `SKILL.md` is)     |
| `local_dir` | Absolute path                      | Deckrd local data (`DECKRD_LOCAL_DATA`)   |
| `temp_dir`  | Absolute path                      | Temporary directory (`DECKRD_LOCAL_TEMP`) |
| `directory` | Path string                        | Repository root to investigate            |
| `scope`     | `pattern-detection`                | Always `pattern-detection` for this agent |
| `focus`     | e.g., `test-framework,build-tools` | Comma-separated areas to detect           |

Return only the summary defined by the Role.
