#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/__tests__/unit/declaration.lib.unit.spec.sh
# @(#) : BDD unit tests for declaration.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- Target under test ---
_LIBRARY_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs"
_LIBRARY="${_LIBRARY_DIR}/declaration.lib.sh"
Include "${_LIBRARY_DIR}/report.lib.sh"
Include "${_LIBRARY_DIR}/test-id.lib.sh"
Include "$_LIBRARY"

# Sample case-start pattern (same form as the tsjs plugin)
_CASE_START='^[[:blank:]]*(it|test)[(]'

# --- Internal helpers ---

# Functions
# Read a line with a language-neutral sample pattern and print "kind|title". $1: line
_read_line() {
  read_declaration "$1" "^(Describe) +${_QUOTE}(.*)" "^(It) +${_QUOTE}(.*)" '^(It)( |$)' || return 1
  echo "${_KIND}|${_TITLE}"
}

# Read a line in a UTF-8 locale while the previous line's title remains. $1: line
_read_after_stale() {
  local LC_ALL=C.UTF-8
  _TITLE=stale
  _read_line "$1"
}

# Count declarations in order and print the group ID, case ID and error counts. $@: "group|case <at> <title>"
_count_declarations() {
  local step kind at title
  for step in "$@"; do
    read -r kind at title <<<"$step"
    "count_${kind}_declaration" "$at" "$title" || return 1
  done
  echo "${_COUNTS[group]} ${_COUNTS[case]} ${_COUNTS[errors]}"
}

# For a wrapped declaration, print the next line's match as "quote|rest". Arguments are the same as is_wrapped_declaration
_read_wrapped() {
  is_wrapped_declaration "$@" || return 1
  echo "${BASH_REMATCH[-2]}|${BASH_REMATCH[-1]}"
}

# Count one line with the sample pattern and print the group, case and error counts and the last group ID.
# $1: last group ID, $2: file name and line number, $3: line, $4: next line (optional)
_count_line() {
  _GROUP_ID="$1"
  count_line_declaration "$2" "$3" "^(Describe) ${_QUOTE}(.*)" "^(It) ${_QUOTE}(.*)" '^(It)$' "${@:4}" || return 1
  echo "${_COUNTS[group]} ${_COUNTS[case]} ${_COUNTS[errors]} ${_GROUP_ID}"
}

# Count one line with the sample pattern (same form as the tsjs plugin). Arguments are the same as count_line_declaration
# except the patterns. $1: file name and line number, $2: line, $3: next line (optional)
_declare_wrapped() {
  count_line_declaration "$1" "$2" "^[[:blank:]]*(describe)[(]${_QUOTE}(.*)" \
    "^[[:blank:]]*(it|test)[(]${_QUOTE}(.*)" "$_CASE_START" "${@:3}"
}

# Count lines in order with the sample pattern and print the group, case and error counts and the last group ID.
# $1: last group ID, $2 onward: arguments of _declare_wrapped. Separate multiple calls with --
_count_wrapped() {
  _GROUP_ID="$1"
  local arg
  local -a call=()
  for arg in "${@:2}" --; do
    if [[ $arg != -- ]]; then
      call+=("$arg")
      continue
    fi
    _declare_wrapped "${call[@]}" || return 1
    call=()
  done
  echo "${_COUNTS[group]} ${_COUNTS[case]} ${_COUNTS[errors]} ${_GROUP_ID}"
}

# Call _count_wrapped in a UTF-8 locale. Arguments are the same as _count_wrapped
_count_wrapped_in_utf8() {
  local LC_ALL=C.UTF-8
  _count_wrapped "$@"
}

# Put the state inside a for block
_enter_loop() {
  _IN_LOOP='}'
}

# --- Tests ---

