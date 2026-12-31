# Test ID Checker: Syntax and Limits

Reference for [test-id-check.md](test-id-check.md).

## Rules

- A keyword starts its line; only spaces and tabs may precede it. A UTF-8 byte order mark at file start is ignored.
- The title literal starts right after the keyword with `'`, `"`, or a backquote.
  - `sh`: spaces or tabs separate keyword and quote.
  - Wrapped case declaration: it starts the next line, after optional spaces and tabs.
  - A keyword followed by anything else (e.g. `It=1`) is not a declaration. Line end is allowed.
- The title ends at the next quote of the same kind. Later text is not read.
- The ID is the title's first word starting like `T-<segment>-`. Words may precede it, such as
  `Then: [Normal]`, separated by spaces or tabs.
- The ID ends at the first character other than a letter, a digit, or `-`.
  `T-CFG-GI-01:` and `T-CFG-GI-01_x` both read as `T-CFG-GI-01`.

An ID is `T-` plus two or more `-`-joined segments of uppercase letters and digits.

| ID    | Form                         | Example       |
| ----- | ---------------------------- | ------------- |
| Group | Any ID that is not a case ID | `T-CFG-GI`    |
| Case  | `<group form>-<seq>[-NN]`    | `T-CFG-GI-01` |

- A case ID ends with `-<seq>` or `-<seq>-NN` after at least two segments.
  `<seq>` is `NN` (2 digits), or 3 or more digits without a leading zero (`100`, not `0100`).
- `T-ABC-10-100` is a group ID. Its last number is read as a too-long branch.
  This applies when the segment before it is a number of 2 or more digits. `T-ABC-F12-100` is a case ID.
  With a branch number, `T-ABC-10-100-01` is a case ID.
- `T-API-ERR-404` is a case ID, so it cannot be a group ID. `T-API-404` is a group ID.
- A word with other characters (e.g. `T-CFG-GI-01a`) is not an ID.
- Segment length is not limited.

## Wrapped case declarations

A case title may start on the line after its keyword:

```text
it(
  'T-CFG-GI-01: returns the same instance',
```

- The keyword line ends right after the `(` of `it(` / `test(` (`ts`, `js`) or `test(` / `testWidgets(` (`dart`).
  Even spaces or tabs after the `(` stop the wrapping. The CR of a CRLF line is ignored.
- The next line starts, after optional spaces and tabs, with a string literal, read as the title.
  Only that line is read: a blank line before the literal stops the wrapping.
- Only plain literals (`'`, `"`, backquote). Dart raw (`r'...'`) and triple-quoted (`'''...'''`) strings are not
  titles: error 1, on either line.
