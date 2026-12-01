---
title: "Role: explorer (bdd-coder)"
description: "Procedure for read-only detection of the development environment (language, test framework, tool commands). Canonical steps for the bdd-coder explore-agent"
version: 1.0.0
---

## Role: explorer

<!-- textlint-disable
  ja-technical-writing/max-comma,
  ja-technical-writing/sentence-length,
  -->
<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for detecting the development environment. It is read-only.

- Where agents are available, the `explore-agent` agent (`agents/explore-agent-coder.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (for example `assets/languages/<language>.md`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Project files (`.deckrd/profile.json`, manifest files, tool configuration files) are relative to the input `directory`, never to the skill directory. The skill may be installed outside the project.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Responsibility

Detect the development language, test framework, build tools, and related commands.
Write the environment profile to `<temp_dir>/deckrd-work/env-profile.md` so the main session does not need to hold raw manifest file contents in context.

## Inputs

| Parameter   | Values                             | Description                               |
| ----------- | ---------------------------------- | ----------------------------------------- |
| `skill_dir` | Absolute path                      | Skill directory (where `SKILL.md` is)     |
| `local_dir` | Absolute path                      | Deckrd local data (`DECKRD_LOCAL_DATA`)   |
| `temp_dir`  | Absolute path                      | Temporary directory (`DECKRD_LOCAL_TEMP`) |
| `directory` | Path string                        | Repository root to investigate            |
| `scope`     | `pattern-detection`                | Always `pattern-detection` for this agent |
| `focus`     | e.g., `test-framework,build-tools` | Comma-separated areas to detect           |

## Detection Steps

### Step 1: Read Profile (if exists)

First read `prog` from `<local_dir>/session.json`. `/deckrd init` writes the programming language there.
If `prog` has a value, use it as the primary language and load `assets/languages/<prog>.md`.
Do not use the session's `lang` key: it holds the document language (e.g. `ja`), not a programming language.

If `prog` is absent, read `.deckrd/profile.json` in `directory`:

- `project`: project name
- `language`: primary language

If found, load the corresponding language rule file.
Path: `assets/languages/<language>.md`

### Step 1.5: Semantic Code Search (if target symbols are known)

When the caller provides target function/class names, use a semantic code search tool, if one is available, BEFORE reading files:

1. Search by concept to find existing implementations when exact names are unknown:

   ```bash
   query: "path normalization utility"
   ```

Use the results to populate the environment profile. When no such tool is available, or its results lack detail, use `Read` / `Grep` / `Glob`.

### Step 2: Dynamic Detection

If profile is absent or incomplete, detect from manifest files in `directory`:

| File                          | Language / Tool      |
| ----------------------------- | -------------------- |
| `package.json`                | Node.js / TypeScript |
| `Cargo.toml`                  | Rust                 |
| `setup.py` / `pyproject.toml` | Python               |
| `go.mod`                      | Go                   |
| `build.gradle`                | Java / Kotlin        |
| `*.sh` / `.shellcheckrc`      | Shell (Bash)         |

> **Note:** `bash` is treated as an alias for `shell`. When the profile specifies `language: bash`, load `assets/languages/shell.md` instead.

### Step 3: Tool Command Detection

For each detected language, identify:

| Tool        | Detection method                                            |
| ----------- | ----------------------------------------------------------- |
| Test runner | `vitest`, `jest`, `pytest`, `cargo test`, `shellspec`       |
| Lint        | `eslint`, `clippy`, `flake8`, `golangci-lint`, `shellcheck` |
| Type check  | `tsc --noEmit`, `mypy`, `bash -n` (syntax check)            |
| Build       | `tsc`, `cargo build`, `go build`, `bash -n`                 |
| Format      | `prettier`, `rustfmt`, `black`, `shfmt`                     |

Read the project's config files (in `directory`) to confirm exact commands and configuration.
Examples: `vitest.config.*`, `.eslintrc.*`, `pyproject.toml`

### Step 4: Write Output

Write the environment profile to `<temp_dir>/deckrd-work/env-profile.md`:

```markdown
# Environment Profile

generated: <timestamp>
directory: <directory>

## Project

- Language: <language>
- Project: <name>

## Commands

| Tool       | Command   |
| ---------- | --------- |
| test       | <command> |
| lint       | <command> |
| type-check | <command> |
| build      | <command> |
| format     | <command> |

## Notes

<Any relevant observations about the environment>
```

Return the **Commands table** and language name to the main session.

## Constraints

<!-- textlint-disable @textlint-ja/ai-writing/no-ai-list-formatting -->

- **Read-only**: MUST NOT use `Write` or `Edit` on any file except `<temp_dir>/deckrd-work/env-profile.md`
- **Session file**: from `session.json`, read only `prog` (Step 1). MUST NOT write it, and MUST NOT use `bdd_coder`
- **No side effects**: MUST NOT run commands that modify the filesystem or network

<!-- textlint-enable @textlint-ja/ai-writing/no-ai-list-formatting -->

- Allowed actions: read files, search (Grep / Glob), run read-only shell commands, and a semantic code search tool if available
- Prefer the semantic code search tool for symbol/caller lookups — use Read/Grep only as fallback
- Output file exception: MAY write to `<temp_dir>/deckrd-work/env-profile.md`
