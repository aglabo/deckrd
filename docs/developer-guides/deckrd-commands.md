---
title: "Deckrd Commands Reference"
description: "Complete reference for deckrd document-driven workflow commands"
category: "developer-guides"
tags: ["deckrd", "commands", "reference", "cli"]
created: "2026-01-14"
version: "0.4.1"
authors:
  - atsushifx <https://github.com/atsushifx>
changes:
  - 0.0.4   2026-01-14  Initial version
  - 0.1.0   2026-03-21  Fix session path and schema, add command list, add lang/ai_model fields to session schema
  - 0.4.0   2026-06-19  Rename deckrd-coder to bdd-coder, add deckrd-review command, update paths to skills/
  - 0.4.1   2026-12-04  Add --force to tasks
copyright:
  - Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
  - This software is released under the MIT License.
  - https://opensource.org/licenses/MIT
status: "published"
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

## Deckrd Commands Reference

## Overview

Deckrd provides a document-driven workflow that transforms goals and ideas into executable development tasks through systematic documentation at each stage.

**Core Workflow**: Goals/Ideas → Requirements → Specifications → Implementation → Tasks

## Skill Location

**Main Skill**: `skills/deckrd/`

**Command Implementation**:

- Commands: `skills/deckrd/skills/deckrd/references/commands/`
- Scripts: `skills/deckrd/skills/deckrd/scripts/`
- Templates: `skills/deckrd/skills/deckrd/assets/templates/`
- Prompts: `skills/deckrd/skills/deckrd/assets/prompts/`

## Session Management

**Session File**: `.local/deckrd/session.json`

The session file tracks:

- Active module
- Completion status per step
- Document paths
- Multiple concurrent modules

**Project root**: `PROJECT_ROOT` when set, otherwise the git top-level directory, otherwise the
current directory. Outside git there is no upward search, so run deckrd from the project root:
from a subdirectory, `update` reports "session not found" and `init` creates a second project
tree there

## Commands

### /deckrd init

**Usage**: `/deckrd init <project> <project-type> [--prog <lang>] [--lang <lang>] [--ai-model <model>] [--force]`

**Languages**: `--prog` (alias `--language`) is the programming language and goes to `prog`.
`--lang` is the document language; it is saved to `session.json` as `lang` only when given.
Every document command passes `--lang`, else session `lang`, else `system`, to the AI

**Purpose**: Bootstrap the project. Writes `.local/deckrd/.project.json`, initializes the session,
and deploys bundled rules and templates

**Re-running**: Missing assets are copied; deployed assets that already exist are kept (use
`/deckrd update --update` to refresh outdated ones). With `--force`, every deployed asset is
overwritten with the bundled version, `.gitignore` files and user edits included; an existing
`session.json` is still kept. In every mode, `--force` included, a destination that resolves into
the bundled asset source tree (for example through a symbolic link) or that is an existing
directory is skipped silently
([init.md](../../skills/deckrd/skills/deckrd/references/commands/init.md)).
`.local/deckrd/.project.json` is rewritten on every run: `project`, `project_type`, `prog`,
and `ai_model` take the new values; only `created_at` is kept

**Example**:

```bash
/deckrd init my-project shell
```

### /deckrd module

**Usage**: `/deckrd module <namespace>/<module> [--force] [--test-scope <SCOPE>]` or `/deckrd module <module> [--force] [--test-scope <SCOPE>]`

`--test-scope <SCOPE>` sets the module's test scope (2-4 uppercase letters or digits, e.g. `NOR`).
It is written to `module.md` and to `modules.<id>.test_scope` in the session.
When omitted, the value in an existing `module.md` is kept, or one is derived from the module name.

**Purpose**: Create a module directory and set it as the active module.
If the module directory already exists (and `--force` is not given), only the active module is switched:
progress and `test_scope` in the session are kept, and `--test-scope` cannot be given.
`--force` re-initializes the module and resets its session progress.

**Prerequisites**: Project must be initialized with `/deckrd init`

**Namespace resolution** (`<module>` form): the `project` field of `.local/deckrd/.project.json`,
falling back to the git repository root directory name

**Output**: Creates `docs/.deckrd/<namespace>/<module>/` directory structure

**Example**:

```bash
/deckrd module my-project/authentication
/deckrd module authentication   # same, when project = my-project
```

