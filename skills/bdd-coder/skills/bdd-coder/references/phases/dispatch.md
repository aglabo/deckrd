<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->

# Phase 3: bdd-coder Dispatch

**The dispatch unit is a Target (`T-XX`).** Spawn one bdd-coder ([Role](../roles/implementer.md)) per Target.
It runs every Case of the Target in order, and each Case keeps its own RED → GREEN → REFACTOR cycle.
Do not spawn per Case: tokens and time grow with the number of Cases.

Follow the Phase 2 groups; only Targets in a parallel group may run in parallel.

## One checklist per Target

The checklist handed to bdd-coder holds one Target only, because bdd-coder never writes to a checklist
that another task uses ([implementer.md](../roles/implementer.md)).
A checklist with one Target is passed as is. When CHECKLIST PATH holds several Targets, split it before the first spawn:

- Write one Target checklist per Target. `<Target ID>` is the canonical form `T-XX`.
- Its path is CHECKLIST PATH with the ending `.checklist.md` replaced by `.<Target ID>.checklist.md`.
  For a path with another ending, replace `.md` instead.
- Its progress stays in the Target checklist. After the Target reports, copy its checkbox marks to CHECKLIST PATH.
  Only the orchestrator writes there, one Target at a time, also when the Targets ran in parallel.
- CHECKLIST PATH receives the marks only: no `state:`, Case Log, or other `Progress` entry.
  To know the progress of a Target, read its Target checklist.

A Target checklist holds these parts of CHECKLIST PATH:

| Part of CHECKLIST PATH       | In the Target checklist             |
| ---------------------------- | ----------------------------------- |
| Frontmatter and preamble     | All                                 |
| `Task Structure`             | Only the lines of the Target        |
| `Implementation Checklist`   | The heading and the Target's blocks |
| `Task ID Mapping`            | The header and the Target's rows    |
| `Progress`                   | The headings and tables, no entries |
| Any other section or comment | All                                 |

Existing Target checklists:

- Reuse the file of each Target as is. Create a missing one from CHECKLIST PATH, keeping its checkbox marks.
  Ignore a file whose Target is not in CHECKLIST PATH.
- Never delete one here. The files of an earlier run are already
  [deleted in Phase 1](tasklist-checklist.md#old-target-checklists), so a file found here belongs to this run
  or to the run being resumed.

## Splitting a large Target

Split only when one of these holds:

| Condition        | Threshold                                                                                                       |
| ---------------- | --------------------------------------------------------------------------------------------------------------- |
| Number of Cases  | 30 or more in one Target                                                                                        |
| Context size     | Target files plus checklist near half the context window                                                        |
| Repeated failure | 3 or more quality gate failures caused by the size (`NEEDS_CONTEXT`; if splitting cannot help, it is `BLOCKED`) |

- Split at a Case boundary, Scenario first. Split inside a Scenario only when it is large.
- Parts change the same files: run them one after another.
  They share one Target checklist, and each part appends to its `## Progress`.
- Run `-TF` / `-CF` and the Target regression in the last part, or in Phase 5.
- Each part reports `CASES: <first>..<last>`. Check that no Case is missing.

## Context to pass

| Item             | Content                                                                              |
| ---------------- | ------------------------------------------------------------------------------------ |
| `skill_dir`      | This skill directory (absolute path)                                                 |
| `local_dir`      | `DECKRD_LOCAL_DATA` (absolute path)                                                  |
| `temp_dir`       | The temporary directory defined in `SKILL.md` (absolute path)                        |
| `task_id`        | Task ID of the checklist, e.g. `T-01`, `T-01-02`, or `N-007-01`                      |
| `tasks_md`       | `T-` task ID only: see [`tasks_md` of the run](#tasks_md-of-the-run)                 |
| `checklist_path` | The Target checklist, or CHECKLIST PATH when it holds one Target                     |
| `env_profile`    | `<temp_dir>/deckrd-work/env-profile.md` (holds the quality gate commands of Phase 0) |
| Task description | Full Given/When/Then of the Target's Cases from the checklist                        |
| Case range       | Split parts only: the Cases of this part                                             |
| Prior state      | Split parts only: one-line summary of files changed so far. No earlier Case logs     |

### `tasks_md` of the run

- It is the `tasks_md` that Phase 1a used, or that of the task list frontmatter.
- `--checklist <path>`, and `--resume` without a task list, skip Phase 1a. Build the path as
  [Phase 1a](tasklist-checklist.md#phase-1a-tasklist-build) does, from the active module. Do not search for another file.
- If that file does not exist, pass no `tasks_md`: the implementer works from the task description.

Do NOT pass session-wide context, other Targets' information, Case logs of finished Cases, or session.json.
"1 delegation = 1 task" (`docs/.deckrd/rules/deckrd-rule-bdd-cycle.md`) holds with the Target as the task:
the checklist handed over contains that Target only (see [One checklist per Target](#one-checklist-per-target)).

## After each Target

- Verify the changed files with `git status --short` / `git diff --stat`, not from the self-report.
- Record Status, Cases (done/total), `REGRESSION`, `CHANGED_FILES`, and notes.
  Copy `CHANGED_FILES` as reported and never leave it empty: it defines the Phase 4 review scope.
- Per-Case results stay in the `### Case Log` table of the Target checklist.

## `DONE_WITH_CONCERNS`

Show the concerns to the user, repeat them after Phase 4, and let the user decide whether to continue.

## `BLOCKED`

1. Record the Targets of the current group that finished.
2. Report the exact CRITICAL findings and the affected task ID.
3. In a [multi-task run](multi-task-run.md), stop here, keep the session entry, and tell the user to run `--resume`.
   Otherwise wait for the user to choose:
   - Fix and retry: re-run Phases 3 to 6 for the same task with the user's guidance.
     The [Target checklists](#one-checklist-per-target) are reused, so the progress of finished Targets stays.
   - Skip task: mark it `SKIPPED` and continue with the next task.
   - Abort session: stop and summarize the open blockers.

Do NOT proceed to the next task while any task remains `BLOCKED`.
