#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins/tsjs-id-checker.plugin.sh
# @(#) : ts and js plugin of the test case ID checker
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
# SC2154: the checker declares the tables, and declaration.lib.sh sets _QUOTE
# shellcheck shell=bash disable=SC2034,SC2154

# shellcheck source=../libs/report.lib.sh disable=SC1091
. "${BASH_SOURCE[0]%/*}/../libs/report.lib.sh" || return 1
# shellcheck source=../libs/test-id.lib.sh disable=SC1091
. "${BASH_SOURCE[0]%/*}/../libs/test-id.lib.sh" || return 1
# shellcheck source=../libs/declaration.lib.sh disable=SC1091
. "${BASH_SOURCE[0]%/*}/../libs/declaration.lib.sh" || return 1

declare -g _TSJS_GROUP_PATTERN="^[[:blank:]]*(describe)[(]${_QUOTE}(.*)"
declare -g _TSJS_CASE_PATTERN="^[[:blank:]]*(it|test)[(]${_QUOTE}(.*)"
declare -g _TSJS_CASE_START_PATTERN='^[[:blank:]]*(it|test)[(]'
# The start of an each declaration: indentation and keyword
declare -g _TSJS_EACH_PATTERN='^([[:blank:]]*)(it|test)[.]each([^[:alnum:]_$.]|$)'
# An each keyword line that leaves its table open
declare -g _TSJS_EACH_OPEN_PATTERN='([(][[][[:blank:]]*(//.*)?|`[[:blank:]]*)$'
# The line that closes an each table, after the indentation of its keyword line
declare -g _TSJS_EACH_CLOSE_PATTERN='([]]([[:blank:]]+(as|satisfies)[[:blank:]]+[^()]*)?[)]|`)[(](.*)'
# A line that abandons an open each table, unless indented deeper than its keyword line
declare -g _TSJS_EACH_STOP_PATTERN='^([[:blank:]]*)([])}]|(describe|it|test)[(.])'
# The end of the rows of a one-line each declaration, before its title
declare -g _TSJS_EACH_TITLE_PATTERN="[)\`][(][[:blank:]]*(${_QUOTE}|\$)"
# The text after "(" that holds no title, so the title is on the next line
declare -g _TSJS_EACH_NO_TITLE_PATTERN='^[[:blank:]]*(/[*]([^*]|[*]+[^*/])*[*]+/[[:blank:]]*)*(//.*)?$'
# The location of the keyword line of the open each table, empty outside a table
declare -g _TSJS_EACH_AT=''
# The keyword and the indentation of the open each table
declare -g _TSJS_EACH_KEYWORD='' _TSJS_EACH_INDENT=''

#
# @description Count the case of an each declaration and check its ID, which must end
#   with '-'. The loop check of count_case_declaration does not apply
# @arg $1 string The file and line number of the keyword line
# @arg $2 string it or test
# @arg $3 string The text after "(" of the title argument
# @arg $4 string The next line, which holds the title when $3 holds only blanks and
#   comments (_TSJS_EACH_NO_TITLE_PATTERN)
# @set _TITLE The title, empty without a quoted literal (global)
# @set _ID, _ID_KIND, _ID_TRAILING_HYPHEN, _COUNTS, _DECLARED From
#   count_case_declaration (global)
# @stderr The errors of count_case_declaration, or a case ID without a trailing '-'
# @exitcode 0 always
#
_count_tsjs_each() {
  local _IN_LOOP='' title="$3"
  [[ ! $title =~ $_TSJS_EACH_NO_TITLE_PATTERN ]] || title="$4"
  _TITLE=''
  [[ ! $title =~ ^[[:blank:]]*${_QUOTE}(.*) ]] || set_captured_title
  count_case_declaration "$1" "$_TITLE"
  if [[ $_ID_KIND == case && -z $_ID_TRAILING_HYPHEN ]]; then
    report_error "$1: case ID without a trailing '-' in $2.each: $_ID"
  fi
}

