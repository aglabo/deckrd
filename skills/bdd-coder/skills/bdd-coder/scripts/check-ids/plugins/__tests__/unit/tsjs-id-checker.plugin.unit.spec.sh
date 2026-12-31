#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins/__tests__/unit/tsjs-id-checker.plugin.unit.spec.sh
# @(#) : BDD unit tests for tsjs-id-checker.plugin.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# SC2034: the language tables the plugin uses are only declared in this file
# shellcheck disable=SC2016,SC2034

# --- Target ---
_PLUGIN_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins"
# Language tables declared by the check script. Declared before the plugin is loaded
declare -gA LANG_FILES=() LANG_HANDLER=()
Include "${_PLUGIN_DIR}/tsjs-id-checker.plugin.sh"
Include "${_PLUGIN_DIR}/../libs/file-reader.lib.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"

# --- Test data ---
# Group declaration line placed at the top of the file
_DESCRIBE_LINE="describe('T-ABC-AA: x', () => {"
# Group declaration line placed at the top of the file in for-block tests
_LOOP_DESCRIBE_LINE="describe('T-A-B: x', () => {"
# Group declaration line placed at the top of the file in each-declaration tests
_EACH_DESCRIBE_LINE="describe('T-CFG-GI: x', () => {"

# --- Internal helpers ---

# Functions
# Creates and removes the temporary directory the files are written to
_setup_tmpdir() {
  _TMPDIR="$(make_spec_tmpdir)"
}

_cleanup_tmpdir() {
  rm -rf "$_TMPDIR"
}

# Writes lines to a file, reads it with the language handler, and prints the group, case, and error counts.
# Call after _setup_tmpdir, counts_init, and declared_ids_init.
# $1: language (ts / js), $2: file name, $3 and later: file lines
_check_file() {
  printf '%s\n' "${@:3}" > "${_TMPDIR}/$2"
  read_file_lines "$_TMPDIR" "$2" "${LANG_HANDLER[$1]}" || return 1
  _print_counts
}

# Reads a ts file that does not close its for block, then reads the next ts file, and prints only the final counts.
# Call after the same setup as _check_file. Arguments: lines of the next file
_check_file_after_open_loop() {
  _check_file ts a.spec.ts "$_LOOP_DESCRIBE_LINE" '  for (const r of rows) {' > /dev/null || return 1
  _check_file ts b.spec.ts "$@"
}

# Reads a ts file that does not close its each table, then reads the next ts file, and prints only the final counts.
# Call after the same setup as _check_file. Arguments: lines of the next file
_check_file_after_open_table() {
  _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" 'it.each([' "  ['a']," > /dev/null || return 1
  _check_file ts b.spec.ts "$@"
}

# Prints the group, case, and error counts
_print_counts() {
  echo "${_COUNTS[group]} ${_COUNTS[case]} ${_COUNTS[errors]}"
}

# Prints the value the plugin registered in a language table. $1: table name, $2: language (ts / js)
_registered_value() {
  local -n _table="$1"
  echo "${_table[$2]}"
}

# Sets the preceding group ID, reads one line, and prints the group, case, and error counts.
# Call after counts_init and declared_ids_init. $1: preceding group ID, $2: line,
# $3: next line (not passed when omitted)
_check_line() {
  _GROUP_ID="$1"
  check_tsjs_line a.spec.ts:1 "${@:2}" || return 1
  _print_counts
}

# --- Tests ---

