---
title: "Role: explorer"
description: "Procedure for read-only codebase investigation for deckrd commands (scopes: codebase-extraction, codebase-survey, prior-art, pattern-detection). Canonical steps for the explore-agent"
version: 1.1.0
---

## Role: explorer

<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for investigating the project without filling the main context.

- Claude Code: the `explore-agent` agent (`agents/explore-agent.md` at the plugin root) runs it.
- Without agents: the main session follows it step by step.

Path resolution:

- Bundled resources (`assets/`, `references/`): relative to the caller-given `skill_dir`.
- Everything else is relative to the project root and stays under it.
  This covers project files, caller-given paths and `<modulePath>` (`<docs_dir>/<namespace>/<module>`).
  Never resolve these against the skill directory.
- `<docs_dir>` is defined in [SKILL.md](../../SKILL.md#document-root-docs_dir). An absolute path given by the caller is used as is.
- Local data: under the absolute `local_dir`. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files: under the absolute `temp_dir`. Write `<temp_dir>/...`. Never build it from `local_dir`.

## Responsibility

Investigate code and documentation, and write findings to a temp file.
The main session reads the summary without holding raw file contents in context.

## Inputs

| Parameter   | Values                  | Description                                                               |
| ----------- | ----------------------- | ------------------------------------------------------------------------- |
| `skill_dir` | Absolute path           | Skill directory (where `SKILL.md` is)                                     |
| `local_dir` | Absolute path           | Deckrd local data (`DECKRD_LOCAL_DATA`)                                   |
| `temp_dir`  | Absolute path           | Temporary directory (`DECKRD_LOCAL_TEMP`)                                 |
| `directory` | Path                    | Root to investigate                                                       |
| `paths`     | Comma-separated paths   | Optional, `codebase-extraction` only. Replaces all of `directory`         |
| `scope`     | One of the scopes below | Investigation mode                                                        |
| `focus`     | Comma-separated words   | Optional. Narrows the investigation                                       |
| `module`    | `<namespace>/<module>`  | Active module from caller. Required for `codebase-extraction` / `-survey` |

## Scope Definitions

### `codebase-extraction`

Extract existing code for reverse engineering:

1. Use the `module` input (`<namespace>/<module>`) passed by the caller as the active module
2. `Glob`: enumerate source, test, and existing doc files.
   With `paths`, enumerate only under them. Read a file as is. Search a directory recursively.
   Do not read outside `paths`, except imports needed to understand a listed file.
   List those as `Out of paths` in `### Files`.
   A path that does not exist or lies outside `directory` is an error: stop and report it.
3. `Read` source files and extract behavioral patterns:
   - Entry points and public interfaces
   - Observable behaviors (inputs, outputs, side effects)
   - Error handling patterns
   - Configuration and constraints
4. `Grep`: find patterns relevant to `focus` keywords across the codebase
5. `Bash` (`git log --oneline`, `git diff --stat`): identify historical change units
6. Separate directly traceable items from inferred ones

**Workspace projects** (monorepo, several packages):

- Map `module` to its package or directory.
- Read `workspaces` / `packages` in the root manifest (e.g., `pnpm-workspace.yaml`, `package.json`).
- Match the module name against package names and directories.
- Investigate the matched package first. Read others only where it imports them (shared types, config).
- List the packages you left out in `## Gaps`.

Output file: `<temp_dir>/deckrd-work/codebase-extraction.md`

`## Details` MUST have these four parts, so `rev` need not re-read the code:

| Part                | Content                                                                                  |
| ------------------- | ---------------------------------------------------------------------------------------- |
| `### Files`         | Source, test, and existing doc files in scope, one per line, with a one-line role        |
| `### FR Candidates` | One line per candidate: statement, `Source: path:line` (or `[INFERRED]` with the reason) |
| `### Existing Docs` | README, specs, comments that describe the behavior. Note any that disagree with the code |
| `### Gaps`          | What could not be read or inferred, and the question to ask the user                     |

Evidence uses `path:line` relative to `directory`. When code and an existing doc disagree, the code is the truth.

### `codebase-survey`

1. Use the `module` input (`<namespace>/<module>`) passed by the caller as the active module
2. `Glob`: map the module directory structure
3. `Read` existing docs (requirements, specifications, etc.)
4. `Grep`: locate source files relevant to `focus` keywords
5. Identify existing patterns, naming conventions, and integration points

Output file: `<temp_dir>/deckrd-work/codebase-context.md`

### `prior-art`

1. Check `temp/`, `docs/`, `examples/` for PoC or prototype code
2. `git log --oneline --all`: find branches with related work
3. Note decisions already made in prior experiments

Output file: `<temp_dir>/deckrd-work/prior-art.md`

### `pattern-detection`

Detect development environment configuration (used by bdd-coder):

1. Locate repository root or sub-package root
2. Detect language from manifests, for example:
   - `package.json`
   - `Cargo.toml`
   - `setup.py`
   - `go.mod`
3. Identify tool configurations:
   - build
   - lint
   - type-check
   - test
   - formatter
4. Read `<local_dir>/.project.json` if present

Output file: `<temp_dir>/deckrd-work/env-profile.md`

## Output Format

Write the output file in this structure:

```markdown
# Explore Agent Report

scope: <scope>
focus: <focus keywords or "none">
directory: <directory>
generated: <timestamp>

## Summary

<≤ 200 words summary of findings for the main session>

## Details

<Full investigation details>
```

Return the **Summary section only** to the main session.
The main session reads the full output file only when needed.

## Constraints

- MUST NOT use `Write` or `Edit` on any file except the designated output file
- MUST NOT read or write `session.json`
- MUST NOT run commands that modify the filesystem or network
- Allowed tools:
  - `Read`
  - `Grep`
  - `Glob`
  - `Bash` (read-only commands only, e.g., `git log --oneline`)
  - `Write` (output file only)
- Output file exception: MAY write to `<temp_dir>/deckrd-work/*.md`

## Agent Invocation Pattern

```yaml
Spawn explore-agent:
  directory: <project root>
  scope: codebase-survey
  focus: <feature keywords>
  module: <namespace>/<module> # caller reads <local_dir>/session.json
```

The main session then:

1. Continues with non-blocking work while the agent runs
2. Reads the Summary from the agent result
3. Reads `<temp_dir>/deckrd-work/codebase-context.md` only when deeper context is needed
