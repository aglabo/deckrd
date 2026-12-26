---
title: "Architecture Overview"
description: "High-level architecture and design principles of the deckrd project"
category: "developer-guides"
tags: ["architecture", "design", "overview"]
created: "2026-01-14"
version: "0.7.0"
authors:
  - atsushifx <https://github.com/atsushifx>
changes:
  - 0.0.4   2026-01-14  Initial version
  - 0.1.0   2026-03-21  Update schema, update Layer 3 MCP servers to cocoindex-code/filesystem, add lang/ai_model fields to session schema
  - 0.4.0   2026-06-19  Rename deckrd-coder to bdd-coder, update paths from plugins/ to skills/
  - 0.5.0   2026-09-06  Add codex-mcp to Layer 3 MCP servers
  - 0.5.1   2026-09-09  Convert bold-label lists to tables for textlint
  - 0.6.0   2026-09-24  Drop codex-mcp from Layer 3; Codex moves to the CLI
  - 0.6.1   2026-11-10  Align session schema with the implementation; gitleaks to betterleaks
  - 0.7.0   2026-12-05  Split the bdd-coder flow: natural-language input stops after its N- task list
copyright:
  - Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
  - This software is released under the MIT License.
  - https://opensource.org/licenses/MIT
status: "published"
---

<!-- cspell:words MSYS -->
<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

## Architecture Overview

## System Architecture

deckrd is a plugin-based framework that provides document-driven development workflow for Claude Code. The architecture follows modular design principles with clear separation of concerns.

### Core Components

```text
deckrd/
├── skills/                   # Agent Skills modules
│   ├── deckrd/              # Main workflow skill
│   │   ├── agents/          # Thin wrappers (procedure lives in Roles)
│   │   └── skills/deckrd/   # Commands, Roles, scripts, assets
│   └── bdd-coder/           # BDD implementation skill
│       ├── agents/          # Thin wrappers (procedure lives in Roles)
│       └── skills/bdd-coder/ # Roles, commands, templates, references (libs copied from deckrd)
├── Configuration/            # Tool configs
│   ├── .mcp.json           # MCP servers
│   ├── lefthook.yml        # Git hooks
│   └── configs/            # Linter/formatter configs
└── Documentation/            # Developer docs
    └── docs/               # Technical documentation
```

## Design Principles

### 1. Modularity

Each skill is self-contained with:

- Own command implementations
- Own agent definitions
- Own documentation
- Own configuration

### 2. Composability

Skills work together:

- deckrd provides planning workflow
- bdd-coder provides BDD implementation workflow
- IDD framework provides execution workflow
- MCP servers provide analysis tools

### 3. Extensibility

Easy to add new skills:

- Follow `skills/{name}/` structure
- Implement skill definitions
- Add agent definitions
- Update documentation

## Architectural Layers

### Layer 1: Claude Code CLI

**Purpose**: Runtime environment for Claude Code

**Components**:

- Plugin loader
- Command dispatcher
- Agent execution engine
- MCP client

### Layer 2: Skills

**Purpose**: Provide domain-specific workflows

**deckrd Skill**:

- Document generation workflow
- Session state management
- Template processing

**bdd-coder Skill**:

- Strict BDD Red-Green-Refactor cycle
- Checklist-based task implementation
- Quality gate enforcement

**IDD Framework Skill** (External):

- GitHub integration
- Issue/PR management
- Commit message generation

### Layer 3: MCP Servers

**Purpose**: Provide specialized analysis tools

**cocoindex-code**:

- Semantic code search
- Natural language query-based code exploration
- Used by: bdd-coder

**filesystem**:

- File system access
- File read/write operations
- Used by: deckrd, bdd-coder

Both are declared in `skills/deckrd/.mcp.json`.

Independent Codex review is **not** an MCP server. `codex mcp-server` was removed from the
Codex CLI, so `/deckrd:deckrd-review` and bdd-coder's `code-reviewer` agent invoke
`codex exec` over Bash instead.

### Layer 4: Configuration & Quality Gates

**Purpose**: Enforce code quality standards

**Pre-commit Hooks**:

- betterleaks (secret detection)
- secretlint (sensitive data)
- commitlint (message validation)

**Formatters/Linters**:

- dprint (code formatting)
- markdownlint (markdown quality)
- textlint (text quality)
- cspell (spell checking)

## Data Flow

### Document-Driven Workflow (deckrd)

```text
User Request
    ↓
/deckrd init
    ↓
Session State (.local/deckrd/session.json)
    ↓
/deckrd req → requirements.md
    ↓
/deckrd dr → decision-records.md
    ↓
/deckrd spec → specifications.md
    ↓
/deckrd impl → implementation.md
    ↓
/deckrd tasks → tasks.md
```

### BDD Implementation Workflow (bdd-coder)

A natural-language request is only broken down, and no code is changed:

```text
/bdd-coder:bdd-coder <instruction>  (orchestrator)
    ↓
tasklist-builder (decompose) → Targets and Scenarios
    ↓
id-manager → N- IDs
    ↓
tasklist-builder → task list (printed, then stop)
```

A Task ID is implemented. For a `T-` ID, id-manager and tasklist-builder build the task list from `tasks.md`.
An `N-` ID reads the list written above.

```text
/bdd-coder:bdd-coder <task-id>  (orchestrator)
    ↓
task list
    ↓
checklist-builder → implementation checklist of one item
    ↓
bdd-coder agent
    ↓
RED: Write failing test
    ↓
GREEN: Minimal implementation
    ↓
REFACTOR: Clean up
    ↓
Quality Gates (test / lint / type-check)
    ↓
Code Review (code-reviewer)
```

### Issue-Driven Workflow (IDD Framework)