Creates:

```bash
docs/.deckrd/my-project/authentication/
├── requirements/
├── specifications/
├── implementation/
├── tasks/
└── workspaces/
    └── module/
        └── module.md
```

### /deckrd req

**Usage**: `/deckrd req`

**Purpose**: Derive requirements from goals and ideas

**Prerequisites**: Module must be created with `/deckrd module`

**Output**: `requirements/requirements.md`

**Workflow Step**: 2 of 6

### /deckrd dr

**Usage**: `/deckrd dr --add`, `/deckrd dr --refine [DR-ID ...]`

**Purpose**:

- `--add`: Add one decision record. The dr-writer agent drafts it by following the DR authoring guideline (`references/guidelines/decision-record-authoring.md`), and appends it after the user approves the draft
- `--refine`: Rewrite existing decision records for readability. The dr-refiner agent reviews them against the guideline and rewrites the wording only (guideline section 7). Decisions, Phase, Status, and Supersedes never change. One PATCH bump per run after the user approves the diff

**Prerequisites**: `--add`: active module in the req, spec, impl, or tasks step (tasks asks for confirmation). `--refine`: active module with an existing `decision-records.md` (any step)

**Output**: `decision-records.md`

**Workflow Step**: 2a (optional)

**Note**: Decision records capture architectural decisions and their rationale.

### /deckrd spec

**Usage**: `/deckrd spec`

**Purpose**: Derive specifications from requirements

**Prerequisites**: Requirements must be completed

**Output**: `specifications/specifications.md`

**Workflow Step**: 3 of 6

### /deckrd impl

**Usage**: `/deckrd impl`

**Purpose**: Derive implementation plan from specifications

**Prerequisites**: Specifications must be completed

**Output**: `implementation/implementation.md`

**Workflow Step**: 4 of 6

**Note**: Implementation layer records decision criteria, not actual code.

### /deckrd tasks

**Usage**: `/deckrd tasks [--force]`

**Regeneration**: `--force` is required when `tasks.md` exists.
It overwrites the whole file and deletes the `T-` task lists and checklists of the active module.

**Purpose**: Derive executable tasks from implementation

**Prerequisites**: Implementation must be completed

**Output**: `tasks/tasks.md` (actionable blueprint)

**Workflow Step**: 5 of 6

**Note**: This is the final planning step. tasks.md serves as your direct starting point for coding with bdd-coder.

### /deckrd status

**Usage**: `/deckrd status`

**Purpose**: Check current workflow progress

**Output**: Shows completion status for all workflow steps

**Example Output**:

```bash
DECKRD Status
=============

Active Module: my-project/authentication
Current Step:  tasks
Completed:     module, req, spec, impl

Module Path:   docs/.deckrd/my-project/authentication

Configuration:
  Language:    typescript
  AI Model:    sonnet

Session Info:
  Created:     2025-01-15T10:00:00Z
  Updated:     2025-01-15T14:30:00Z

Workflow Progress:
  [✓] module
  [✓] req
  [✓] spec
  [✓] impl
  [ ] tasks
```

### /deckrd review

**Usage**: `/deckrd review <phase>`

**Purpose**: Review and improve a document at any workflow phase

**Example**:

```bash
/deckrd review req
/deckrd review spec
```

### /deckrd rev

**Usage**: `/deckrd rev --to tasks --path <path>...` or `/deckrd rev --to impl|spec|req`

**Purpose**: Reverse-engineer existing code into deckrd documents for the active module

**Prerequisites**: `init` completed. `--to impl|spec|req` also needs an `active` module (`/deckrd module`); `rev` stops if there is none. `--to tasks` needs no module first. `--to` is required. The chain is code → tasks → impl → spec → req; each step needs the previous step's document and checks it against the code, which is the truth. `--to tasks` requires `--path`: it analyzes the code under it and infers the module (`<namespace>/<module>`) to write to, after the user confirms.

**Output**: the standard document for `--to`, built from its standard template with `Source: path:line` evidence and `[INFERRED]` labels. `rev` fails before generating when the target document already exists, including split files.

### /deckrd update

**Usage**: `/deckrd update [--update]`

**Purpose**: Detect assets (rules, rule index, templates) that are missing from the project or
older than and different from the plugin's bundled source. With `--update`, copy them and report
each updated file. Without `--update`, no file is modified