# check_tsjs_line of tsjs-id-checker.plugin.sh. Registration in the language tables, counting and checking of ts / js declaration lines,
# and checking of variable branch numbers of case IDs inside for blocks
Describe 'T-RUN-PTS: check_tsjs_line'
  BeforeEach 'counts_init' 'declared_ids_init'

  Describe 'When: normal cases'
    Describe 'language tables'
      # Branch number, description, table name, language, expected value
      Parameters
        '01' 'the ts file name glob' LANG_FILES ts '*.spec.ts *.spec.tsx *.test.ts *.test.tsx'
        '02' 'the ts line handler' LANG_HANDLER ts check_tsjs_line
        '03' 'the js file name glob' LANG_FILES js '*.spec.js *.spec.jsx *.spec.mjs *.spec.cjs *.test.js *.test.jsx *.test.mjs *.test.cjs'
        '04' 'the js line handler' LANG_HANDLER js check_tsjs_line
      End

      It "Then: [Normal] T-RUN-PTS-01-$1: registers $2"
        When call _registered_value "$3" "$4"
        The status should be success
        The output should equal "$5"
      End
    End

    Describe 'group keywords'
      It "Then: [Normal] T-RUN-PTS-02: counts a group declared by describe"
        When call _check_line '' "describe('T-ABC-AA: x'"
        The status should be success
        The output should equal '1 0 0'
        The stderr should equal ''
      End
    End

    Describe 'case keywords'
      # Branch number, keyword, line
      Parameters
        '01' 'it' "it('T-ABC-AA-01: x'"
        '02' 'test' "test('T-ABC-AA-01: x'"
      End

      It "Then: [Normal] T-RUN-PTS-03-$1: counts a case declared by $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'title quotes'
      # Branch number, quote type, line
      Parameters
        '01' 'a double quote' 'it("T-ABC-AA-01: x"'
        '02' 'a backquote' 'it(`T-ABC-AA-01: x`'
      End

      It "Then: [Normal] T-RUN-PTS-04-$1: reads a title opened by $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'wrapped case declarations'
      It "Then: [Normal] T-RUN-PTS-08: reads the title of it( from the next line"
        When call _check_line T-ABC-AA 'it(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End

      It "Then: [Normal] T-RUN-PTS-09: reads the title of test( from the next line"
        When call _check_line T-ABC-AA 'test(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'wrapped case declarations read from a file'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Normal] T-RUN-PTS-10: reads a wrapped it( of a ts file"
        When call _check_file ts a.spec.ts \
          "$_DESCRIBE_LINE" '  it(' "    'T-ABC-AA-01: x'," '    f);' '});'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End

      It "Then: [Normal] T-RUN-PTS-11: reads a wrapped test( of a js file"
        When call _check_file js a.spec.js \
          "$_DESCRIBE_LINE" '  test(' "    'T-ABC-AA-01: x'," '    f);' '});'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'declarations without a next line'
      It "Then: [Normal] T-RUN-PTS-23: counts a one-line case declaration, under set -u"
        Set 'nounset:on'
        When call _check_line T-ABC-AA "it('T-ABC-AA-01: x', f);"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'case IDs with a variable branch in a for block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, language, line inside the for block
      Parameters
        '01' 'a $ variable branch' ts '    it(`T-A-B-01-$branch: x`, f);'
        '02' 'a ${} variable branch' js '    it(`T-A-B-01-${row.branch}: x`, f);'
        '03' 'a variable second branch' ts '    it(`T-A-B-01-02-${x}: x`, f);'
        '04' 'a concatenated title' ts "    it('T-A-B-01-' + branch, f);"
        '05' 'a trailing - with no variable' ts "    it('T-A-B-01-: title', f);"
      End

      It "Then: [Normal] T-RUN-PTS-27-$1: passes $2"
        When call _check_file "$3" "a.spec.$3" \
          "$_LOOP_DESCRIBE_LINE" '  for (const r of rows) {' "$4" '  }'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'case IDs with a variable branch in a forEach block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Normal] T-RUN-PTS-30: passes a trailing - and a variable in a ts file"
        When call _check_file ts a.spec.ts \
          "$_LOOP_DESCRIBE_LINE" '  items.forEach((x) => {' '    it(`T-A-B-01-${x}: x`, f);' '  });'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'each declarations'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, lines after the group declaration
      Parameters
        '01' 'a one-line it.each' "it.each(rows)('T-CFG-GI-03-%s', fn)"
        '02' 'a one-line it.each with generics' "it.each<[string]>(rows)('T-CFG-GI-03-$name', fn)"
        '03' 'a multi-line array table' $'it.each([\n  [\'a\'],\n])(\'T-CFG-GI-03-%s\', fn)'
        '04' 'a multi-line test.each with generics' $'test.each<[string, T]>([\n  [\'a\', t],\n])(\'T-CFG-GI-03-%s\', fn)'
        '05' 'a title wrapped after ])(' $'it.each([\n  [\'a\'],\n])(\n  \'T-CFG-GI-03-%s\',\n  fn,\n)'
        '06' 'a tagged-template table' $'it.each`\n  name   | v\n  ${\'a\'} | ${1}\n`(\'T-CFG-GI-03-${\'$\'}{name}\', fn)'
        '07' 'the first title of a line that calls a curried function' "it.each(rows)('T-CFG-GI-03-%s', () => f()('x'))"
        '08' 'a title after a blank' "it.each(rows)( 'T-CFG-GI-03-%s', fn)"
        '09' 'a table opened before trailing blanks' $'it.each([  \n  [\'a\'],\n])(\'T-CFG-GI-03-%s\', fn)'
        '10' 'a table opened before a comment' $'it.each([ // rows\n  [\'a\'],\n])(\'T-CFG-GI-03-%s\', fn)'
        '11' 'a table closed after as const' $'it.each([\n  [\'a\'],\n] as const)(\'T-CFG-GI-03-%s\', fn)'
        '12' 'a table closed after satisfies' $'it.each([\n  [\'a\'],\n] satisfies T[])(\'T-CFG-GI-03-%s\', fn)'
        '13' 'a title on the line after )(' $'it.each(rows)(\n  \'T-CFG-GI-03-%s: x\', f\n)'
        '14' 'a title on the line after `(' $'it.each`a`(\n  \'T-CFG-GI-03-%s: x\', f\n)'
        '15' 'a test.each title after )( and trailing blanks' $'test.each<Row>(rows)(  \n  \'T-CFG-GI-03-%s: x\', f\n)'
      End

      It "Then: [Normal] T-RUN-PTS-31-$1: counts $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'each tables with a tail after the closing )('
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, lines after the group declaration
      Parameters
        '01' 'trailing blanks after ])(' $'it.each([\n  [1],\n])(   \n  \'T-CFG-GI-03-: a\', f)'
        '02' 'a // comment after ])(' $'it.each([\n  [1],\n])( // c\n  \'T-CFG-GI-03-: a\', f)'
        '03' 'a /* */ comment after ])(' $'it.each([\n  [1],\n])( /* c */\n  \'T-CFG-GI-03-: a\', f)'
        '04' 'a // comment after the closing `( of a template table' $'it.each`\n  a\n`( // c\n  \'T-CFG-GI-03-: a\', f)'
      End

      It "Then: [Normal] T-RUN-PTS-41-$1: reads the title after $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'each keyword lines that hold an earlier )('
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Normal] T-RUN-PTS-43: reads the title after a line-ending )("
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" \
          $'it.each(buildCases(table)(opts))(\n  \'T-CFG-GI-03-: a\', f)'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End
  End

  Describe 'When: error cases'
    Describe 'each declarations with an ID error'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, lines after the group declaration, counts, error line number, reason
      Parameters
        '01' 'an ID without a trailing - on one line' "it.each(rows)('T-CFG-GI-03: x', fn)" '1 1 1' 2 "case ID without a trailing '-' in it.each: T-CFG-GI-03"
        '02' 'a title without a case ID' "it.each(rows)('sample %s', fn)" '1 0 1' 2 'no case ID'
        '03' 'a wrapped ID without a trailing - after a table' $'it.each([\n  [\'a\'],\n])(\n  \'T-CFG-GI-03: x\',\n  fn,\n)' '1 1 1' 2 "case ID without a trailing '-' in it.each: T-CFG-GI-03"
        '04' 'a duplicate of a plain case' $'it(\'T-CFG-GI-03: x\', fn)\nit.each([\n  [\'a\'],\n])(\'T-CFG-GI-03-%s\', fn)' '1 2 1' 3 'duplicate ID: T-CFG-GI-03'
        '05' 'an ID outside the group' "it.each(rows)('T-CFG-XX-03-%s', fn)" '1 1 1' 2 'case ID outside the group: T-CFG-XX-03'
        '06' 'a wrapped ID without a trailing - after )(' $'it.each(rows)(\n  \'T-CFG-GI-03: x\', f\n)' '1 1 1' 2 "case ID without a trailing '-' in it.each: T-CFG-GI-03"
        '07' 'a wrapped ID without a trailing - after `(' $'it.each`a`(\n  \'T-CFG-GI-03: x\', f\n)' '1 1 1' 2 "case ID without a trailing '-' in it.each: T-CFG-GI-03"
        '08' 'a test.each ID without a trailing - after )( and blanks' $'test.each<Row>(rows)(  \n  \'T-CFG-GI-03: x\', f\n)' '1 1 1' 2 "case ID without a trailing '-' in test.each: T-CFG-GI-03"
        '09' 'an empty title literal' "it.each(rows)('', fn)" '1 0 1' 2 'no case ID'
      End

      It "Then: [Error] T-RUN-PTS-32-$1: reports $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal "$4"
        The stderr should equal "Error: a.spec.ts:$5: $6"
      End
    End

    Describe 'unsupported each forms'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, lines after the group declaration, keyword
      Parameters
        '01' 'rows that start on the next line' $'it.each(\n  rows,\n)(\'T-CFG-GI-03-%s\', fn)' it
        '02' 'a first row on the keyword line' $'it.each([[\'a\'],\n  [\'b\'],\n])(\'T-CFG-GI-03-%s\', fn)' it
        '03' 'a title that is not a literal' "it.each(rows)(title, fn)" it
        '04' 'rows built by an open call' $'it.each(makeRows({\n  a: 1,\n}))(\'T-CFG-GI-03-%s\', fn)' it
        '05' 'an unreadable test.each' "test.each(rows)(title, fn)" test
      End

      It "Then: [Error] T-RUN-PTS-38-$1: reports $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal '1 0 1'
        The stderr should equal "Error: a.spec.ts:2: unsupported $4.each form"
      End
    End

    Describe 'each tables without a title line'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, lines after the group declaration
      Parameters
        '01' 'a table never closed' $'it.each([\n  [\'a\'],'
        '02' '])( on the last line' $'it.each([\n  [\'a\'],\n])('
      End

      It "Then: [Error] T-RUN-PTS-33-$1: reports $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal '1 0 1'
        The stderr should equal 'Error: a.spec.ts:2: no case ID'
      End
    End

    Describe 'a file read after an unclosed each table'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PTS-34: reports the table once and counts a case of the next file"
        When call _check_file_after_open_table \
          "describe('T-CFG-XX: x', f)" "it('T-CFG-XX-01: x', f)"
        The status should be success
        The output should equal '2 1 1'
        The stderr should equal 'Error: a.spec.ts:2: no case ID'
      End
    End

    Describe 'each tables abandoned while open'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PTS-39-01: reports an unsupported close once and checks the later lines"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" \
          $'it.each([\n  [1],\n].filter(Boolean))(\'T-CFG-GI-01-: a\', f)' \
          "it('T-CFG-GI-02: b', f)" "it('T-CFG-GI-02: c', f)" "it('no id', f)" \
          $'it.each([\n  [1],\n])(\'T-CFG-GI-03-: d\', f)'
        The status should be success
        The output should equal '1 3 3'
        The line 1 of stderr should equal 'Error: a.spec.ts:2: unsupported it.each form'
        The line 2 of stderr should equal 'Error: a.spec.ts:6: duplicate ID: T-CFG-GI-02'
        The line 3 of stderr should equal 'Error: a.spec.ts:7: no case ID'
        The lines of stderr should equal 3
      End

      # Branch number, description, lines after the group declaration, counts
      Parameters
        '02' 'a closing bracket shallower than the keyword line' $'  it.each([\n    [1],\n}' '1 0 1'
        '03' 'an it line at the keyword indent' $'it.each([\n  [1],\nit(\'T-CFG-GI-02: b\', f)' '1 1 1'
        '04' 'a test line shallower than the keyword line' $'  it.each([\n    [1],\ntest(\'T-CFG-GI-02: b\', f)' '1 1 1'
        '05' 'a describe line, whose group takes effect' $'it.each([\n  [1],\ndescribe(\'T-CFG-XX: y\', f)\nit(\'T-CFG-XX-01: b\', f)' '2 1 1'
        '06' 'an it.each line, which opens a new table' $'it.each([\n  [1],\nit.each([\n  [2],\n])(\'T-CFG-GI-03-: c\', f)' '1 1 1'
      End

      It "Then: [Error] T-RUN-PTS-39-$1: abandons the table at $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal "$4"
        The stderr should equal 'Error: a.spec.ts:2: unsupported it.each form'
      End
    End

    Describe 'each tables whose closing line has a comment with a case ID'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PTS-42: reports a title without a case ID on the next line"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" \
          $'it.each([\n  [1],\n])( // T-CFG-GI-09-\n  \'sample\', f)'
        The status should be success
        The output should equal '1 0 1'
        The stderr should equal 'Error: a.spec.ts:2: no case ID'
      End
    End

    Describe 'case keywords without a title literal'
      # Branch number, description after the keyword, line
      Parameters
        '01' 'a variable title' 'it(title, fn)'
        '02' 'the line end' 'test('
        '03' 'the line end after an indent' $' \tit('
        '04' 'a space and a quoted title' "it( 'T-ABC-AA-01: x'"
        '05' 'an empty title literal' "it('', fn)"
      End

      It "Then: [Error] T-RUN-PTS-05-$1: reports a case keyword before $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.ts:1: no case ID'
      End
    End

    Describe 'wrapped case declarations with an ID error'
      It "Then: [Error] T-RUN-PTS-12: reports a wrapped title with no ID at the keyword line"
        When call _check_line T-ABC-AA 'it(' "  'sample',"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.ts:1: no case ID'
      End

      It "Then: [Error] T-RUN-PTS-13: reports a wrapped case ID outside the group"
        When call _check_line T-ABC-AA 'it(' "  'T-ABC-BB-01: x',"
        The status should be success
        The output should equal '0 1 1'
        The stderr should equal 'Error: a.spec.ts:1: case ID outside the group: T-ABC-BB-01'
      End
    End

    Describe 'wrapped case declarations with an ID error, read from a file'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PTS-14: reports a wrapped duplicate ID at the keyword line"
        When call _check_file ts a.spec.ts \
          "$_DESCRIBE_LINE" "it('T-ABC-AA-01: x', f);" 'it(' "  'T-ABC-AA-01: y'," '  f);'
        The status should be success
        The output should equal '1 2 1'
        The stderr should equal 'Error: a.spec.ts:3: duplicate ID: T-ABC-AA-01'
      End
    End

    Describe 'unreadable wrapped titles'
      It "Then: [Error] T-RUN-PTS-15: reports it( before a variable on the next line"
        When call _check_line T-ABC-AA 'it(' '  title,'
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.ts:1: no case ID'
      End

      It "Then: [Error] T-RUN-PTS-17: does not read the next line after a variable behind ("
        When call _check_line T-ABC-AA 'it(name,' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.ts:1: no case ID'
      End

      It "Then: [Error] T-RUN-PTS-18: does not read the next line after a space behind ("
        When call _check_line T-ABC-AA 'it( ' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.ts:1: no case ID'
      End
    End

    Describe 'unreadable wrapped titles, read from a file'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PTS-16: reports it( on the last line of a file"
        When call _check_file ts a.spec.ts \
          "$_DESCRIBE_LINE" '  it('
        The status should be success
        The output should equal '1 0 1'
        The stderr should equal 'Error: a.spec.ts:2: no case ID'
      End
    End

    Describe 'unreadable declarations without a next line'
      It "Then: [Error] T-RUN-PTS-24: reports it( without a next line, under set -u"
        Set 'nounset:on'
        When call _check_line T-ABC-AA 'it('
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a.spec.ts:1: no case ID'
      End
    End

    Describe 'each declarations without a trailing - in a loop block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Error] T-RUN-PTS-37: reports it.each in a for block once"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" \
          'for (const r of rs) {' "  it.each(r)('T-CFG-GI-03: x', fn)" '}'
        The status should be success
        The output should equal '1 1 1'
        The stderr should equal "Error: a.spec.ts:3: case ID without a trailing '-' in it.each: T-CFG-GI-03"
      End
    End

    Describe 'case IDs without a variable branch in a loop block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, language, line after the group declaration, error line number, ID
      Parameters
        '01' 'an ID without a branch in a ts file' ts $'  for (const r of rows) {\n    it(\'T-A-B-01: x\', f);\n  }' 3 T-A-B-01
        '02' 'a fixed branch in a js file' js $'  for (const r of rows) {\n    it(\'T-A-B-01-01: x\', f);\n  }' 3 T-A-B-01-01
        '03' 'a for line with a trailing comment' ts $'  for (const r of rows) { // each row\n    it(\'T-A-B-01: x\', f);\n  }' 3 T-A-B-01
        '04' 'a case after an inner loop closes' ts $'  for (const a of as) {\n    for (const b of bs) {\n    }\n    it(\'T-A-B-01: x\', f);\n  }' 5 T-A-B-01
        '05' 'a case in a for await block' ts $'  for await (const r of rows) {\n    it(\'T-A-B-01: x\', f);\n  }' 3 T-A-B-01
        '06' 'a case after a for header on several lines' ts $'  for (\n    const r of rows\n  ) {\n    it(\'T-A-B-01: x\', f);\n  }' 5 T-A-B-01
        '07' 'a wrapped it( at the keyword line' ts $'  for (const r of rows) {\n    it(\n      \'T-A-B-01: x\',\n      f);\n  }' 3 T-A-B-01
        '08' 'a wrapped test( at the keyword line' js $'  for (const r of rows) {\n    test(\n      \'T-A-B-01: x\',\n      f);\n  }' 3 T-A-B-01
        '09' 'a case in a forEach block of a ts file' ts $'  items.forEach((x) => {\n    it(\'T-A-B-01: x\', f);\n  });' 3 T-A-B-01
        '10' 'a case in a forEach block of a js file' js $'  items.forEach((x) => {\n    it(\'T-A-B-01: x\', f);\n  });' 3 T-A-B-01
      End

      It "Then: [Error] T-RUN-PTS-26-$1: reports $2"
        When call _check_file "$3" "a.spec.$3" "$_LOOP_DESCRIBE_LINE" "$4"
        The status should be success
        The output should equal '1 1 1'
        The stderr should equal "Error: a.spec.$3:$5: case ID without a variable branch in a loop: $6"
      End
    End
  End

  Describe 'When: edge cases'
    Describe 'cases that a loop does not reach'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, line after the group declaration
      Parameters
        '01' 'a case after a for block' $'  for (const r of rows) {\n    run(r);\n  }\n  it(\'T-A-B-01: x\', f);'
        '02' 'a case after a brace-less for' $'  for (const r of rows) run(r);\n  it(\'T-A-B-01: x\', f);'
        '03' 'a case after a forEach block' $'  items.forEach((x) => {\n    run(x);\n  });\n  it(\'T-A-B-01: x\', f);'
      End

      It "Then: [Edge] T-RUN-PTS-28-$1: passes $2"
        When call _check_file ts a.spec.ts "$_LOOP_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'a file read after an unclosed for block'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Edge] T-RUN-PTS-29: passes a case of the next file"
        When call _check_file_after_open_loop \
          "describe('T-A-C: x', () => {" "  it('T-A-C-01: x', f);"
        The status should be success
        The output should equal '2 1 0'
        The stderr should equal ''
      End
    End

    Describe 'a group title containing .forEach('
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Edge] T-RUN-PTS-44: opens no loop block for a ts describe title"
        When call _check_file ts a.spec.ts "describe('T-A-B: x.forEach()', () => {" "  it('[Normal] T-A-B-01: y', f)"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'wrapped case declarations with CRLF line ends'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Edge] T-RUN-PTS-19: reads a wrapped it( of a CRLF file"
        When call _check_file ts a.spec.ts \
          "$_DESCRIBE_LINE"$'\r' $'  it(\r' "    'T-ABC-AA-01: x',"$'\r' $'    f);\r'
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'each tables'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, lines after the group declaration
      Parameters
        '01' 'a title after a row that looks like a closing line' $'it.each([\n  [`\n  ])(\'T-CFG-GI-99-%s\'`],\n])(\'T-CFG-GI-03-%s\', fn)'
        '02' 'a table with a row that looks like a case' $'it.each`\n  code\n  it(\'T-CFG-GI-99: x\')\n`(\'T-CFG-GI-03-$code\', fn)'
        '03' 'a wrapped title of a CRLF table' $'it.each([\r\n  [\'a\'],\r\n])(\r\n  \'T-CFG-GI-03-%s\',\r\n  fn)\r'
        '04' 'one-line rows holding parentheses' "it.each(makeRows(a))('T-CFG-GI-03-%s (x)', fn)"
      End

      It "Then: [Edge] T-RUN-PTS-35-$1: reads $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'each tables with rows that do not abandon them'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      # Branch number, description, lines after the group declaration
      Parameters
        '01' 'nested brackets and objects at a deeper indent' $'it.each([\n  [\n    { a: [1] },\n  ],\n  {\n  },\n])(\'T-CFG-GI-03-%s\', f)'
        '02' 'row strings that hold it(' $'it.each([\n  \'it(x)\',\n\'it(y)\',\n])(\'T-CFG-GI-03-%s\', f)'
      End

      It "Then: [Edge] T-RUN-PTS-40-$1: reads $2"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "$3"
        The status should be success
        The output should equal '1 1 0'
        The stderr should equal ''
      End
    End

    Describe 'each calls with another modifier'
      BeforeEach '_setup_tmpdir'
      AfterEach '_cleanup_tmpdir'

      It "Then: [Edge] T-RUN-PTS-36: ignores it.only.each"
        When call _check_file ts a.spec.ts "$_EACH_DESCRIBE_LINE" "it.only.each(rows)('T-CFG-GI-03: x', fn)"
        The status should be success
        The output should equal '1 0 0'
        The stderr should equal ''
      End
    End

    Describe 'indented lines'
      # Branch number, description, preceding group ID, line, expected counts
      Parameters
        '01' 'an indented group line' '' $' \tdescribe(\'T-ABC-AA: x\'' '1 0 0'
        '02' 'an indented case line' T-ABC-AA $' \tit(\'T-ABC-AA-01: x\'' '0 1 0'
      End

      It "Then: [Edge] T-RUN-PTS-06-$1: counts $2"
        When call _check_line "$3" "$4"
        The status should be success
        The output should equal "$5"
        The stderr should equal ''
      End
    End

    Describe 'indented wrapped declarations'
      It "Then: [Edge] T-RUN-PTS-20: reads a tab-indented test( with a double-quoted next line"
        When call _check_line T-ABC-AA $'\ttest(' $'\t\t"T-ABC-AA-01: x",'
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End

    Describe 'lines that declare nothing'
      # Branch number, description, line
      Parameters
        '01' 'a derived case keyword' "it.skip('T-ABC-AA-01: x'"
        '02' 'a case keyword separated from "("' "it ('T-ABC-AA-01: x'"
        '03' 'a group keyword with no title literal' "describe(name, 'T-ABC-AA: x'"
        '04' 'a group keyword joined to its quote' "describe'T-ABC-AA: x'"
        '05' 'a group keyword after another character' "// describe('T-ABC-AA: x'"
        '06' 'a case keyword after another character' "// it('T-ABC-AA-01: x'"
        '07' 'an empty line' ''
        '08' 'a blank line' $' \t '
      End

      It "Then: [Edge] T-RUN-PTS-07-$1: ignores $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End
    End

    Describe 'lines that do not read the next line'
      It "Then: [Edge] T-RUN-PTS-21: ignores a wrapped describe("
        When call _check_line '' 'describe(' "  'T-ABC-AA: x',"
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End

      It "Then: [Edge] T-RUN-PTS-22: ignores a wrapped case keyword after another word"
        When call _check_line T-ABC-AA 'await it(' "  'T-ABC-AA-01: x',"
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End
    End

    Describe 'non-declarations without a next line'
      It "Then: [Edge] T-RUN-PTS-25: ignores a line that declares nothing, under set -u"
        Set 'nounset:on'
        When call _check_line T-ABC-AA 'await f();'
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End
    End
  End
End
