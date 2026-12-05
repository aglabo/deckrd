---
title: "Development Workflow Guide"
description: "Document-driven and issue-driven development workflow for deckrd project"
category: "developer-guides"
tags: ["workflow", "deckrd", "idd-framework", "development"]
created: "2026-01-14"
version: "0.5.0"
authors:
  - atsushifx <https://github.com/atsushifx>
changes:
  - 0.0.4   2026-01-14  Initial version
  - 0.1.0   2026-03-21  Fix session path and schema, fix IDD/deckrd workflow order, add lang/ai_model fields to session schema
  - 0.4.0   2026-06-19  Rename deckrd-coder to bdd-coder, update command references
  - 0.4.1   2026-11-10  Align session schema, init/module steps and output paths with the implementation; gitleaks to betterleaks
  - 0.4.2   2026-12-04  Correct the --tasklist route; add N- ID forms, the gap route and the ID reservation directory
  - 0.5.0   2026-12-05  Stop natural-language input after its task list; add the N- ID runs
copyright:
  - Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
  - This software is released under the MIT License.
  - https://opensource.org/licenses/MIT
status: "published"
---

<!-- textlint-disable ja-technical-writing/sentence-length,
  no-duplicate-heading -->

## Development Workflow Guide

## Overview

The deckrd project uses a two-layer development workflow:

1. deckrd workflow - Planning and documentation (Goals → Tasks)
2. IDD Framework workflow - Execution and GitHub integration (Issues → PRs → Commits)

## deckrd Workflow: Planning and Documentation

### Purpose

Transform initial goals and ideas into structured specifications and executable tasks through systematic documentation.

### Workflow Stages

Goals/Ideas → Requirements → Specifications → Implementation → Tasks

### Commands Reference

See [Deckrd Commands Reference](./deckrd-commands.md) for detailed command documentation.

#### 1. Initialize New Feature

```bash
# Initialize the project (writes programming language, document language and AI model)
/deckrd init <project> <type>

# Register a module and make it the active one
/deckrd module <namespace>/<module>

# Session file: .local/deckrd/session.json
# init writes: active (null), prog, ai_model (lang only when --lang is given)
# module writes: modules[<path>] and sets active
```

#### 2. Define Requirements

```bash
# Create requirements document
/deckrd req

# Output: docs/.deckrd/{namespace}/{module}/requirements/requirements.md
# Contains: goals, user stories, constraints
```

#### 3. Write Specifications

```bash
# Create detailed specifications
/deckrd spec

# Output: docs/.deckrd/{namespace}/{module}/specifications/specifications.md
# Contains: technical details, API contracts, data models
```

#### 4. Plan Implementation

```bash
# Generate implementation guide
/deckrd impl

# Output: docs/.deckrd/{namespace}/{module}/implementation/implementation.md
# Contains: step-by-step implementation plan
```

#### 5. Generate Tasks

```bash
# Break down into executable tasks
/deckrd tasks

# Output: docs/.deckrd/{namespace}/{module}/tasks/tasks.md
# Contains: actionable task list, acceptance criteria
```

If the bdd-coder plugin is installed, the command also creates a detailed task list for each Target (`T-XX`)
after the Verification Gate passes. It creates no checklist.
If the plugin is not installed, the command shows a notice that no detailed task list was generated, and why,
and still finishes successfully.

#### 6. Check Status

```bash
# View current progress
/deckrd status

# Shows: active module, completed phases, next steps
```

### Session Management

**Session file**: `.local/deckrd/session.json`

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

## BDD Implementation Workflow (bdd-coder)

### Purpose

Implement tasks from `tasks.md` using a strict Red-Green-Refactor BDD cycle.

### Commands Reference