- A case keyword with no title literal on its line and not wrapped this way is error 1 (`no case ID`).
- Wrapped titles get the same checks (errors 1 to 3 and 6 in [What is checked](test-id-check.md#what-is-checked)).
  Errors name the keyword line.
- `go` does not read wrapped titles.
  A line that is only `t.Run(` (leading spaces or tabs allowed) is error 1 (`no case ID`).
- Neither does `sh`: an `It` line without a title is error 1, even if the next line starts with a quote.

## Table-driven cases

Write the ID up to its sequence number literally and expand only the branch.
A trailing `-` is dropped, so each of these reads as `T-CFG-GI-03`:

```text
It "T-CFG-GI-03-${branch}: ..."
it(`T-CFG-GI-03-${branch}: ...`, ...)
t.Run("T-CFG-GI-03-"+tc.name, ...)
```

ID as written, by location:

```text
Outside a loop block                 : T-([A-Z0-9]+-)+[A-Z0-9]+-?   the last - is optional
In a loop (ts, js, dart), each table : T-([A-Z0-9]+-)+[A-Z0-9]+-    the last - is required
```

- In both, a case ID also ends with `-<seq>` or `-<seq>-NN` before that last `-`.
- Text right after the last `-` is part of the ID if it is letters, digits, or `-`.
  So `T-CFG-GI-03-case-${n}` is error 1 in both.
- The blocks are those of `for (...) {`, `for await (...) {`, `await for (...) {` (see [Loop blocks](#loop-blocks)).
  Cases after a block are unaffected.

| Title in the block, as written | Result                                                                    |
| ------------------------------ | ------------------------------------------------------------------------- |
| `T-CFG-GI-03-$branch`          | Pass                                                                      |
| `T-CFG-GI-03-${row.branch}`    | Pass                                                                      |
| `T-CFG-GI-03-02-${x}`          | Pass                                                                      |
| `'T-CFG-GI-03-' + branch`      | Pass                                                                      |
| `T-CFG-GI-03-: title`          | Pass: no variable is looked for after the `-`                             |
| `T-CFG-GI-03`                  | [Error 6](test-id-check.md#what-is-checked): no last `-`                  |
| `T-CFG-GI-03-01`               | [Error 6](test-id-check.md#what-is-checked): a fixed branch is not enough |

## Loop blocks

`for` blocks are found line by line, without parsing or brace counting.

- A `for` line starts with `for (`, `for await (`, or `await for (`, after optional spaces and tabs.
  The space before `(` is optional (`for(`).
- A `for` line ending with `{` opens a block.
- Any other `for` line starts a header that may span lines:
  - The block opens at a line starting with `)`, `]`, or `}` at the `for` line's indentation and ending with `{`.
  - Blank and deeper lines before it are skipped.
  - Any other line drops the header. Another `for` line, at any depth, replaces it.
- A block ends at a line starting with `}` at the `for` indentation and not ending with `{`.
  So `} else {` does not end it.
- Other lines do not change the block. An inner `for` loop is part of the outer block.

## Declarations and errors

- A group declaration without an ID (e.g. `Describe 'When: ...'`) is allowed.
- A case ID in a group declaration title declares nothing: not counted, not duplicate-checked. `go` reads it as a case.
- `go` declares groups and cases with `t.Run(`; the ID form tells them apart.
  So every `t.Run(` line needs a group or case ID.
- A case keyword needs a title literal right after it.
  In a [wrapped case declaration](#wrapped-case-declarations), it may be on the next line.
  Anything else (e.g. a variable title) is error 1.
- Wrapped case declaration with a title literal on the next line:
  - `ts`, `js`, `dart`: not error 1 for being wrapped.
  - `go`, `sh`: error 1.

## Each tables

`ts` and `js` only. `it.each` and `test.each` declare one case.

- One line: `it.each(rows)('T-A-B-01-%s: ...', fn)`, with or without type arguments.
- A table: the line ends with `([` or a backtick.
  It closes at the same indentation with `])(` or `` `( ``, also after `as const` or `satisfies T[]`.
- The title may be on the closing line or on the next line.
- Any other `it.each` / `test.each` line is an error (`unsupported ... each form`).
- A row containing `)(` on the keyword line can be misread as the end of the rows.

## What is not checked

### Lines that are not declarations

Their IDs are not read, and duplicates among them are not found.

- Derived keywords, such as `xIt` or `fit(`
- Modified calls, such as `it.skip(`, `it.only.each(` or `describe.each(`
- `it.each` after other code on the same line
- A call not at line start, such as `if !t.Run(`
- A wrapped group declaration (line ending with `describe(` or `group(`).
  The checker uses the previous group ID for its cases.
  They are error 2 unless the case ID also fits that group.

### Loop branch check

Limits of error 6, plus those of loop tracking in [Comments and strings](#comments-and-strings).

#### Scope

- `go` and `sh` are not covered. Their loop cases are expected to be written as `<testID>-{branch}` already.
- Only the ID's last `-` is checked, not a following variable: a literal `T-CFG-GI-03-: title` passes.
- Branch values are not read; duplicate values are not found.
- `for` blocks and `.forEach(` callback blocks are tracked, not `while` or `do`.
- A `forEach` block opens only on a line that has `.forEach(` and ends with `{`.
  An object literal there (`items.forEach({`) is also taken as a block.
- A `.forEach(` inside a string literal on that line is ignored.
  A lone quote outside a string, as in a regex literal, can hide a real one.

#### `for` shapes that open no block

Cases in these loops are not checked.

- A header whose closing line is indented deeper than the `for` line, such as `i++) {`.
  `dart format` can write a long header this way, such as a split `in` clause of `for-in` or `await for`.
  A header closed with `]) {` at the `for` indentation is checked.
- A `for` closing on its own line: `for (...) { ... }`
- A `for` without braces: `for (...) stmt;`
- An opening brace on its own line
- A `for` not at line start: `outer: for`, `else for`
- A `for` line ending in a block comment: `for (...) { /* note */`

#### Block end

Indentation is compared as written, spaces and tabs.
A block whose `}` is not at the exact `for` indentation stays open until a matching line or end of file.
Later cases can be false errors.

### Comments and strings

Lines inside comment blocks, multi-line strings, or heredocs are not told apart.
One starting with a keyword is read as a declaration.

Loop tracking reads them as code too:

- A `for (...) {` line there without its `}` opens a block.
  Later cases can then be false errors, not only missed.
- Inside a block, such a line may look like the closing `}`. It ends the block early.
  Later cases of the loop are not checked.

Only loop tracking drops line comments; declarations are read from the whole line.

- A line is cut from `//` to its end: `} // end` ends a block, and a `//` comment line counts as blank.
- A `//` in a URL (`http://...`) does not cut.
- Any other `//` in a string literal cuts, so such a `for` line may open no block.

## Scan root

- The git toplevel of the current directory. Outside a git repository, or without git, the current directory.
- Override with `TEST_ID_CHECK_ROOT`; git is then not called. No module declaration is read.
- Any other git failure (e.g. `detected dubious ownership`) exits 1 and runs no check.
  The error is one line: `Error: cannot find the git toplevel: <first line of the git message>`.
- Hidden directories and `node_modules` are not listed. With `rg`, ignored files are not listed either.
