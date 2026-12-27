---
name: deckrd
description: your goal to tasks framework
meta:
  author: atsushifx
---

<!-- markdownlint-disable line-length -->

# deckrd

A Claude Code plugin that derives documents from goals to executable tasks.

## What is deckrd?

A **goals-to-tasks framework**.
You discuss with Claude to derive requirements, specifications, and tasks.
Each stage records why decisions are made.

## What deckrd does NOT do

- Manage source code repositories
- Execute or modify code automatically
- Replace developer judgment

## Key Features

- Stepwise: Goals → Requirements → Specifications → Implementation → Tasks
- Each stage derives a document that keeps context and intent
- AI guidance at each step
- Automatic session tracking
- Works for any work: features, refactoring, fixes. Also design and documentation

## Implementation (in deckrd)

"Implementation" does not mean writing production code.
It means deriving decisions, constraints, and structural outlines that make coding unambiguous.

## The Output: tasks.md

The final output is **tasks.md**, your **direct starting point for coding**. It holds:

- Concrete, prioritized tasks from the implementation plan
- Acceptance criteria for each task
- Technical decisions and patterns from earlier phases

## Getting Started

### Requirements on Windows

Windows users need WSL with `bash`, `git`, `rg`, and `jq`.
Shell tests and the bdd-coder test check scripts run in WSL.
They do not fall back to Git Bash.

### Commands That May Stall

Agents run them through `scripts/run-watched.sh`.
It stops a command at a time limit (default 600 seconds).
The test check scripts of bdd-coder print `[progress]` lines during a long scan.
See [run-watched.md](skills/deckrd/references/run-watched.md).

### Installation

Enable the plugin from the Claude Code Marketplace:

```bash
Claude Code → Settings → Plugins → Enable deckrd
```

## First Use

```bash
/deckrd init <project> <project-type>
/deckrd module <namespace>/<module>   # or: /deckrd module <module>
```

Then follow the workflow:

```text
init → module → req → [dr] → spec → impl → tasks
```

Each step derives from the previous one.
`dr` (Decision Records) is optional, at any point after `req`.

## Commands

| Command                 | Description                               |
| ----------------------- | ----------------------------------------- |
| `init <project> <type>` | Initialize project (run once)             |
| `module <ns>/<mod>`     | Create module and set as active           |
| `module <mod>`          | Same; namespace defaults to the project   |
| `req`                   | Derive requirements document              |
| `dr`                    | Add decision record (optional)            |
| `spec`                  | Derive specifications from requirements   |
| `impl`                  | Derive implementation plan from specs     |
| `tasks`                 | Generate executable tasks from impl plan  |
| `status`                | Show current workflow progress            |
| `update [--update]`     | Detect / refresh outdated deployed assets |
| `review <doc>`          | Review document quality                   |
| `rev`                   | Reverse-engineer existing code into docs  |

## Where documents are stored

- Session state: `.local/deckrd/session.json`
- Generated documents: `docs/.deckrd/<namespace>/<module>/`
  - `requirements/` — requirement documents
  - `specifications/` — specification documents
  - `implementation/` — implementation plan
  - `tasks/` — executable task documents
  - `workspaces/` — notes and drafts to keep.
    Regeneratable files (e.g. checklists) go to `.local/deckrd/temp/`.

## Integration with bdd-coder

The optional **bdd-coder** plugin implements each task in `tasks.md` with strict BDD (Red-Green-Refactor):

```bash
/bdd-coder:bdd-coder T01-02    # Implement task T01-02
```

See the [bdd-coder plugin](../bdd-coder/skills/bdd-coder/README.md).

## License

The MIT License
Copyright (C) 2025- aglabo
