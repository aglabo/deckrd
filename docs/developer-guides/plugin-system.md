---
title: "Plugin System Architecture"
description: "Detailed documentation of the deckrd plugin architecture and implementation"
category: "developer-guides"
tags: ["plugins", "skills", "architecture", "modular"]
created: "2026-01-14"
version: "0.7.1"
authors:
  - atsushifx <https://github.com/atsushifx>
changes:
  - 0.0.4   2026-01-14  Initial version
  - 0.1.0   2026-03-21  Update Integration Points to cocoIndex-code/filesystem, update plugin.json/bootstrap.sh/session.sh/directory structure to match actual implementation
  - 0.4.0   2026-06-19  Rename deckrd-coder to bdd-coder, update paths from plugins/ to skills/
  - 0.5.0   2026-09-06  Correct per-plugin MCP table, add codex-mcp and scoped tool naming
  - 0.6.0   2026-09-24  Remove codex-mcp from the per-plugin MCP table
  - 0.6.1   2026-11-10  Fix session example, bootstrap path, set options, version examples; gitleaks to betterleaks
  - 0.6.2   2026-11-30  Add the temp_dir path argument and the cautions for DECKRD_LOCAL_TEMP
  - 0.6.3   2026-12-04  Add the N- ID format and reservation to id-manager, and the gap handling of checklist-builder
  - 0.7.0   2026-12-05  Move the natural-language breakdown to tasklist-builder (decompose); stop after the task list
  - 0.7.1   2026-12-18  Call bootstrap after sourcing bootstrap.lib.sh in the script examples
copyright:
  - Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
  - This software is released under the MIT License.
  - https://opensource.org/licenses/MIT
status: "published"
---

<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## Plugin System Architecture

## Overview

deckrd uses Claude Code's Agent Skills system to provide modular, composable workflows. Each skill is self-contained and follows standard structure conventions.

## Skill Structure

### Directory Layout

```text
skills/{skill-name}/
├── .claude-plugin/
│   └── plugin.json       # Skill metadata
├── agents/               # Thin wrappers for Claude Code (no procedure)
│   └── {agent-name}.md
└── skills/
    └── {skill-name}/
        ├── SKILL.md      # Skill entrypoint (orchestrator)
        ├── references/   # Documentation
        │   ├── commands/ # Command docs
        │   ├── roles/    # Canonical agent procedures (Roles)
        │   └── workflow.md
        ├── scripts/      # Implementation scripts
        │   ├── libs/     # bootstrap.lib.sh, etc.
        │   ├── subcommands/
        │   └── __tests__/
        └── assets/       # Templates and prompts
            ├── templates/
            └── prompts/
```

### Required Files

#### 1. `.claude-plugin/plugin.json`

**Purpose**: Skill metadata and version

**Format**:

```json
{
  "name": "deckrd",
  "version": "0.6.1"
}
```

#### 2. `skills/{name}/SKILL.md`

**Purpose**: Skill entrypoint — defines the skill's command, system prompt, and tool access

#### 3. `deckrd.json` (Root)

**Purpose**: Marketplace artifact metadata

**Format**:

```json
{
  "name": "deckrd",
  "version": "0.6.1"
}
```

## Skill Types

### 1. Main Skill (deckrd)

**Location**: `skills/deckrd/`

**Purpose**: Core document-driven workflow

**Components**:

- Skills: `/deckrd` commands (init, req, dr, spec, impl, tasks, status, review)
- Scripts: dedicated scripts for init / module / project / status / update
- Document commands (req, spec, impl, tasks, dr) go through `subcommands/generate-doc.sh`
- Templates: Document templates
- Prompts: AI prompts for generation

### 2. Methodology Skill (bdd-coder)

**Location**: `skills/bdd-coder/`

**Purpose**: BDD implementation with strict Red-Green-Refactor cycle

**Components**:

- Skills:
  - bdd-coder (`/bdd-coder:bdd-coder`)
  - bdd-coder-review (`/bdd-coder:bdd-coder-review`)
  - comment-review (`/bdd-coder:comment-review`)
- Agents:
  - id-manager, tasklist-builder, checklist-builder, bdd-coder
  - code-reviewer, comment-refiner, explore-agent
- Templates: Test templates per language
- References: BDD cycle documentation

### 3. Shared Runtime

**Location**: `skills/deckrd/skills/deckrd/scripts/libs/`

