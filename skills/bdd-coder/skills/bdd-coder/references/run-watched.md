---
title: "Commands that may stall"
description: "Run them through run-watched.sh, watch background runs, and read the progress output"
version: 1.1.0
---

## Commands that may stall

Run every command that may stall through `scripts/run-watched.sh`.
Examples are tests with coverage, lint, and type check.
The check scripts and `codex exec` are also examples.

```bash
bash "<skill_dir>/scripts/run-watched.sh" [--timeout SEC] [--stdin-file FILE] -- <command> [args...]
```

- `<skill_dir>` is the absolute path of the directory containing `SKILL.md`.
- The default time limit is 600 seconds.
- The limit is on total run time. Silence is not judged.
- The command's output and exit code pass through.
- Without `--stdin-file`, the command reads stdin from `/dev/null`.
- With `--stdin-file FILE`, the command reads the contents of FILE as stdin.
  It reaches EOF at the end of the file:

  ```bash
  bash "<skill_dir>/scripts/run-watched.sh" --stdin-file "<input file>" -- <command> [args...]
  ```

- `--stdin-file` without a value exits 2 and runs nothing.
  So does a FILE that is missing, not a regular file or not readable.
- `--stdin-file` does not change the time limit, the output, or the exit codes.
- It does not enter WSL by itself.
  On Windows, shell tests still go through the project's test script.
  The check scripts re-run themselves in WSL.

## Exit codes

| Code       | Meaning                                                                |
| ---------- | ---------------------------------------------------------------------- |
| 124        | The time limit was reached                                             |
| 137        | The time limit was reached and KILL was needed (Linux/WSL)             |
| 2          | Bad options, nothing was run. The command itself can also exit with 2  |
| 126 or 127 | The command could not be run                                           |
| Other      | The exit code of the command. The script header lists the signal codes |

## Watching a run

- Pick a time limit longer than a healthy run. Raise `--timeout` for a long run.
- Run a command that can exceed the time limit of your shell tool in the background.
- Never wait on a command silently. Say what is running and check its output.
- Do not abandon a background run that keeps printing before its time limit.
- Retry a command stopped at the limit (exit code 124 or 137) at most once.
  If it is stopped again, report it and do not run it a third time.

## Progress output

`check-test-ids.sh` and `check-test-abbrs.sh` print progress lines on stderr while they scan:

```text
[progress] <step> <n>/<m>
```

- A line is printed when 10 seconds have passed since the last one. A short run prints none.
- `DECKRD_PROGRESS_INTERVAL` sets the interval in seconds. `0` prints at every step.
- Result lines on stdout and exit codes do not change.
