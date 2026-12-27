---
title: "Deckrd Rule: Test and Lint Execution Path"
description: "Run tests, lint, and formatting through project-defined scripts"
version: 2.4.0
---

## Deckrd Rule: Test and Lint Execution Path

**Run tests, lint, and formatting through the project-defined scripts**.
**Do not start the underlying tools directly**.
Direct runs drop script settings and differ from CI.

To run one file, narrow it via script arguments.

## Which tests to run

- While implementing (Red, Green, Refactor), run only the changed or added test files.
- Run the whole suite once per run, in the Phase 4 quality gate of bdd-coder.
  That run covers changes to shared libraries and scripts.

## Commands that may stall

Run every command that may stall through `run-watched.sh`.
The script is in the `scripts/` directory of the deckrd and bdd-coder skills.

```bash
bash "<skill_dir>/scripts/run-watched.sh" [--timeout SEC] [--stdin-file FILE] -- <command> [args...]
```

- The default time limit is 600 seconds, on total run time.
  Pick a limit longer than a healthy run.
- Run a command that can exceed the time limit of your shell tool in the background.
- Never wait on a command silently.
  Do not abandon a background run that keeps printing before its limit.
- Retry a command stopped at the limit (exit code 124 or 137) at most once.
- Without `--stdin-file`, the command reads stdin from `/dev/null`.
  With `--stdin-file FILE`, it reads the contents of FILE.
- `generate-doc.sh` has its own time limit and reads stdin: do not wrap it.

## Windows: WSL required

On Windows, these runs require WSL:

- shell tests
- the check scripts `check-test-ids.sh` and `check-test-abbrs.sh`
- modified or added shell scripts, when you run them to verify their behavior

The check scripts re-run themselves in WSL.
Start modified or added scripts in WSL yourself.
When WSL does not work, the run fails. Fix WSL. Never fall back to Git Bash.
Do not set `SHELLSPEC_NO_WSL`.
AI calls, such as `codex exec`, do not require WSL.

## Project commands

Fill in this table right after `init`.
Until then, check the task definitions before running tests or lint.
Examples: `package.json` scripts, `Makefile`, `justfile`, `Taskfile`.

| Purpose      | Command to run | Never run directly |
| ------------ | -------------- | ------------------ |
| Unit test    |                |                    |
| Lint (code)  |                |                    |
| Lint (docs)  |                |                    |
| Format check |                |                    |
| Format fix   |                |                    |

Example:

| Purpose      | Command to run           | Never run directly                      |
| ------------ | ------------------------ | --------------------------------------- |
| Unit test    | `pnpm run test:sh`       | `shellspec`, `runners/run-shellspec.sh` |
| Lint (docs)  | `pnpm run lint:markdown` | `markdownlint`, `runners/run-*.sh`      |
| Format check | `dprint check`           | —                                       |

## Common Rationalizations

| Excuse                                                  | Rebuttal                                                                                    |
| ------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| It is only one file, so I will call the tool directly   | That run drops the configuration and target scope. Narrow to one file with script arguments |
| The script is slow, so I will run its contents directly | Slowness is something to optimize, not a reason to bypass                                   |
| I read what the script does, so it is the same          | That was only its content when you read it. Scripts get updated                             |
