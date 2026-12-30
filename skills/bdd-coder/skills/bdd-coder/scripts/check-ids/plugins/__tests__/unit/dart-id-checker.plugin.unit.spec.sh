#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins/__tests__/unit/dart-id-checker.plugin.unit.spec.sh
# @(#) : BDD unit tests for dart-id-checker.plugin.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# SC2034: the language tables the plugin uses are only declared in this file
# shellcheck disable=SC2034

# --- Target ---
_PLUGIN_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins"
# Language tables declared by the check script. Declared before the plugin is loaded
declare -gA LANG_FILES=() LANG_HANDLER=()
Include "${_PLUGIN_DIR}/dart-id-checker.plugin.sh"
Include "${_PLUGIN_DIR}/../libs/file-reader.lib.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"

# --- Test data ---
# Group declaration line placed at the top of the file
_GROUP_LINE="group('T-ABC-AA: x', () {"
# Group declaration line placed at the top of the file in for-block tests
_LOOP_GROUP_LINE="group('T-A-B: x', () {"

# --- Internal helpers ---

# Functions
# Creates and removes the temporary directory the files are written to
_setup_tmpdir() {
  _TMPDIR="$(make_spec_tmpdir)"
}

_cleanup_tmpdir() {
  rm -rf "$_TMPDIR"
}

# Writes lines to a file, reads it with the dart handler, and prints the group, case, and error counts.
# Call after _setup_tmpdir, counts_init, and declared_ids_init. $1: file name,
# rest: file lines
_check_named_file() {
  printf '%s\n' "${@:2}" > "${_TMPDIR}/$1"
  read_file_lines "$_TMPDIR" "$1" "${LANG_HANDLER[dart]}" || return 1
  _print_counts
}

# Reads a.spec.dart with _check_named_file. $@: file lines
_check_file() {
  _check_named_file a.spec.dart "$@"
}

# Reads a file that does not close its for block, then reads the next file, and prints only the final counts.
# Call after the same setup as _check_file. $@: lines of the next file
_check_file_after_open_loop() {
  _check_file "$_LOOP_GROUP_LINE" '  for (final r in rows) {' > /dev/null || return 1
  _check_named_file b.spec.dart "$@"
}

# Prints the group, case, and error counts
_print_counts() {
  echo "${_COUNTS[group]} ${_COUNTS[case]} ${_COUNTS[errors]}"
}

# Prints the dart value the plugin registered in a language table. $1: table name
_registered_value() {
  local -n _table="$1"
  echo "${_table[dart]}"
}

# Sets the preceding group ID, reads one line, and prints the group, case, and error counts.
# Call after counts_init and declared_ids_init. $1: preceding group ID, $2: line,
# $3: next line (not passed when omitted)
_check_line() {
  _GROUP_ID="$1"
  check_dart_line a.spec.dart:1 "${@:2}" || return 1
  _print_counts
}

# --- Tests ---

