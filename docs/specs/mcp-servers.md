---
title: "MCP Servers API Reference"
description: "Complete API reference for MCP servers used in deckrd project"
category: "specs"
tags: ["api", "mcp", "cocoindex-code", "filesystem", "codex"]
created: "2026-01-14"
version: "0.4.0"
authors:
  - atsushifx <https://github.com/atsushifx>
changes:
  - 0.0.4   2026-01-14  Initial version
  - 0.1.0   2026-03-21  Update to cocoindex-code / filesystem
  - 0.1.1   2026-09-06  Fix stale plugins/ paths to skills/
  - 0.2.0   2026-09-06  Remove serena-mcp / lsmcp sections, add cocoindex-code and tool naming
  - 0.3.0   2026-09-24  Drop codex-mcp; Codex is reached through the CLI
  - 0.4.0   2026-09-29  Document --ignore-user-config as the MCP isolation flag
copyright:
  - Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
  - This software is released under the MIT License.
  - https://opensource.org/licenses/MIT
status: "published"
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/no-exclamation-question-mark,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## MCP Servers API Reference

## Overview

This document provides the API reference for the two MCP servers used in the deckrd project.
Both are declared by the deckrd plugin in `skills/deckrd/.mcp.json`.

| Server           | Purpose              | Declared in               |
| ---------------- | -------------------- | ------------------------- |
| `cocoindex-code` | Semantic code search | `skills/deckrd/.mcp.json` |
| `filesystem`     | File system access   | `skills/deckrd/.mcp.json` |

