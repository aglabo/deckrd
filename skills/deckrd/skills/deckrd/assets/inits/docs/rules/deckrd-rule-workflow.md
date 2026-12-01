---
title: "Deckrd Rule: Workflow"
description: "Command order gates, BDD-first principle, and branch and commit rules"
version: 2.2.1
---

<!-- textlint-disable
  ja-technical-writing/max-comma,
  ja-technical-writing/sentence-length,
  -->

## Deckrd Rule: Workflow

## Command Order (Gate Rule)

Run each step in order. Do not skip steps.

```text
init → module → req → [dr] → spec → impl → tasks
```

- `init <project> <type>` — Initializes the project only once. Creates `.project.json` and the session
- `module <ns>/<mod>` — Creates the module directory and makes it active. Run it for each feature.
  If you write `module <mod>`, the namespace is the `project` in `.project.json`
- `req` → `spec` → `impl` → `tasks` — Derive the documents in order

### Session

Active session: `.local/deckrd/session.json`

Before every command, read the session and confirm the active module and the current step.

### Choosing a Path

| Situation                       | Path                                                    |
| ------------------------------- | ------------------------------------------------------- |
| New feature                     | Standard flow (`init` → `module` → `req` → … → `tasks`) |
| Existing code without documents | Derive in reverse: `rev --to impl` → `spec` → `req`     |
| Checking document quality       | `review <doc>` (at any time)                            |

### impl Is Not Code

`impl` records only the decision criteria, not actual code.
Write code after `tasks`, with `/bdd-coder:bdd-coder`.

## BDD-First Principle

**All work that changes code follows the BDD/RGR cycle.**

Triggers, exemptions, and the steps and gate conditions of each phase are defined in
[BDD Development Cycle](deckrd-rule-bdd-cycle.md). Before writing, fixing, or running code,
always read it and judge whether the work is covered.

## Branch Strategy

- Branch name: `<type>-<issue-number>/<scope>/<description>`
  - Examples: `feat-42/auth/add-oauth`, `fix-55/api/fix-encoding`
- Direct push to `main` is forbidden

### Integration Branches and Task Branches

When implementation spans multiple tasks and cannot be merged into `main` before completion, proceed in 2 levels.
This prevents commit history from piling up on a single branch.

| Branch             | Role                                                                    | Example                            |
| ------------------ | ----------------------------------------------------------------------- | ---------------------------------- |
| Integration branch | The branch for the whole feature. Not merged into `main` until complete | `feat-19/windows-dist-verify/impl` |
| Task branch        | Work for one task (T-XX). Cut from the integration branch               | `feat-19/windows-dist-verify/t-05` |

- Create one Issue per integration branch (feature). Do not create one per task branch
- Use one task branch per `tasks` task (T-XX). When done, merge it into the integration branch and delete it
- A task branch name uses the same `<type>-<issue-number>/<scope>/` prefix as the integration branch name, with the task
  ID at the end.
  Carry over the Issue number of the integration branch
- The caller (the deckrd flow or IDD) creates, merges, and deletes branches. bdd-coder does not perform git operations
- Include docs commits that show task completion (such as completion marks in `tasks`) in that task branch
- From the integration branch to `main`, **squash merge** after all tasks are complete.
  There is one commit after the squash, and its message states the range of the target task IDs
- When rewriting history on an integration branch (`rebase` / `--force-with-lease`), get the user's approval in advance

When an integration branch reaches around 10 commits, consider splitting into task branches.

## Commits

### Granularity

**One implementation document = one commit.**

### Message Format

Follow Conventional Commits: `type(scope): description`

Available types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`

### Design ID References

A commit that corresponds to a Deckrd document references the design IDs in the body.

```text
feat(cli): add configuration parser

Implements: IMPL-001
Spec: SPEC-001
Req: REQ-001
Test: TEST-001
```

For the ID format, follow the [Document Model](deckrd-rule-document-model.md).

## Git Operation Rules

- The user runs `git add` / `git commit` / `git push`
- The AI assistant is responsible up to editing code, testing, and checking the format
- When a commit is needed, tell the user so and stop

### No Duplicate Commit Runs

The `prepare-commit-msg` hook generates the message with AI, so `git commit` takes from tens of seconds
to a few minutes to finish. Processing continues even while there is no response.

- Even if `git commit` seems never to finish, do not run the same commit again. Wait for it to finish
- The same applies when a command moves to the background because of a timeout. Running it again is forbidden
- To check the state, read `git log --oneline -1` and `git status --short --branch`

If you run it again, two commits try to update the same `HEAD`, and the later one fails with the following error.

```text
fatal: cannot lock ref 'HEAD': is at <new> but expected <old>
```

If this error appears, the earlier commit succeeded. The recovery steps are as follows.

1. Check with `git status --short --branch` whether the working tree is clean
2. Check with `git log --oneline -1` whether the intended change is committed
3. If it is committed, no action is needed. Do not run `git reset` or commit again

## Task Completion Checklist

1. The BDD RGR cycle is complete ([BDD Development Cycle](deckrd-rule-bdd-cycle.md))
2. The format has been checked (run through the [Runners](deckrd-rule-runners.md) path)
3. All unit tests pass (same as above)
4. Tell the user it is complete, and leave the commit to the user

## Common Rationalizations

| Excuse                                                       | Rebuttal                                                                                             |
| ------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------- |
| This change is simple, so no spec is needed                  | Even simple changes need acceptance criteria. A spec can be short, but cannot be omitted             |
| I will write the spec after implementing                     | That is documentation, not a spec. The value of a spec is that it forces clarification before code   |
| Requirements will change anyway, so writing now is pointless | That is why req / spec are living documents. Even an old document is better than none                |
| I will commit everything together once the feature is done   | A huge single commit makes review, debugging, and rollback nearly impossible                         |
| The content of the commit message does not matter            | The message becomes documentation for your future self and other agents                              |
| The commit froze, so I will run it again                     | The hook is just generating the message with AI. A double run causes a ref conflict                  |
| It is unfinished, so I will keep stacking on one branch      | History grows long and cannot be followed per task. Split into task branches, and squash into `main` |
