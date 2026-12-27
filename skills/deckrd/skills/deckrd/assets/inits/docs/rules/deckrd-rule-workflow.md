---
title: "Deckrd Rule: Workflow"
description: "Command order gates, BDD-first principle, branch and commit conventions"
version: 2.2.2
---

## Deckrd Rule: Workflow

## Command order (gate rule)

Run each step in order. Do not skip.

```text
init → module → req → [dr] → spec → impl → tasks
```

- `init <project> <type>`: initialize once. Creates `.project.json` and the session.
- `module <ns>/<mod>`: create and activate the module directory. Run per feature.
  With `module <mod>`, the namespace is `project` in `.project.json`.
- `req` → `spec` → `impl` → `tasks`: derive documents in order.

Keep req / spec as living documents.
Even a simple change needs a spec with acceptance criteria; it may be short, never omitted.

### Session

Active session: `.local/deckrd/session.json`

Before every command, read it and check the active module and current step.

### Choosing a path

| Situation                  | Path                                                          |
| -------------------------- | ------------------------------------------------------------- |
| New feature                | Standard flow (`init` → `module` → `req` → … → `tasks`)       |
| Existing code without docs | Derive in reverse: `rev --to tasks` → `impl` → `spec` → `req` |
| Checking document quality  | `review <doc>` (any time)                                     |

### impl is not code

`impl` records only decision criteria, not code.
Write code after `tasks` with `/bdd-coder:bdd-coder`.

## BDD-first principle

**All code changes follow the BDD/RGR cycle.**

Before writing, fixing, or running code, always read [BDD Development Cycle](deckrd-rule-bdd-cycle.md).
Then decide whether the work is in scope.
It defines triggers, exemptions, phase steps, and gates.

## Branch strategy

- Branch name: `<type>-<issue-number>/<scope>/<description>`
  - Examples: `feat-42/auth/add-oauth`, `fix-55/api/fix-encoding`
- No direct push to `main`.

### Integration branch and task branches

Use two levels when both apply:

- Implementation spans multiple tasks.
- It cannot merge into `main` before completion.

| Branch             | Role                                            | Example                            |
| ------------------ | ----------------------------------------------- | ---------------------------------- |
| Integration branch | The whole feature. Not in `main` until done.    | `feat-19/windows-dist-verify/impl` |
| Task branch        | 1 task (T-XX). Cut from the integration branch. | `feat-19/windows-dist-verify/t-05` |

- Create 1 Issue per integration branch (feature), not per task branch.
- Use 1 task branch per task (T-XX) in `tasks`. When done, merge it into the integration branch and delete it.
- Task branch name: the integration branch's prefix, followed by the ID of the task.
  The prefix is `<type>-<issue-number>/<scope>/` (same Issue number).
- The caller (deckrd flow or IDD) creates, merges, and deletes branches. bdd-coder does no git operations.
- Include docs commits marking task completion (completion marks in `tasks`, etc.) in that task branch.
- After all tasks, **squash merge** the integration branch into `main`.
  Make one commit, with the target task ID range in the message.
- Get user approval before rewriting integration branch history (`rebase` / `--force-with-lease`).

At around 10 commits on the integration branch, consider splitting into task branches.

## Commits

### Granularity

**1 implementation document = 1 commit.**

### Message format

Conventional Commits: `type(scope): description`

Allowed types:

- `feat`
- `fix`
- `refactor`
- `test`
- `docs`
- `chore`

### Referencing design IDs

A commit corresponding to Deckrd documents references design IDs in its body.

```text
feat(cli): add configuration parser

Implements: IMPL-001
Spec: SPEC-001
Req: REQ-001
Test: TEST-001
```

ID format: [Document Model](deckrd-rule-document-model.md).

## Git operation rules

- The user runs `git add` / `git commit` / `git push`.
- Claude handles code editing, tests, and format checks.
- When a commit is needed, tell the user and stop.

### No repeated commits

The `prepare-commit-msg` hook generates the message with AI.
`git commit` can stay silent for minutes while still running.

- Wait for completion. Never rerun the same commit, even if a timeout moved it to the background.
- To check state, read `git log --oneline -1` and `git status --short --branch`.

A rerun makes the later commit fail:

```text
fatal: cannot lock ref 'HEAD': is at <new> but expected <old>
```

This error means the earlier commit succeeded. Recover:

1. Check the working tree is clean: `git status --short --branch`.
2. Check the intended change is committed: `git log --oneline -1`.
3. If committed, do nothing more. Do not `git reset` or recommit.

## Task completion checklist

1. The BDD RGR cycle is complete ([BDD Development Cycle](deckrd-rule-bdd-cycle.md)).
2. Formatting is checked (via [Runners](deckrd-rule-runners.md)).
3. The whole suite passes in the Phase 4 quality gate of bdd-coder, which runs it once per run (same).
4. Tell the user it is complete and leave the commit to the user.

## Common Rationalizations

| Excuse                                                       | Rebuttal                                                                                            |
| ------------------------------------------------------------ | --------------------------------------------------------------------------------------------------- |
| This change is simple, so no spec is needed                  | Simple changes need acceptance criteria too. A spec can be short but not skipped                    |
| I will write the spec after implementing                     | That is documentation, not a spec. A spec's value is forcing clarity before code                    |
| Requirements will change anyway, so writing now is pointless | That is why req / spec are living documents. An outdated document still beats none                  |
| I will commit everything after the feature is done           | A huge single commit is nearly impossible to review, debug, or revert                               |
| The commit message content does not matter                   | Messages are documentation for your future self and other agents                                    |
| The commit is settled, so I will redo it                     | The hook only generates a message with AI. Running it twice causes ref conflicts                    |
| It is unfinished, so I keep stacking on one branch           | History grows long and cannot be followed per task. Split into task branches and squash into `main` |
