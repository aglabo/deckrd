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

Read `<skill_dir>/references/roles/explorer.md` and follow it.
The caller passes `skill_dir`, `local_dir` and `temp_dir`.
The Role holds the procedure, inputs, outputs, and failure handling. This file only wraps it for Claude Code.

Return only the Summary section defined by the Role.