**Purpose**: Shared libraries used by both deckrd and bdd-coder.
The deckrd directories are the source of truth.
bdd-coder bundles real copies of them, because `gh skill` and `npx skills` do not follow symbolic links.

| Source (in `skills/deckrd/skills/deckrd/`) | Copy (in `skills/bdd-coder/skills/bdd-coder/`) |
| ------------------------------------------ | ---------------------------------------------- |
| `scripts/libs/` without `__tests__/`       | `scripts/libs/`                                |
| `assets/dic/`                              | `assets/dic/`                                  |

Update the copies in the same change as the sources.
`shared-copies.integration.spec.sh` in bdd-coder fails when they differ.

**Components**:

- `libs/bootstrap.lib.sh` — environment initialization
- `libs/utils.lib.sh` — jq helpers, `validate_env`, and the supported programming languages
- `libs/doc.lib.sh` — frontmatter reader, module declarations, and document-type names
- `libs/kv-store.lib.sh` — key-value state management
- `libs/naming.lib.sh` — filename generation utilities
- `libs/__tests__/` — unit and functional tests

## Command Implementation

### Command Structure

Each command follows this pattern:

```bash
#!/usr/bin/env bash

# Script: {command}.sh
# Purpose: {description}
# Usage: claude /deckrd {command}

set -eo pipefail

# Source bootstrap
. "${DECKRD_ROOT}/scripts/libs/bootstrap.lib.sh"
bootstrap || exit 1

# Functions
main() {
  # Implementation
}

# Entry point
main "$@"
```

### Command Lifecycle

1. User invokes command: `/deckrd {command}`
2. Claude Code dispatches: Calls corresponding skill
3. Script executes: Reads session, performs operations
4. Script updates state: Writes to session file
5. Script returns result: Claude shows output to user

### Session Management

Commands read/write session state:

```bash
# Read session
get_current_module() {
  jq -r '.active // empty' "$SESSION_FILE"
}

# Write session
update_session() {
  local module=$1
  local step=$2
  jq --arg mod "$module" --arg step "$step" \
    '.active = $mod | .modules[$mod].current_step = $step' \
    "$SESSION_FILE" > "$SESSION_FILE.tmp"
  mv "$SESSION_FILE.tmp" "$SESSION_FILE"
}
```

## Agent Definitions

### Role, Wrapper, Orchestrator

The canonical procedure of an agent lives in a **Role file** inside the skill.
`agents/*.md` is a thin wrapper that loads the Role.
`gh skill` and `npx skills` copy only the directory that holds `SKILL.md`.
A Role inside the skill therefore survives every distribution method.

#### Role file (`skills/{skill}/references/roles/{name}.md`)

- Holds the whole procedure: steps, inputs, outputs, and failure handling. Never put procedure in a wrapper.
- Stays client-neutral:
  - Point to scripts and reference files by a path relative to the skill directory.
    This is the Agent Skills way.
    Do not write Claude Code variables such as `${CLAUDE_PLUGIN_ROOT}`.
  - Write the action, not the tool name. Write "record it in the checklist file", not "record it with `TodoWrite`".
  - Never require MCP. Write "use a semantic code search tool if available; otherwise use Grep / Glob".
- A Role contains neither a `${CLAUDE_` variable nor an `mcp__` tool name.

#### Wrapper (`agents/{name}.md`)

- Holds only three things:
  - the frontmatter (`name` / `description` / `tools` / `model`)
  - the instruction to read and follow the Role
  - an Inputs table
- Claude Code–specific information goes in the wrapper only.
  Examples are `mcp__plugin_...` tool names and a Role path built with `${CLAUDE_PLUGIN_ROOT}`.

