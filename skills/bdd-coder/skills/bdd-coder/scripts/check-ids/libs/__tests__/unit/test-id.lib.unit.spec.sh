#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/__tests__/unit/test-id.lib.unit.spec.sh
# @(#) : BDD unit tests for test-id.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- Target under test ---
_LIBRARY_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs"
_LIBRARY="${_LIBRARY_DIR}/test-id.lib.sh"
Include "${_LIBRARY_DIR}/report.lib.sh"
Include "$_LIBRARY"

# --- Internal helpers ---

# Functions
# Read titles in order and print the last result as "ID|kind". $@: titles
_parse_titles() {
  local title
  for title in "$@"; do
    parse_title_id "$title" || return 1
  done
  echo "${_ID}|${_ID_KIND}"
}

# Read titles in order and print the last result as "ID|kind|yes". yes appears only when the written ID ends with -. $@: titles
_parse_trailing_hyphen() {
  _parse_titles "$@" >/dev/null || return 1
  echo "${_ID}|${_ID_KIND}|${_ID_TRAILING_HYPHEN:+yes}"
}

# Run one step. loop_block_reset calls the function; anything else is passed to track_loop_block as a line. $1: step, $2: line-comment marker (optional)
_feed_loop_step() {
  if [[ $1 == loop_block_reset ]]; then loop_block_reset; else track_loop_block "$@"; fi
}

# Pass steps to _feed_loop_step in order and print the final state as in (inside a loop) or out. $1: line-comment marker (omit the argument if empty), $2 onward: steps. Returns 1 if a step fails
_track_marked_lines() {
  local marker="$1" line
  shift
  for line in "$@"; do
    _feed_loop_step "$line" ${marker:+"$marker"} || return 1
  done
  if [[ -n $_IN_LOOP ]]; then echo in; else echo out; fi
}

# Call _track_marked_lines without a line-comment marker. $@: steps
_track_lines() {
  _track_marked_lines '' "$@"
}

# Load the library in a fresh bash with set -u, pass steps to _feed_loop_step in order, and print the final state as [<_IN_LOOP>]. No automatic reset after loading. $@: steps
_track_lines_fresh() {
  bash -u -c "$(declare -f _feed_loop_step)"'
    . "$1" || exit 1
    shift
    for step in "$@"; do _feed_loop_step "$step" || exit 1; done
    echo "[$_IN_LOOP]"' _ "$_LIBRARY" "$@"
}

# Run steps in order. $@: "group|case <id> [<at>]" declarations or function names
_run_steps() {
  local step kind id at
  for step in "$@"; do
    read -r kind id at <<<"$step"
    case "$kind" in
      group | case) check_declared_id "$kind" "$id" "${at:-a.spec.sh:1}" ;;
      *) "$kind" ;;
    esac
  done
}

# --- Tests ---

