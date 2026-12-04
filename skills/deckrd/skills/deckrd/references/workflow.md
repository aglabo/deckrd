---
title: Deckrd Workflow
description: Linear document derivation workflow from goals to executable tasks
---

## Deckrd Workflow

## Overview

Deckrd follows a linear document derivation workflow:

```bash
Goals/Ideas → Requirements → Specifications → Implementation → Tasks
```

## Prerequisites

### init

Bootstrap the project once per repository. Writes project configuration and creates an empty session file.

- **Command:** `init <project> <project-type>`
- **Input:** Project name and project type (e.g., `webapp`, `lib`, `cli`)
- **Output:** `.local/deckrd/.project.json` + `.local/deckrd/session.json` (no active module set)
- **Note:** Run once per project — not part of the per-feature workflow

---

## Workflow Steps

### 1. module

Create module directory structure and set the active module.

- **Command:** `module <namespace>/<module>`
- **Input:** Namespace and module name (e.g., `agt-kind/is-collection`)
- **Output:** `<docs_dir>/<namespace>/<module>/` directory structure; session updated (active module set)
- **Next:** req

Variants:

- `module <ns>/<mod> --force` — Re-initialize existing module (files preserved)
- `module create <ns>/<mod>` — Alias of the default behavior (no `.project.json` is written)
- `module <ns>/<mod> --test-scope <SCOPE>` — Set the test scope (2-4 of `A-Z0-9`, e.g. `NOR`)

### 2. req (Requirements)

Derive clear requirements from initial goals.

- **Input:** User's goals, ideas, or problem description (free-form)
- **Output:** `requirements/requirements.md`
- **Source:** User input
- **Next:** spec (or dr to add Decision Records)

### dr (Decision Records) — Optional

Append Decision Records at any step.

- **Input:** Decision context from user
- **Output:** `decision-records.md` (append-only)
- **Precondition:** `current_step` must be one of: `req`, `spec`, `impl`, `tasks`
- **Note:** Requires confirmation when `current_step === "tasks"`
- **Note:** DRs are non-normative records of architectural decisions

### 3. spec (Specifications)

Derive technically verifiable behavioral specifications from requirements.

- **Input:** `requirements/requirements.md`
- **Output:** `specifications/specifications.md`
- **Next:** impl

### 4. impl (Implementation)

Derive an implementation plan (phase and commit decomposition) from specifications.

- **Input:** `specifications/specifications.md`
- **Output:** `implementation/implementation.md`
- **Next:** tasks

### 5. tasks

Derive executable BDD-style implementation tasks.

- **Input:** `implementation/implementation.md` + `specifications/specifications.md`
- **Output:** `tasks/tasks.md`.
  The bdd-coder plugin adds one task list per Target.
  They go under `<temp_dir>/tasklist/<ns>/<module>/`.
  See [Detailed Task Lists](commands/tasks.md#detailed-task-lists).
- **Next:** (complete — use `/bdd-coder:bdd-coder` to implement)

## Directory Structure

```bash
.local/deckrd/
├── .project.json                     # Project configuration
└── session.json                     # Session state

docs/.deckrd/
└── <namespace>/
    └── <module>/
        ├── requirements/
        │   └── requirements.md
        ├── decision-records.md      # Optional: DR records (append-only)
        ├── specifications/
        │   └── specifications.md
        ├── implementation/
        │   └── implementation.md
        ├── tasks/
        │   └── tasks.md
        └── workspaces/           # Notes to keep for this module (checklists go to .local/deckrd/temp/)
```

## Usage Example

```bash
# Bootstrap project (once per project)
/deckrd init myapp webapp

# Create module and set as active
/deckrd module agt-kind/is-collection
# → Creates docs/.deckrd/agt-kind/is-collection/ directory structure

# User provides goals, then derive requirements
/deckrd req
# → Creates requirements/requirements.md

# (Optional) Add Decision Records during any step
/deckrd dr --add
# → Appends to decision-records.md
# (Optional) Rewrite existing DRs for readability (decisions unchanged)
# /deckrd dr --refine

# Derive specifications from requirements
/deckrd spec
# → Reads requirements.md, creates specifications.md

# Derive implementation plan
/deckrd impl
# → Reads specifications.md, creates implementation.md

# Derive executable tasks
/deckrd tasks
# → Reads implementation.md, creates tasks.md
```

### Scenario Examples

**New feature from goals:**

> "I want to add a retry mechanism to the HTTP client."
> → `/deckrd init my-project <project-type>` → `/deckrd module my-project/http-retry` → `req` → `spec` → `impl` → `tasks`

**Existing code, no docs:**

> "This module has no documentation. Reverse-engineer it."
> → `/deckrd rev --to impl` → `rev --to spec` → `rev --to req`

**Small bug fix:**

> "The config parser drops trailing whitespace. Fix it."
> → `/deckrd module my-project/config-parser` → `req` → `spec` → `impl` → `tasks`

---

## Alternative Workflow Paths

### Reverse Engineering Path (existing code → documentation)

Use when: existing code or PoC exists and documentation is missing.
The order is the opposite of the standard flow: code → impl → spec → req.

```bash
# Bootstrap project and create module
/deckrd init my-project lib
/deckrd module my-project/legacy-module

# Reverse-engineer step by step
/deckrd rev --to impl   # code → implementation.md (narrow with --path <path>)
/deckrd rev --to spec   # implementation.md → specifications.md
/deckrd rev --to req    # specifications.md → requirements.md
```

Each step needs the document of the previous step. You can stop at any step.
After `impl` exists, the standard `tasks` command can run as well.

## Workflow Selection Guide

| Situation                                    | Recommended Path                                         |
| -------------------------------------------- | -------------------------------------------------------- |
| New feature from scratch                     | Standard flow                                            |
| Existing code, no documentation              | `rev` path                                               |
| PoC completed, need production documentation | `rev --to impl` → `spec` → `req`, then standard commands |
| Complex change, new external interfaces      | Standard flow                                            |
