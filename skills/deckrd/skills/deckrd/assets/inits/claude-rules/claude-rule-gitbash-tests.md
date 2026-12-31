---
title: "Claude Rule: Git Bash Test Exceptions"
description: "The only tests that run in Git Bash on Windows, and when to run them"
version: 1.1.0
---

## Claude Rule: Git Bash Test Exceptions

On Windows, tests run in WSL.
Do not set `SHELLSPEC_NO_WSL` yourself.

> Note: the script `test:sh:gitbash`, the `--gitbash` option, and the test ID `T-LIB-LAF-54` are from the deckrd repository.
> In another project, read them as examples and use that project's own script and test IDs.

## Exception

Some cases need what only Git Bash on Windows gives, so they are skipped in WSL:

- `cygpath`, for drive-letter paths
- a file system that ignores letter case

Run them with this script:

```bash
pnpm run test:sh:gitbash
```

The script in `package.json` is the list of exception specs.
It passes `--gitbash` to the test runner.
The runner then uses Git Bash, with the temp directory under `%LOCALAPPDATA%\Temp`.
Use `--gitbash` only through this script.
A drive without hard link support makes `T-LIB-LAF-54` fail.

## When to run

- Run it on Windows when you change one of the listed specs or the script it tests.
- Run it in addition to the normal WSL run, not instead of it.
- A skipped case in this run is a failure to report.

## Adding a spec

Add a spec only when a case cannot run in WSL and needs Git Bash.
Add its path to the script, and tell the user.
