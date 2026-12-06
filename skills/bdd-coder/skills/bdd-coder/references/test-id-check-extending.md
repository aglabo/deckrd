# Test ID Checker: Extending

Read only to change the checker or add a language. To run it, see [test-id-check.md](test-id-check.md).

## Layout

| Path                                                  | Content                                          |
| ----------------------------------------------------- | ------------------------------------------------ |
| `scripts/check-test-ids.sh`                           | Command line, plugin loading, file listing       |
| `scripts/check-ids/languages.sh`                      | The language table: the plugin of each language  |
| `scripts/check-ids/plugins/<id>-id-checker.plugin.sh` | Plugins: how the lines of a language are read    |
| `scripts/check-ids/libs/`                             | Reading, counting and checking, for this checker |
| `scripts/libs/`                                       | Shell libraries shared with other scripts        |

Paths resolve relative to `check-test-ids.sh` or the plugin. Nothing is sourced from the checked repository.

## Adding a language

1. Add `scripts/check-ids/plugins/<id>-id-checker.plugin.sh`.
2. Add one row, `[<lang>]=<id>`, to the table in `scripts/check-ids/languages.sh`:

```bash
declare -gA LANG_PLUGIN=([sh]=sh [ts]=tsjs [js]=tsjs [dart]=dart [go]=go)
```

Only the table defines `--lang` values; a plugin without a row is not selectable.

A plugin loads its libraries, defines a line handler, and sets two values keyed by `<lang>`.
One plugin may serve several languages (`tsjs` for `ts` and `js`); it must set both values for each.

```bash
. "${BASH_SOURCE[0]%/*}/../libs/report.lib.sh" || return 1
. "${BASH_SOURCE[0]%/*}/../libs/test-id.lib.sh" || return 1
. "${BASH_SOURCE[0]%/*}/../libs/declaration.lib.sh" || return 1

declare -g _TSJS_GROUP_PATTERN="^[[:blank:]]*(describe)[(]${_QUOTE}(.*)"
declare -g _TSJS_CASE_PATTERN="^[[:blank:]]*(it|test)[(]${_QUOTE}(.*)"
declare -g _TSJS_CASE_START_PATTERN='^[[:blank:]]*(it|test)[(]'

check_tsjs_line() {
  track_loop_block "$2" '//'
  count_line_declaration "$1" "$2" "$_TSJS_GROUP_PATTERN" "$_TSJS_CASE_PATTERN" "$_TSJS_CASE_START_PATTERN" "${3-}"
}

LANG_FILES[ts]='*.spec.ts *.spec.tsx *.test.ts *.test.tsx'
LANG_HANDLER[ts]=check_tsjs_line
LANG_FILES[js]='*.spec.js *.spec.jsx *.spec.mjs *.spec.cjs *.test.js *.test.jsx *.test.mjs *.test.cjs'
LANG_HANDLER[js]=check_tsjs_line
```

| Table          | Value                                |
| -------------- | ------------------------------------ |
| `LANG_FILES`   | File name globs, separated by spaces |
| `LANG_HANDLER` | The name of the line handler         |

Handler contract:

- Called for each line with `<file>:<line number>`, the line, and the next line.
  The next line is the last argument. It is empty for a file's last line.
- Must return 0, else the checker stops with no message (`set -e`).
- Everything that differs between languages belongs in the plugin. Libraries do not branch on language.

| Function                  | Library              | Use                                                                                                                   |
| ------------------------- | -------------------- | --------------------------------------------------------------------------------------------------------------------- |
| `count_line_declaration`  | `declaration.lib.sh` | Read a line with three patterns and count it. Optional 6th argument (next line) reads a wrapped title                 |
| `read_declaration`        | `declaration.lib.sh` | Read a line as a declaration, without counting it                                                                     |
| `count_group_declaration` | `declaration.lib.sh` | Count a group ID. A title without one adds nothing                                                                    |
| `count_case_declaration`  | `declaration.lib.sh` | Count a case ID, or report that there is none                                                                         |
| `parse_title_id`          | `test-id.lib.sh`     | Read a title's ID and group/case kind. Set `_ID_TRAILING_HYPHEN` if the ID as written ends with `-`                   |
| `track_loop_block`        | `test-id.lib.sh`     | Track `for` and `forEach` blocks. Optional 2nd argument is the line comment marker; without it, no comment is dropped |

- The three patterns are extended regular expressions. They match, in order:
  - a group declaration
  - a case declaration
  - a line starting with a case keyword
- The first two end with the quote and the rest of the line, as `${_QUOTE}(.*)`.
- The third decides when a case keyword without a title is reported.
  `sh` accepts a space, a tab, or the line end after it.
- A [wrapped case declaration](test-id-check-syntax.md#wrapped-case-declarations) has more conditions.
  The line must end with `(`.
  The third pattern must match the whole line, aside from the CR of a CRLF line.
- Without the next line, `count_line_declaration` reads no declaration as wrapped.
- `read_declaration` reads one line only, so no wrapped titles. The `go` plugin calls it directly.
- Write a literal `.` in a keyword as `[.]`, such as `t[.]Run`.
- When a group and a case are the same call, the handler tells them apart.
  See the `go` plugin, which uses the ID form.
- Plugins share one shell: put the plugin ID in handler and pattern names.
- A plugin is loaded once for each of its selected languages. Declare nothing `readonly`.

For the loop check ([error 6](test-id-check.md#what-is-checked)):

- Call `track_loop_block` for each line in order, before counting that line's declaration.
- `count_case_declaration` reports the error when both hold:
  - `_IN_LOOP` is non-empty.
  - `_ID_TRAILING_HYPHEN` is empty.
- A handler that never calls `track_loop_block` gets no loop check, as in `sh` and `go`.
- `read_file_lines` resets the state per file with `group_id_reset` and `loop_block_reset`. Plugins do not call them.

Loading:

- Only the selected languages' plugins are loaded.
- A selected plugin that is missing or fails to load exits 1 and runs no check.
  So does an empty `LANG_FILES`, or a `LANG_HANDLER` naming no defined function.

## Requirements

Required commands:

- `bash` 4.3+
- `grep`, `sed`, `sort`, `find`

`rg` and `git` are used when present.
