---
title: WORKFLOW - Phase Transitions
description: What each bdd-coder Phase does, its transition conditions, and its references
---

## WORKFLOW

The referenced files define the procedures. **Before you start a Phase, read its file.**
The rules that apply to the whole workflow are in [SKILL.md](../SKILL.md).

## Usage

```bash
/bdd-coder:bdd-coder "implement config file parser"  # natural language
/bdd-coder:bdd-coder T01                             # Target ID: select 1 of the per-Scenario items
/bdd-coder:bdd-coder T01-02                          # Scenario ID
/bdd-coder:bdd-coder T-01-02-03                      # Case ID
/bdd-coder:bdd-coder T01-02 --checklist <path>       # use an existing checklist
/bdd-coder:bdd-coder T01-01..03                      # range (run in order, fail-fast)
/bdd-coder:bdd-coder 'T01-*'                         # all Scenarios under the Target
/bdd-coder:bdd-coder --tasklist <path> [--item L-02] # use an existing task list
/bdd-coder:bdd-coder --resume                        # resume interrupted work
```

## Input Flow

A Task ID input such as `T01-02` starts at the orchestrator.
It then goes to these in order: id-manager, tasklist-builder, checklist-builder, bdd-coder agent.
[checklist-paths.md](checklist-paths.md#input-flow-and-responsibilities) defines the flow.
For a natural-language input, the orchestrator first
[splits the request into a Target hierarchy](phases/tasklist-checklist.md#natural-language-split).
Then the input goes through the same order, starting at id-manager.

- Inputs that skip Roles: [SKILL.md](../SKILL.md#input-flow-and-responsibilities)
- `--resume` with a recorded checklist: if it is not [stale](checklist-paths.md#stale-checklist),
  do not create it again. Continue from `## Progress`
  ([session-resume.md](session-resume.md#continue-with-the-recorded-checklist))
- Starting Roles and handing off: [tasklist-checklist.md](phases/tasklist-checklist.md#input-routing)

## Flow

| Phase | Action                                     | Condition to proceed               | Branch                                              | Procedure                                             |
| ----- | ------------------------------------------ | ---------------------------------- | --------------------------------------------------- | ----------------------------------------------------- |
| 0     | Environment detection and SESSION BASELINE | ENV PROFILE obtained               | —                                                   | Phase 0 below                                         |
| 1     | Item selection and checklist generation    | CHECKLIST PATH exists              | `invalid-input` / `BLOCKED` / nothing to run → 6    | [tasklist-checklist.md](phases/tasklist-checklist.md) |
| 2     | Dependency analysis                        | Delegation split and order decided | —                                                   | Phase 2 below                                         |
| 3     | Delegate to bdd-coder                      | All Cases done                     | `BLOCKED` → user decides                            | [dispatch.md](phases/dispatch.md)                     |
| 4     | Quality gates and code review              | All gates pass                     | On failure, fix and rerun. At 3 times, ask the user | [quality-gate.md](phases/quality-gate.md)             |
| 5     | Completion check and write-back            | Report output                      | Multi-task run with a next item → 1b                | [write-back.md](phases/write-back.md)                 |
| 6     | End of session                             | —                                  | —                                                   | Phase 6 below                                         |

- Ranges and `T01-*`: [multi-task-run.md](phases/multi-task-run.md)
- Saving session.json and `--resume`: [session-resume.md](session-resume.md)

Common stops:

- A Task ID is given but there is no tasks.md. Run the steps up to `/deckrd tasks`, or use a natural-language instruction
- Tests fail in Phase 4: go back to Phase 3 and delegate the affected task again. Do not skip Phase 4
- A Phase was skipped without an announcement: announce it and start again from the beginning

## Phase 0: Environment Detection

1. Record the **SESSION BASELINE** before you write code (the Phase 4 fallback uses it).
   Run `git -C "<repository root>" status --porcelain=v1 -z --untracked-files=all | tr '\0' '\n'`.
   `-z` leaves the paths unquoted, and `tr` puts one record on each line.
   Take the path (from the 4th character on) of each record.
   A rename or copy record is followed by one more field, the old path: include both. The baseline may be empty.
2. Spawn **explore-agent** ([Role](roles/explorer.md)).
   Paths to pass: `skill_dir`, `local_dir`, `temp_dir`.
   Other values to pass: `scope: pattern-detection`,
   `directory` (the repository root; in a monorepo, the subpackage root),
   `focus: test-framework,build-tools,lint,type-check`
3. Keep the returned Commands table as the **ENV PROFILE**
   (`<temp_dir>/deckrd-work/env-profile.md`).

## Phase 2: Dependency Analysis

1. Identify the files that the checklist Cases change (including tests), and the dependencies.
2. The unit of delegation is one checklist ([dispatch.md](phases/dispatch.md)). Decide whether a split is needed.
3. **Delegation is always serial.** Run split parts and the items of a multi-task run in order.
   Do not run Cases in parallel either.

## Phase 6: End of Session

- Discard the session information held in memory (ENV PROFILE, TASKLIST PATH, and so on).
- Do not delete `bdd_coder` in session.json. If the session ends partway, leave it as `in-progress` (resume with `--resume`).
- Tell the user that the user makes the commit.