**Notes**:

- A missing file is listed and copied with `--update`. A deployed file newer than its source is
  treated as user-edited and is never overwritten
- `.local/deckrd/.gitignore` is not overwritten. When it lacks the workspaces rule
  (`!/workspaces/`), `update` reports `[local-deckrd] .gitignore (workspaces rule)` and
  `--update` appends the rule block, keeping existing lines

Details: [update.md](../../skills/deckrd/skills/deckrd/references/commands/update.md)

## Workflow Details

### Complete Workflow

```bash
0. /deckrd init <project> <project-type>
   → Creates .local/deckrd/.project.json and session

1. /deckrd module <namespace>/<module>
   → Creates docs/.deckrd/<namespace>/<module>/

2. /deckrd req
   → Generates requirements/requirements.md

2a. /deckrd dr --add (optional)
   → Creates decision-records.md

3. /deckrd spec
   → Generates specifications/specifications.md

4. /deckrd impl
   → Generates implementation/implementation.md

5. /deckrd tasks
   → Generates tasks/tasks.md (actionable blueprint)

6. /deckrd status
   → Shows current workflow state
```

### Step Progression

- Linear: Steps must be completed in order
- State-driven: Session tracks completion status
- Document-centered: Each step produces a derived document
- Incremental: Build understanding through iterations

## Document Types

### Requirements (Step 2)

- User-facing goals and constraints
- What needs to be achieved
- Stakeholder needs

### Decision Records (Step 2a)

- Architecture decisions with rationale
- Why specific choices were made
- Alternative options considered

### Specifications (Step 3)

- Technical constraints, rules, and examples
- How requirements will be satisfied
- Detailed technical specifications

### Implementation (Step 4)

- Decision criteria and structural guidelines
- Implementation strategies and rationale
- Not actual code, but decision-making guidance

### Tasks (Step 5)

- BDD-style executable tasks
- Actionable blueprint for coding
- Concrete tasks with acceptance criteria
- Ready-to-code format for bdd-coder

## Related Skills

### bdd-coder (`/bdd-coder:bdd-coder`)

- Purpose: BDD implementation skill
- Features: Strict Red-Green-Refactor cycle, 1 message = 1 test
- Integration: Takes tasks.md as input, implements via BDD cycle

### deckrd-review (`/deckrd:deckrd-review`)

- Purpose: Independent critical review via codex
- Features: Adversarial review with `--focus` option (`completeness` / `risk` / `consistency` / `feasibility`)
- When to use: After `/deckrd review`, before phase transitions, when design decisions are unclear

```bash
# Review requirements with risk focus
/deckrd:deckrd-review req --focus risk

# Review spec for completeness
/deckrd:deckrd-review spec --focus completeness
```

## Best Practices

1. Follow the workflow order: Don't skip steps
2. Use /deckrd status frequently: Track your progress
3. Iterate as needed: Revisit earlier steps if requirements change
4. Keep documents focused: Each document has a specific purpose
5. Use decision records: Capture important architectural decisions
6. Run deckrd-review: Get codex second opinion before phase transitions

## Integration with IDD Framework

Deckrd complements the IDD framework:

- Deckrd: Planning and documentation (Goals → Tasks)
- IDD Framework: Execution and GitHub integration (Issues, PRs, Commits)

Use both together for a complete development cycle:

1. Plan with deckrd (`/deckrd init` → `tasks`)
2. Create issue with IDD (`/idd/issue:new`)
3. Implement with BDD (`/bdd-coder:bdd-coder` skill)
4. Generate PR with IDD (`/idd-pr`)

## Additional Documentation

- Command References: `skills/deckrd/skills/deckrd/references/commands/`
- Workflow Guide: `skills/deckrd/skills/deckrd/references/workflow.md`
- Session Management: `skills/deckrd/skills/deckrd/references/session.md`

## Notes

- Deckrd is purely assistive - it doesn't generate or execute code
- Documents are derivation artifacts, not final deliverables
- The workflow ensures thoughtful planning before implementation
- tasks.md is the bridge between planning and coding
- Workflow Guide: `docs/developer-guides/workflow.md`
- Quickstart: `docs/user-guides/01-quickstart.ja.md`
