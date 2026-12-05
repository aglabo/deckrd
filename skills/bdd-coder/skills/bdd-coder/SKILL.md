---
name: bdd-coder
description: >
  Implements code with strict BDD (Red-Green-Refactor).
  - Use for any coding instruction: natural language, Task ID (T01-02, N-007-02), or a task list
  - Natural language only prints a task list with N- IDs and stops; run an ID to implement it
  - One task per delegation; a range (T01-01..03) or all Scenarios of a Target (T01-*) runs its tasks one by one
  - Never commits or pushes
license: MIT
metadata:
  author: aglabo
  version: 0.10.1
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->

# bdd-coder

Orchestrates strict BDD (Red → Green → Refactor) for any coding instruction:
resolve one task, build its checklist, delegate the implementation, verify, and write the results back.

## Skill Announcement (REQUIRED)

Before every phase, YOU MUST output:

> "I am executing /bdd-coder:bdd-coder [TASK_ID] — Phase [N]: [Phase Name]."

No announcement = violation. Restart with announcement.

## Before You Begin (REQUIRED)

Before Phase 0, ask all questions in one message if any of these are unclear:
task scope or acceptance criteria, specs, implementation approach, or dependencies.

A natural-language instruction is broken down into a task list, and the run stops there.
tasklist-builder splits it and returns any questions, which you ask the user
([flow](references/phases/tasklist-checklist.md#natural-language-input)).

Once Phase 1 starts, stop asking scope questions.
The exception is a checklist-builder `BLOCKED` for an ambiguous instruction ([Phase 1b](references/phases/tasklist-checklist.md#blocked)).
Choosing which task-list item to run is not a scope question and is asked in Phase 1a.

## Execution Flow

Phases run in this order. No skipping. There are two exceptions:

- A natural-language input skips Phases 2 to 5 after its task list is printed.
- A `--resume` run whose Phase 3 is already finished skips Phase 3 ([Resume](references/session-resume.md#resume)).

Read [workflow.md](references/workflow.md) first, then **Read a phase's file before you enter it**.
Do not run a phase from memory.

| Phase | Name                               | Agent                                             | Procedure                                                        |
| ----- | ---------------------------------- | ------------------------------------------------- | ---------------------------------------------------------------- |
| 0     | Environment                        | explore-agent                                     | [workflow.md](references/workflow.md)                            |
| 1     | Tasklist Resolve + Checklist Build | id-manager + tasklist-builder + checklist-builder | [tasklist-checklist.md](references/phases/tasklist-checklist.md) |
| 2     | Dependency Map                     | (this skill)                                      | [workflow.md](references/workflow.md)                            |
| 3     | bdd-coder Dispatch                 | bdd-coder                                         | [dispatch.md](references/phases/dispatch.md)                     |
| 4     | Quality Gate                       | code-reviewer                                     | [quality-gate.md](references/phases/quality-gate.md)             |
| 5     | Done Check + Write-back            | (this skill)                                      | [write-back.md](references/phases/write-back.md)                 |
| 6     | Session End                        | (this skill)                                      | [workflow.md](references/workflow.md)                            |

A Task ID input passes through these in order:

```text
bdd-coder (orchestrator) -> id-manager -> tasklist-builder -> checklist-builder -> bdd-coder agent
```

A natural-language input passes through these, and stops:

```text
bdd-coder (orchestrator) -> tasklist-builder (decompose) -> id-manager -> tasklist-builder -> print and stop
```

Only two inputs skip all of id-manager, tasklist-builder, and checklist-builder:
`--checklist <path>`, and `--resume` with a recorded checklist.
An `N-` ID skips id-manager and tasklist-builder: its task list already exists
([`N-` ID input](references/phases/tasklist-checklist.md#n--id-input)).
Other routes are in [Input routing](references/phases/tasklist-checklist.md#input-routing).

- Range (`T01-01..03`, `N-007-01..03`) or all (`T01-*`, `N-007-*`): [multi-task-run.md](references/phases/multi-task-run.md)
- Writing the session entry, or `--resume`: [session-resume.md](references/session-resume.md).
  Do not write `session.json` from memory.
- Checklist path, `<scope>`, and what a rebuild discards: [checklist-path.md](references/checklist-path.md)

## Document Root (`<docs_dir>`)

`<docs_dir>` is the directory that holds the Deckrd documents. This section is its only definition.
Get it by running this from within the project.
`<BDD_CODER_SKILL_DIR>` is the absolute path of the directory containing this `SKILL.md`.

```bash
bash "<BDD_CODER_SKILL_DIR>/scripts/resolve-docs-dir.sh"
```

Use the printed line as `<docs_dir>`, and write paths under it in that same form.
A relative line starts at the project root, not at the current directory.
Inside a submodule or a nested repository, that inner root is the project root.
To use another location, set `PROJECT_ROOT` or `DECKRD_DOCS`.
A Role runs the same script, with its `skill_dir` as the directory of `SKILL.md`.
If the script cannot be run or exits non-zero, STOP and report it. Never guess the directory.

## Spawning a Role

Each agent's procedure is a Role file:

- explore-agent → [explorer.md](references/roles/explorer.md)
- id-manager → [id-manager.md](references/roles/id-manager.md)
- tasklist-builder → [tasklist-builder.md](references/roles/tasklist-builder.md)
- checklist-builder → [checklist-builder.md](references/roles/checklist-builder.md)
- bdd-coder → [implementer.md](references/roles/implementer.md)
- code-reviewer → [code-reviewer.md](references/roles/code-reviewer.md)

On every "Spawn", also pass three absolute paths. The Role resolves every path from them.

- `skill_dir`: this skill directory, the one that holds this `SKILL.md`.
- `local_dir`: the value of `DECKRD_LOCAL_DATA` (`.local/deckrd` under the project root).
- `temp_dir`: the value of the environment variable `DECKRD_LOCAL_TEMP`, as an absolute path.
  When it is not set, it is `<local_dir>/temp`. A relative value starts at the project root.
  Projects must not share one: an `N-` ID is unique only within one project.

Check the environment variable before the first delegation.
Every `<temp_dir>` in a reference file means this value.

If you can start a subagent, hand it these paths and the Role file. If you cannot, follow the same Role file
yourself, step by step, in the same order and with the same arguments as for a subagent.

## Invariants

- Only the orchestrator (this skill) spawns agents in this flow. Roles never spawn each other.
- One task per delegation. Several tasks in one invocation run one after another, one delegation each.
- The dispatch unit is one Target; each Case keeps its own RED → GREEN → REFACTOR cycle.
- All tests MUST pass at Phase 4. No exceptions.
- Never commit or push. The user commits manually.
- Branches are prepared by the caller: one task branch per Target (`T-XX`), cut from the integration branch.

## Test ID checks

```bash
bash "<BDD_CODER_SKILL_DIR>/scripts/check-test-ids.sh" --lang <lang>[,<lang>...]
```

`<lang>` is each language of the target repository's tests (`sh` / `dart` / `ts` / `js` / `go`);
without `--lang`, only `sh` is checked. See [test-id-check.md](references/test-id-check.md).
Check the target abbreviations with `check-test-abbrs.sh` ([test-abbr-check.md](references/test-abbr-check.md)).

## Related

The same review as Phase 4 is available on demand: [bdd-coder-review](../bdd-coder-review/SKILL.md).
