# Test Abbreviation Checker

Checks that each target abbreviation is declared only once in the project.

## Run

`<BDD_CODER_SKILL_DIR>` is the absolute path of the directory containing `SKILL.md`.
Run from the target repository:

```bash
bash "<BDD_CODER_SKILL_DIR>/scripts/check-test-abbrs.sh"
```

`-h` or `--help` prints the usage and exits 0.
Any other argument exits 1 and runs no check.

On Windows, WSL is required. The script re-runs itself in WSL.
Without a working WSL, it exits 1 with a message that says how to fix it.

A long scan prints [progress lines](run-watched.md#progress-output) on stderr.

## What is read

- Files: every module declaration, `<docs_dir>/**/workspaces/module/module.md`. No test file is read.
- `<docs_dir>`: `docs/.deckrd` by default (see [Docs directory](#docs-directory)).
- Table: under `## Test target abbreviations`, or the legacy `## テスト対象の略語`.
  The first column holds the abbreviation in backquotes.
- Heading: one or more `#` followed by a space or tab. Trailing spaces and tabs are ignored.
  The table ends at the next heading.
- Fenced code blocks (opened with three backquotes or tildes) are skipped.
  A line of backquotes opens no block when another backquote follows on it (inline code).

## What is checked

Each abbreviation appears exactly once across all module declarations.
The tables are not compared with the tests.

It fails when:

- An abbreviation appears twice, in one table or in two
- The declarations cannot be listed, or one cannot be read
- A declaration ends inside a fenced code block
- No abbreviation is found

The error names the abbreviation and the declarations that hold it.
Exit 1 after reporting all duplicates.
Exit 0 with a count of abbreviations and declarations when there is no error.

## Scan root

- `TEST_ID_CHECK_ROOT` overrides; git is then not called.
- Otherwise the git toplevel of the current directory.
- Outside a git repository, or without git, the current directory.
- Any other git failure (such as `detected dubious ownership`) exits 1 and runs no check. The error is one line:
  `Error: cannot find the git toplevel: <first line of the git message>`.

## Docs directory

The first set value wins. An empty value counts as unset.

1. `MODULE_DOCS_SUBDIR` (explicit override)
2. `DECKRD_DOCS`
3. `DECKRD_DOCS_DIR`
4. `docs/.deckrd`

- A relative path is relative to the scan root; `PROJECT_ROOT` is not used.
  An absolute path is used as is.
- A `DECKRD_DOCS` or `DECKRD_DOCS_DIR` value starting with `~` exits 1 and runs no check.
- Only the value in use is checked, and none is checked when `MODULE_DOCS_SUBDIR` is set.
