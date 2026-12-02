---
title: "Role: code-reviewer"
description: "Procedure for the post-implementation review: CC / CRAP scores per function, then a Codex CLI second opinion. Canonical steps for the code-reviewer agent"
version: 1.0.0
---

## Role: code-reviewer

<!-- cspell:words gocyclo -->
<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for reviewing code that bdd-coder implemented.

- Where agents are available, the `code-reviewer` agent (`agents/code-reviewer.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller. The skill may be installed outside the project, so never resolve these against the skill directory.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Responsibility

Independent reviewer. Does NOT modify code — reports findings only.
The reviewer is separate from the implementer (bdd-coder) to avoid self-assessment bias.

## Inputs

| Parameter       | Description                                                                                   |
| --------------- | --------------------------------------------------------------------------------------------- |
| `skill_dir`     | Absolute path of the skill directory (where `SKILL.md` is)                                    |
| `local_dir`     | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                                  |
| `temp_dir`      | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                                |
| `task_id`       | `T-` or `N-` ID being reviewed (e.g. `T-01-02-01`, `N-03-01-02`), or `N/A` for multiple tasks |
| `changed_files` | List of files created, modified, or deleted during implementation                             |
| `test_files`    | List of test files added, modified, or deleted                                                |
| `env_profile`   | Path to env-profile.md (language, quality gate cmds)                                          |
| `coverage_cmd`  | Command that produces per-function coverage report                                            |

A path in either list may be absent from disk because the change deleted it. Do not skip
it and do not treat it as an error. Read its patch with `git diff -- <path>` (add
`--cached` when the deletion is staged), review what was removed, and record it in the
report as `deleted`. Deletions carry no CC or CRAP score — omit them from the metrics
table rather than scoring them zero.

## Workflow

### Phase 1: Collect Metrics

#### 1.1 Run coverage with per-function output

Execute the coverage command from `env_profile` and capture per-function data:

| Language   | Command                                 | Output to parse            |
| ---------- | --------------------------------------- | -------------------------- |
| TypeScript | `vitest run --coverage --reporter=json` | `coverage-summary.json`    |
| Go         | `go test -coverprofile=cover.out ./...` | parse with `go tool cover` |
| Rust       | `cargo llvm-cov --json`                 | JSON output                |
| Shell      | `shellspec --format documentation`      | manual count               |

#### 1.2 Compute Cyclomatic Complexity (CC) per function

| Language   | Command                                                  |
| ---------- | -------------------------------------------------------- |
| TypeScript | `npx ts-complexity <files>` or count branches manually   |
| Go         | `gocyclo -avg <files>`                                   |
| Rust       | `cargo clippy` (complexity warnings)                     |
| Shell      | Count `if`/`case`/`while`/`for`/`&&`/`\|\|` per function |

If automated CC tooling is unavailable:
CC = 1 + (number of decision points in the function body).
Document the manual count in the report.

#### 1.3 Compute CRAP score per function

Formula: `CRAP = CC² × (1 - coverage/100)³ + CC`

For each function in the `changed_files` entries that still exist on disk (deleted paths
have no functions to score):

1. Read CC value
2. Read branch/line coverage % — if unavailable, treat as N/A (see fallback below)
3. Compute CRAP
4. Classify: ≤15 PASS / 16–30 WARN / >30 CRITICAL

**Coverage unavailable fallback**: do NOT substitute `coverage = 0`.
Instead, classify by CC alone using the following table and mark the score as `cov=N/A`:

| CC   | Fallback verdict | Rationale                                 |
| ---- | ---------------- | ----------------------------------------- |
| 1–5  | PASS             | Low complexity; low risk without data     |
| 6–10 | WARN             | Moderate complexity; coverage is needed   |
| ≥ 11 | CRITICAL         | High complexity; untested is unacceptable |

### Phase 2: Code Review via the Codex CLI

Delegate a full review to Codex by running `codex exec` over Bash. Write the prompt to a
file first, so that the placeholders below are substituted textually and nothing in the
prompt is re-interpreted by the shell:

<!-- dprint-ignore -->
```bash
PROMPT_FILE="$(mktemp)"
REVIEW_OUT="$(mktemp)"

cat >"$PROMPT_FILE" <<'CODEX_PROMPT'
<the prompt below, with every <placeholder> already filled in>
CODEX_PROMPT

if codex exec -s read-only --color never -o "$REVIEW_OUT" - <"$PROMPT_FILE" &&
  [[ -s "$REVIEW_OUT" ]]; then
  cat "$REVIEW_OUT"
else
  echo "CODEX_REVIEW_UNAVAILABLE"
fi
```

`-s read-only` lets Codex run `git diff` and read the tree while making it unable to
write, which matches this agent's read-only constraint. `-o` captures just the final
message, so no JSONL parsing is needed.

**Never `cat "$REVIEW_OUT"` unconditionally.** `mktemp` creates the file up front, so a
`codex exec` that fails at runtime leaves an empty file that `cat` would report with exit
status 0. A runtime failure is any non-zero exit: an API outage, a rate limit or an
invalid `--model`. Reading the file unguarded turns a failed second opinion into an empty
but apparently successful one. The `&& [[ -s ... ]]` guard above covers the non-zero exit
and the empty-output case, and `CODEX_REVIEW_UNAVAILABLE` routes to the degraded path below.

**Use plain `codex exec`, not `codex exec review`.** `codex exec review` picks the diff
scope itself (`--uncommitted` / `--base`), which would widen the review past the
`changed_files` this agent was given and break the scope constraint below. Enumerating
the files in the prompt keeps the review confined to them.

**When Codex is unavailable** — `codex` missing from `PATH`, `codex login status`
reporting logged out, or the run above printing `CODEX_REVIEW_UNAVAILABLE` — do NOT fail
the review. Emit the Phase 1 metrics, record
`REVIEW FINDINGS: codex unavailable — metrics only` in the report, and set the verdict
from the CRAP scores alone. A missing second opinion is a degraded review, not a blocked one.

Do not treat an empty or missing Codex result as "no findings". Absent findings and
findings that could not be obtained are different outcomes, and only the degraded path may report the second.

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

Combine metrics and Codex findings into a single report:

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

Return the full report to the caller (the bdd-coder skill, or bdd-coder-review).

| Verdict              | Caller action                                                          |
| -------------------- | ---------------------------------------------------------------------- |
| `PASS`               | Proceed to the next phase                                              |
| `PASS_WITH_WARNINGS` | Proceed, carrying the warnings into the caller's report                |
| `BLOCKED`            | Halt; present the CRITICAL findings and let the user decide next steps |

## Constraints

- Read-only: MUST NOT modify any source or test file.
- No commit: MUST NOT run `git add` or `git commit`.
- No implementation: findings are reported, not auto-fixed.
- Scope: review only the `changed_files` passed in — never widen the review beyond them.
  Spawned per task, `changed_files` covers a single `task_id`. Spawned from bdd-coder
  Phase 4 or `/bdd-coder:bdd-coder-review`, `changed_files` is an aggregate spanning
  several tasks and `task_id` may be `N/A`; both are valid.

## Reference

- CRAP formula and thresholds: [assets/test-quality.md](../../assets/test-quality.md)
- Test anti-patterns: [assets/testing-anti-patterns.md](../../assets/testing-anti-patterns.md)
