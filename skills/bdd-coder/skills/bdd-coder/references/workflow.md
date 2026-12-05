---
title: WORKFLOW - Phase transitions
description: Per-Phase actions, transition conditions, and references for bdd-coder
---

## WORKFLOW

Each reference file defines its procedure. **Read it before starting the Phase.**
Global rules: [SKILL.md](../SKILL.md).

## Usage

```bash
/bdd-coder:bdd-coder "implement config file parser"  # natural language: print N- ID task list, stop
/bdd-coder:bdd-coder N-007-02                        # implement a listed Scenario
/bdd-coder:bdd-coder N-007-01..03                    # range
/bdd-coder:bdd-coder 'N-007-*'                       # all pending under the Target
/bdd-coder:bdd-coder N-007                           # pick one pending item of the Target
/bdd-coder:bdd-coder T01                             # Target ID: pick one per-Scenario item
/bdd-coder:bdd-coder T01-02                          # Scenario ID
/bdd-coder:bdd-coder T01-02-03                       # Case ID: that Case only
/bdd-coder:bdd-coder T01-02 --checklist <path>       # use an existing checklist
/bdd-coder:bdd-coder T01-01..03                      # range (sequential, fail-fast)
/bdd-coder:bdd-coder 'T01-*'                         # all Scenarios of the Target
/bdd-coder:bdd-coder --tasklist <path> [--item L-02] # use an existing task list
/bdd-coder:bdd-coder --resume                        # resume interrupted work
```

## Flow

| Phase | Action                         | Proceed when                    | Branch                                                                                  | Procedure                                             |
| ----- | ------------------------------ | ------------------------------- | --------------------------------------------------------------------------------------- | ----------------------------------------------------- |
| 0     | Environment + SESSION BASELINE | ENV PROFILE obtained            | —                                                                                       | Phase 0 below                                         |
| 1     | Item selection + checklist     | CHECKLIST PATH exists           | `invalid-input` / `failed` / `BLOCKED` / nothing to run → 6 (exceptions: Phase 1 below) | [tasklist-checklist.md](phases/tasklist-checklist.md) |
| 2     | Target dependency analysis     | Serial / parallel groups chosen | —                                                                                       | Phase 2 below                                         |
| 3     | Delegate to bdd-coder          | All Targets finished            | `BLOCKED` → user decides                                                                | [dispatch.md](phases/dispatch.md)                     |
| 4     | Quality gate + code review     | All gates pass                  | On failure fix and re-run; after 3, consult the user                                    | [quality-gate.md](phases/quality-gate.md)             |
| 5     | Done check + write-back        | Report output                   | Multi-task run with a next item → 1b                                                    | [write-back.md](phases/write-back.md)                 |
| 6     | Session end                    | —                               | —                                                                                       | Phase 6 below                                         |

- Ranges and `T01-*` / `N-007-*`: [multi-task-run.md](phases/multi-task-run.md)
- Saving session.json and `--resume`: [session-resume.md](session-resume.md)

Common stops:

- Task ID given but no tasks.md: run up to `/deckrd tasks`, or give a natural-language instruction
- Tests fail in Phase 4: return to Phase 3 and re-delegate the task. Never skip Phase 4
- A Phase skipped without announcement: announce and restart from the beginning

## Phase 0: Environment Detection

1. Before writing code, record the **SESSION BASELINE** (used by the Phase 4 fallback).
   From each line, take the path (3rd character on). Command: `git status --porcelain=v1 --untracked-files=all`.
   For renames, include old and new paths. It may be empty.
2. Spawn **explore-agent** ([Role](roles/explorer.md)).
   Pass paths `skill_dir`, `local_dir`, `temp_dir`.
   Also pass:
   `scope: pattern-detection`,
   `directory` (repository root; sub-package root in a monorepo),
   `focus: test-framework,build-tools,lint,type-check`
3. Keep the returned Commands table as **ENV PROFILE**
   (`<temp_dir>/deckrd-work/env-profile.md`).

## Phase 1: Role Order

- Task ID input: the orchestrator starts id-manager, tasklist-builder, checklist-builder.
  They run in that order.
- Natural-language input: tasklist-builder (`decompose`), id-manager, tasklist-builder.
  Then print the task list and stop.

id-manager has 3 operations.

- `resolve` (Phase 1a: Task ID input, before tasklist-builder). On `invalid-input` / `failed`: Report `DETAIL`, go
  to Phase 6.
- `assign` (Phase 1a: natural language, before tasklist-builder). On `invalid-input` / `failed`: Report `DETAIL`, go
  to Phase 6.
- `add-gaps` (Phase 1b: Task ID checklist has `GAPS:`). On `invalid-input` / `failed`: Report `DETAIL`, continue. If
  `tasks.md` could not be restored, Phase 6.

Re-runs after a question:

- tasklist-builder `STATUS: questions`: ask the user and re-run `decompose`.
- `BLOCKED` for an ambiguous instruction: ask the user and re-run checklist-builder.

Only these 2 inputs skip all of id-manager, tasklist-builder, and checklist-builder:

- `--checklist <path>`
- `--resume` with a recorded checklist

Other routes: [Input routing](phases/tasklist-checklist.md#input-routing).

## Phase 2: Dependency Analysis

1. Identify the files each Target changes.
2. Run serially: Targets sharing a file or checklist. Also serial: Targets depending on earlier output.
   Others form parallel groups.
   implementer records progress in `## Progress` of `checklist_path`.
   Concurrent writes to one checklist lose records.
   Judge sharing by the `checklist_path` each Target receives after splitting
   ([dispatch.md](phases/dispatch.md#one-checklist-per-target)).
3. Never parallelize Cases that change the same file. Cases within a Target are always serial.

## Phase 6: Session End

- Discard in-memory session data (ENV PROFILE, TASKLIST PATH, etc.).
- Do not delete `bdd_coder` from session.json. On early end, leave it `in-progress` (resume with `--resume`).
- Tell the user to commit.
