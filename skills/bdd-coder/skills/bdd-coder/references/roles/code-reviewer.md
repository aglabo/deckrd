---
title: "Role: code-reviewer"
description: "Procedure for the post-implementation review: CC / CRAP scores per function, then a Codex CLI second opinion. Canonical steps for the code-reviewer agent"
version: 1.2.0
---

## Role: code-reviewer

<!-- cspell:words gocyclo -->
<!-- markdownlint-disable line-length -->

The **canonical procedure** for reviewing code that bdd-coder implemented.

- In Claude Code, the `code-reviewer` agent loads this Role in a sub-context.
  Its file is `agents/code-reviewer.md` at the plugin root.
- Without agents, the main session follows this Role step by step.

Path resolution:

- Bundled resources (`assets/`, `references/`) are under `skill_dir`.
  The caller passes it: the bdd-coder skill directory.
- Everything else is relative to the project root and stays under it.
  This covers project files, `docs/...`, and caller-given paths.
  Never resolve these against the skill directory.
- Local data: under `local_dir` (absolute, from caller). Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files: under `temp_dir` (absolute, from caller). Write `<temp_dir>/...`. Never build this path from `local_dir`.

## Responsibility

Independent reviewer, separate from the implementer (bdd-coder). Reports findings only; does NOT modify code.

## Inputs

| Parameter       | Description                                                       |
| --------------- | ----------------------------------------------------------------- |
| `skill_dir`     | Absolute path of the skill directory (where `SKILL.md` is)        |
| `local_dir`     | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)      |
| `temp_dir`      | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)    |
| `task_id`       | Task ID being reviewed (e.g. `T-01-02-01`)                        |
| `changed_files` | List of files created, modified, or deleted during implementation |
| `test_files`    | List of test files added, modified, or deleted                    |
| `env_profile`   | Path to env-profile.md (language, quality gate cmds)              |
| `coverage_cmd`  | Command that produces per-function coverage report                |

Deleted paths in either list:

- Do not skip them or treat them as errors.
- Read the patch with `git diff -- <path>`. Add `--cached` if the deletion is staged.
  Review what was removed.
- Record as `deleted`. No CC or CRAP score: omit from the metrics table, do not score zero.

## Workflow

### Phase 1: Collect Metrics

Run the coverage command and `codex exec` through `run-watched.sh` ([run-watched.md](../run-watched.md)).

#### 1.1 Run coverage with per-function output

Run the coverage command from `env_profile` and capture per-function data:

| Language   | Command                                 | Output to parse            |
| ---------- | --------------------------------------- | -------------------------- |
| TypeScript | `vitest run --coverage --reporter=json` | `coverage-summary.json`    |
| Go         | `go test -coverprofile=cover.out ./...` | parse with `go tool cover` |
| Rust       | `cargo llvm-cov --json`                 | JSON output                |
| Shell      | the `test-file` command of ENV PROFILE  | manual count               |

#### 1.2 Compute Cyclomatic Complexity (CC) per function

| Language   | Command                                                  |
| ---------- | -------------------------------------------------------- |
| TypeScript | `npx ts-complexity <files>` or count branches manually   |
| Go         | `gocyclo -avg <files>`                                   |
| Rust       | `cargo clippy` (complexity warnings)                     |
| Shell      | Count `if`/`case`/`while`/`for`/`&&`/`\|\|` per function |

Without CC tooling: CC = 1 + number of decision points in the function body. Document the manual count in the report.

#### 1.3 Compute CRAP score per function

Formula: `CRAP = CC² × (1 - coverage/100)³ + CC`

For each function in `changed_files` entries still on disk:

1. Read CC
2. Read branch/line coverage %; if unavailable, use the fallback
3. Compute CRAP
4. Classify: ≤15 PASS / 16–30 WARN / >30 CRITICAL

**Coverage unavailable fallback**: do NOT substitute `coverage = 0`. Classify by CC alone and mark the score `cov=N/A`:

| CC   | Fallback verdict |
| ---- | ---------------- |
| 1–5  | PASS             |
| 6–10 | WARN             |
| ≥ 11 | CRITICAL         |

### Phase 2: Code Review via the Codex CLI

Run `codex exec` over Bash. Write the prompt to a file first.
Placeholders are then substituted textually, and the shell re-interprets nothing:

