#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins/__tests__/unit/go-id-checker.plugin.unit.spec.sh
# @(#) : BDD unit tests for go-id-checker.plugin.sh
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
Include "${_PLUGIN_DIR}/go-id-checker.plugin.sh"

# --- Internal helpers ---

# Functions
# Prints the go value the plugin registered in a language table. $1: table name
_registered_value() {
  local -n _table="$1"
  echo "${_table[go]}"
}

# Sets the preceding group ID, reads one line, and prints the group, case, and error counts.
# Call after counts_init and declared_ids_init. $1: preceding group ID, $2: line
_check_line() {
  _GROUP_ID="$1"
  check_go_line a_test.go:1 "$2" || return 1
  echo "${_COUNTS[group]} ${_COUNTS[case]} ${_COUNTS[errors]}"
}

# --- Tests ---

# check_go_line of go-id-checker.plugin.sh. Registration in the language tables, and counting and checking of t.Run declaration lines
Describe 'T-RUN-PGO: check_go_line'
  BeforeEach 'counts_init' 'declared_ids_init'

  Describe 'When: normal cases'
    Describe 'language tables'
      # Branch number, description, table name, expected value
      Parameters
        '01' 'the file name glob' LANG_FILES '*_test.go'
        '02' 'the line handler' LANG_HANDLER check_go_line
      End

      It "Then: [Normal] T-RUN-PGO-01-$1: registers $2"
        When call _registered_value "$3"
        The status should be success
        The output should equal "$4"
      End
    End

    Describe 'group declarations'
      It 'Then: [Normal] T-RUN-PGO-02-01: counts a group declared by t.Run'
        When call _check_line '' 't.Run("T-ABC-AA: x", f)'
        The status should be success
        The output should equal '1 0 0'
        The stderr should equal ''
      End
    End

    Describe 'case declarations'
      # Branch number, description, line
      Parameters
        '01' 'a case declared by t.Run' 't.Run("T-ABC-AA-01: x", f)'
        '02' 'a table-driven ID as a case' 't.Run("T-ABC-AA-03-"+tc.name, f)'
      End

      It "Then: [Normal] T-RUN-PGO-03-$1: counts $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 1 0'
        The stderr should equal ''
      End
    End
  End

  Describe 'When: error cases'
    Describe 't.Run lines without a readable ID'
      # Branch number, description, line
      Parameters
        '01' 'a title without an ID' 't.Run("sample", f)'
        '02' 'a call without a title literal' 't.Run(name, f)'
        '03' 'a blank before the quote' 't.Run( "T-ABC-AA-01: x", f)'
        '04' 'an empty title literal' 't.Run("", f)'
      End

      It "Then: [Error] T-RUN-PGO-04-$1: reports $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 0 1'
        The stderr should equal 'Error: a_test.go:1: no case ID'
      End
    End
  End

  Describe 'When: edge cases'
    Describe 'indented lines'
      # Branch number, description, preceding group ID, line, expected counts
      Parameters
        '01' 'an indented group line' '' $' \tt.Run("T-ABC-AA: x", f)' '1 0 0'
        '02' 'an indented case line' T-ABC-AA $'\tt.Run("T-ABC-AA-01: x", f)' '0 1 0'
      End

      It "Then: [Edge] T-RUN-PGO-05-$1: counts $2"
        When call _check_line "$3" "$4"
        The status should be success
        The output should equal "$5"
        The stderr should equal ''
      End
    End

    Describe 'lines that declare nothing'
      # Branch number, description, line
      Parameters
        '01' 'a call that does not start its line' 'if !t.Run("T-ABC-AA-01: x", f) {'
        '02' 'a word that differs from t.Run at the dot' $'\ttXRun(name, f)'
        '03' 'an empty line' ''
        '04' 'a blank line' $' \t '
      End

      It "Then: [Edge] T-RUN-PGO-06-$1: ignores $2"
        When call _check_line T-ABC-AA "$3"
        The status should be success
        The output should equal '0 0 0'
        The stderr should equal ''
      End
    End
  End
End
