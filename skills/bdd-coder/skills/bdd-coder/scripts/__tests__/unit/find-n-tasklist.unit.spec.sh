#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/find-n-tasklist.unit.spec.sh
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
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"

# --- Internal helpers ---

# Functions
# Creates an empty fixture directory, used as the temp directory.
# Sets _D to its absolute path
_setup_fixture() {
  _D="$(make_spec_tmpdir)"
}

# Removes the fixture directory, restoring the permissions a test took away
_teardown_fixture() {
  chmod -R u+rwx "$_D"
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

# Creates a fixture task list with one well-formed Task ID line per ID.
# $1: path relative to the fixture directory
# $@: the IDs
_fixture_task() {
  local path="$1"
  shift
  local id lines=()
  for id; do
    lines+=("  - Task ID: \`${id}\`")
  done
  _fixture_file "$path" "${lines[@]}"
}

# Creates a symlink in the fixture directory, with its parent directories.
# $1: the target, relative to the fixture directory, which may not exist
# $2: path of the link, relative to the fixture directory
_fixture_link() {
  local link="${_D}/$2"
  mkdir -p "${link%/*}"
  ln -s "${_D}/$1" "$link"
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

# Succeeds when chmod 000 does not stop this user (root, Git Bash)
_cannot_lock() {
  local probe locked=0
  probe="$(make_spec_tmpdir)"
  chmod 000 "$probe"
  [[ -x $probe ]] || locked=1
  chmod u+rwx "$probe"
  rmdir "$probe"
  [[ $locked -eq 0 ]]
}

# Succeeds when en_US.UTF-8 does not let [0-9] match a fullwidth digit, so the
# locale cannot show the difference (missing locale, Git Bash)
_no_wide_digit_locale() {
  ! env LC_ALL=en_US.UTF-8 bash -c '[[ ０ =~ ^[0-9]$ ]]' 2>/dev/null
}

# Succeeds when ln -s does not make a symlink (Git Bash copies, or fails)
_no_symlinks() {
  local probe made=0
  probe="$(make_spec_tmpdir)"
  : >"${probe}/target"
  ln -s "${probe}/target" "${probe}/link" 2>/dev/null && [[ -L ${probe}/link ]] || made=1
  rm -rf "$probe"
  [[ $made -ne 0 ]]
}

# --- Tests ---

# find_n_tasklist finds the task list file that holds a natural task ID
Describe 'T-IDR-FNT: find_n_tasklist'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Context 'When: 正常系'
    It '[Normal] T-IDR-FNT-01: Scenario ID in one file -> prints its path'
      _fixture_task tasklist/a.tasklist.md N-007-02
      When call find_n_tasklist "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-02: Target ID -> prints the file with a Scenario line of it'
      _fixture_task tasklist/a.tasklist.md N-007-01
      When call find_n_tasklist "$_D" N-007
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-03: two Scenarios in one file -> prints the path once'
      _fixture_task tasklist/a.tasklist.md N-007-01 N-007-02
      When call find_n_tasklist "$_D" N-007
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-04: file in a subdirectory -> prints its path'
      _fixture_task tasklist/deckrd/libs/a.tasklist.md N-007-02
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
      _fixture_task tasklist/a.tasklist.md N-007-02
      When run command bash "$_SCRIPT" "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-41: missing temp directory -> reports not found'
      When call find_n_tasklist "$_D/missing/temp" N-007-02
      The status should equal 2
      The output should equal ''
      The error should include 'decompose the request again'
    End

    It '[Normal] T-IDR-FNT-45: file under a symlinked directory -> prints its path through the link'
      Skip if 'symlinks are not available' _no_symlinks
      _fixture_task real/a.tasklist.md N-007-02
      _fixture_link real tasklist/link
      When call find_n_tasklist "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/link/a.tasklist.md"
      The error should equal ''
    End

    It '[Normal] T-IDR-FNT-46: symlinked task list file -> prints the path of the link'
      Skip if 'symlinks are not available' _no_symlinks
      _fixture_task real/a.tasklist.md N-007-02
      _fixture_link real/a.tasklist.md tasklist/a.tasklist.md
      When call find_n_tasklist "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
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

    It '[Error] T-IDR-FNT-12: three-digit Scenario number with a leading zero -> fails with an error'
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
      _fixture_task tasklist/a.tasklist.md N-001-01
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
      _fixture_task tasklist/a.tasklist.md N-007-02
      _fixture_task tasklist/sub/b.tasklist.md N-007-02
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 3
      The output should equal ''
      The error should include "$_D/tasklist/a.tasklist.md"
      The error should include "$_D/tasklist/sub/b.tasklist.md"
    End

    It '[Error] T-IDR-FNT-18: Target ID in two files -> lists both paths'
      _fixture_task tasklist/a.tasklist.md N-007-01
      _fixture_task tasklist/b.tasklist.md N-007-02
      When call find_n_tasklist "$_D" N-007
      The status should equal 3
      The output should equal ''
      The error should include "$_D/tasklist/a.tasklist.md"
      The error should include "$_D/tasklist/b.tasklist.md"
    End

    It '[Error] T-IDR-FNT-28: grep fails without output -> reports the failure'
      _fixture_task tasklist/a.tasklist.md N-007-02
      _stub_failing_grep
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'grep: stub failure'
      The error should include $'
Error:'
    End

    It '[Error] T-IDR-FNT-29: grep prints a match and fails -> prints no path'
      _fixture_task tasklist/a.tasklist.md N-007-02
      _stub_failing_grep "$_D/tasklist/a.tasklist.md"
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include $'
Error:'
    End

    It '[Error] T-IDR-FNT-30: run as a script and grep fails -> reports the failure'
      _fixture_task tasklist/a.tasklist.md N-007-02
      _stub_failing_grep
      When run command bash "$_SCRIPT" "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'grep: stub failure'
      The error should include $'
Error:'
    End

    It '[Error] T-IDR-FNT-33: three arguments -> fails with an error'
      _fixture_task tasklist/a.tasklist.md N-007-02
      When call find_n_tasklist "$_D" N-007 extra
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-34: run as a script with three arguments -> fails with an error'
      _fixture_task tasklist/a.tasklist.md N-007-02
      When run command bash "$_SCRIPT" "$_D" N-007 extra
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-38: unsearchable temp directory -> reports the failure'
      Skip if 'chmod 000 has no effect' _cannot_lock
      _fixture_task temp/tasklist/a.tasklist.md N-007-02
      chmod 000 "$_D/temp"
      When call find_n_tasklist "$_D/temp" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'Error:'
    End

    It '[Error] T-IDR-FNT-39: unreadable subdirectory beside a match -> reports the failure'
      Skip if 'chmod 000 has no effect' _cannot_lock
      _fixture_task tasklist/a.tasklist.md N-007-02
      mkdir "$_D/tasklist/locked"
      chmod 000 "$_D/tasklist/locked"
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'Error:'
    End

    It '[Error] T-IDR-FNT-42: fullwidth Target number -> fails with an error'
      Skip if 'en_US.UTF-8 does not match fullwidth digits' _no_wide_digit_locale
      When run command env LC_ALL=en_US.UTF-8 bash "$_SCRIPT" "$_D" 'N-００７'
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-43: fullwidth Scenario number -> fails with an error'
      Skip if 'en_US.UTF-8 does not match fullwidth digits' _no_wide_digit_locale
      When run command env LC_ALL=en_US.UTF-8 bash "$_SCRIPT" "$_D" 'N-007-０２'
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-47: broken task list symlink -> reports the failure'
      Skip if 'symlinks are not available' _no_symlinks
      _fixture_link nowhere tasklist/b.tasklist.md
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'Error:'
    End

    It '[Error] T-IDR-FNT-56: Scenario number of 100 and higher with a leading zero -> fails with an error'
      When call find_n_tasklist "$_D" N-007-0100
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-57: Scenario number 00 -> fails with an error'
      When call find_n_tasklist "$_D" N-007-00
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-FNT-60: Scenario number 00 -> error message says 00 is not allowed'
      When call find_n_tasklist "$_D" N-007-00
      The status should equal 1
      The output should equal ''
      The error should equal 'Error: the ID must be N-<Target> or N-<Target>-<Scenario> (Target: 3 or more digits; Scenario: 01-99, then 100 and higher; 00 is not allowed): N-007-00'
    End

    Describe 'an empty or padded ID'
      Parameters
        '01' 'empty' ''
        '02' 'leading space' ' N-007'
        '03' 'trailing space' 'N-007-02 '
        '04' 'trailing newline' $'N-007\n'
      End

      It "[Error] T-IDR-FNT-49-$1: $2 ID -> fails with an error"
        When call find_n_tasklist "$_D" "$3"
        The status should equal 1
        The output should equal ''
        The error should start with 'Error:'
      End
    End
  End

  Context 'When: エッジケース'
    It '[Edge] T-IDR-FNT-50: empty tasklist directory -> not found'
      mkdir "$_D/tasklist"
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should include 'decompose the request again'
    End

    It '[Edge] T-IDR-FNT-51: trailing blanks after the ID line -> prints the path'
      _fixture_file tasklist/a.tasklist.md $'  - Task ID: `N-007-02` \t'
      When call find_n_tasklist "$_D" N-007-02
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-52: line without indentation -> not found'
      _fixture_file tasklist/a.tasklist.md '- Task ID: `N-007-02`'
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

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
      _fixture_task tasklist/a.tasklist.md N-0070-01
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-23: Target ID against a line without a Scenario number -> not found'
      _fixture_task tasklist/a.tasklist.md N-007
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-24: ID only in a file not named *.tasklist.md -> not found'
      _fixture_task tasklist/a.md N-007-02
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-25: four-digit Target number -> prints the path'
      _fixture_task tasklist/a.tasklist.md N-1000-01
      When call find_n_tasklist "$_D" N-1000-01
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-26: path with a space -> prints the path'
      _fixture_task 'local data/tasklist/a.tasklist.md' N-007-02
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
      _fixture_task tasklist/a.tasklist.md N-007-02
      grep() { return 127; }
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 4
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-35: empty third argument -> fails with an error'
      _fixture_task tasklist/a.tasklist.md N-007-02
      When call find_n_tasklist "$_D" N-007 ''
      The status should equal 1
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-36: Scenario ID against a longer Scenario number -> not found'
      _fixture_task tasklist/a.tasklist.md N-007-020
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-37: Target ID against a longer Scenario number -> not found'
      _fixture_task tasklist/a.tasklist.md N-007-020
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-40: unsearchable parent of the temp directory -> reports the failure'
      Skip if 'chmod 000 has no effect' _cannot_lock
      _fixture_task locked/temp/tasklist/a.tasklist.md N-007-02
      chmod 000 "$_D/locked"
      When call find_n_tasklist "$_D/locked/temp" N-007-02
      The status should equal 4
      The output should equal ''
      The error should include 'Error:'
    End

    It '[Edge] T-IDR-FNT-44: Target ID against a fullwidth Scenario number -> not found'
      Skip if 'en_US.UTF-8 does not match fullwidth digits' _no_wide_digit_locale
      _fixture_task tasklist/a.tasklist.md N-007-０１
      When run command env LC_ALL=en_US.UTF-8 bash "$_SCRIPT" "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-48: symlink not named *.tasklist.md to a task list -> not found'
      Skip if 'symlinks are not available' _no_symlinks
      _fixture_task real/a.tasklist.md N-007-02
      _fixture_link real/a.tasklist.md tasklist/a.md
      When call find_n_tasklist "$_D" N-007-02
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-53: Scenario ID with a number of 100 and higher -> prints its path'
      _fixture_task tasklist/a.tasklist.md N-007-100
      When call find_n_tasklist "$_D" N-007-100
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-54: Target ID against a Scenario number of 100 and higher -> prints the path'
      _fixture_task tasklist/a.tasklist.md N-007-100
      When call find_n_tasklist "$_D" N-007
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-55: Scenario ID N-007-10 against a N-007-100 line -> not found'
      _fixture_task tasklist/a.tasklist.md N-007-100
      When call find_n_tasklist "$_D" N-007-10
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-58: Target ID against a Scenario number of 00 -> not found'
      _fixture_task tasklist/a.tasklist.md N-007-00
      When call find_n_tasklist "$_D" N-007
      The status should equal 2
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Edge] T-IDR-FNT-59: Scenario number 99 -> prints the path'
      _fixture_task tasklist/a.tasklist.md N-007-99
      When call find_n_tasklist "$_D" N-007-99
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End

    It '[Edge] T-IDR-FNT-61: Scenario number 01 -> prints the path'
      _fixture_task tasklist/a.tasklist.md N-007-01
      When call find_n_tasklist "$_D" N-007-01
      The status should be success
      The output should equal "$_D/tasklist/a.tasklist.md"
      The error should equal ''
    End
  End
End