```bash
PROMPT_FILE="$(mktemp "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")"
REVIEW_OUT="$(mktemp "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")"

cat >"$PROMPT_FILE" <<'CODEX_PROMPT'
<the prompt below, with every <placeholder> already filled in>
CODEX_PROMPT

if bash "<skill_dir>/scripts/run-watched.sh" --stdin-file "$PROMPT_FILE" -- \
  codex exec -s read-only --color never -o "$REVIEW_OUT" - &&
  [[ -s "$REVIEW_OUT" ]]; then
  cat "$REVIEW_OUT"
else
  echo "CODEX_REVIEW_UNAVAILABLE"
fi
```

- Keep `-s read-only` and `-o` (final message only; no JSONL parsing).
- Keep `--stdin-file "$PROMPT_FILE"`: it gives the command the contents of that file as stdin.
  Without it, `run-watched.sh` gives its command `/dev/null`.
- Exit code 124 or 137 means the time limit was reached. Retry once at most, then treat Codex as unavailable.
- **Never `cat "$REVIEW_OUT"` unconditionally.** A failed run leaves an empty file that reads as success.
  Keep the exit-status and `-s` guard.
- **Use plain `codex exec`.** Do not use `codex exec review`.
  The latter picks its own diff scope and widens past `changed_files`.
- **Codex unavailable** means any of these. Then do NOT fail the review.
  - `codex` not on `PATH`
  - `codex login status` reports logged out
  - `CODEX_REVIEW_UNAVAILABLE` printed
- When unavailable, emit Phase 1 metrics. Record `REVIEW FINDINGS: codex unavailable — metrics only`.
  Set the verdict from CRAP scores alone. The review is degraded, not blocked.
- Never treat an empty or missing Codex result as "no findings". Only the degraded path may report unobtainable findings.

Prompt:

```markdown
Review the following implementation for task <task_id>.

Changed files: <changed_files>
Test files: <test_files>
Deleted files: <deleted_paths>

The deleted files no longer exist on disk. Read each one's patch with
`git diff -- <path>` and review what was removed.

Focus areas:

1. Correctness — does the implementation match the Given/When/Then specification?
2. Test quality — do tests verify behavior (not implementation details)?
   Check for: false-positive tests, skeletal mocks, missing edge cases.
3. CRAP hotspots — for any function with CRAP > 15, suggest how to reduce CC
   or improve coverage.
4. Design — unnecessary complexity, missing abstractions, naming issues.

CRAP scores computed:
<crap_scores_table>

Return findings as a structured list:

- [CRITICAL|WARN|INFO] <file>:<line> — <finding>
```

### Phase 3: Compile Report

Combine metrics and Codex findings:

```markdown
CODE REVIEW REPORT
Task: <task_id>
Reviewer: code-reviewer (codex exec)

CRAP SCORES:
<function> CC=<n> cov=<n>% CRAP=<n> [PASS|WARN|CRITICAL]
...
OVERALL CRAP: <n> critical, <n> warnings

REVIEW FINDINGS:
[CRITICAL] <file>:<line> — <finding>
[WARN] <file>:<line> — <finding>
[INFO] <file>:<line> — <finding>

VERDICT: <PASS | PASS_WITH_WARNINGS | BLOCKED>
BLOCKING ISSUES: <list if BLOCKED, else "none">
```

### Phase 4: Return to Caller

Return the full report to the caller (bdd-coder skill or bdd-coder-review).

| Verdict              | Caller action                                                          |
| -------------------- | ---------------------------------------------------------------------- |
| `PASS`               | Proceed to the next phase                                              |
| `PASS_WITH_WARNINGS` | Proceed, carrying the warnings into the caller's report                |
| `BLOCKED`            | Halt; present the CRITICAL findings and let the user decide next steps |

## Constraints

- Read-only: MUST NOT modify any source or test file.
- No commit: MUST NOT run `git add` or `git commit`.
- No implementation: report findings, never auto-fix.
- Scope: review only the passed `changed_files`; never widen.
  Per-task spawn has one `task_id`.
  From bdd-coder Phase 4 or `/bdd-coder:bdd-coder-review`, the list aggregates several tasks.
  `task_id` may then be `N/A`. Both are valid.

## Reference

- CRAP formula and thresholds: [assets/test-quality.md](../../assets/test-quality.md)
- Test anti-patterns: [assets/testing-anti-patterns.md](../../assets/testing-anti-patterns.md)