#
# @description Read a line as a part of an each declaration: a line of the open table,
#   or an it.each or test.each keyword line. A line matching _TSJS_EACH_STOP_PATTERN,
#   indented no deeper than the keyword line and not closing the table, abandons the
#   open table: the table is reported at its keyword line, and the line is then read
#   as if no table were open
# @arg $1 string The file and line number of an error
# @arg $2 string The line, without a trailing CR
# @arg $3 string The next line
# @set _TSJS_EACH_AT, _TSJS_EACH_KEYWORD, _TSJS_EACH_INDENT The open table (global)
# @stderr The errors of _count_tsjs_each, or an unsupported each form
# @exitcode 0 The line belongs to an each declaration
# @exitcode 1 The line does not, even when it abandoned a table
#
_read_tsjs_each_line() {
  local keyword indent
  if [[ -n $_TSJS_EACH_AT ]]; then
    if [[ $2 =~ ^"$_TSJS_EACH_INDENT"$_TSJS_EACH_CLOSE_PATTERN ]]; then
      _count_tsjs_each "$_TSJS_EACH_AT" "$_TSJS_EACH_KEYWORD" "${BASH_REMATCH[-1]}" "$3"
      _TSJS_EACH_AT=''
      return 0
    fi
    [[ $2 =~ $_TSJS_EACH_STOP_PATTERN ]] || return 0
    ((${#BASH_REMATCH[1]} <= ${#_TSJS_EACH_INDENT})) || return 0
    report_error "$_TSJS_EACH_AT: unsupported $_TSJS_EACH_KEYWORD.each form"
    _TSJS_EACH_AT=''
  fi
  [[ $2 =~ $_TSJS_EACH_PATTERN ]] || return 1
  indent="${BASH_REMATCH[1]}" keyword="${BASH_REMATCH[2]}"
  if [[ $2 =~ $_TSJS_EACH_TITLE_PATTERN ]]; then
    # The leftmost match, so a call later on the line is not taken for the title.
    # A match at the line end leaves no title, whatever ")(" stands before it
    local title=''
    [[ -z ${BASH_REMATCH[1]} ]] || title="${BASH_REMATCH[1]}${2#*"${BASH_REMATCH[0]}"}"
    _count_tsjs_each "$1" "$keyword" "$title" "$3"
  elif [[ $2 =~ $_TSJS_EACH_OPEN_PATTERN ]]; then
    _TSJS_EACH_AT="$1" _TSJS_EACH_KEYWORD="$keyword" _TSJS_EACH_INDENT="$indent"
  else
    report_error "$1: unsupported $keyword.each form"
  fi
}

#
# @description Report an each table that is still open at the end of a file, as it
#   has no title, and forget it. read_file_lines calls this after the last line
# @noargs
# @set _TSJS_EACH_AT Empty (global)
# @set _COUNTS The count of errors (global)
# @stderr No case ID, at the keyword line
# @exitcode 0 always
#
check_tsjs_line_end() {
  [[ -n $_TSJS_EACH_AT ]] || return 0
  report_error "$_TSJS_EACH_AT: no case ID"
  _TSJS_EACH_AT=''
}

#
# @description Count the declaration of a line, if it is one, and check its ID.
#   Only spaces and tabs may precede a keyword, and "(" stands between a keyword
#   and the quote of its title. Without a title literal, a case keyword declares a
#   case only before "(".
#   When a line ends with "it(" or "test(" and the next line starts, after spaces
#   and tabs, with a string literal, that literal is the title, and errors point at
#   the line of the keyword. A wrapped describe( is not read.
#   Every line, a declaration or not, first goes to track_loop_block with the line
#   comment marker '//', so call it with each line of a file in order. In a loop
#   block (a for block or a forEach callback block), a case ID of ts and js needs
#   a variable branch: the ID must be written with a trailing '-', as
#   `T-A-B-01-${name}`. Which lines make a loop block, and the known limits, are
#   those of track_loop_block.
#   A line that starts with it.each or test.each declares one case. Supported:
#   - One line: it.each(rows)('title' or it.each`...`('title', with or without type
#     arguments; blanks may precede the title
#   - A line ending with ")(" or "`(", with the title on the next line
#   - A table opened by "([" (blanks or a // comment may follow) or by a backtick
#     (blanks may follow), and closed at the indentation of the keyword line by
#     "])(", "] as const)(", "] satisfies T[])(" or "`(", with the title there or on
#     the next line. Its lines are not read as declarations. Only blanks, /* */
#     comments on that line and a // comment may follow the "(" of a title on the
#     next line
#   An open table is abandoned, and reported as an unsupported form, by a line that
#   is not indented deeper than the keyword line, is not a closing line above, and
#   starts, after blanks, with "]", ")", "}", or with describe, it or test followed
#   by "(" or ".". That line is then read as an ordinary line.
#   Any other it.each or test.each line is reported as an unsupported form. The case
#   ID must end with '-', in a loop block or not, and errors point at the keyword
#   line. A table still open at the end of the file is reported by
#   check_tsjs_line_end.
#   Known limits of each declarations:
#   - On the keyword line, the first ")(" or "`(" before a quote (blanks may
#     precede it) or before the line end ends the rows, so a row string can be taken
#     for it
#   - A table closed in another way is not recognized until a line abandons it, so
#     lines before that one are not read
#   - A row line that would abandon a table, as one of a template table that is not
#     indented, ends the table early
#   - A keyword line ending with "([" is taken to open a table closed as above, even
#     when the "[" belongs to a call, as it.each(f([
#   - it.each after other code on its line is not read
#   Other modifiers, as it.only.each, and describe.each are not read
# @arg $1 string The file and line number of an error
# @arg $2 string The line
# @arg $3 string The next line (optional)
# @set _COUNTS The counts of group IDs, case IDs and errors (global)
# @set _GROUP_ID, _DECLARED The ID, from check_declared_id (global)
# @set _IN_LOOP, _LOOP_PENDING, _LOOP_LINE The loop state and the line as judged,
#   from track_loop_block (global)
# @set _TSJS_EACH_AT, _TSJS_EACH_KEYWORD, _TSJS_EACH_INDENT The open each table
#   (global)
# @stderr The errors of count_line_declaration, including a case ID without a
#   variable branch in a loop; and of _count_tsjs_each
# @exitcode 0 always
#
check_tsjs_line() {
  track_loop_block "$2" '//'
  local LC_ALL=C
  ! _read_tsjs_each_line "$1" "${2%$'\r'}" "${3-}" || return 0
  count_line_declaration "$1" "$2" "$_TSJS_GROUP_PATTERN" "$_TSJS_CASE_PATTERN" "$_TSJS_CASE_START_PATTERN" "${3-}"
}

LANG_FILES[ts]='*.spec.ts *.spec.tsx *.test.ts *.test.tsx'
LANG_HANDLER[ts]=check_tsjs_line
LANG_FILES[js]='*.spec.js *.spec.jsx *.spec.mjs *.spec.cjs *.test.js *.test.jsx *.test.mjs *.test.cjs'
LANG_HANDLER[js]=check_tsjs_line