# read_declaration in declaration.lib.sh: reads a line as a declaration
Describe 'T-RUN-RDC: read_declaration'
  Describe 'When: normal cases'
    # Branch number, description, line, expected kind|title
    Parameters
      '01' 'the kind and the title of a group declaration' "Describe 'T-ABC-AA: x'" 'group|T-ABC-AA: x'
      '02' 'a double-quoted title holding another quote' "It \"it's T-ABC-AA-01: x\"" "case|it's T-ABC-AA-01: x"
      '03' 'a backquoted title' 'It `T-ABC-AA-01: x`' 'case|T-ABC-AA-01: x'
      '04' 'a title that ends at the closing quote' "It 'sample' # T-ABC-AA-01" 'case|sample'
    End

    It "Then: [Normal] T-RUN-RDC-01-$1: reads $2"
      When call _read_line "$3"
      The status should be success
      The output should equal "$4"
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-RUN-RDC-03: rejects a line that is not a declaration'
      When call _read_line 'echo x'
      The status should equal 1
      The output should equal ''
    End

    Describe 'an empty or blank line'
      Parameters
        '01' 'an empty line' ''
        '02' 'a blank line' $' \t '
      End

      It "Then: [Error] T-RUN-RDC-04-$1: rejects $2"
        When call _read_line "$3"
        The status should equal 1
        The output should equal ''
      End
    End
  End

  Describe 'When: edge cases'
    # Branch number, description, line, expected kind|title
    Parameters
      '01' 'an empty title for a case keyword with no title literal' 'It $title' 'case|'
      '02' 'a title holding a byte that is not UTF-8' $'It \x27\xff T-ABC-AA-01\x27' $'case|\xff T-ABC-AA-01'
      '03' 'an empty title literal' "It ''" 'case|'
      '04' 'a title with its surrounding blanks kept' "It '  x  '" 'case|  x  '
    End

    It "Then: [Edge] T-RUN-RDC-02-$1: reads $2"
      When call _read_after_stale "$3"
      The status should be success
      The output should equal "$4"
    End
  End
End

# count_group_declaration in declaration.lib.sh: counts and checks group declaration IDs
Describe 'T-RUN-CGD: count_group_declaration'
  BeforeEach 'counts_init' 'declared_ids_init' 'group_id_reset' 'loop_block_reset'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-RUN-CGD-01: counts a group declaration with a group ID'
      When call _count_declarations 'group a.spec.sh:1 T-ABC-AA: x'
      The status should be success
      The output should equal '1 0 0'
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-RUN-CGD-02: reports a duplicate group ID'
      When call _count_declarations 'group a.spec.sh:1 T-ABC-AA: x' 'group a.spec.sh:2 T-ABC-AA: x'
      The status should be success
      The output should equal '2 0 1'
      The stderr should equal 'Error: a.spec.sh:2: duplicate ID: T-ABC-AA'
    End
  End

  Describe 'When: edge cases'
    # Branch number, description, declaration not counted
    Parameters
      '01' 'a group declaration without an ID' 'group a.spec.sh:1 When: x'
      '02' 'a group declaration with a case ID' 'group a.spec.sh:1 T-ABC-AA-01: y'
      '03' 'a group declaration with an empty title' 'group a.spec.sh:1'
    End

    It "Then: [Edge] T-RUN-CGD-03-$1: counts nothing for $2"
      _GROUP_ID=T-ABC-BB
      When call _count_declarations "$3"
      The status should be success
      The output should equal '0 0 0'
      The stderr should equal ''
      The variable '_GROUP_ID' should equal 'T-ABC-BB'
    End
  End

  Describe 'When: edge cases inside a for block'
    BeforeEach '_enter_loop'

    It 'Then: [Edge] T-RUN-CGD-04: does not report a group ID without a variable branch'
      When call _count_declarations 'group a.spec.sh:1 T-ABC-AA: x'
      The status should be success
      The output should equal '1 0 0'
      The stderr should equal ''
    End
  End
End

