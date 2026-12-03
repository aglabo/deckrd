# Test Abbreviation Checker

Checks that every target abbreviation is declared only once in the project.

## Run

`<BDD_CODER_SKILL_DIR>` is the absolute path of the directory containing `SKILL.md`.
Run from the target repository:

```bash
bash "<BDD_CODER_SKILL_DIR>/scripts/check-test-abbrs.sh"
```

`-h` or `--help` prints the usage and exits 0.
Any other argument exits 1 and runs no check.

## What is read

Every module declaration, `<docs_dir>/**/workspaces/module/module.md`.
`<docs_dir>` is `docs/.deckrd` by default (see [Docs directory](#docs-directory)).
The abbreviation table is under the heading `## テスト対象の略語`.
The first column holds the abbreviation in backquotes.

- A heading is a line of one or more `#` followed by a space or a tab.
  Spaces and tabs at its end are ignored. The table ends at the next heading.
- Lines inside a fenced code block, opened with three backquotes or tildes, are not read.
  A line of backquotes opens no block when another backquote follows on it (inline code).

No test file is read.

## What is checked

Each abbreviation appears exactly once across all module declarations.

It fails when:

- An abbreviation appears twice, in one table or in two
- The declarations cannot be listed, or one cannot be read
- A declaration ends inside a fenced code block
- No abbreviation is found

The error names the abbreviation and the declarations that hold it.
The script exits 1 after it reports all duplicates.
It exits 0 with a count of abbreviations and declarations when there is no error.

The tables are not compared with the tests.

## Scan root

The git toplevel of the current directory.
The current directory itself is scanned outside a git repository, or when git is not installed.
Override with `TEST_ID_CHECK_ROOT`; git is then not called.

Any other git failure, such as `detected dubious ownership`, exits 1 and runs no check.
The error is one line: `Error: cannot find the git toplevel: <first line of the git message>`.

## Docs directory

Module declarations are read from the first of these that is set. An empty value counts as unset.

1. `MODULE_DOCS_SUBDIR` (explicit override)
2. `DECKRD_DOCS`
3. `DECKRD_DOCS_DIR`
4. `docs/.deckrd`

A relative path is relative to the scan root; `PROJECT_ROOT` is not used. An absolute path is used as is.
A value of `DECKRD_DOCS` or `DECKRD_DOCS_DIR` that starts with `~` exits 1 and runs no check.
Only the value in use is checked, and none is checked when `MODULE_DOCS_SUBDIR` is set.