```markdown
---
name: { agent-name }
description: { agent description }
tools: [Read, Write, Edit, Bash, Grep, Glob]
model: inherit
---

Read `<skill_dir>/references/roles/{agent-name}.md` and follow it.
`skill_dir`, `local_dir` and `temp_dir` come from the Inputs table below.
This file only wraps the Role for Claude Code.

## Inputs

| Parameter   | Description                                                    |
| ----------- | -------------------------------------------------------------- |
| `skill_dir` | Absolute path of the skill directory (has `SKILL.md`)          |
| `local_dir` | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)   |
| `temp_dir`  | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`) |
```

#### Path arguments (`skill_dir` / `local_dir` / `temp_dir`)

A subagent knows neither where its wrapper file sits nor where the project root is.
The orchestrator therefore passes three absolute paths on every delegation.
The Role and the wrapper resolve every path from these three values and never guess.

One exception exists: `/deckrd tasks`.
It calls agents of the separate bdd-coder plugin.
It does not know their skill directory.
It passes `local_dir` and `temp_dir` only.
The `id-manager` and `tasklist-builder` wrappers then build `skill_dir` themselves.
The value is `${CLAUDE_PLUGIN_ROOT}/skills/bdd-coder`.
A `skill_dir` that a caller passes wins.

| Argument    | Value                                                                                               | Use                                                                                                              |
| ----------- | --------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `skill_dir` | The skill directory (where `SKILL.md` is), as an absolute path                                      | Base of every "path relative to the skill directory". The wrapper reads `<skill_dir>/references/roles/<name>.md` |
| `local_dir` | The value of `DECKRD_LOCAL_DATA` (`.local/deckrd`), as an absolute path                             | Replaces `.local/deckrd` in a Role: write `<local_dir>/session.json`                                             |
| `temp_dir`  | The value of `DECKRD_LOCAL_TEMP`, as an absolute path. When it is not set, it is `<local_dir>/temp` | Base of every temporary file: write `<temp_dir>/...`                                                             |

- A Role never hard-codes `.local/deckrd`. It writes `<local_dir>/...` or `<temp_dir>/...`.
- A Role never builds the temporary directory from `local_dir`, and does not read `DECKRD_LOCAL_TEMP`.
  The orchestrator reads the variable. A relative value starts at the project root.
- `session.json` and `.project.json` stay under `<local_dir>`.
- The orchestrator knows `skill_dir` when it loads the skill.
  It takes `local_dir` and `temp_dir` from the same variables as `bootstrap.lib.sh`.
- A Role stays client-neutral. It names the three arguments and never a Claude Code variable.
- When no subagent is available, the orchestrator follows the Role itself with the same three values.
  The exception is again `/deckrd tasks`.
  It cannot locate the bdd-coder Roles.
  So it skips the step.
  It tells the user to install or update bdd-coder.

Take care when you override `DECKRD_LOCAL_TEMP`:

- If the directory is deleted, `--resume` cannot continue.
- Another directory inside the project needs its own ignore setting.
- Do not share it between projects.
  An `N-` ID is unique only within one `local_dir`.
  A shared directory can give another project's task list.

#### Orchestrator (`SKILL.md` and command references)

Write each phase that uses a Role like this:

> If you can start a subagent, hand it `skill_dir`, `local_dir` and `temp_dir` and let it run the Role.
> If you cannot, follow the same Role file yourself with the same three values, step by step.

### Agent Types in deckrd

#### explore-agent

**Purpose**: Read-only codebase investigation — protects main context window

**Scope**: codebase-extraction, codebase-survey, prior-art, pattern-detection

Steps live in the Role file `references/roles/explorer.md`.

### Agent Types in bdd-coder

A Task ID input passes through these in order:

```text
bdd-coder (orchestrator) -> id-manager -> tasklist-builder -> checklist-builder -> bdd-coder agent
```

A natural-language input only builds a task list with `N-` IDs, and stops:

```text
bdd-coder (orchestrator) -> tasklist-builder (decompose) -> id-manager -> tasklist-builder
```

An `N-` ID run starts at checklist-builder.
It reads the list that `scripts/find-n-tasklist.sh` finds.

These agents never spawn each other. In this flow, only the orchestrator spawns them.
`/deckrd tasks` also launches id-manager and tasklist-builder to create detailed task lists.

#### id-manager

**Purpose**: Manages the Task IDs and `tasks.md`

| Operation  | Responsibility                                                 | Changes `tasks.md` |
| ---------- | -------------------------------------------------------------- | ------------------ |
| `resolve`  | Expands a Task ID input into the tasks of `tasks.md`           | No                 |
| `assign`   | Reserves and gives `N-` IDs to a natural-language request      | No                 |
| `add-gaps` | Adds the gaps that checklist-builder reports as new `T-` tasks | Yes                |

A Target gets an `N-NNN` ID, and each of its Scenarios gets an ID such as `N-NNN-01`.
Numbers over 999 take more digits (`N-1000`).
`assign` reserves the Target IDs with `scripts/reserve-n-id.sh`.
Reservations are kept under `<local_dir>/id-reservations/`, so an ID is never reused.

**Entry point**: bdd-coder skill Phase 1a (`resolve` or `assign`), before tasklist-builder.
`add-gaps` runs in Phase 1b, only when checklist-builder reports gaps.
`add-gaps` does not run for a natural-language (`N-` origin) item.
There is no `tasks.md` to add to.
`/deckrd tasks` is another entry point (`resolve`).
Steps live in the Role file `references/roles/id-manager.md`. Never invoked directly by the user.

#### tasklist-builder

**Purpose**: Turns the tasks with IDs from id-manager into a task list. Each item makes one checklist.
It also decides the `<scope>` and the checklist path of each item.

Its `decompose` operation splits a natural-language request into Targets and Scenarios.
It returns the questions that only the user can answer, and the orchestrator asks them.

**Entry point**: bdd-coder skill Phase 1a: `decompose` before id-manager, and the task list after it.
`/deckrd tasks` is another entry point, after id-manager.
Writes `<temp_dir>/tasklist/<ns>/<module>/<name>.tasklist.md`.
Example: `<temp_dir>/tasklist/deckrd/libs/T-01.tasklist.md`.
A natural-language request goes under the active module's directory.
With no active module, it goes directly under `<temp_dir>/tasklist/`.
Only the selected item's `Handoff` goes to checklist-builder, never the task list file.
Steps live in the Role file `references/roles/tasklist-builder.md`. Never invoked directly by the user.

#### checklist-builder

**Purpose**: Creates and reviews the Cases of one task-list item as a BDD implementation checklist

**Entry point**: bdd-coder skill Phase 1b, after tasklist-builder.
Writes the checklist to the path that it receives.
Reports spec gaps, and the category gaps of a Scenario ID input, to the caller as `GAPS:` lines.
Never edits `tasks.md`.
Without `--resume`, it always rebuilds the checklist of the task with every Case unchecked.
No progress is carried over.
For a Task ID input, the orchestrator then unchecks the task's Cases in `tasks.md`.
A `done` Target goes back to `in progress`.
`--resume` is the only way to continue an interrupted task: it uses the recorded checklist as is.
Steps live in the Role file `references/roles/checklist-builder.md`.

#### bdd-coder

**Purpose**: Strict BDD implementation — 1 message = 1 test, Red-Green-Refactor per assertion

Steps live in the Role file `references/roles/implementer.md`.

#### metrics-analyzer

**Purpose**: Measures CC, cognitive complexity, coupling, Halstead, and CRAP per function as JSON. Measurement only: no judgment, no Codex

**Entry points**: bdd-coder skill Phase 4, or `/bdd-coder:bdd-coder-review`. Never invoked directly by the user.
Definitions and thresholds: `assets/code-metrics.md`. Steps live in the Role file `references/roles/metrics-analyzer.md`.

#### code-reviewer

**Purpose**: Post-implementation review — judges the metrics + Codex second opinion

**Entry points**: bdd-coder skill Phase 4 (automatic), or `/bdd-coder:bdd-coder-review` (on demand).
Reviews the session's changes in aggregate. Never invoked directly by the user.
Steps live in the Role file `references/roles/code-reviewer.md`.

#### comment-refiner

**Purpose**: Comment cleanup by the comment guideline (C-1 to C-10). Never changes code.

**Entry point**: `/bdd-coder:comment-review`. Works in two modes, draft (findings and diff) and apply (after user approval).
Steps live in the Role file `references/roles/comment-refiner.md`. Never invoked directly by the user.

#### explore-agent

**Purpose**: Environment detection — detects language, test framework, and tool commands

Steps live in the Role file `references/roles/explorer.md` of the bdd-coder skill.

## Integration Points

### With Claude Code

**Skill Installation**:

```bash
# via gh skills
gh skills install aglabo/deckrd