```bash
# Implement a single task
/bdd-coder:bdd-coder T01-01

# Break a request down into a task list with N- IDs, without changing code
/bdd-coder:bdd-coder "implement config file parser"

# Implement from that list: a Scenario, a range, every pending one, or one picked from a Target
/bdd-coder:bdd-coder N-007-02
/bdd-coder:bdd-coder N-007-01..03
/bdd-coder:bdd-coder 'N-007-*'
/bdd-coder:bdd-coder N-007
```

A natural-language input only builds the task list, prints it, and stops:

```text
bdd-coder (orchestrator) -> tasklist-builder (decompose) -> id-manager -> tasklist-builder
```

An `N-` ID reads that list, so it starts at checklist-builder.
It runs nothing when a dependency of a selected Scenario is not done,
unless that dependency is selected and runs earlier in the same run.

A Task ID input passes through these in order:

```text
bdd-coder (orchestrator) -> id-manager -> tasklist-builder -> checklist-builder -> bdd-coder agent
```

- bdd-coder (orchestrator): asks the user the questions that tasklist-builder returns.
  It selects one task-list item and passes only that item on.
- id-manager: resolves a Task ID against `tasks.md`, or reserves and assigns `N-` IDs to natural-language tasks.
- tasklist-builder: splits a natural-language request into Targets and Scenarios.
  It lists the tasks as a task list, and decides the `<scope>` and checklist path of each item.
- checklist-builder: creates and reviews the checklist of one item.
- bdd-coder agent: runs RED → GREEN → REFACTOR per test assertion.

After the agent finishes, the orchestrator runs the quality gates (test / lint / type-check) and a code review.

Only two inputs skip all of id-manager, tasklist-builder, and checklist-builder:
`--checklist <path>`, and `--resume` with a recorded checklist.
`--tasklist <path>` does not skip all three: a `source: natural-language` task list skips both id-manager and tasklist-builder,
and the orchestrator reads the task list itself.

### Task IDs

- `T-` IDs are the IDs of tasks in `tasks.md`.
- `N-` IDs identify natural-language tasks, and are not written in `tasks.md`.
  `N-NNN` is a Target, and `N-NNN-01` is a Scenario.
  Numbers over 999 take more digits (for example, `N-1000`).

When checklist-builder reports gaps for a Task ID input, id-manager adds them to `tasks.md` as new `T-` tasks (`add-gaps`).

### Workflow Stages

tasks.md or natural language → task list → checklist →
RED (failing test) → GREEN (minimal impl) → REFACTOR (clean up) → Quality Gates → Code Review

**Important**: One task per delegation. A range (`T01-01..03`) or `T01-*` runs its tasks one by one,
with a separate delegation for each.

## IDD Framework Workflow: Execution and GitHub Integration

### Purpose

Execute planned tasks with GitHub integration for issues, branches, commits, and pull requests.

### Commands Reference

See [IDD Framework Commands Reference](./idd-commands.md) for detailed command documentation.

### Workflow Stages

Issue Creation → Branch → Implementation → Commit → PR

#### 1. Create Issue

```bash
# Create new GitHub issue
/idd/issue:new

# Interactive prompts for:
# - Issue type (feature/bug/docs/etc.)
# - Title and description
# - Labels and milestones
```

#### 2. Load Existing Issue

```bash
# Load issue from GitHub
/idd/issue:load

# Downloads issue to: temp/idd/issues/{number}-{slug}.md
# Converts to working format
```

#### 3. Create Branch

```bash
# Auto-create branch from issue
git checkout -b {type}-{number}/{scope}/{slug}

# Example: feat-42/auth/add-oauth
```

#### 4. Implement Changes

Follow the implementation plan from deckrd specifications, using bdd-coder for each task.
Create one Issue per feature. Cut one task branch per Target (T-XX) from the integration branch,
and reuse the integration branch's Issue number in the task branch name:

```bash
git checkout -b feat-42/auth/t-01 feat-42/auth/impl
/bdd-coder:bdd-coder T-01
# commit, merge into feat-42/auth/impl, delete the task branch
# ... (repeat for each Target)
```