# parse_title_id in test-id.lib.sh: gets the ID of a title and tells group from case
Describe 'T-RUN-TIP: parse_title_id'
  Describe 'When: normal cases'
    # Branch number, description, title, expected ID|kind
    Parameters
      '01' 'a tab before the ID' $'Then:\tT-ABC-AA-01: x' 'T-ABC-AA-01|case'
      '02' 'a lowercase word that starts with T-' 'T-shirt-size T-ABC-AA-01: x' 'T-ABC-AA-01|case'
      '03' 'an ID ending at an underscore' 'T-ABC-AA-01_x' 'T-ABC-AA-01|case'
      '04' 'a case ID with a branch number' 'T-ABC-AA-01-02: x' 'T-ABC-AA-01-02|case'
      '05' 'a table-driven ID with a trailing hyphen' 'T-ABC-AA-03-${branch}: x' 'T-ABC-AA-03|case'
      '06' 'a group of three segments' 'T-ABC-AA-BB: x' 'T-ABC-AA-BB|group'
      '07' 'a group of two segments ending in a number' 'T-AB-01: x' 'T-AB-01|group'
      '08' 'segments of any length' 'T-A-ABCDE: x' 'T-A-ABCDE|group'
      '09' 'a one-digit sequence number as a group' 'T-ABC-AA-5: x' 'T-ABC-AA-5|group'
      '10' 'a zero-padded three-digit number as a group' 'T-ABC-AA-001: x' 'T-ABC-AA-001|group'
      '11' 'an ID with surrounding blanks' $' \tT-ABC-AA-01 \t' 'T-ABC-AA-01|case'
      '12' 'a three-digit sequence number as a case' 'T-ABC-FN-100' 'T-ABC-FN-100|case'
      '13' 'a three-digit sequence number with a branch number as a case' 'T-ABC-FN-100-01' 'T-ABC-FN-100-01|case'
      '14' 'a four-digit sequence number as a case' 'T-ABC-FN-1000' 'T-ABC-FN-1000|case'
      '15' 'a three-digit branch number as a group' 'T-ABC-FN-01-100: x' 'T-ABC-FN-01-100|group'
      '16' 'a three-digit branch number after a three-digit sequence number as a group' 'T-ABC-FN-100-100: x' 'T-ABC-FN-100-100|group'
      '17' 'a three-digit sequence number with a leading zero as a group' 'T-ABC-FN-001: x' 'T-ABC-FN-001|group'
      '18' 'a four-digit sequence number with a leading zero as a group' 'T-ABC-FN-0100: x' 'T-ABC-FN-0100|group'
      '19' 'a one-digit sequence number after two segments as a group' 'T-ABC-FN-5: x' 'T-ABC-FN-5|group'
      '20' 'the largest two-digit sequence number as a case' 'T-ABC-AA-99' 'T-ABC-AA-99|case'
      '21' 'a three-digit sequence number with a branch number after a two-digit segment as a case' 'T-ABC-10-100-01' 'T-ABC-10-100-01|case'
      '22' 'a three-digit branch number after a two-digit segment as a group' 'T-ABC-10-100: x' 'T-ABC-10-100|group'
      '23' 'a three-digit sequence number after a segment of letters and digits as a case' 'T-ABC-F12-100' 'T-ABC-F12-100|case'
    End

    It "Then: [Normal] T-RUN-TIP-01-$1: reads $2"
      When call _parse_titles "$3"
      The status should be success
      The output should equal "$4"
    End
  End

  Describe 'When: error cases'
    # Branch number, description, expected ID|kind, titles read in order
    Parameters
      '01' 'a lowercase segment' 'T-ABC-aa|' 'T-ABC-aa: x'
      '02' 'a letter after the sequence number' 'T-ABC-AA-01a|' 'T-ABC-AA-01a: x'
      '03' 'a first T- word that is not an ID' 'T-ABC-x|' 'T-ABC-x T-ABC-AA-01: x'
      '04' 'a T- that follows another character' '|' 'Then:xT-ABC-AA-01: x'
      '05' 'a title after one with an ID' '|' 'T-ABC-AA-01: x' 'sample'
      '06' 'a blank title' '|' $' \t '
      '07' 'a prefix without a segment' '|' 'T-'
      '08' 'a single segment followed by a hyphen' 'T-A|' 'T-A-'
    End

    It "Then: [Error] T-RUN-TIP-02-$1: finds no kind for $2"
      When call _parse_titles "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: checking a trailing -'
    # Branch number, category, description, expected ID|kind|yes, titles read in order
    Parameters
      '01' 'Normal' 'an ID followed by a variable' 'T-A-B-01|case|yes' 'T-A-B-01-$branch'
      '02' 'Normal' 'a branch number followed by a variable' 'T-A-B-01-02|case|yes' 'T-A-B-01-02-${x}'
      '03' 'Normal' 'a hyphen followed by a colon' 'T-A-B-01|case|yes' 'T-A-B-01-: title'
      '04' 'Normal' 'a case ID alone' 'T-A-B-01|case|' 'T-A-B-01'
      '05' 'Normal' 'a case ID with a branch number' 'T-A-B-01-01|case|' 'T-A-B-01-01'
      '06' 'Normal' 'a hyphen and a variable only after the ID' 'T-A-B-01|case|' 'T-A-B-01: x-${y}'
      '07' 'Error' 'an empty title' '||' ''
      '08' 'Edge' 'a title that ends with a hyphen' 'T-A-B-01|case|yes' 'T-A-B-01-'
      '09' 'Edge' 'a hyphen only on the second ID' 'T-A-B-01|case|' 'T-A-B-01 T-A-B-02-$x'
      '10' 'Edge' 'a title without an ID after one with a trailing hyphen' '||' 'T-A-B-01-$x' 'sample'
    End

    It "Then: [$2] T-RUN-TIP-03-$1: judges $3"
      When call _parse_trailing_hyphen "${@:5}"
      The status should be success
      The output should equal "$4"
    End
  End