```text
/idd/issue:new
    ↓
Issue Draft (temp/idd/issues/)
    ↓
Push to GitHub
    ↓
Create Branch
    ↓
Implementation
    ↓
/idd-commit-message → Staged Changes Analysis
    ↓
Git Commit
    ↓
/idd-pr → PR Draft (temp/idd/pr/)
    ↓
Create GitHub PR
```

## Plugin System

See [Plugin System Architecture](plugin-system.md) for detailed information about:

- Skill structure
- Command implementation
- Agent definitions
- Configuration format

## MCP Integration

See [MCP Servers Reference](../specs/mcp-servers.md) for detailed information about:

- Server configuration
- Available tools
- Usage patterns
- Performance considerations

## State Management

### Session State (deckrd)

**Location**: `.local/deckrd/session.json`

**Purpose**: Track document workflow progress

**Format**:

```json
{
  "active": "deckrd/feature-name",
  "prog": "typescript",
  "ai_model": "sonnet",
  "modules": {
    "deckrd/feature-name": {
      "current_step": "spec",
      "completed": ["module", "req"],
      "documents": {},
      "test_scope": "unit"
    }
  }
}
```

### Working Files (IDD Framework)

**Location**: `temp/idd/`

**Purpose**: Temporary files for issue/PR drafts

**Structure**:

- `issues/` - Issue drafts
- `pr/` - PR drafts

## Quality Assurance

### Automated Checks

| Check            | Tool                                 | Covers                                                |
| ---------------- | ------------------------------------ | ----------------------------------------------------- |
| Pre-commit hooks | lefthook                             | Secret detection, commit message format, file staging |
| Formatting       | dprint                               | All supported formats, auto-fix on commit             |
| Linting          | markdownlint / textlint / shellcheck | Markdown, Japanese text, bash scripts                 |

### Manual Verification

Developers should run via `pnpm run`:

```bash
dprint check               # Formatting
pnpm run lint:markdown     # Markdown
pnpm run lint:text         # Text quality
pnpm run test:sh           # ShellSpec tests
```

#### Running ShellSpec on Windows

`runners/run-shellspec.sh` is only an entry point: it detects the host and hands the real
runner, `runners/exec/shellspec-exec.sh`, to WSL when it is running on Git Bash / MSYS2 /
Cygwin. Spec discovery and ShellSpec itself then run on Linux, which is far faster than
MSYS2.

On Linux, macOS, or inside WSL the entry point runs the body directly. If it detects
Windows but `wsl.exe` is unavailable it stops with an error rather than falling back to
the slow path.

WSL is required on Windows. Do not set `SHELLSPEC_NO_WSL`, even though the runner's error
message names it. The only tests that run in Git Bash are the specs listed in the
`test:sh:gitbash` script, which need what WSL does not provide:

```bash
pnpm run test:sh:gitbash   # exception specs only, in addition to the WSL run
```

The WSL distro needs the same command-line tools the specs shell out to — `bash`, `git`,
`rg`, and `jq`. The entry point checks for them before handing anything over and stops
with a single line naming what is missing, so a missing `jq` shows up as one error
instead of a hundred failing examples:

```bash
sudo apt install jq   # inside the WSL distro
```

Those four tools have to be on the PATH the runner inherits, which is the plain non-login
one WSL hands to `wsl.exe -e`. The real-machine tests need more than that — `claude`,
`codex` and `opencode` — and those live wherever your WSL startup files install them
(volta, linuxbrew or nix). So when the integration gate opens (`--integration`, or the
`system` test type) the runner asks a login **and** interactive shell for its PATH — the
same shell you get when you open a terminal — and runs ShellSpec under it:

```bash
pnpm run test:sh system          # gate open, startup-file PATH in effect
pnpm run test:sh unit runners    # gate closed, inherited PATH untouched
```

A startup file that prints progress lines to stdout is fine: the reported PATH is read off
a marker line rather than from the whole output, and empty entries (`::`, which name the
current directory) are dropped. A login shell that fails leaves PATH alone, so a broken
startup file costs you the real-machine tests and nothing else.

## Technology Stack

### Primary Language

| Format              | Role                       |
| ------------------- | -------------------------- |
| Bash                | Skill scripts and commands |
| Markdown            | Documentation              |
| JSON / JSONC / YAML | Configuration              |

### Tools & Libraries

| Tool                | Role                   |
| ------------------- | ---------------------- |
| `dprint`            | Code formatter         |
| `lefthook`          | Git hooks manager      |
| `betterleaks`       | Secret scanner         |
| `markdownlint-cli2` | Markdown linter        |
| `textlint`          | Text quality checker   |
| `cspell`            | Spell checker          |
| `ShellSpec`         | Bash testing framework |

### External Dependencies

| Dependency        | Role               |
| ----------------- | ------------------ |
| Claude Code CLI   | Skill runtime      |
| MCP servers       | Analysis tools     |
| GitHub CLI (`gh`) | GitHub integration |

## Performance Considerations

### Token Usage

- Use MCP memories to cache project context
- Prefer symbolic search over full file reads
- Use grep/glob for quick searches

### Execution Speed

- Parallel tool execution where possible
- Lazy loading of MCP servers
- Cached analysis results

## Security

### Secret Protection

- betterleaks scans on every commit
- secretlint pattern matching
- Pre-commit hook blocking

### Access Control

- No credentials in repository
- Environment-based configuration
- User-specific settings in `.local.json`

## Related Documentation

- [Plugin System](plugin-system.md) - Detailed skill architecture
- [MCP Servers](../specs/mcp-servers.md) - MCP API reference
- [Code Quality](../contributing/code-quality.md) - Quality standards
- [Development Workflow](./workflow.md) - Development process