# count_case_declaration in declaration.lib.sh: counts and checks case declaration IDs
Describe 'T-RUN-CCD: count_case_declaration'
  BeforeEach 'counts_init' 'declared_ids_init' 'group_id_reset' 'loop_block_reset'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-RUN-CCD-01: counts a case declaration with a case ID in its group'
      When call _count_declarations 'group a.spec.sh:1 T-ABC-AA: x' 'case a.spec.sh:2 T-ABC-AA-01: x'
      The status should be success
      The output should equal '1 1 0'
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    # Branch number, description, expected counts, expected error output, declarations counted in order
    Parameters
      '01' 'a case declaration without an ID' '0 0 1' 'Error: a.spec.sh:1: no case ID' 'case a.spec.sh:1 sample'
      '02' 'a case declaration with a group ID' '0 0 1' 'Error: a.spec.sh:1: no case ID' 'case a.spec.sh:1 T-ABC-AA: x'
      '03' 'a case ID outside the group' '0 1 1' 'Error: a.spec.sh:1: case ID outside the group: T-ABC-AA-01' 'case a.spec.sh:1 T-ABC-AA-01: x'
      '04' 'a case declaration with an empty title' '0 0 1' 'Error: a.spec.sh:1: no case ID' 'case a.spec.sh:1'
    End

    It "Then: [Error] T-RUN-CCD-02-$1: reports $2"
      When call _count_declarations "${@:5}"
      The status should be success
      The output should equal "$3"
      The stderr should equal "$4"
    End
  End

  Describe 'When: error cases inside a for block'
    BeforeEach '_enter_loop'

    # Branch number, description, case ID on line 2
    Parameters
      '01' 'a case ID without a branch' 'T-ABC-AA-01'
      '02' 'a case ID with a fixed branch' 'T-ABC-AA-01-01'
    End

    It "Then: [Error] T-RUN-CCD-03-$1: reports $2"
      When call _count_declarations 'group a.spec.sh:1 T-ABC-AA: x' "case a.spec.sh:2 $3: x"
      The status should be success
      The output should equal '1 1 1'
      The stderr should equal "Error: a.spec.sh:2: case ID without a variable branch in a loop: $3"
    End
  End

  Describe 'When: normal cases inside a for block'
    BeforeEach '_enter_loop'

    # Branch number, description, title on line 2
    Parameters
      '01' 'a $variable branch' 'T-ABC-AA-01-$branch: x'
      '02' 'a ${row.branch} branch' 'T-ABC-AA-01-${row.branch}: x'
      '03' 'a variable branch after a fixed branch' 'T-ABC-AA-01-02-${x}: x'
      '04' 'a title ending with "-"' 'T-ABC-AA-01-'
      '05' 'a "-" followed by ": title"' 'T-ABC-AA-01-: title'
    End

    It "Then: [Normal] T-RUN-CCD-04-$1: accepts $2"
      When call _count_declarations 'group a.spec.sh:1 T-ABC-AA: x' "case a.spec.sh:2 $3"
      The status should be success
      The output should equal '1 1 0'
      The stderr should equal ''
    End
  End

  Describe 'When: edge cases inside a for block'
    BeforeEach '_enter_loop'

    # Branch number, description, expected counts, expected error output, declarations counted in order after the group declaration
    Parameters
      '01' 'only no case ID for a title without an ID' '1 0 1' 'Error: a.spec.sh:2: no case ID' 'case a.spec.sh:2 sample'
      '02' 'only no case ID for a group ID followed by a variable' '1 0 1' 'Error: a.spec.sh:2: no case ID' 'case a.spec.sh:2 T-ABC-AA-$x: x'
      '03' 'a case ID outside the group, then the missing branch' '1 1 2' $'Error: a.spec.sh:2: case ID outside the group: T-ABC-BB-01\nError: a.spec.sh:2: case ID without a variable branch in a loop: T-ABC-BB-01' 'case a.spec.sh:2 T-ABC-BB-01: x'
      '04' 'only the duplicate ID for a declared ID with a variable branch' '1 2 1' 'Error: a.spec.sh:3: duplicate ID: T-ABC-AA-01' 'case a.spec.sh:2 T-ABC-AA-01-$a: x' 'case a.spec.sh:3 T-ABC-AA-01-$b: y'
    End

    It "Then: [Edge] T-RUN-CCD-05-$1: reports $2"
      When call _count_declarations 'group a.spec.sh:1 T-ABC-AA: x' "${@:5}"
      The status should be success
      The output should equal "$3"
      The stderr should equal "$4"
    End
  End
End

# is_wrapped_declaration in declaration.lib.sh: detects a wrapped declaration whose title is on the next line
Describe 'T-RUN-IWD: is_wrapped_declaration'
  Describe 'When: normal cases'
    It 'Then: [Normal] T-RUN-IWD-01: accepts a keyword line ending with "(" before a quoted next line'
      When call _read_wrapped 'it(' "$_CASE_START" "  'T-ABC-AA-01: x',"
      The status should be success
      The output should equal "'|T-ABC-AA-01: x',"
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-RUN-IWD-02: rejects a line with text after "("'
      When call is_wrapped_declaration 'it(name,' "$_CASE_START" "  'T-ABC-AA-01: x',"
      The status should equal 1
    End
  End

  Describe 'When: edge cases'
    It 'Then: [Edge] T-RUN-IWD-03: does not treat the CR of a CRLF line as text after "("'
      When call is_wrapped_declaration $'it(\r' "$_CASE_START" $'  \'T-ABC-AA-01: x\',\r'
      The status should be success
    End

    It 'Then: [Edge] T-RUN-IWD-04: rejects a call without a next line, under set -u'
      Set 'nounset:on'
      When call is_wrapped_declaration 'it(' "$_CASE_START"
      The status should equal 1
      The stderr should equal ''
    End
  End