End

# check_declared_id in test-id.lib.sh: checks ID membership and duplicates, and records IDs
Describe 'T-RUN-CDI: check_declared_id'
  BeforeEach 'counts_init' 'declared_ids_init' 'group_id_reset'

  Describe 'When: normal cases'
    # Branch number, description, steps run in order
    Parameters
      '01' 'a case of the second group' 'group T-ABC-AA' 'group T-ABC-BB' 'case T-ABC-BB-01'
      '02' 'case IDs that differ only in the branch number' 'group T-ABC-AA' 'case T-ABC-AA-01-01' 'case T-ABC-AA-01-02'
      '03' 'a case with a three-digit sequence number' 'group T-ABC-FN' 'case T-ABC-FN-100'
      '04' 'a case with a three-digit sequence number and a branch number' 'group T-ABC-FN' 'case T-ABC-FN-100-01'
    End

    It "Then: [Normal] T-RUN-CDI-01-$1: accepts $2"
      When call _run_steps "${@:3}"
      The status should be success
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    # Branch number, description, expected error output (all lines), steps run in order
    Parameters
      '01' 'a case of another group' 'Error: a.spec.sh:2: case ID outside the group: T-ABC-BB-01' 'group T-ABC-AA' 'case T-ABC-BB-01 a.spec.sh:2'
      '02' 'a case ID with three number suffixes' 'Error: a.spec.sh:2: case ID outside the group: T-ABC-AA-01-02-03' 'group T-ABC-AA' 'case T-ABC-AA-01-02-03 a.spec.sh:2'
      '03' 'a case with no group ID before it' 'Error: a.spec.sh:1: case ID outside the group: T-ABC-AA-01' 'group_id_reset' 'case T-ABC-AA-01 a.spec.sh:1'
      '04' 'the second and the third declaration of an ID' $'Error: a.spec.sh:3: duplicate ID: T-ABC-AA-01\nError: a.spec.sh:4: duplicate ID: T-ABC-AA-01' 'group T-ABC-AA' 'case T-ABC-AA-01 a.spec.sh:2' 'case T-ABC-AA-01 a.spec.sh:3' 'case T-ABC-AA-01 a.spec.sh:4'
      '05' 'the outside-group error before the duplicate error' $'Error: sub/b.spec.sh:2: case ID outside the group: T-ABC-AA-01\nError: sub/b.spec.sh:2: duplicate ID: T-ABC-AA-01' 'group T-ABC-AA' 'case T-ABC-AA-01' 'group_id_reset' 'group T-ABC-BB sub/b.spec.sh:1' 'case T-ABC-AA-01 sub/b.spec.sh:2'
      '06' 'a case ID with a three-digit branch number' 'Error: a.spec.sh:2: case ID outside the group: T-ABC-FN-01-100' 'group T-ABC-FN' 'case T-ABC-FN-01-100 a.spec.sh:2'
      '07' 'a case ID with a zero-padded three-digit sequence number' 'Error: a.spec.sh:2: case ID outside the group: T-ABC-FN-001' 'group T-ABC-FN' 'case T-ABC-FN-001 a.spec.sh:2'
    End

    It "Then: [Error] T-RUN-CDI-02-$1: reports $2"
      When call _run_steps "${@:4}"
      The status should be success
      The stderr should equal "$3"
    End
  End
End

# declared_ids_init in test-id.lib.sh: clears declared IDs
Describe 'T-RUN-DII: declared_ids_init'
  BeforeEach 'counts_init' 'declared_ids_init' 'group_id_reset'

  It 'Then: [Normal] T-RUN-DII-01: forgets the declared IDs'
    When call _run_steps 'group T-ABC-AA' 'declared_ids_init' 'group T-ABC-AA'
    The status should be success
    The stderr should equal ''
  End
End

