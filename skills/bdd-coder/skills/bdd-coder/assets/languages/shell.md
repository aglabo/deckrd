---
language: shell
aliases:
  - bash
---

<!-- markdownlint-disable line-length -->

# Shell Language Rules

## Build & Run

| Task  | Command                              |
| ----- | ------------------------------------ |
| Run   | `bash <script.sh>`                   |
| Check | `bash -n <script.sh>` (syntax check) |

## Quality Gates

| Gate     | Command                                      |
| -------- | -------------------------------------------- |
| Lint     | `shellcheck **/*.sh`                         |
| Format   | `shfmt -w **/*.sh`                           |
| Test     | project test script; else `shellspec` (req.) |
| Coverage | included in the above command                |

## Test Framework

| Item         | Value                     |
| ------------ | ------------------------- |
| Framework    | `ShellSpec`               |
| File pattern | `*.spec.sh`               |
| Run command  | `pnpm run test:sh`        |
| BDD mapping  | `Describe` / `It` / `The` |

### Test Structure

```bash
Describe "T-<scope>-<target>: <target>"
  Describe "Given: <context>"
    Describe "When: <action>"
      Describe "Then: [<task ID>] - <title>"
        It "[Normal] T-<scope>-<target>-01: <behavior>"
          When call function_name arg1 arg2
          The status should equal 0
          The output should include "expected"
        End
      End
    End
  End
End
```

## Project Conventions

| Item            | Value                                                    |
| --------------- | -------------------------------------------------------- |
| Extension       | `.sh`                                                    |
| Shebang         | `#!/usr/bin/env bash` (included in File Header Template) |
| Strict mode     | `set -euo pipefail` or `set -o pipefail`                 |
| Config files    | `.shellcheckrc`, `.editorconfig`                         |
| Package manager | `pnpm` (for ShellSpec runner scripts)                    |

## File Header Template

All new Shell scripts MUST begin with the file header.

Template: [templates/shell-header.tpl.sh](../templates/shell-header.tpl.sh)

### Placeholder Resolution

| Placeholder                           | How to resolve                                                                   |
| ------------------------------------- | -------------------------------------------------------------------------------- |
| `<path/from/project/root>`            | Relative path from the repository root. Use forward slashes.                     |
| `<one-line description of this file>` | Single-line summary from the task description or file purpose. No period at end. |

### Application Rules

- Apply to NEW files only. Never modify existing file headers.
- Put the header at line 1.
- Add `set -euo pipefail` immediately after the header block.
- Do not duplicate the shebang. The header includes it.

## Running Tests on Windows: WSL Required

On Windows, run shell tests in WSL.
Also run modified or added shell scripts in WSL when you verify their behavior.

- When WSL does not work, report `BLOCKED`. Never fall back to Git Bash.
- Do not set `SHELLSPEC_NO_WSL`.
- AI calls, such as `codex exec`, do not require WSL.

## Complexity and Coverage

- Complexity: count `if` / `case` / `while` / `for` / `&&` / `||` in each function.
- Coverage: use the `test-file` command of the ENV PROFILE, and count manually.

## Test Quality (Shell-specific)

Canonical host-safety, idempotency, and mock rules:
[../test-quality.md](../test-quality.md)

### Tempdir Isolation

Never write to `$HOME` or project root in tests. Use `mktemp -d`, clean up in `AfterEach`:

```bash
BeforeEach
  TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")"
End

AfterEach
  rm -rf "$TEST_DIR"
End
```

### Date / Time Injection

Never call `date` directly inside tested functions. Accept a timestamp as a parameter:

```bash
# Bad: non-idempotent
get_timestamp() { date +%s; }

# Good: inject; fall back to date only in the production entry point
get_timestamp() { echo "${1:-$(date +%s)}"; }

It "returns injected timestamp"
  When call get_timestamp "1704067200"
  The output should equal "1704067200"
End
```

### Environment Variable Isolation

Save and restore any environment variable a test changes:

```bash
BeforeEach
  _SAVED_HOME="$HOME"
  export HOME="$TEST_DIR"
End

AfterEach
  export HOME="$_SAVED_HOME"
End
```

## Project Detection

- `*.sh` source files (required)
- `.shellcheckrc` — ShellCheck configuration
- `shellspec.json` or `.shellspec` — ShellSpec configuration
- `pnpm-lock.yaml` — if using pnpm for test runner
