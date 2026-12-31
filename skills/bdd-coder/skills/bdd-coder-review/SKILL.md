---
name: bdd-coder-review
description: >
  Independent review of already-implemented code (CC / CRAP scores + codex second opinion).
  - Use for: "review the code", "コードレビューして", "check CRAP scores", review after /bdd-coder:bdd-coder
  - Read-only: never edits code, never commits
license: MIT
metadata:
  author: aglabo
  version: 0.12.0
argument-hint: "[task_id] [--branch [<base>] | <paths...>] [--coverage-cmd <cmd>]"
---

# /bdd-coder:bdd-coder-review — Code Review via code-reviewer

## Overview

Spawn **code-reviewer** against already-written code.
It computes CC / CRAP scores per function.
It gets a codex second opinion on correctness, test quality, and design.

Use it when the user wants a review after `/bdd-coder:bdd-coder` finished.
Also use it when the user says any of:

- "review the code"
- "コードレビューして"
- "review what bdd-coder implemented"
- "check CRAP scores"

Rules:

- Read-only: never edit code, never commit.
- Thin dispatcher. Resolve the five inputs code-reviewer requires.
  Spawn it and present the returned report.
- MUST NOT compute CRAP itself, redefine review criteria, or fix any finding.
- Scope is **aggregate**: review the whole resolved diff in one invocation. No per-task loop.
- Phase 4 of `/bdd-coder:bdd-coder` already runs this review. Manual invocation is unnecessary there.

Criteria, CRAP formula, thresholds, report format: [roles/code-reviewer.md](../bdd-coder/references/roles/code-reviewer.md).

## Usage

```bash
/bdd-coder:bdd-coder-review [task_id] [--branch [<base>] | <paths...>] [--coverage-cmd <cmd>]
```

### Arguments

| Argument         | Required | Description                                                                 |
| ---------------- | -------- | --------------------------------------------------------------------------- |
| `task_id`        | No       | Task ID for the report header (e.g. `T-01-02-01`). Auto-resolved if omitted |
| `--branch`       | No       | Review the whole branch (`<base>...HEAD`). Optional base branch name        |
| `<paths...>`     | No       | Explicit files to review. Overrides git-diff resolution                     |
| `--coverage-cmd` | No       | Coverage command when ENV PROFILE has none                                  |

## Execution Steps

Both directories are absolute paths:

- `local_dir`: the value of `DECKRD_LOCAL_DATA` (`.local/deckrd` by default). `<local_dir>` means this value.
- `temp_dir`: the environment variable `DECKRD_LOCAL_TEMP` (check it first). If unset, `<local_dir>/temp`.
  A relative value starts at the project root. `<temp_dir>` means this value.

### Step 1: Resolve review targets

| Condition            | Command                                                                                                             |
| -------------------- | ------------------------------------------------------------------------------------------------------------------- |
| Explicit paths given | Use them as is                                                                                                      |
| `--branch`           | `git diff <base>...HEAD --name-only`, where `<base>` is resolved below                                              |
| Default              | `git diff --name-only`, `git diff --name-only --cached`, and `git ls-files --others --exclude-standard`, all merged |

- The default covers unstaged edits, staged edits, and new untracked files (not gitignored). Use all three.
- Deduplicate the merged list.
- **Keep deleted paths.** Never filter a path because it is gone from disk.
  code-reviewer inspects its patch with `git diff -- <path>`.

#### Resolving `<base>` for `--branch`

Never hard-code `main`. Resolve in this order and stop at the first hit:

| Order | Source                                                                                  |
| ----- | --------------------------------------------------------------------------------------- |
| 1     | A base branch given by the user on the command line                                     |
| 2     | `git symbolic-ref --quiet --short refs/remotes/origin/HEAD`, minus the `origin/` prefix |
| 3     | `git config --get init.defaultBranch`                                                   |
| 4     | The first of `main`, `master`, `develop` that `git rev-parse --verify` resolves         |