Independent Codex review is **not** an MCP server. It is reached through the Codex CLI —
see [Codex](#codex) below.

The `bdd-coder` plugin declares no MCP server of its own; it uses the servers provided by
whichever plugins are installed alongside it.

See also: [MCP Server Configuration](./mcp-servers-config.md) for setup instructions.

## Tool Naming

Tool names differ depending on where the server is declared. Getting this wrong is silent:
the call simply never resolves.

| Declared in                | Tool name                               |
| -------------------------- | --------------------------------------- |
| Project `.mcp.json` (root) | `mcp__<server>__<tool>`                 |
| A plugin's `.mcp.json`     | `mcp__plugin_<plugin>_<server>__<tool>` |

Because deckrd declares its servers inside the plugin, the scoped form is the only valid one:

```text
mcp__plugin_deckrd_cocoindex-code__search
mcp__plugin_deckrd_filesystem__read_text_file
```

Two caveats when writing an agent's `tools:` or a skill's `allowed-tools:`:

- **Deduplication.** When two installed plugins declare the same server command, only one
  connects. List both scoped names when a server may come from either plugin; the one that
  does not resolve is ignored.
- **Verify, do not guess.** Run `claude mcp list` to see which servers actually connected.

## cocoindex-code

**Purpose**: Semantic code search across the codebase.

**Command**: `ccc mcp`

### search

Finds code by meaning rather than by text match. Accepts a natural language query or a
code snippet, and returns matching chunks with file paths, line numbers, and relevance scores.

**Tool name**: `mcp__plugin_deckrd_cocoindex-code__search`

**Parameters**:

- `query` (string, required) - Natural language query or code snippet
- `limit` (integer, optional, default 5) - Maximum results, 1-100
- `offset` (integer, optional, default 0) - Results to skip, for pagination
- `languages` (string[], optional) - Language filter, e.g. `["python", "typescript"]`
- `paths` (string[], optional) - Path filter using GLOB wildcards, e.g. `["src/utils/*"]`
- `refresh_index` (boolean, optional, default true) - Incrementally update the index before searching

Start with a small `limit`; if most results look relevant, paginate with `offset`.
Set `refresh_index: false` for consecutive queries when the codebase has not changed.

## filesystem

**Purpose**: File system access, scoped to allowed directories.

**Command**: `npx -y @modelcontextprotocol/server-filesystem .`

**Tool name prefix**: `mcp__plugin_deckrd_filesystem__`

### Read APIs

| Tool                        | Purpose                               | Parameters                                      |
| --------------------------- | ------------------------------------- | ----------------------------------------------- |
| `read_text_file`            | Read a file as text                   | `path` (required), `head`, `tail`               |
| `read_media_file`           | Read an image or audio file as base64 | `path` (required)                               |
| `read_multiple_files`       | Read several files in one call        | `paths` (required)                              |
| `list_directory`            | List directory entries                | `path` (required)                               |
| `list_directory_with_sizes` | List entries with file sizes          | `path` (required), `sortBy`                     |
| `directory_tree`            | Recursive tree as JSON                | `path` (required), `excludePatterns`            |
| `search_files`              | Recursive glob search                 | `path`, `pattern` (required), `excludePatterns` |
| `get_file_info`             | Size, timestamps, permissions         | `path` (required)                               |
| `list_allowed_directories`  | Directories the server may access     | none                                            |

`read_file` also exists but is deprecated in favor of `read_text_file`.

### Write APIs

| Tool               | Purpose                                    | Parameters                           |
| ------------------ | ------------------------------------------ | ------------------------------------ |
| `write_file`       | Create or overwrite a file                 | `path`, `content` (required)         |
| `edit_file`        | Line-based edits, returns a git-style diff | `path`, `edits` (required), `dryRun` |
| `create_directory` | Create a directory, including parents      | `path` (required)                    |
| `move_file`        | Move or rename                             | `source`, `destination` (required)   |

Each entry in `edits` is `{ oldText, newText }`, and `oldText` must match exactly.
Use `dryRun: true` to preview the diff before applying.

## Codex

**Purpose**: Run an independent Codex session for second-opinion review and code generation.

**Not an MCP server.** Codex used to be declared as `codex-mcp` running `codex mcp-server`,
but that subcommand was removed from the Codex CLI. Today's `codex mcp` is the opposite
direction — it manages MCP servers that Codex itself consumes — so there is no MCP path
back into Codex. Reach it through the CLI over Bash instead.

Used by `/deckrd:deckrd-review` and by the `code-reviewer` agent of `bdd-coder`.

### codex exec

Starts a Codex session and runs it to completion without a TTY.

<!-- dprint-ignore -->
```bash
codex exec -s read-only --color never -o <out-file> - <<'PROMPT'
<prompt text>
PROMPT
```

| Option                        | Purpose                                                             |
| ----------------------------- | ------------------------------------------------------------------- |
| `-`                           | Read the prompt from stdin                                          |
| `-s`, `--sandbox`             | `read-only`, `workspace-write`, `danger-full-access`                |
| `-o`, `--output-last-message` | Write only the final message to a file; no JSONL parsing needed     |
| `-m`, `--model`               | Model override, e.g. `gpt-5.2-codex`                                |
| `-C`, `--cd`                  | Working directory for the session                                   |
| `--skip-git-repo-check`       | Allow running outside a git repository / untrusted directory        |
| `--ignore-user-config`        | Do not load `$CODEX_HOME/config.toml`; auth still uses `CODEX_HOME` |
| `--json`                      | Print events to stdout as JSONL                                     |
| `--output-schema`             | JSON Schema describing the shape of the final response              |
| `--ephemeral`                 | Do not persist the session; it then cannot be resumed               |

For review use, pass `-s read-only` so the reviewer cannot modify the working tree.

`codex exec` refuses to start when the working directory is neither inside a git
repository nor a trusted project in `~/.codex/config.toml`. Any caller whose working
directory it does not control must pass `--skip-git-repo-check`; the `run_ai` helper in
`skills/deckrd/skills/deckrd/scripts/libs/ai-runner.lib.sh` does so because it inherits
the caller's working directory.

#### Isolating Codex from the user's MCP servers

`codex exec` starts every enabled MCP server declared in `~/.codex/config.toml`. A server that keeps
working files under the working directory — `cocoindex-code` writes `.cocoindex_code/` — holds
them open for the life of the run, so the caller's directory is left polluted and sometimes
undeletable (`rm` fails with `Device or resource busy`). Pass `--ignore-user-config` to stop
this; it is the Codex counterpart of `--strict-mcp-config --mcp-config '{"mcpServers":{}}'` on
the `claude` CLI.

What does *not* work, verified against codex-cli 0.158.0:

| Attempt                                     | Result                                                                                             |
| ------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| `-c 'mcp_servers={}'`                       | No effect. Codex merges TOML tables recursively, so an empty table removes no existing key         |
| `--config <file>`                           | Does not exist. `--config` is the long name of `-c` and takes `key=value` only                     |
| `CODEX_HOME=<dir with minimal config.toml>` | Works for the config, but `auth.json` lives in that same directory, so the login is lost           |
| `-c 'mcp_servers.<name>.enabled=false'`     | Works, but the server names come from the user's own config, making the argv environment-dependent |

`--ignore-user-config` keeps authentication: Codex reads `auth.json` from `CODEX_HOME`, not from
`config.toml`. What it drops is everything the config file holds, and all of it — the user's
defaults (`model_reasoning_effort`, `service_tier`), `[windows] sandbox`,
`[shell_environment_policy]`, `[features]`, `[projects.*]` trust entries, and any custom
`model_providers`. `~/.codex/AGENTS.md` does **not** come from `config.toml` and is still loaded
(verified). Losing the `[projects.*]` entries costs nothing here only because
`--skip-git-repo-check` covers the one use they served for `run_ai` — starting outside a git
repository; their other effects are simply gone.

One consequence deserves its own line: config-driven permission to run shell commands
(`[windows] sandbox = "elevated"`, for instance) is dropped with everything else, and Codex then
refuses to spawn any process — `blocked by policy`. So use this flag only for prompt-in /
text-out invocations such as `run_ai`. Callers that need Codex to run commands itself, like
`deckrd-review` and `code-reviewer` running `git diff`, must **not** pass it; give them the diff
in the prompt instead.

### codex exec resume

Continues an existing Codex conversation.

<!-- dprint-ignore -->
```bash
codex exec resume --last -o <out-file> - <<'PROMPT'
<follow-up text>
PROMPT
```

`--last` picks the most recent session on the machine; pass a session id instead when
another Codex session may have started in between. A session started with `--ephemeral`
cannot be resumed.

This subcommand accepts a narrower set of flags than `codex exec`: `-o`, `--json`,
`--output-schema`, `-m` and `--ephemeral` work, but `--color` and `-s/--sandbox` are
rejected.

### codex exec review

Reviews a diff that Codex scopes itself, via `--uncommitted`, `--base <branch>` or
`--commit <sha>`. Convenient for a whole-branch review, but it does **not** confine the
review to a caller-supplied file list — `code-reviewer` therefore uses plain `codex exec`
and enumerates the files in the prompt.

## Usage Patterns

### Locating existing code before implementing

```text
mcp__plugin_deckrd_cocoindex-code__search
  query: "function that handles session initialization"
  paths: ["skills/deckrd/**"]
  limit: 5
```

### Independent review of a change

<!-- dprint-ignore -->
```bash
codex exec -s read-only --color never -o review.out - <<'PROMPT'
Review the following implementation for correctness and test quality: ...
PROMPT
```

## Performance Tips

### Token Usage

1. Search before reading. Use `cocoindex-code` to narrow down which files matter.
2. Bound every read. Use `head` / `tail` on `read_text_file` instead of reading whole files.
3. Batch reads. `read_multiple_files` costs one round trip instead of several.

### Search Optimization

1. `cocoindex-code` finds related code even when the exact keyword is unknown.
2. Narrow the scope with `languages` and `paths` to cut irrelevant matches.
3. Set `refresh_index: false` for repeated queries on an unchanged tree.

## Error Handling

| Symptom                              | Cause and remedy                                                                    |
| ------------------------------------ | ----------------------------------------------------------------------------------- |
| The tool call never resolves         | Wrong tool name. Use the scoped form and confirm with `claude mcp list`             |
| `codex` is not found or fails to run | Codex is a CLI, not an MCP server. Check `codex --version` and `codex login status` |
| `cocoindex-code` returns nothing     | Rephrase the query, or drop the `languages` / `paths` filters                       |
| `filesystem` access denied           | The path is outside the allowed directories; check `list_allowed_directories`       |

## Related Documentation

- [MCP Server Configuration](./mcp-servers-config.md) - Setup guide
- [Tool Selection Guide](../developer-guides/tool-selection.md) - When to use which tool
- [Architecture](../developer-guides/architecture.md) - System architecture
- [Development Workflow](../developer-guides/workflow.md) - Workflow integration
