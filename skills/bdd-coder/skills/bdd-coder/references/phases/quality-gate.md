# Phase 4: Quality Gate

Run the global gates, then the code review. All must pass before Phase 5 starts.
Run each command now and read its full output; remembered or summarized results do not count.

| Gate       | Must pass                                            |
| ---------- | ---------------------------------------------------- |
| Lint       | 0 errors                                             |
| Type check | 0 errors                                             |
| Tests      | Whole suite ALL PASS (with coverage)                 |
| Test IDs   | No ID violation in this run's test files             |
| Abbrs      | No abbreviation violation in this run's test files   |
| Review     | code-reviewer returns `PASS` or `PASS_WITH_WARNINGS` |

On failure, analyze, fix, and re-run. After 3 failures, ask the user instead of continuing.

Run each gate command through `run-watched.sh` ([run-watched.md](../run-watched.md)).
Give the whole suite a `--timeout` longer than a healthy run.
A command stopped at the limit is retried at most once.

## Tests

Run the whole suite with the `test` command of the ENV PROFILE.
No other step of a run runs the whole suite.
Earlier steps run only the [task's test files](../roles/implementer.md#test-scope).

## Test ID and abbreviation checks

```bash
bash "<skill_dir>/scripts/run-watched.sh" -- bash "<skill_dir>/scripts/check-test-ids.sh" --lang <lang>[,<lang>...]
bash "<skill_dir>/scripts/run-watched.sh" -- bash "<skill_dir>/scripts/check-test-abbrs.sh"
```

- Both scan the whole repository. See [test-id-check.md](../test-id-check.md)
  and [test-abbr-check.md](../test-abbr-check.md).
- Both gates judge only this run's test files.
  These are the test files in the [Session scope](#session-scope).
- A violation in those files fails the gate. Fix it, then re-run.
  Change only IDs and titles, not test behavior. Run the tests again afterward.
  List the fixed files in the Phase 5 report.
- A duplicate fails the gate when one of those files declares it.
  This applies even if the error names another file.
  Fix the declaration in this run's file.
- These also fail the gate:
  - `no test file` or `no group ID`
  - A listing or read failure
  - An exit without an error message
- Do not edit files for any other violation. List it as a warning in the Phase 5 report.
  The gate passes even though the script exits 1.
- When the session scope is unknown (a resumed run that skipped Phase 3), edit nothing.
  If a check reports violations, show them and ask the user.
- Skip the ID check when the tests use none of these languages: `sh` / `ts` / `js` / `dart` / `go`.
- Skip the abbreviation check when no `module.md` declares an abbreviation.
- Report every skipped check with its reason. Never report a skipped check as passed.

## Code review

After every gate above Review passes, spawn **code-reviewer** **ONCE** ([Role](../roles/code-reviewer.md)).
It is one aggregate review over every file changed in Phase 3, not one per task.
In a [multi-task run](multi-task-run.md), some gates run once per group.
They are lint, type check, and the test ID and abbreviation checks.
After the last group, run the Tests gate once, then the code review once over every changed file.

| Input           | Value                                                                     |
| --------------- | ------------------------------------------------------------------------- |
| `skill_dir`     | This skill directory (absolute path)                                      |
| `local_dir`     | `DECKRD_LOCAL_DATA` (absolute path)                                       |
| `temp_dir`      | The temporary directory defined in `SKILL.md` (absolute path)             |
| `task_id`       | This invocation's Task ID, or `N/A` for multiple tasks                    |
| `changed_files` | Implementation files from the session scope                               |
| `test_files`    | Test files from that scope, split by the ENV PROFILE test-file convention |
| `env_profile`   | `<temp_dir>/deckrd-work/env-profile.md`                                   |
| `coverage_cmd`  | Coverage command from ENV PROFILE, narrowed to `test_files`               |

The Role defines CRAP thresholds. This aggregate CRAP gate is intentionally separate from the per-task one.
The per-task gate is in [implementer.md](../roles/implementer.md).
Do not remove either as a duplicate.

## Session scope

A resumed run that [skipped Phase 3](../session-resume.md#resume) has no reliable scope.
Do not spawn code-reviewer, and never report the review as `PASS`. The other gates still must pass.
Put `Code review: NOT RUN (resumed after Phase 3)` in the Phase 5 report.
Tell the user to run `/bdd-coder:bdd-coder-review`.

Otherwise, resolve in this order:

1. The union of the `CHANGED_FILES` lists Phase 3 collected.
2. Only if those lists are unavailable, use this.
   Take all working-tree changes.
   Subtract Phase 0's SESSION BASELINE from them.
   Here "all working-tree changes" means the merged, deduplicated output of:
   - `git diff --name-only`
   - `git diff --name-only --cached`
   - `git ls-files --others --exclude-standard` (new files)

   Keep deleted paths.

Never send the raw working-tree diff.

## Verdict

- `PASS`: Proceed to Phase 5.
- `PASS_WITH_WARNINGS`: Proceed and include the findings in the Phase 5 report. Do NOT rewrite Phase 3 statuses or
  `tasks.md` checkboxes.
- `BLOCKED`: Do NOT proceed. Present the CRITICAL findings and follow the Phase 3 [`BLOCKED`](dispatch.md#blocked)
  handling. Reduce CC or add tests.
