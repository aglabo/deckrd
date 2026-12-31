# Test ID Checker

Checks that test cases carry test IDs and belong to their group.
Also checks for duplicate IDs.
This applies to `ts`, `js`, and `dart`.
There, a case ID in a loop or an each table must also end with `-`.
Its branch follows there.
It reads one simple test style; it is not a language parser.

## Run

`<BDD_CODER_SKILL_DIR>` is the absolute path of the directory containing `SKILL.md`.
Run from the target repository:

```bash
bash "<BDD_CODER_SKILL_DIR>/scripts/check-test-ids.sh" [--lang <lang>[,<lang>...]]
```

- `--lang=<list>` also works. Default: `sh` only.
- `-h` / `--help`: print usage, exit 0.
- Unknown option, extra argument, or unknown language: exit 1, no check.
- An empty `--lang` element (as in `sh,`) is an unknown language.
- Scans the git toplevel of the current directory.
- On Windows, WSL is required. The script re-runs itself in WSL.
  Without a working WSL, it exits 1 with a message that says how to fix it.
- A long scan prints [progress lines](run-watched.md#progress-output) on stderr.

## Writing tests

A declaration is one line: a keyword at line start, then a quoted title holding the ID.

```text
describe('T-CFG-GI: getInstance', ...)
  it('[Normal] T-CFG-GI-01: returns the same instance', ...)
```

| `--lang`       | Files                                                                                                 | Group keyword                       | Case keyword             |
| -------------- | ----------------------------------------------------------------------------------------------------- | ----------------------------------- | ------------------------ |
| `sh` (default) | `*.spec.sh`                                                                                           | `Describe` `Context` `ExampleGroup` | `It` `Example` `Specify` |
| `ts`           | `*.spec.ts` `*.spec.tsx` `*.test.ts` `*.test.tsx`                                                     | `describe(`                         | `it(` `test(`            |
| `js`           | `*.spec.js` `*.spec.jsx` `*.spec.mjs` `*.spec.cjs` `*.test.js` `*.test.jsx` `*.test.mjs` `*.test.cjs` | `describe(`                         | `it(` `test(`            |
| `dart`         | `*.spec.dart`                                                                                         | `group(`                            | `test(` `testWidgets(`   |
| `go`           | `*_test.go`                                                                                           | `t.Run(`                            | `t.Run(`                 |

- Group ID: `T-` plus two or more `-`-joined segments of uppercase letters and digits.
- Case ID: the group ID declared last in the file plus `-<seq>` or `-<seq>-NN`.
  `<seq>` is `NN`, or 3 or more digits without a leading zero. `NN` is 2 digits.
  For IDs that end in 3 or more digits, see the exceptions in [Rules](test-id-check-syntax.md#rules).
- In `ts`, `js`, `dart`, a case title may start on the next line.
  That is the line after `it(`, `test(`, or `testWidgets(`.
  See [wrapped case declarations](test-id-check-syntax.md#wrapped-case-declarations).
- Table-driven cases: write the ID up to its sequence number. Expand only the branch,
  as `T-CFG-GI-03-${branch}`.

ID as written:

```text
Outside a loop block                 : T-([A-Z0-9]+-)+[A-Z0-9]+-?   the last - is optional
In a loop (ts, js, dart), each table : T-([A-Z0-9]+-)+[A-Z0-9]+-    the last - is required
```

## What is checked

| No | Error                                                                              | Fix                                                |
| -- | ---------------------------------------------------------------------------------- | -------------------------------------------------- |
| 1  | A case declaration whose title holds no case ID                                    | Write the case ID literally in the title           |
| 2  | A case ID that is not the group ID declared last in the file plus `-<seq>[-NN]`    | Match the case ID to the group above it            |
| 3  | A group ID or a case ID declared twice among the checked files                     | Use another sequence number or target abbreviation |
| 4  | A selected language with no test file, or with no group ID                         | Check `--lang` and the file names                  |
| 5  | A listing that fails, or a test file that cannot be read                           | Check the path and its permissions                 |
| 6  | In `ts`, `js`, `dart`: a case ID in a `for` or `forEach` block without a final `-` | End the ID with `-` and add the branch variable    |
| 7  | In `ts`, `js`: a case ID in an `it.each` / `test.each` title without a final `-`   | End the ID with `-` and add the table variable     |
| 8  | In `ts`, `js`: an `it.each` / `test.each` form the checker cannot read             | Use a supported form                               |

- Errors 4 and 5 aside, errors name the file and line (the keyword line for a wrapped declaration).
  Error 4 names the language.
  Error 5 names the file or language.
- Error 6 reads `case ID without a variable branch in a loop: <ID>`.
- Exits 1 after reporting all errors. Without errors, exits 0 with counts of files, group IDs, and case IDs.

## More documents

Read only when needed.

| Document                                                 | Read it when                                                           |
| -------------------------------------------------------- | ---------------------------------------------------------------------- |
| [test-id-check-syntax.md](test-id-check-syntax.md)       | An error is unclear, a loop or wrapped declaration is involved, limits |
| [test-id-check-extending.md](test-id-check-extending.md) | Changing the checker, adding a language, requirements                  |
| [test-abbr-check.md](test-abbr-check.md)                 | Checking target abbreviations are unique (another script)              |