# via claude plugin
claude plugin marketplace add aglabo/deckrd
claude plugin install deckrd@deckrd
claude plugin install bdd-coder@deckrd
```

**Command Invocation**:

```bash
/deckrd init        # deckrd skill
/bdd-coder:bdd-coder T01-01   # bdd-coder skill
/deckrd:deckrd-review req     # deckrd-review skill
```

### With MCP Servers

MCP servers available during Claude Code command execution:

- cocoindex-code: Semantic code search (used by bdd-coder)
- filesystem: File system access (used by deckrd and bdd-coder)

Independent Codex review is not an MCP server.
The deckrd-review skill and bdd-coder's code-reviewer call `codex exec` over Bash.

MCP server configuration per plugin:

| Plugin    | MCP config file         | Declared servers                       |
| --------- | ----------------------- | -------------------------------------- |
| deckrd    | skills/deckrd/.mcp.json | filesystem, cocoindex-code             |
| bdd-coder | (none)                  | uses the servers other plugins provide |

Servers declared by a plugin expose their tools under a scoped name.
The form is `mcp__plugin_<plugin>_<server>__<tool>`, not the bare `mcp__<server>__<tool>`.
See [MCP Servers Reference](../specs/mcp-servers.md) for the naming rules,
the deduplication caveat, and the Codex CLI options.

### With IDD Framework

**Complementary Workflows**:

- deckrd generates task list
- IDD creates issues from tasks
- bdd-coder implements tasks via BDD cycle
- IDD manages PR lifecycle

## Skill Development

### Creating a New Skill

#### Step 1: Directory Structure

```bash
mkdir -p skills/my-skill/.claude-plugin
mkdir -p skills/my-skill/agents
mkdir -p skills/my-skill/skills/my-skill/{scripts,references,assets}
```

#### Step 2: Configuration

Create `.claude-plugin/plugin.json`:

```json
{
  "name": "my-skill",
  "version": "0.1.0"
}
```

#### Step 3: Skill Entrypoint

Create `skills/my-skill/SKILL.md` with the skill's system prompt and tool access.

#### Step 4: Implement Commands

Create `skills/my-skill/skills/my-skill/scripts/command.sh`:

```bash
#!/usr/bin/env bash
# Your command implementation
```

#### Step 5: Register in Marketplace

Add to `.claude-plugin/marketplace.json`:

```json
{
  "name": "my-skill",
  "description": "My custom skill",
  "source": "./skills/my-skill"
}
```

### Skill Best Practices

#### 1. Self-Contained

- Include all dependencies
- Source shared libraries via bootstrap
- Clear documentation

#### 2. Consistent Structure

- Follow standard layout
- Use conventional naming
- Match existing patterns

#### 3. Error Handling

```bash
set -eo pipefail  # -u is intentionally not used (see #276)