End

# count_line_declaration in declaration.lib.sh: reads a line and, if it is a declaration, counts and checks it
Describe 'T-RUN-CLD2: count_line_declaration'
  BeforeEach 'counts_init' 'declared_ids_init' 'loop_block_reset'

  Describe 'When: normal cases'
    Describe 'a one-line declaration'
      # Branch number, description, last group ID, file name and line number, line, expected counts and group ID
      Parameters
        '01' 'a group line' '' a:1 "Describe 'T-ABC-AA: x'" '1 0 0 T-ABC-AA'
        '02' 'a case line' T-ABC-AA a:2 "It 'T-ABC-AA-01: x'" '0 1 0 T-ABC-AA'
      End

      It "Then: [Normal] T-RUN-CLD2-01-$1: counts $2"
        When call _count_line "$3" "$4" "$5"
        The status should be success
        The output should equal "$6"
        The stderr should equal ''
      End
    End

    Describe 'a wrapped case declaration'
      It 'Then: [Normal] T-RUN-CLD2-04: reads a single-quoted title on the next line'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Normal] T-RUN-CLD2-05: reads a double-quoted title on the next line'
        When call _count_wrapped T-ABC-AA a:2 'it(' '  "T-ABC-AA-01: x",'
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Normal] T-RUN-CLD2-06: reads a backquoted title on the next line'
        When call _count_wrapped T-ABC-AA a:2 'it(' '  `T-ABC-AA-01: x`,'
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Normal] T-RUN-CLD2-07: reads a next line without indentation'
        When call _count_wrapped T-ABC-AA a:2 'it(' "'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Normal] T-RUN-CLD2-08: reads a next line indented with a tab'
        When call _count_wrapped T-ABC-AA a:2 'it(' $'\t\'T-ABC-AA-01: x\','
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Normal] T-RUN-CLD2-09: does not treat the CR of a CRLF line as text after "("'
        When call _count_wrapped T-ABC-AA a:2 $'it(\r' $'  \'T-ABC-AA-01: x\',\r'
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-RUN-CLD2-02: reports a case keyword line without a title'
      When call _count_line '' a:2 'It'
      The status should be success
      The output should equal '0 0 1 '
      The stderr should equal 'Error: a:2: no case ID'
    End

    Describe 'checks of a wrapped case declaration'
      It 'Then: [Error] T-RUN-CLD2-10: reports a wrapped title without an ID'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  'sample',"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-11: reports a wrapped title with a group ID'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  'T-ABC-AA: x',"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-12: reports a wrapped case ID outside the group'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  'T-ABC-BB-01: x',"
        The status should be success
        The output should equal '0 1 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: case ID outside the group: T-ABC-BB-01'
      End

      It 'Then: [Error] T-RUN-CLD2-13: reports a wrapped case ID before any group declaration'
        When call _count_wrapped '' a:2 'it(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 1 1 '
        The stderr should equal 'Error: a:2: case ID outside the group: T-ABC-AA-01'
      End

      It 'Then: [Error] T-RUN-CLD2-14: reports a wrapped declaration of a declared ID at its keyword line'
        When call _count_wrapped T-ABC-AA a:2 "it('T-ABC-AA-01: x'" -- a:5 'it(' "  'T-ABC-AA-01: y',"
        The status should be success
        The output should equal '0 2 1 T-ABC-AA'
        The stderr should equal 'Error: a:5: duplicate ID: T-ABC-AA-01'
      End

      It 'Then: [Error] T-RUN-CLD2-29: reports a one-line declaration of an ID declared by a wrapped one'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  'T-ABC-AA-01: x'," -- a:5 "it('T-ABC-AA-01: y'"
        The status should be success
        The output should equal '0 2 1 T-ABC-AA'
        The stderr should equal 'Error: a:5: duplicate ID: T-ABC-AA-01'
      End
    End

    Describe 'a title that cannot be read'
      It 'Then: [Error] T-RUN-CLD2-15: reports a variable on the next line'
        When call _count_wrapped T-ABC-AA a:2 'it(' '  title,'
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-16: reports an empty next line'
        When call _count_wrapped T-ABC-AA a:2 'it(' ''
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-17: reports a call without a next line, under set -u'
        Set 'nounset:on'
        When call _count_wrapped T-ABC-AA a:2 'it('
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-18: does not read the next line after a variable that follows "("'
        When call _count_wrapped T-ABC-AA a:2 'it(name,' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-19: does not read the next line after a space that follows "("'
        When call _count_wrapped T-ABC-AA a:2 'it( ' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-20: does not read the next line when the last "(" is not the one of the keyword'
        When call _count_wrapped T-ABC-AA a:2 'it(wrap(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Error] T-RUN-CLD2-21: does not read the next line after a start pattern match without "("'
        When call _count_line T-ABC-AA a:2 'It' "  'T-ABC-AA-01: x'"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End
    End
  End

  Describe 'When: error cases inside a for block'
    BeforeEach '_enter_loop'

    It 'Then: [Error] T-RUN-CLD2-33: reports a wrapped case without a branch at its keyword line'
      When call _count_wrapped T-ABC-AA a:2 'it(' "  'T-ABC-AA-01: x',"
      The status should be success
      The output should equal '0 1 1 T-ABC-AA'
      The stderr should equal 'Error: a:2: case ID without a variable branch in a loop: T-ABC-AA-01'
    End
  End

  Describe 'When: edge cases'
    It 'Then: [Edge] T-RUN-CLD2-34: ignores an empty line'
      When call _count_line '' a:1 ''
      The status should be success
      The output should equal '0 0 0 '
      The stderr should equal ''
    End

    It 'Then: [Edge] T-RUN-CLD2-03: ignores a line that is not a declaration'
      When call _count_line '' a:1 'It=1'
      The status should be success
      The output should equal '0 0 0 '
      The stderr should equal ''
    End

    Describe 'the title on the next line'
      Describe 'text after the closing quote'
        # Branch number, description, next line
        Parameters
          '01' 'a quoted ID' "  'sample', 'T-ABC-AA-01'"
          '02' 'a bare ID' "  'sample', // T-ABC-AA-01"
        End

        It "Then: [Edge] T-RUN-CLD2-22-$1: does not read $2 after the closing quote"
          When call _count_wrapped T-ABC-AA a:2 'it(' "$3"
          The status should be success
          The output should equal '0 0 1 T-ABC-AA'
          The stderr should equal 'Error: a:2: no case ID'
        End
      End

      It 'Then: [Edge] T-RUN-CLD2-23: reads a wrapped title holding another quote'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  \"it's T-ABC-AA-01: x\","
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Edge] T-RUN-CLD2-24: counts a wrapped case ID with a branch number'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  'T-ABC-AA-01-02: x',"
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Edge] T-RUN-CLD2-25: reads to the end of the line when the wrapped literal is not closed'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  'T-ABC-AA-01: x"
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Edge] T-RUN-CLD2-26: reads a wrapped title holding a byte that is not UTF-8'
        When call _count_wrapped_in_utf8 T-ABC-AA a:2 'it(' $'  \'\xff T-ABC-AA-01: x\''
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Edge] T-RUN-CLD2-27: reports an empty wrapped literal'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  '',"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End

      It 'Then: [Edge] T-RUN-CLD2-28: does not read a quote that does not open the next line'
        When call _count_wrapped T-ABC-AA a:2 'it(' "  // 'T-ABC-AA-01: x'"
        The status should be success
        The output should equal '0 0 1 T-ABC-AA'
        The stderr should equal 'Error: a:2: no case ID'
      End
    End

    Describe 'lines that are not read with the next line'
      It 'Then: [Edge] T-RUN-CLD2-30: does not count a wrapped group declaration or change the group ID'
        When call _count_wrapped T-ABC-BB a:2 'describe(' "  'T-ABC-AA: x',"
        The status should be success
        The output should equal '0 0 0 T-ABC-BB'
        The stderr should equal ''
      End

      It 'Then: [Edge] T-RUN-CLD2-31: does not read the next line of a one-line declaration'
        When call _count_wrapped T-ABC-AA a:2 "it('T-ABC-AA-01: x'," "  'sample',"
        The status should be success
        The output should equal '0 1 0 T-ABC-AA'
        The stderr should equal ''
      End

      It 'Then: [Edge] T-RUN-CLD2-32: ignores a line that is not a declaration before a literal'
        When call _count_wrapped T-ABC-AA a:2 'foo(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 0 T-ABC-AA'
        The stderr should equal ''
      End
    End
  End
End