# group_id_reset in test-id.lib.sh: clears the group ID
Describe 'T-RUN-GRR: group_id_reset'
  BeforeEach 'counts_init' 'declared_ids_init' 'group_id_reset'

  It 'Then: [Normal] T-RUN-GRR-01: forgets the group ID'
    When call _run_steps 'group T-ABC-AA' 'group_id_reset' 'case T-ABC-AA-01 b.spec.sh:1'
    The status should be success
    The stderr should equal 'Error: b.spec.sh:1: case ID outside the group: T-ABC-AA-01'
  End
End

# track_loop_block in test-id.lib.sh: reads lines in order and tracks whether it is inside a for or forEach block
Describe 'T-RUN-TLB: track_loop_block'
  Describe 'When: normal cases'
    # Branch number, description, expected state, lines read in order
    Parameters
      '01' 'a body line of a block' 'in' 'for (const x of xs) {' '  f(x);'
      '02' 'the closing brace of a block' 'out' 'for (const x of xs) {' '  f(x);' '}' 'g();'
      '03' 'a for await line' 'in' 'for await (const x of xs) {' '  f(x);'
      '04' 'a Dart await for line' 'in' 'await for (final x in xs) {' '  f(x);'
      '05' 'a for line indented with a tab and spaces' 'in' $'\t  for (const x of xs) {' $'\t    f(x);'
      '06' 'a closing brace at the indentation of the for line' 'out' $'\t  for (const x of xs) {' $'\t    f(x);' $'\t  }'
      '07' 'the last line of a multi-line header' 'in' 'for (final c in [' '  1,' '  2,' ']) {' '  f(c);'
      '08' 'the closing brace of a multi-line header block' 'out' '  for (final c in [' '    1,' '  ]) {' '    f(c);' '  }'
      '09' 'a C-style header closed on a deeper line (known limit)' 'out' 'for (let i = 0;' '    i < n;' '    i++) {' '  f(i);'
    End

    It "Then: [Normal] T-RUN-TLB-01-$1: is $3 of a loop after $2"
      When call _track_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: nested and consecutive loops'
    # Branch number, description, expected state, lines read in order
    Parameters
      '01' 'the end of an inner block' 'in' 'for (const x of xs) {' '  for (const y of ys) {' '    f(y);' '  }' '  g(x);'
      '02' 'the ends of both nested blocks' 'out' 'for (const x of xs) {' '  for (const y of ys) {' '  }' '}'
      '03' 'a for line that follows a closed block' 'in' 'for (const x of xs) {' '}' 'for (const y of ys) {' '  f(y);'
      '04' 'two sequential blocks' 'out' 'for (const x of xs) {' '}' 'for (const y of ys) {' '}' 'g();'
    End

    It "Then: [Normal] T-RUN-TLB-02-$1: is $3 of a loop after $2"
      When call _track_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: error cases'
    # Branch number, description, expected state, lines read in order
    Parameters
      '01' 'a for loop closed on one line' 'out' 'for (const x of xs) { f(x); }' 'g();'
      '02' 'a for loop without a brace' 'out' 'for (const x of xs) f(x);' 'g();'
      '03' 'a for loop without a brace and its body line' 'out' 'for (const x of xs)' '  f(x);'
      '04' 'a multi-line header without a brace' 'out' 'for (const x of [' '  1,' ']) f(x);' 'g();'
      '05' 'a call of format' 'out' 'format(x, {' '  a: 1,'
      '06' 'a call of forEach' 'out' 'forEach(xs, (x) => {' '  f(x);'
      '07' 'a for that does not start its line' 'out' '// for (const x of xs) {' 'g();'
    End

    It "Then: [Error] T-RUN-TLB-03-$1: is $3 of a loop after $2"
      When call _track_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: edge cases'
    # Branch number, description, expected state, lines read in order
    Parameters
      '01' 'a closing brace indented deeper than the for line' 'in' 'for (const x of xs) {' '  if (x) {' '  }' '  f(x);'
      '02' 'a closing brace indented with other blanks of the same width' 'in' $'\tfor (const x of xs) {' ' }'
      '03' 'a closing brace followed by other text' 'out' 'for (const x of xs) {' '} // end'
      '04' 'a deeper closing brace in a multi-line header' 'in' 'for (final c in [' '  {' '    1,' '  },' ']) {' '  f(c);'
      '05' 'an empty line in a block' 'in' 'for (const x of xs) {' ''
      '06' 'a for without a brace inside a block' 'out' 'for (const x of xs) {' '  for (const y of ys)' '    f(y);' '}'
      '07' 'a for closed on one line inside a block' 'in' 'for (const x of xs) {' '  for (const y of ys) { f(y); }' '  g(x);'
      '08' 'a CRLF for line' 'in' $'for (const x of xs) {\r' $'  f(x);\r'
      '09' 'a CRLF closing brace' 'out' $'for (const x of xs) {\r' $'}\r' $'g();\r'
      '10' 'a CRLF for loop without a brace' 'out' $'for (const x of xs)\r' $'  f(x);\r'
      '11' 'a destructuring header that opens a block at the for indentation' 'in' 'for (const {' '  a,' '} of rows) {' '  f(a);'
      '12' 'trailing blanks after the opening brace' 'in' $'for (const x of xs) { \t' '  f(x);'
      '13' 'trailing blanks after the closing brace' 'out' 'for (const x of xs) {' $'} \t'
      '14' 'empty and blank lines in a pending header' 'in' 'for (final c in [' '' $' \t' ']) {' '  f(c);'
    End

    It "Then: [Edge] T-RUN-TLB-04-$1: is $3 of a loop after $2"
      When call _track_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: a line-comment marker is given'
    # Branch number, description, expected state, line-comment marker (empty means none), lines read in order
    Parameters
      '01' 'a comment that follows the opening brace' 'in' '//' 'for (const x of xs) { // each' '  f(x);'
      '02' 'a comment without a marker' 'out' '' 'for (const x of xs) { // each' '  f(x);'
      '03' 'a comment with a parenthesis right after the brace' 'in' '//' 'for (const x of xs) {// see (a' '  f(x);'
      '04' 'a comment at the end of a multi-line header' 'in' '//' 'for (final c in [' '  1,' ']) { // rows' '  f(c);'
      '05' 'a comment after a block closed on one line' 'out' '//' 'for (const x of xs) { f(x); } // done' 'g();'
      '06' 'a marker in a URL' 'in' '//' "for (const u of ['http://x']) {" '  f(u);'
      '07' 'a comment with the marker #' 'in' '#' 'for (x) { # note' '  f(x);'
      '08' 'a comment on a CRLF line' 'in' '//' $'for (const x of xs) { // each\r' $'  f(x);\r'
      '09' 'a comment that ends with a brace after a for without a brace' 'out' '//' 'for (const x of xs) f(x); // builds {' 'g();'
      '10' 'a comment that ends with a brace after an empty block' 'out' '//' 'for (const x of xs) {} // noop {' 'g();'
      '11' 'a comment that ends with a brace after the end of a block' 'out' '//' 'for (const x of xs) {' '} // end of {' 'g();'
      '12' 'a second // in a URL' 'in' '//' "for (const u of ['http://a.com//p']) {" '  f(u);'
      '13' 'a comment that follows a URL' 'out' '//' "for (const u of ['https://a.com']) f(u); // old {" 'g();'
      '14' 'a file:/// URL and a comment' 'in' '//' "for (const u of ['file:///tmp']) { // each" '  f(u);'
      '15' 'a marker in a string that is not a URL (known limit)' 'out' '//' "for (const s of ['a // b']) {" '  f(s);'
      '16' 'a comment-only line in a pending header' 'in' '//' 'for (final c in [' '  // see {' '  1,' ']) {' '  f(c);'
      '17' 'a shallower line in a pending header' 'out' '//' '  for (const x of xs)' '}' '  ) {'
    End

    It "Then: [Normal] T-RUN-TLB-05-$1: is $3 of a loop after $2"
      When call _track_marked_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: right after loading with set -u'
    # Branch number, description, lines read in order
    Parameters
      '01' 'no line'
      '02' 'a closing brace outside any block' '}'
      '03' 'an extra closing brace after all blocks are closed' 'for (const x of xs) {' '}' '}'
    End

    It "Then: [Edge] T-RUN-TLB-06-$1: is out of a loop after $2, under set -u"
      When call _track_lines_fresh "${@:3}"
      The status should be success
      The output should equal '[]'
      The stderr should equal ''
    End
  End

  Describe 'When: detecting the end of a for header'
    # Branch number, description, expected state, lines read in order
    Parameters
      '01' 'the closing brace of a destructuring header block' 'out' 'for (const {' '  a,' '} of rows) {' '  f(a);' '}' 'g();'
      '02' 'a header with a callback' 'in' 'for (const x of items.map((i) => {' '  return i;' '})) {' '  f(x);'
      '03' 'the closing brace of a block whose header has a callback' 'out' 'for (const x of items.map((i) => {' '  return i;' '})) {' '  f(x);' '}' 'g();'
      '04' 'a multi-line header closed by ") {"' 'in' 'for (' '  let i = 0;' '  i < n;' '  i++' ') {' '  f(i);'
      '05' 'a block that follows a for loop without a brace' 'out' 'for (const x of xs) f(x);' 'if (a) {' '  g();'
      '06' 'a shallower line that follows a for loop without a brace' 'out' '  for (const x of xs)' '    f(x);' '}' 'test((t) => {'
    End

    It "Then: [Normal] T-RUN-TLB-07-$1: is $3 of a loop after $2"
      When call _track_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: a forEach callback block'
    # Branch number, description, expected state, lines read in order with the marker //
    Parameters
      '01' 'a body line of a ts/js forEach callback' 'in' 'items.forEach((x) => {' '  f(x);'
      '02' 'the closing line of a ts/js forEach callback' 'out' 'items.forEach((x) => {' '  f(x);' '});' 'g();'
      '03' 'a body line of a Dart forEach callback' 'in' 'items.forEach((x) {' '  f(x);'
      '04' 'the closing line of a Dart forEach callback' 'out' 'items.forEach((x) {' '  f(x);' '});' 'g();'
    End

    It "Then: [Normal] T-RUN-TLB-08-$1: is $3 of a loop after $2"
      When call _track_marked_lines '//' "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: a forEach line that opens no block'
    # Branch number, description, expected state, lines read in order with the marker //
    Parameters
      '01' 'a forEach closed on one line' 'out' 'items.forEach((x) => { f(x); });' 'g();'
      '02' 'an arrow function without a brace' 'out' 'items.forEach((x) => f(x));' 'g();'
      '03' 'a forEach in a comment' 'out' '// items.forEach((x) => {' 'g();'
      '04' 'a method whose name starts with forEach' 'out' 'items.forEachIndexed((i, x) {' '  f(x);'
    End

    It "Then: [Error] T-RUN-TLB-09-$1: is $3 of a loop after $2"
      When call _track_marked_lines '//' "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: forEach indentation, line endings, and limits'
    # Branch number, description, expected state, lines read in order with the marker //
    Parameters
      '01' 'a body line of a chained .forEach on its own line' 'in' 'items' '  .forEach((x) => {' '    f(x);'
      '02' 'a closing line at the indentation of a chained .forEach' 'out' 'items' '  .forEach((x) => {' '    f(x);' '  });'
      '03' 'a deeper }); in a forEach body' 'in' 'items.forEach((x) => {' '  x.then(() => {' '  });'
      '04' 'a CRLF forEach block' 'out' $'items.forEach((x) => {\r' $'  f(x);\r' $'});\r'
      '05' 'a forEach with arguments on several lines (known limit)' 'out' 'items.forEach((' '  x,' ') => {' '  f(x);'
    End

    It "Then: [Edge] T-RUN-TLB-10-$1: is $3 of a loop after $2"
      When call _track_marked_lines '//' "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: forEach blocks with nesting, reset, and sequence'
    # Branch number, description, expected state, lines read in order with the marker //
    Parameters
      '01' 'the end of a for block in a forEach block' 'in' 'items.forEach((x) => {' '  for (const y of ys) {' '  }'
      '02' 'the end of a forEach block in a for block' 'in' 'for (const x of xs) {' '  ys.forEach((y) => {' '  });'
      '03' 'a reset in a forEach block' 'out' 'items.forEach((x) => {' 'loop_block_reset'
      '04' 'a for line that follows a closed forEach block' 'in' 'items.forEach((x) => {' '});' 'for (const y of ys) {'
    End

    It "Then: [Normal] T-RUN-TLB-11-$1: is $3 of a loop after $2"
      When call _track_marked_lines '//' "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End
  Describe 'When: a .forEach( only inside a string literal'
    # Branch number, description, expected state, lines read in order with the marker //
    Parameters
      '01' 'a .forEach( in a single-quoted title' 'out' $'it(\'x.forEach()\', () => {' '  f(x);'
      '02' 'a .forEach( in a double-quoted title' 'out' 'it("x.forEach()", () => {' '  f(x);'
      '03' 'a .forEach( in a back-quoted title' 'out' 'it(`x.forEach()`, () => {' '  f(x);'
    End

    It "Then: [Error] T-RUN-TLB-12-$1: is $3 of a loop after $2"
      When call _track_marked_lines '//' "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: a real .forEach( with string literals'
    # Branch number, description, expected state, lines read in order with the marker //
    Parameters
      '02' 'a real forEach following a string argument' 'in' 'pick("a").forEach((x) => {' '  f(x);'
    End

    It "Then: [Normal] T-RUN-TLB-13-$1: is $3 of a loop after $2"
      When call _track_marked_lines '//' "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: reading _LOOP_LINE after a forEach line'
    It 'Then: [Normal] T-RUN-TLB-14-01: keeps the string literals of the line'
      When call track_loop_block 'pick("a").forEach((x) => {' '//'
      The status should be success
      The variable _LOOP_LINE should equal 'pick("a").forEach((x) => {'
    End
  End

  Describe 'When: escaped and mixed quotes inside a title'
    # Branch number, description, expected state, lines read in order with the marker //
    Parameters
      '01' 'a title with escaped single quotes' 'out' $'it(\'a \\\'b\\\' x.forEach()\', () => {' '  f(x);'
      '02' 'a title with escaped double quotes' 'out' 'it("a \"b\" x.forEach()", () => {' '  f(x);'
      '03' 'a title with another quote character' 'out' 'it("don'\''t x.forEach()", () => {' '  f(x);'
      '04' 'a title with one escaped quote' 'out' $'it(\'don\\\'t x.forEach()\', () => {' '  f(x);'
    End

    It "Then: [Edge] T-RUN-TLB-15-$1: is $3 of a loop after $2"
      When call _track_marked_lines '//' "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End
