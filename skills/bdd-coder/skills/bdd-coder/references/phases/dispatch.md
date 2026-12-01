<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->

# Phase 3: bdd-coder Dispatch

**The dispatch unit is the checklist at CHECKLIST PATH.** It holds the Cases of one task-list item:
a Scenario, or one Case for a Case ID. Spawn one bdd-coder ([Role](../roles/implementer.md)) for it.
It runs every Case of the checklist in order, and each Case keeps its own RED → GREEN → REFACTOR cycle.
It implements no other Case, even one of the same Target.
Do not spawn per Case: tokens and time grow with the number of Cases.

Delegations run one after another ([Phase 2](../workflow.md#phase-2-dependency-analysis)):
a [multi-task run](multi-task-run.md) dispatches one item at a time.
Instances that share one checklist file never run in parallel:
they would overwrite each other's `## Progress` section.

## Splitting a large checklist

Split only when one of these holds:

| Condition        | Threshold                                                                                                       |
| ---------------- | --------------------------------------------------------------------------------------------------------------- |
| Number of Cases  | 30 or more in one checklist                                                                                     |
| Context size     | Target files plus checklist near half the context window                                                        |
| Repeated failure | 3 or more quality gate failures caused by the size (`NEEDS_CONTEXT`; if splitting cannot help, it is `BLOCKED`) |

- Split at a Case boundary, Scenario first. Split inside a Scenario only when it is large.
- Parts change the same files and share one checklist: run them one after another.
- The last part runs the Target regression. Phase 5 checks `-TF` / `-CF` ([write-back](write-back.md)).
- Each part reports `CASES: <first>..<last>`. Check that no Case is missing.

## Context to pass

| Item              | Content                                                                          |
| ----------------- | -------------------------------------------------------------------------------- |
| `skill_dir`       | This skill directory (absolute path)                                             |
| `local_dir`       | `DECKRD_LOCAL_DATA` (absolute path)                                              |
| `temp_dir`        | The temporary directory defined in `SKILL.md` (absolute path)                    |
| Task ID           | e.g. `T-01-02` or `N-03-01` (plus a Case range when the checklist is split)      |
| Task description  | Full Given/When/Then of the checklist's Cases                                    |
| Quality gate cmds | Commands table from ENV PROFILE                                                  |
| `checklist_path`  | CHECKLIST PATH                                                                   |
| Prior state       | Split parts only: one-line summary of files changed so far. No earlier Case logs |

For progress, pass only `checklist_path`: the implementer records it in the `## Progress` section of that checklist.
The `<scope>` directory in the checklist path is defined in [checklist-paths.md](../checklist-paths.md#scope).

Beyond these items, do NOT pass session-wide context, other Targets' information, Case logs of finished Cases, or session.json.
"1 delegation = 1 task" (`docs/.deckrd/rules/deckrd-rule-bdd-cycle.md`) holds with the checklist as the task:
one delegation covers only its Cases and changes no other checklist.

## After each delegation

- Verify the changed files with `git status --short` / `git diff --stat`, not from the self-report.
- Record Status, Cases (done/total), `REGRESSION`, `CHANGED_FILES`, and notes.
  Copy `CHANGED_FILES` as reported; `none` is valid. [Phase 4](quality-gate.md#session-scope) defines
  the review scope from it and from the checklist.
- Per-Case results stay in the `### Case Log` table inside the checklist's `## Progress` section.

## `DONE_WITH_CONCERNS`

Show the concerns to the user, repeat them after Phase 4, and let the user decide whether to continue.

## `BLOCKED`

1. Record the Cases that finished.
2. Report the exact CRITICAL findings and the affected task ID.
3. In a [multi-task run](multi-task-run.md), stop here, keep the session entry, and tell the user to run `--resume`.
   Otherwise wait for the user to choose:
   - Fix and retry: re-run Phases 3 to 6 for the same task with the user's guidance.
   - Skip task: mark it `SKIPPED` and continue with the next task.
   - Abort session: stop and summarize the open blockers.

Do NOT proceed to the next task while any task remains `BLOCKED`.