If no candidate resolves, report the failure and ask the user for the base branch. Never guess.

If the resolved list is empty, stop.
Report `No changes to review` with the resolution method used.

### Step 2: Split into `changed_files` and `test_files`

If `<temp_dir>/deckrd-work/env-profile.md` exists, follow its test-file convention.
Otherwise use the table below and **state in the report which rule was used**:

| Language   | Test file pattern                      |
| ---------- | -------------------------------------- |
| TypeScript | `*.spec.*` / `*.test.*` / `__tests__/` |
| Go         | `*_test.go`                            |
| Rust       | `tests/` / `#[cfg(test)]` in-file      |
| Shell      | `*_spec.sh` / `spec/`                  |

### Step 3: Resolve `task_id`

Use the first available:

1. The argument.
2. Otherwise, take `bdd_coder.checklist` from the output of this command:

   ```bash
   DECKRD_LOCAL_DATA="<local_dir>" bash "<skill_dir>/scripts/bdd-session.sh" get
   ```

   `<skill_dir>` is the bdd-coder skill directory (`../bdd-coder/` from this file), as an absolute path.
   The command prints the entry as one line of JSON.
   Use the task ID in the checklist file name (`.../T-01-02.checklist.md` → `T-01-02`).
3. Otherwise `N/A`. This includes a `null` `checklist` and a missing `bdd_coder`,
   where `get` exits 0 and prints nothing.
   On exit 1 (a bad session file), also use `N/A`.
   Show the command's error to the user and in the report.

`N/A` is not an error.

### Step 4: Resolve `env_profile` and `coverage_cmd`

| Input          | Resolution                                                          |
| -------------- | ------------------------------------------------------------------- |
| `env_profile`  | `<temp_dir>/deckrd-work/env-profile.md` if present, else `N/A`      |
| `coverage_cmd` | `--coverage-cmd` argument → coverage command in ENV PROFILE → `N/A` |

Do NOT spawn explore-agent and do NOT define degraded behaviour here.
Without coverage, code-reviewer applies its own fallback.
It classifies by CC only and reports `cov=N/A` (never `coverage = 0`).
See [roles/code-reviewer.md](../bdd-coder/references/roles/code-reviewer.md) — Phase 1.3.

### Step 5: Spawn code-reviewer

Spawn **code-reviewer** with:

- `skill_dir`: the bdd-coder skill directory (`../bdd-coder/` from this file), as an absolute path
- `local_dir`: the value of `DECKRD_LOCAL_DATA` (`.local/deckrd`), as an absolute path
- `temp_dir`: the temporary directory defined above, as an absolute path
- `task_id`: resolved in Step 3
- `changed_files`: implementation files from Step 2
- `test_files`: test files from Step 2
- `env_profile`: resolved in Step 4
- `coverage_cmd`: resolved in Step 4

Role: [roles/code-reviewer.md](../bdd-coder/references/roles/code-reviewer.md)

If you can start a subagent, hand it the Role file and let it run.
Otherwise follow the same Role file yourself, step by step.

### Step 6: Present the report

Display the agent's `CODE REVIEW REPORT` verbatim, preceded by:

```text
── Code Review ───────────────────────────────────
Scope: <uncommitted | branch <base>...HEAD | explicit paths>
Task:  <task_id>   Coverage: <coverage_cmd or "N/A">
──────────────────────────────────────────────────
```

Then state the next action for the verdict:

| Verdict              | Next action                                                   |
| -------------------- | ------------------------------------------------------------- |
| `PASS`               | Nothing to do                                                 |
| `PASS_WITH_WARNINGS` | List the warnings; the user decides whether to act on them    |
| `BLOCKED`            | Present the CRITICAL findings and ask the user how to proceed |

Never fix findings automatically, and never run `git add` or `git commit`.

## Reference

Unsure which argument form to use? Read [usage.md](references/usage.md) (examples, when to use, related documents).
