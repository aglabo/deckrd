---
title: "Role: explorer (bdd-coder)"
description: "Procedure for read-only detection of the development environment (language, test framework, tool commands); writes only env-profile.md. Canonical steps for the bdd-coder explore-agent"
version: 1.2.0
---

## Role: explorer

<!-- markdownlint-disable line-length -->

The **canonical procedure** for detecting the development environment.
Read-only, except for writing `<temp_dir>/deckrd-work/env-profile.md`.

- In Claude Code, the `explore-agent` agent loads this Role in a sub-context.
  Its file is `agents/explore-agent-coder.md` at the plugin root.
- Without agents, the main session follows this Role step by step.

Path resolution:

- Bundled resources (e.g. `assets/languages/<language>.md`) are under `skill_dir`.
  The caller passes it: the bdd-coder skill directory.
- Project files (`.deckrd/profile.json`, manifests, tool config) are under the input `directory`.
  Never resolve them against the skill directory.
- Local data: under `local_dir` (absolute, from caller). Pass it to `bdd-session.sh` as `DECKRD_LOCAL_DATA`, never a literal `.local/deckrd`.
- Temporary files: under `temp_dir` (absolute, from caller). Write `<temp_dir>/...`. Never build this path from `local_dir`.

## Responsibility

Detect language, test framework, build tools, and commands.
Write them to `<temp_dir>/deckrd-work/env-profile.md`.
The main session then need not hold raw manifests.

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

First get `prog` (programming language) with:

```bash
DECKRD_LOCAL_DATA="<local_dir>" bash "<skill_dir>/scripts/bdd-session.sh" prog
```

It prints the session's `prog` (written by `/deckrd init`).
Without one, it prints the `prog` of the project settings (from `/deckrd project --prog`).
If it prints a value, use it as primary language and load `assets/languages/<prog>.md`.
Never use the session's `lang` key: it is the document language (e.g. `ja`).

On exit 1 (a bad settings file), do not treat it as no value.
Put the error in `## Notes` of the profile and in your returned result.
Then continue with the next paragraph.

If it prints nothing, read `project` and `language` from `.deckrd/profile.json` in `directory`.
If found, load `assets/languages/<language>.md`.

### Step 1.5: Semantic Code Search (if target symbols are known)

Applies when the caller gives target function/class names.
If a semantic code search tool is available, use it BEFORE reading files.
Search by concept when exact names are unknown:

```bash
query: "path normalization utility"
```

Put the results into the environment profile. Without the tool, or if results lack detail, use `Read` / `Grep` / `Glob`.

### Step 2: Dynamic Detection

If the profile is absent or incomplete, detect from manifests in `directory`:

| File                          | Language / Tool      |
| ----------------------------- | -------------------- |
| `package.json`                | Node.js / TypeScript |
| `Cargo.toml`                  | Rust                 |
| `setup.py` / `pyproject.toml` | Python               |
| `go.mod`                      | Go                   |
| `build.gradle`                | Java / Kotlin        |
| `*.sh` / `.shellcheckrc`      | Shell (Bash)         |

`bash` is an alias for `shell`: for `language: bash`, load `assets/languages/shell.md`.

### Step 3: Tool Command Detection

For each detected language, identify:

| Tool        | Detection method                                            |
| ----------- | ----------------------------------------------------------- |
| Test runner | `vitest`, `jest`, `pytest`, `cargo test`, `shellspec`       |
| Lint        | `eslint`, `clippy`, `flake8`, `golangci-lint`, `shellcheck` |
| Type check  | `tsc --noEmit`, `mypy`, `bash -n` (syntax check)            |
| Build       | `tsc`, `cargo build`, `go build`, `bash -n`                 |
| Format      | `prettier`, `rustfmt`, `black`, `shfmt`                     |

Confirm exact commands and settings in config files in `directory`.
Examples: `vitest.config.*`, `.eslintrc.*`, `pyproject.toml`.

### Step 4: Write Output

Write `<temp_dir>/deckrd-work/env-profile.md`:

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
| test-file  | <command> |
| lint       | <command> |
| type-check | <command> |
| build      | <command> |
| format     | <command> |

## Notes

<Any relevant observations about the environment>
```

- `test` runs the whole suite. `test-file` runs only the named test files; write `<files>` where they go.

Return the **Commands table** and language name to the main session.

## Constraints

- Read-only. MUST NOT use `Write` or `Edit` on any file except `<temp_dir>/deckrd-work/env-profile.md`.
  MAY write that one.
- Session file. Get only `prog`, with `bdd-session.sh prog` (Step 1).
  MUST NOT write it, and MUST NOT use `bdd_coder`.
- No side effects. MUST NOT run commands that modify the filesystem or network.
- Allowed actions:
  - read files
  - search (Grep / Glob)
  - read-only shell commands
  - semantic code search, if available
- Prefer semantic code search for symbol/caller lookups; Read/Grep only as fallback