When all Targets are done, squash merge the integration branch into `main`.

#### 5. Commit Changes

```bash
# Generate conventional commit message
/idd-commit-message

# Analyzes staged changes
# Suggests: type(scope): description

# Commit with generated message
git add <files>
git commit -m "{generated-message}"
```

#### 6. Create Pull Request

```bash
# Generate PR description
/idd-pr

# Analyzes commits and changes
# Generates: Summary, Test Plan, Links

# Create PR via gh cli
gh pr create --title "{title}" --body "{generated-body}"
```

## Combined Workflow Example

### Scenario: Adding New Feature

#### Planning Phase (deckrd)

```bash
# 1. Initialize
/deckrd init deckrd-demo lib
/deckrd module deckrd/status-command

# 2. Define requirements
/deckrd req
# → Creates: docs/.deckrd/deckrd/status-command/requirements/requirements.md

# 3. (Optional) Codex second opinion
/deckrd:deckrd-review req --focus risk

# 4. Write specifications
/deckrd spec
# → Creates: docs/.deckrd/deckrd/status-command/specifications/specifications.md

# 5. Plan implementation
/deckrd impl
# → Creates: docs/.deckrd/deckrd/status-command/implementation/implementation.md

# 6. Generate tasks
/deckrd tasks
# → Creates: docs/.deckrd/deckrd/status-command/tasks/tasks.md
```

#### Execution Phase (IDD Framework + bdd-coder)

```bash
# 1. Create issue
/idd/issue:new
# → Type: feature
# → Title: "Add /deckrd status command"
# → Creates: GitHub issue #42

# 2. Create branch
git checkout -b feat-42/deckrd/add-status-command

# 3. Implement (following tasks.md, one task at a time)
/bdd-coder:bdd-coder T01-01
/bdd-coder:bdd-coder T01-02

# 4. Commit
git add <files>
/idd-commit-message
# → Suggests: "feat(deckrd): add status command support"
git commit -m "feat(deckrd): add status command support

Implements /deckrd status to show current module progress.

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>"

# 5. Push and create PR
git push origin feat-42/deckrd/add-status-command
/idd-pr
# → Generates PR description
gh pr create --title "feat: Add /deckrd status command" --body "{generated}"
```

## Workflow Tips

### When to Use deckrd Workflow

- New feature planning
- Complex refactoring
- Architecture changes
- Multi-step implementations

### When to Use IDD Framework

- Bug fixes (quick issue → fix → PR)
- Documentation updates
- Simple enhancements
- Routine maintenance

### When to Use bdd-coder

- Implementing tasks from tasks.md
- Any coding task that benefits from strict BDD
- When quality gates and test coverage are required

### Combining All Three

For complex features:

1. Use deckrd for planning and documentation
2. Use IDD for GitHub integration (issue → branch → PR)
3. Use bdd-coder for implementation (strict Red-Green-Refactor)

## Working Directory Structure

### deckrd Documents

```text
.local/deckrd/
└── session.json               # Active session state

docs/.deckrd/
└── {namespace}/{module}/
    ├── requirements/requirements.md       # Requirements document
    ├── decision-records.md                # Decision records
    ├── specifications/specifications.md   # Technical specifications
    ├── implementation/implementation.md   # Implementation guide
    ├── tasks/tasks.md                     # Actionable tasks
    └── workspaces/                        # Module working files
```

### IDD Framework Files

```text
temp/idd/
├── issues/
│   └── {number}-{slug}.md     # Issue working copy
└── pr/
    └── {number}-pr.md         # PR draft
```

### bdd-coder Working Files

```text
<temp_dir>/tasklist/                           # Task lists (*.tasklist.md)
<temp_dir>/checklist/<scope>/<ID>.checklist.md # One checklist per task
```

`<temp_dir>` defaults to `.local/deckrd/temp`. The `DECKRD_LOCAL_TEMP` environment variable overrides it.