End

# loop_block_reset in test-id.lib.sh: clears the loop state held by track_loop_block
Describe 'T-RUN-LBR: loop_block_reset'
  Describe 'When: normal cases'
    # Branch number, description, expected state, lines read and functions called in order
    Parameters
      '01' 'a reset inside a block' 'out' 'for (const x of xs) {' 'loop_block_reset'
    End

    It "Then: [Normal] T-RUN-LBR-01-$1: is $3 of a loop after $2"
      When call _track_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: reading lines after reset'
    # Branch number, description, expected state, lines read and functions called in order
    Parameters
      '01' 'one block that follows a reset in nested loops' 'out' 'for (const x of xs) {' '  for (const y of ys) {' 'loop_block_reset' 'for (const x of xs) {' '}'
      '02' 'a reset in a pending multi-line header' 'out' 'for (final c in [' 'loop_block_reset' ']) {' '  f(c);'
      '03' 'a for line that follows a reset' 'in' 'for (const x of xs) {' 'loop_block_reset' 'for (const x of xs) {' '  f(x);'
    End

    It "Then: [Normal] T-RUN-LBR-02-$1: is $3 of a loop after $2"
      When call _track_lines "${@:4}"
      The status should be success
      The output should equal "$3"
    End
  End

  Describe 'When: a block end with no matching block'
    # Branch number, description, lines read and functions called in order
    Parameters
      '01' 'the closing brace of a block forgotten by a reset' 'for (const x of xs) {' 'loop_block_reset' '}'
    End

    It "Then: [Error] T-RUN-LBR-03-$1: is out of a loop after $2, under set -u"
      When call _track_lines_fresh "${@:3}"
      The status should be success
      The output should equal '[]'
      The stderr should equal ''
    End
  End

  Describe 'When: right after loading with set -u'
    # Branch number, description, lines read and functions called in order
    Parameters
      '01' 'a reset before any line' 'loop_block_reset'
    End

    It "Then: [Edge] T-RUN-LBR-04-$1: is out of a loop after $2, under set -u"
      When call _track_lines_fresh "${@:3}"
      The status should be success
      The output should equal '[]'
      The stderr should equal ''
    End
  End
End