# check_dart_line of dart-id-checker.plugin.sh. Registration in the language tables, counting and checking of group and test declaration lines (including wrapped ones),
# and checking of variable branch numbers of case IDs inside for blocks
Describe 'T-RUN-PDA: check_dart_line'
  BeforeEach 'counts_init' 'declared_ids_init'

  Describe 'When: normal cases'
    Describe 'language tables'
      # Branch number, description, table name, expected value
      Parameters
        '01' 'the file name glob' LANG_FILES '*.spec.dart'
        '02' 'the line handler' LANG_HANDLER check_dart_line
      End

      It "Then: [Normal] T-RUN-PDA-01-$1: registers $2"
        When call _registered_value "$3"
        The status should be success
        The output should equal "$4"
      End
    End

    Describe 'group declarations'
      It 'Then: [Normal] T-RUN-PDA-02-01: counts a group declared by group('
        When call _check_line '' "group('T-ABC-AA: x', () {"
        The status should be success
        The output should equal '1 0 0'
        The stderr should equal ''
      End
    End

    Describe 'case declarations'
      # Branch number, description, line
      Parameters
        '01' 'a case declared by test(' "test('T-ABC-AA-01: x', f);"
        '02' 'a case declared by testWidgets(' "testWidgets('T-ABC-AA-01: x', f);"
      End

      It "Then: [Normal] T-RUN-PDA-03-$1: counts $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'wrapped case declarations'
      It "Then: [Normal] T-RUN-PDA-07: reads the title of test( from the next line"
        When call _check_line T-ABC-AA 'test(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End

      It "Then: [Normal] T-RUN-PDA-08: reads the title of testWidgets( from the next line"
        When call _check_line T-ABC-AA 'testWidgets(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'wrapped case declarations read from a file'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Normal] T-RUN-PDA-09: reads a wrapped test( of a dart file"
        When call _check_file \
          "$_GROUP_LINE" '  test(' "    'T-ABC-AA-01: x'," '    f);' '});'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'declarations without a next line'
      It "Then: [Normal] T-RUN-PDA-21: counts a one-line case declaration, under set -u"
        Set 'nounset:on'
        When call _check_line T-ABC-AA "test('T-ABC-AA-01: x', f);"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'case IDs with a variable branch in a forEach block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Normal] T-RUN-PDA-28: passes a trailing - and a variable in a forEach block"
        When call _check_file \
          "$_LOOP_GROUP_LINE" '  items.forEach((x) {' '    test('\''T-A-B-01-$x: x'\'', f);' '  });'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'case IDs with a variable branch in a for block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, line inside the for block
      Parameters
        '01' 'a $ variable branch' $'    test(\'T-A-B-01-$branch: x\', f);'
        '02' 'a ${} variable branch' $'    test(\'T-A-B-01-${row.branch}: x\', f);'
        '03' 'a variable second branch' $'    test(\'T-A-B-01-02-${x}: x\', f);'
        '04' 'a concatenated title' $'    test(\'T-A-B-01-\' + branch, f);'
        '05' 'a trailing - with no variable' $'    test(\'T-A-B-01-: title\', f);'
      End

      It "Then: [Normal] T-RUN-PDA-25-$1: passes $2"
        When call _check_file \
          "$_LOOP_GROUP_LINE" '  for (final r in rows) {' "$3" '  }'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End
  End

  Describe 'When: error cases'
    Describe 'case keyword lines without a readable title'
      # Branch number, description, line
      Parameters
        '01' 'a test( call without a title literal' 'test(title, f);'
        '02' 'a testWidgets( call without a title literal' 'testWidgets(title, f);'
        '03' 'a blank before the quote' "test( 'T-ABC-AA-01: x', f);"
        '04' 'an empty title literal' "test('', f);"
      End

      It "Then: [Error] T-RUN-PDA-04-$1: reports $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.dart:1: no case ID'
      End
    End

    Describe 'wrapped case declarations with an ID error'
      It "Then: [Error] T-RUN-PDA-10: reports a wrapped title with no ID at the keyword line"
        When call _check_line T-ABC-AA 'test(' "  'sample',"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.dart:1: no case ID'
      End

      It "Then: [Error] T-RUN-PDA-11: reports a wrapped case ID outside the group"
        When call _check_line T-ABC-AA 'test(' "  'T-ABC-BB-01: x',"
        The status should be success
        The output should equal '0 1 1'
        The stderr should equal 'Error: a.spec.dart:1: case ID outside the group: T-ABC-BB-01'
      End
    End

    Describe 'wrapped case declarations with an ID error, read from a file'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PDA-12: reports a wrapped duplicate ID at the keyword line"
        When call _check_file \
          "$_GROUP_LINE" "test('T-ABC-AA-01: x', f);" 'testWidgets(' "  'T-ABC-AA-01: y'," '  f);'
        The status should be success
        The output should equal '1 2 1'
        The stderr should equal 'Error: a.spec.dart:3: duplicate ID: T-ABC-AA-01'
      End
    End

    Describe 'unreadable wrapped titles'
      It "Then: [Error] T-RUN-PDA-13: reports test( before a variable on the next line"
        When call _check_line T-ABC-AA 'test(' '  title,'
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.dart:1: no case ID'
      End

      It "Then: [Error] T-RUN-PDA-15: does not read the next line after a variable behind ("
        When call _check_line T-ABC-AA 'test(name,' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.dart:1: no case ID'
      End

      It "Then: [Error] T-RUN-PDA-16: does not read the next line after a space behind ("
        When call _check_line T-ABC-AA 'test( ' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.dart:1: no case ID'
      End
    End

    Describe 'unreadable wrapped titles, read from a file'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PDA-14: reports testWidgets( on the last line of a file"
        When call _check_file \
          "$_GROUP_LINE" '  testWidgets('
        The status should be success
        The output should equal '1 0 1'
        The stderr should equal 'Error: a.spec.dart:2: no case ID'
      End
    End

    Describe 'unreadable declarations without a next line'
      It "Then: [Error] T-RUN-PDA-22: reports test( without a next line, under set -u"
        Set 'nounset:on'
        When call _check_line T-ABC-AA 'test('
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.dart:1: no case ID'
      End
    End

    Describe 'case IDs without a variable branch in a loop block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, line after the group declaration, error line number, ID
      Parameters
        '01' 'an ID without a branch' $'  for (final r in rows) {\n    test(\'T-A-B-01: x\', f);\n  }' 3 T-A-B-01
        '02' 'a fixed branch' $'  for (final r in rows) {\n    test(\'T-A-B-01-01: x\', f);\n  }' 3 T-A-B-01-01
        '03' 'a for line with a comment' $'  for (final r in rows) { // each row\n    test(\'T-A-B-01: x\', f);\n  }' 3 T-A-B-01
        '04' 'a case after an inner loop closes' $'  for (final a in rows) {\n    for (final b in a) {\n      run(b);\n    }\n    test(\'T-A-B-01: x\', f);\n  }' 6 T-A-B-01
        '05' 'a case in an await for block' $'  await for (final r in stream) {\n    test(\'T-A-B-01: x\', f);\n  }' 3 T-A-B-01
        '06' 'a case after a for header on several lines' $'  for (final c in [\n    \'a\',\n  ]) {\n    test(\'T-A-B-01: x\', f);\n  }' 5 T-A-B-01
        '07' 'a wrapped test( at the keyword line' $'  for (final r in rows) {\n    test(\n      \'T-A-B-01: x\',\n      f);\n  }' 3 T-A-B-01
        '08' 'a wrapped testWidgets( at the keyword line' $'  for (final r in rows) {\n    testWidgets(\n      \'T-A-B-01: x\',\n      f);\n  }' 3 T-A-B-01
        '09' 'a case in a forEach block' $'  items.forEach((x) {\n    test(\'T-A-B-01: x\', f);\n  });' 3 T-A-B-01
      End

      It "Then: [Error] T-RUN-PDA-24-$1: reports $2"
        When call _check_file "$_LOOP_GROUP_LINE" "$3"
        The status should be success
        The output should equal '1 1 1'
        The stderr should equal "Error: a.spec.dart:$4: case ID without a variable branch in a loop: $5"
      End
    End
  End

  Describe 'When: edge cases'
    Describe 'cases that a loop does not reach'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, line after the group declaration
      Parameters
        '01' 'a case after a for block' $'  for (final r in rows) {\n    run(r);\n  }\n  test(\'T-A-B-01: x\', f);'
        '02' 'a case after a brace-less for' $'  for (final r in rows) run(r);\n  test(\'T-A-B-01: x\', f);'
        '03' 'a case after a forEach block' $'  items.forEach((x) {\n    run(x);\n  });\n  test(\'T-A-B-01: x\', f);'
      End

      It "Then: [Edge] T-RUN-PDA-26-$1: passes $2"
        When call _check_file "$_LOOP_GROUP_LINE" "$3"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'a file read after an unclosed for block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Edge] T-RUN-PDA-27: passes a case of the next file"
        When call _check_file_after_open_loop \
          "group('T-A-C: x', () {" "  test('T-A-C-01: x', f);"
        The status should be success
        The output should equal '2 1 0'
        The stderr should equal ''
      End
    End

    Describe 'a group title containing .forEach('
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Edge] T-RUN-PDA-29: opens no loop block for a dart group title"
        When call _check_file "group('T-A-B: x.forEach()', () {" "  test('[Normal] T-A-B-01: y', f)"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'wrapped case declarations with CRLF line ends'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Edge] T-RUN-PDA-17: reads a wrapped test( of a CRLF file"
        When call _check_file \
          "$_GROUP_LINE"$'\r' $'  test(\r' "    'T-ABC-AA-01: x',"$'\r' $'    f);\r'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'indented lines'
      # Branch number, description, preceding group ID, line, expected counts, expected stderr
      Parameters
        '01' 'counts an indented group line' '' $' \tgroup(\'T-ABC-AA: x\', () {' '1 0 0' ''
        '02' 'counts an indented case line' T-ABC-AA $' \ttest(\'T-ABC-AA-01: x\', f);' '0 1 0' ''
        '03' 'reports an indented case line without a title literal' T-ABC-AA $'\ttest(title, f);' '0 0 1' 'Error: a.spec.dart:1: no case ID'
      End

      It "Then: [Edge] T-RUN-PDA-05-$1: $2"
        When call _check_line "$3" "$4"
        The status should be success
        The output should equal "$5"
        The stderr should equal "$6"
      End
    End

    Describe 'indented wrapped declarations'
      It "Then: [Edge] T-RUN-PDA-18: reads a tab-indented testWidgets( with a double-quoted next line"
        When call _check_line T-ABC-AA $'\ttestWidgets(' $'\t\t"T-ABC-AA-01: x",'
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'lines that declare nothing'
      # Branch number, description, line
      Parameters
        '01' 'a case keyword after another character' "// test('T-ABC-AA-01: x', f);"
        '02' 'a case keyword not followed by (' "test.skip('T-ABC-AA-01: x', f);"
        '03' 'a group keyword after another character' "// group('T-ABC-BB: x', () {"
        '04' 'an empty line' ''
        '05' 'a blank line' $' \t '
      End

      It "Then: [Edge] T-RUN-PDA-06-$1: ignores $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End
    End

    Describe 'lines that do not read the next line'
      It "Then: [Edge] T-RUN-PDA-19: ignores a wrapped group("
        When call _check_line '' 'group(' "  'T-ABC-AA: x',"
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End

      It "Then: [Edge] T-RUN-PDA-20: ignores a wrapped case keyword after another word"
        When call _check_line T-ABC-AA 'await test(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End
    End

    Describe 'non-declarations without a next line'
      It "Then: [Edge] T-RUN-PDA-23: ignores a line that declares nothing, under set -u"
        Set 'nounset:on'
        When call _check_line T-ABC-AA 'await f();'
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End
    End
  End
End