Reserved `N-` IDs are kept as directories, so that they are never reused:

```text
<local_dir>/id-reservations/N-NNN              # One directory per reserved ID
```

`<local_dir>` defaults to `.local/deckrd`. The `DECKRD_LOCAL_DATA` environment variable overrides it.

Progress is recorded in the `## Progress` section of each checklist.
There is no separate progress file.
The same section lists the files changed for the checklist, which scopes the code review across runs.
A checklist is finished only after the write-back sets `write_back: done` in its frontmatter.

The `bdd_coder` entry of `.local/deckrd/session.json` records the work in progress,
including the task list and checklist in use. `--resume` continues from it.

A run without `--resume` always rebuilds the checklist of the task with every Case unchecked,
so every Case is implemented again and the progress of an interrupted run is discarded.
Use `--resume` to continue an interrupted task: it uses the recorded checklist as is.

Old-format working files are not supported.

## Quality Assurance

### Before Committing

```bash
# Format code
dprint fmt

# Lint markdown
pnpm run lint:markdown

# Check text quality
pnpm run lint:text

# Run tests
pnpm run test:sh
```

### Pre-commit Hooks (Automatic)

- betterleaks - Secret detection
- secretlint - Sensitive data patterns
- commitlint - Commit message validation

### Pre-PR Checklist

- [ ] All deckrd documents created (if applicable)
- [ ] All tasks from tasks.md completed
- [ ] Tests written and passing (via bdd-coder quality gates)
- [ ] Documentation updated
- [ ] Code formatted and linted
- [ ] Commits follow Conventional Commits
- [ ] PR description includes test plan

## Common Patterns

### Feature Development

1. Plan with deckrd (init → req → [dr] → spec → impl → tasks)
2. Create issue with IDD (/idd/issue:new)
3. Implement with bdd-coder (/bdd-coder:bdd-coder per task)
4. Commit with /idd-commit-message
5. Create PR with /idd-pr

### Bug Fix

1. Create issue with IDD (/idd/issue:new, type: fix)
2. Investigate and fix (use bdd-coder if applicable)
3. Commit with /idd-commit-message
4. Create PR with /idd-pr

### Documentation Update

1. Create issue with IDD (/idd/issue:new, type: docs)
2. Update documentation
3. Verify with pnpm run lint:markdown / lint:text
4. Commit with /idd-commit-message
5. Create PR with /idd-pr

## Release

`gh skill install aglabo/deckrd` installs from the tag of the **latest GitHub Release**.
A pushed tag alone is not enough. Create a GitHub Release for every version:

```bash
gh release create vX.Y.Z --title "deckrd vX.Y.Z" --notes-file release-note.md
```

Before releasing, run `pnpm run check:skills` to check the skills against the Agent Skills spec.
The script limits the check to `skills/`; a check from the repository root also scans the dependencies of `aglabo.github.io`.
Do not use symbolic links inside `skills/deckrd/skills/deckrd/` or `skills/bdd-coder/skills/`;
`gh skill` and `npx skills` do not copy them reliably.

## Troubleshooting

### deckrd session lost

```bash
# Check session file
cat .local/deckrd/session.json

# Reinitialize if needed, then register the module again
/deckrd init <project> <type>
/deckrd module <namespace>/<module>
```

### IDD files not found

```bash
# Verify temp/idd/ directory exists
ls temp/idd/

# Reload issue if needed
/idd/issue:load
```

### Commit message rejected

```bash
# Follow Conventional Commits format
# type(scope): description

# Valid types:
# feat, fix, docs, style, refactor, test, chore, ci, perf, build, release
```

## Additional Resources

- [Deckrd Commands Reference](./deckrd-commands.md)
- [IDD Framework Commands Reference](./idd-commands.md)
- [Code Quality Standards](../contributing/code-quality.md)
- [Architecture Overview](./architecture.md)
