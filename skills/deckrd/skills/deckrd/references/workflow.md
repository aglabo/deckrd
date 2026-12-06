---
title: Deckrd Workflow
description: Linear document derivation workflow from goals to executable tasks
---

## Deckrd Workflow

## Overview

```bash
Goals/Ideas → Requirements → Specifications → Implementation → Tasks
```

## Prerequisites

### init

Run once per project, not per feature.

- **Command:** `init <project> <project-type>`
- **Input:** Project name and type (e.g., `webapp`, `lib`, `cli`)
- **Output:** `.local/deckrd/.project.json` + `.local/deckrd/session.json` (no active module set)

---

## Workflow Steps

### 1. module

- **Command:** `module <namespace>/<module>`
- **Input:** e.g. `agt-kind/is-collection`
- **Output:** `<docs_dir>/<namespace>/<module>/` directories; session updated (active module set)
- **Next:** req

Variants:

- `module <ns>/<mod> --force` — Re-initialize existing module (files preserved)
- `module create <ns>/<mod>` — Alias of the default behavior (no `.project.json` is written)
- `module <ns>/<mod> --test-scope <SCOPE>` — Set the test scope (2-4 of `A-Z0-9`, e.g. `NOR`)

### 2. req (Requirements)

- **Input:** Goals, ideas, or problem description from the user (free-form)
- **Output:** `requirements/requirements.md`
- **Next:** spec (or dr to add Decision Records)

### dr (Decision Records) — Optional

- **Input:** Decision context from user
- **Output:** `decision-records.md` (append-only)
- **Precondition:** `current_step` MUST be `req`, `spec`, `impl` or `tasks`
- **Note:** Requires confirmation when `current_step === "tasks"`
- **Note:** DRs are non-normative records of architectural decisions

### 3. spec (Specifications)

Technically verifiable behavioral specifications.

- **Input:** `requirements/requirements.md`
- **Output:** `specifications/specifications.md`
- **Next:** impl

### 4. impl (Implementation)

Implementation plan: phase and commit decomposition.

- **Input:** `specifications/specifications.md`
- **Output:** `implementation/implementation.md`
- **Next:** tasks

### 5. tasks

Executable BDD-style tasks.

- **Input:** `implementation/implementation.md` + `specifications/specifications.md`
- **Output:** `tasks/tasks.md`.
  bdd-coder adds one task list per Target under `<temp_dir>/tasklist/<ns>/<module>/`.
  See [Detailed Task Lists](commands/tasks.md#detailed-task-lists).
- **Next:** (complete — implement with `/bdd-coder:bdd-coder`)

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
/deckrd init myapp webapp                 # once per project
/deckrd module agt-kind/is-collection     # creates docs/.deckrd/agt-kind/is-collection/
/deckrd req                               # user goals → requirements.md
/deckrd dr --add                          # optional, any step: appends to decision-records.md
# /deckrd dr --refine                     # optional: rewrite DRs for readability (decisions unchanged)
/deckrd spec                              # requirements.md → specifications.md
/deckrd impl                              # specifications.md → implementation.md
/deckrd tasks                             # implementation.md → tasks.md
```

### Scenario Examples

Each command is run as `/deckrd <command>`.

| Request                                                | Commands                                                                                                 |
| ------------------------------------------------------ | -------------------------------------------------------------------------------------------------------- |
| "I want to add a retry mechanism to the HTTP client."  | `init my-project <project-type>` → `module my-project/http-retry` → `req` → `spec` → `impl` → `tasks`    |
| "This module has no documentation."                    | `rev --to tasks --path <path>` → `rev --to impl` → `rev --to spec` → `rev --to req`                      |
| "The config parser drops trailing whitespace. Fix it." | `init my-project <project-type>` → `module my-project/config-parser` → `req` → `spec` → `impl` → `tasks` |

---

## Alternative Workflow Paths

### Reverse Engineering Path (existing code → documentation)

Use when code or a PoC exists without documentation.
Order: code → tasks → impl → spec → req. The code is the truth at every step.

```bash
/deckrd init my-project lib

/deckrd rev --to tasks --path <path>   # code → tasks.md (infers the module)
/deckrd rev --to impl   # tasks.md → implementation.md
/deckrd rev --to spec   # implementation.md → specifications.md
/deckrd rev --to req    # specifications.md → requirements.md
```

Each step needs the previous step's document. You MAY stop at any step.

## Workflow Selection Guide

| Situation                                    | Recommended Path                                                   |
| -------------------------------------------- | ------------------------------------------------------------------ |
| New feature from scratch                     | Standard flow                                                      |
| Existing code, no documentation              | `rev` path                                                         |
| PoC completed, need production documentation | `rev --to tasks` → `impl` → `spec` → `req`, then standard commands |
| Complex change, new external interfaces      | Standard flow                                                      |
