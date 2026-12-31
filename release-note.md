---
title: "deckrd v0.12.0 Release Note"
description: "Release Note: v0.12.0"
version: "0.12.0"
date: "2026-12-31"
summary:
  - "Windows now requires WSL for shell tests and the bdd-coder check scripts (breaking change)"
  - deckrd document generation rejects paths with spaces or non-ASCII characters (breaking change)
  - bdd-coder runs tests faster, and `run-watched.sh` stops commands that stall
breaking: true
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  -->

## deckrd v0.12.0 - 2026-12-31

In v0.12.0, `bdd-coder` runs fewer tests while it works on a task, and commands that stall are stopped by a time limit.
Windows now requires WSL, and some paths are no longer accepted, so please read the Migration section.

## Highlights

### WSL is required on Windows (deckrd / bdd-coder) - breaking change

- Shell tests and the `check-test-ids.sh` and `check-test-abbrs.sh` scripts run in WSL
  - WSL needs `bash`, `git`, `rg`, and `jq`
  - The check scripts move to WSL by themselves
- There is no fallback to Git Bash. The scripts fail when WSL does not work

### Stricter paths in document generation (deckrd) - breaking change

- Paths may contain only ASCII letters, digits, `+_.~:()@`, `/`, and `-`
- Document generation fails when one of these paths has a space or a non-ASCII character, such as Japanese
  - The project path, the document directory, and the output path
  - `HOME`, `TEMP`, `TMP`, and `XDG_CONFIG_HOME`
- The output path must be inside the deckrd document directory

### Faster task runs (bdd-coder)

- A task runs only its own test files. The whole test suite runs once at the end of the run
- In a multi-task run, consecutive tasks of the same Target are handled together,
  and the code is reviewed once after the last group

### Commands that stall are stopped (deckrd / bdd-coder)

- Added `run-watched.sh` to run a command under a time limit (600 seconds by default)
  - `--timeout` changes the limit, and `--stdin-file` passes a file as input
  - On Windows, the whole process tree is stopped
- The check scripts show their progress during a long scan.
  `DECKRD_PROGRESS_INTERVAL` sets the interval in seconds

### Choose the language per module (deckrd)

- Added `--prog` to `/deckrd module`
- A `--prog` that you give is also saved to the current session

## Other Changes

- Context passed to document generation is no longer expanded by the shell, so backticks and `$(...)` stay as written
  (deckrd)
- The harden review now lists DR proposals. Add the ones you want with `/deckrd dr --add` (deckrd)
- Fixed the `--ai-model` value being lost from the session (deckrd)
- Model names with a provider prefix now work, and a provider that does not match the model is rejected
- Invalid input is rejected before any file is written, such as an unknown AI model or a broken `module.md` (deckrd)
- Writing the test scope keeps the permissions of `module.md` (deckrd)
- `status` shows `none` when nothing is completed (deckrd)
- Fixed glob patterns with symbols such as `+` or `(` (deckrd / bdd-coder)
- `check-test-abbrs.sh` now reads indented table rows, fences in lists, and files with a BOM (bdd-coder)
- Up to 1000 `N-` IDs can be reserved at once (bdd-coder)

## Migration

- On Windows, install WSL with `bash`, `git`, `rg`, and `jq`. Do not set `SHELLSPEC_NO_WSL`.
- Check that the project path and the `HOME`, `TEMP`, and `TMP` directories have no spaces or non-ASCII characters.
  A Windows user name with a space or Japanese characters is a common case.
- The old `lang` and `language` settings for the programming language move to `prog` automatically.
