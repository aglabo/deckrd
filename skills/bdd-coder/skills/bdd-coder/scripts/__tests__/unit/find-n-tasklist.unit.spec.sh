#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/find-n-tasklist.unit.spec.sh
# @(#) : BDD unit tests for find-n-tasklist.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016,SC2329

# --- Target ---

# The script under test. Included for the function, and run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/find-n-tasklist.sh"
Include "$_SCRIPT"

# --- Internal helpers ---

# Functions
# Creates an empty fixture directory, used as the temp directory.
# Sets _D to its absolute path
_setup_fixture() {
  _D="$(mktemp -d)"
}

# Removes the fixture directory
_teardown_fixture() {
  rm -rf "$_D"
}

# Creates a fixture file with the given lines.
# $1: path relative to the fixture directory
# $@: the lines of the file
_fixture_file() {
  local path="${_D}/$1"
  shift
  mkdir -p "${path%/*}"
  printf '%s\n' "$@" >"$path"
}

# Replaces grep with a stub that fails with exit code 2, also in child bash.
# $1: the line the stub prints as a match before failing, none when omitted
_stub_failing_grep() {
  export _GREP_MATCH="${1-}"
  grep() {
    [[ -z $_GREP_MATCH ]] || echo "$_GREP_MATCH"
    echo 'grep: stub failure' >&2
    return 2
  }
  export -f grep
}

# --- Tests ---

# find_n_tasklist finds the task list file that holds a natural task ID
Describe 'T-IDR-FNT: find_n_tasklist'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Context 'When: 正常系'
    It '[Normal] T-IDR-FNT-01: Scenario ID in one file -> prints its path'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-02: Target ID -> prints the file with a Scenario line of it'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-01`'
      When call find_n_tasklist "$_D" N-007
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-03: two Scenarios in one file -> prints the path once'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-01`' '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-04: file in a subdirectory -> prints its path'
      _fixture_file tasklist/deckrd/libs/a.tasklist.md '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/deckrd/libs/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-05: CRLF file -> prints its path without CR'
      _fixture_file tasklist/a.tasklist.md $'  - Task ID: `N-007-02`\r'
      When call find_n_tasklist "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-06: run as a script -> prints the path'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      When run command bash "$_SCRIPT" "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-32: grep exits 1 -> reports not found'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      grep() { return 1; }
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
      The error should include 'decompose the request again'
    End
  End

  Context 'When: 異常系'
    It '[Error] T-IDR-FNT-07: no argument under set -u -> fails with an error'
      When run command bash -c 'set -u; . "$1"; find_n_tasklist' _ "$_SCRIPT"
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-08: empty temp directory -> fails with an error'
      When call find_n_tasklist '' N-007
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-09: no ID -> fails with an error'
      When call find_n_tasklist "$_D"
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-10: two-digit Target number -> fails with an error'
      When call find_n_tasklist "$_D" N-07
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-11: one-digit Scenario number -> fails with an error'
      When call find_n_tasklist "$_D" N-007-2
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-12: three-digit Scenario number -> fails with an error'
      When call find_n_tasklist "$_D" N-007-002
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-13: ID not in the N- form -> fails with an error'
      When call find_n_tasklist "$_D" T-01-02
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-14: pattern characters after the ID -> fails with an error'
      When call find_n_tasklist "$_D" 'N-007.*'
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-15: no matching Task ID -> asks to decompose again'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-001-01`'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
      The error should include 'N-007-02'
      The error should include 'decompose the request again'
    End

    It '[Error] T-IDR-FNT-16: no tasklist directory -> reports not found without a raw error'
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-17: same Scenario ID in two files -> lists both paths'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      _fixture_file tasklist/sub/b.tasklist.md '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 3
      The output should equal ''
      The error should include "$_D/tasklist/a.tasklist.md"
      The error should include "$_D/tasklist/sub/b.tasklist.md"
    End

    It '[Error] T-IDR-FNT-18: Target ID in two files -> lists both paths'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-01`'
      _fixture_file tasklist/b.tasklist.md '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007
      The status should equal 3
      The output should equal ''
      The error should include "$_D/tasklist/a.tasklist.md"
      The error should include "$_D/tasklist/b.tasklist.md"
    End

    It '[Error] T-IDR-FNT-28: grep fails without output -> reports the failure'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      _stub_failing_grep
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'grep: stub failure'
      The error should include $'
Error:'
    End

    It '[Error] T-IDR-FNT-29: grep prints a match and fails -> prints no path'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      _stub_failing_grep "$_D/tasklist/a.tasklist.md"
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include $'
Error:'
    End

    It '[Error] T-IDR-FNT-30: run as a script and grep fails -> reports the failure'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      _stub_failing_grep
      When run command bash "$_SCRIPT" "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'grep: stub failure'
      The error should include $'
Error:'
    End

    It '[Error] T-IDR-FNT-33: three arguments -> fails with an error'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007 extra
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-34: run as a script with three arguments -> fails with an error'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      When run command bash "$_SCRIPT" "$_D" N-007 extra
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End
  End

  Context 'When: エッジケース'
    It '[Edge] T-IDR-FNT-19: ID only in a quoted Handoff line -> not found'
      _fixture_file tasklist/a.tasklist.md '    > - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-20: line indented by four spaces -> not found'
      _fixture_file tasklist/a.tasklist.md '    - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-21: ID without backquotes -> not found'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: N-007-02'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-22: Target ID against a longer Target number -> not found'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-0070-01`'
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-23: Target ID against a line without a Scenario number -> not found'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007`'
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-24: ID only in a file not named *.tasklist.md -> not found'
      _fixture_file tasklist/a.md '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-25: four-digit Target number -> prints the path'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-1000-01`'
      When call find_n_tasklist "$_D" N-1000-01
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-26: path with a space -> prints the path'
      _fixture_file 'local data/tasklist/a.tasklist.md' '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D/local data" N-007-02
      The status should be success
      The output should equal "$_D/local data/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-27: sourced without arguments -> runs nothing'
      When run command bash -c '. "$1"' _ "$_SCRIPT"
      The status should be success
      The output should equal ''
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-31: grep exits above 2 -> reports the failure'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      grep() { return 127; }
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-35: empty third argument -> fails with an error'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007 ''
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-36: Scenario ID against a longer Scenario number -> not found'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-020`'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-37: Target ID against a longer Scenario number -> not found'
      _fixture_file tasklist/a.tasklist.md '  - Task ID: `N-007-020`'
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End
  End
End