# Validate inputs
if [[ -z "${MODULE:-}" ]]; then
  echo "Error: MODULE not specified" >&2
  exit 1
fi
```

#### 4. Logging

```bash
# Use stderr for diagnostics
log_info() {
  echo "[INFO] $*" >&2
}

log_error() {
  echo "[ERROR] $*" >&2
}
```

## Testing Skills

### Running Tests

Always use `pnpm run` scripts — never invoke runners directly:

```bash
pnpm run test:sh        # ShellSpec tests
pnpm run lint:markdown  # Markdown lint
dprint check            # Format check
```

### Test Structure

```text
skills/deckrd/skills/deckrd/scripts/libs/__tests__/
├── unit/                 # Unit tests per library
├── functional/           # Functional tests (real filesystem)
└── spec_helper.sh        # Shared test helpers
```

## Distribution

### Marketplace Distribution

Skills are distributed via the `deckrd` marketplace:

```bash
# Install all skills
gh skills install aglabo/deckrd

# Install individual skill
claude plugin install bdd-coder@deckrd
```

## Plugin Lifecycle

### Installation

1. User runs `gh skills install` or `claude plugin install`
2. Claude downloads skill
3. Claude validates structure
4. Claude registers commands
5. Commands available via `/`

### Version Management

Use `scripts/bump-version.sh` to update versions across all files:

```bash
bash scripts/bump-version.sh 0.5.0
```

## Security Considerations

### Input Validation

```bash
# Sanitize user input
sanitize_input() {
  local input=$1
  echo "$input" | tr -dc '[:alnum:] -_.'
}
```

### File Operations

```bash
# Use absolute paths via bootstrap
. "${DECKRD_ROOT}/scripts/libs/bootstrap.lib.sh"
bootstrap || exit 1
```

### Secret Handling

- Never hardcode secrets
- Use environment variables
- Check with betterleaks before commit

## Related Documentation

- [Architecture Overview](architecture.md) - System architecture
- [Development Workflow](./workflow.md) - Development process
- [Deckrd Commands](./deckrd-commands.md) - Command reference
- [Code Quality](../contributing/code-quality.md) - Quality standards
