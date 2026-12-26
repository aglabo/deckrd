#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/tempfile.lib.unit.spec.sh
# @(#) : BDD unit tests for the tempfile.lib.sh temp file library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

_LIB="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/tempfile.lib.sh"

# Make an empty fixture directory and set FIXTURE_DIR to it.
setup_fixture() {
  FIXTURE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")
}

# Remove the fixture directory.
cleanup_fixture() {
  rm -rf "${FIXTURE_DIR}"
}

# Succeed when the subject is a regular file.
is_regular_file() {
  [ -f "${is_regular_file:?}" ]
}

# Redefine mktemp to print its arguments only, so that nothing is created.
print_mktemp_args() {
  mktemp() {
    printf '%s\n' "$*"
  }
}

Describe "T-LIB-TNM: temp_name"
  Include "${_LIB}"

  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture'

  Describe "Given: TMPDIR and TEMP are both set"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}"' 'TEMP="${FIXTURE_DIR}/temp"'

    Describe "When: temp_name is called without a prefix"
      Describe "Then: [T-01-01] - prints a candidate path and creates nothing"
        It "[Normal] T-LIB-TNM-01: prints one deckrd path under TMPDIR and creates nothing"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should not end with "XXXXXX"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End

    Describe "When: temp_name is called with a prefix"
      Describe "Then: [T-01-01] - prints a candidate path with the given prefix"
        It "[Normal] T-LIB-TNM-02: accepts every allowed character class"
          When call temp_name Az09_-
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/Az09_--temp.??????"
        End
      End
    End

    Describe "When: temp_name is called with an empty prefix"
      Describe "Then: [T-01-02] - treats the empty prefix as omitted"
        It "[Edge] T-LIB-TNM-07: uses deckrd for an empty prefix"
          When call temp_name ""
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
        End
      End
    End

    Describe "When: temp_name is called with a disallowed prefix"
      Describe "Then: [T-01-03] - rejects the prefix"
        It "[Error] T-LIB-TNM-08: rejects a path separator"
          When call temp_name a/b
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: a/b"
        End

        It "[Error] T-LIB-TNM-09: rejects a non-ASCII letter in a UTF-8 locale"
          LC_ALL=C.UTF-8
          When call temp_name $'a\xc3\xa9'
          The status should eq 1
          The output should eq ""
          The stderr should eq $'Error: invalid prefix: a\xc3\xa9'
        End
      End
    End
  End

  Describe "Given: TMPDIR is empty and TEMP is a fixture directory"
    BeforeEach 'TMPDIR=""' 'TEMP="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - skips the empty TMPDIR"
        It "[Edge] T-LIB-TNM-03: prints a path under TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both empty"
    BeforeEach 'TMPDIR=""' 'TEMP=""'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-LIB-TNM-04: prints a path under /tmp"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/deckrd-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is the root directory"
    BeforeEach 'TMPDIR="/"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - prints a path with a single leading slash"
        It "[Edge] T-LIB-TNM-06: prints a path directly under /"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/deckrd-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is a relative path"
    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - rejects the directory"
        It "[Error] T-LIB-TNM-10: prints the relative directory error and no path"
          TMPDIR="rel"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: relative temp directory: rel"
        End

        It "[Error] T-LIB-TNM-50: rejects the drive-relative C:rel as a relative directory"
          TMPDIR="C:rel"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: relative temp directory: C:rel"
        End
      End
    End
  End

  Describe "Given: the temp directory starts with a drive letter, or looks like it"
    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - lowercases the drive letter only and prints the bash form"
        It "[Edge] T-LIB-TNM-05: prints a path with / separators only"
          TMPDIR='W:\deckrd-tmp\dir\'
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/deckrd-tmp/dir/deckrd-temp.??????"
        End

        It "[Edge] T-LIB-TNM-12: keeps the case of the rest of the path"
          TMPDIR='W:\Deckrd-Tmp\Dir'
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/Deckrd-Tmp/Dir/deckrd-temp.??????"
        End

        It "[Edge] T-LIB-TNM-14: keeps a lowercase drive letter of a Windows-form path"
          TMPDIR='w:\temp'
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/temp/deckrd-temp.??????"
        End

        It "[Edge] T-LIB-TNM-20: converts C: to /c"
          TMPDIR="C:"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/c/deckrd-temp.??????"
        End

        It "[Normal] T-LIB-TNM-30: prints a path under the lowercased drive"
          TMPDIR="/W/Temp"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/Temp/deckrd-temp.??????"
        End

        It "[Edge] T-LIB-TNM-32: prints a path under /w"
          TMPDIR="/W"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/deckrd-temp.??????"
        End

        It "[Edge] T-LIB-TNM-33: keeps the path unchanged"
          TMPDIR="/Work/Temp"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/Work/Temp/deckrd-temp.??????"
        End
      End
    End
  End

  Describe "Given: a boundary temp directory"
    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - prints a path under the converted directory"
        It "[Edge] T-LIB-TNM-51: converts a drive root to /c"
          TMPDIR='C:\'
          When call temp_name
          The status should be success
          The output should match pattern "/c/deckrd-temp.??????"
        End

        It "[Edge] T-LIB-TNM-54: keeps both leading slashes of a UNC path"
          TMPDIR='\\srv\share'
          When call temp_name
          The status should be success
          The output should match pattern "//srv/share/deckrd-temp.??????"
        End
      End

      Describe "Then: [T-01-03] - rejects the directory"
        It "[Error] T-LIB-TNM-52: rejects a drive that is not a letter"
          TMPDIR="1:/x"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: relative temp directory: 1:/x"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are unset and nounset is on"
    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-LIB-TNM-53: prints a path under /tmp without an unbound variable error"
          When run env -u TMPDIR -u TEMP bash -c 'set -u; . "$1" && temp_name' _ "${_LIB}"
          The status should be success
          The output should match pattern "/tmp/deckrd-temp.??????"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the temp directory holds . or .. segments"
    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - accepts the segments and prints them unchanged"
        It "[Edge] T-LIB-TNM-42: keeps dot segments at both ends"
          TMPDIR="W:/./a/.."
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/./a/../deckrd-temp.??????"
        End
      End
    End
  End
End

Describe "T-LIB-MKT: make_temp"
  Include "${_LIB}"

  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture'

  # Succeed when the subject is a directory.
  is_directory() {
    [ -d "${is_directory:?}" ]
  }

  # Redefine mktemp to append its arguments to mktemp.log, then run the real one.
  record_mktemp() {
    mktemp() {
      printf '%s\n' "$*" >>"${FIXTURE_DIR}/mktemp.log"
      command mktemp "$@"
    }
  }

  Describe "Given: TMPDIR is a fixture directory"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}"'

    Describe "When: make_temp is called and mktemp calls are recorded"
      BeforeEach 'record_mktemp'

      Describe "Then: [T-02-01] - creates the file in one mktemp call"
        It "[Normal] T-LIB-MKT-01: creates a regular file and prints its path"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should satisfy is_regular_file
          The contents of file "${FIXTURE_DIR}/mktemp.log" should eq "${FIXTURE_DIR}/deckrd-temp.XXXXXX"
        End
      End
    End

    Describe "When: make_temp is called with -d and a prefix"
      Describe "Then: [T-02-01] - creates the directory named with the prefix"
        It "[Normal] T-LIB-MKT-02: creates a directory and prints its path"
          When call make_temp -d myapp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/myapp-temp.??????"
          The output should satisfy is_directory
        End
      End
    End

    Describe "When: make_temp is called with a disallowed prefix"
      Describe "Then: [T-02-02] - rejects the prefix and creates nothing"
        It "[Error] T-LIB-MKT-03: rejects a path separator"
          When call make_temp -d a/b
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: a/b"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: a fixture directory and boundary arguments"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}"'

    Describe "When: make_temp is called without a prefix or with an empty one"
      Describe "Then: [T-02-01] - uses the deckrd prefix"
        It "[Edge] T-LIB-MKT-08: creates a deckrd directory for -d alone"
          When call make_temp -d
          The status should be success
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should satisfy is_directory
        End

        It "[Edge] T-LIB-MKT-09: creates a deckrd file for an empty prefix"
          When call make_temp ""
          The status should be success
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End

    Describe "When: make_temp is called with -d after the prefix"
      Describe "Then: [T-02-01] - ignores the extra argument"
        It "[Edge] T-LIB-MKT-13: creates a file named with the prefix"
          When call make_temp myapp -d
          The status should be success
          The output should match pattern "${FIXTURE_DIR}/myapp-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End

    Describe "When: make_temp is called with a prefix outside the allowed characters"
      Describe "Then: [T-02-02] - rejects the prefix and creates nothing"
        Parameters
          "01" "a.b"
          "02" ".."
          "03" "a b"
        End

        It "[Error] T-LIB-MKT-10-$1: rejects '$2'"
          When call make_temp "$2"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: $2"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: a temp directory whose path holds a space"
    setup_spaced_tmpdir() {
      mkdir "${FIXTURE_DIR}/a b"
      TMPDIR="${FIXTURE_DIR}/a b"
    }
    BeforeEach 'setup_spaced_tmpdir'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-01] - creates the file in that directory"
        It "[Edge] T-LIB-MKT-12: prints the path of a regular file"
          When call make_temp
          The status should be success
          The output should match pattern "${FIXTURE_DIR}/a b/deckrd-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End
  End

  Describe "Given: a temp directory that does not exist"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/missing"'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-02] - fails and prints no path"
        It "[Error] T-LIB-MKT-07: returns non-zero with the mktemp message"
          When call make_temp
          The status should be failure
          The output should eq ""
          The stderr should be present
        End
      End
    End
  End

  Describe "Given: a relative TMPDIR and a disallowed prefix"
    BeforeEach 'TMPDIR="rel"'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-02] - checks the prefix first"
        It "[Error] T-LIB-MKT-11: reports only the prefix error"
          When call make_temp a/b
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: a/b"
        End
      End
    End
  End

  Describe "Given: TMPDIR is a Windows-form drive path"
    BeforeEach "TMPDIR='W:\\deckrd-tmp'"

    Describe "When: make_temp is called and mktemp only prints its arguments"
      BeforeEach 'print_mktemp_args'

      Describe "Then: [T-01-01] - passes the bash form to mktemp"
        It "[Normal] T-LIB-MKT-05: passes a template under the converted directory"
          When call make_temp
          The status should be success
          The output should eq "/w/deckrd-tmp/deckrd-temp.XXXXXX"
        End
      End
    End
  End

  Describe "Given: TMPDIR is an existing relative directory"
    setup_relative_tmpdir() {
      cd "${FIXTURE_DIR}" || return 1
      mkdir rel
      TMPDIR=rel
    }
    leave_fixture_dir() {
      cd "${SHELLSPEC_PROJECT_ROOT}" || return 1
    }
    BeforeEach 'setup_relative_tmpdir'
    AfterEach 'leave_fixture_dir'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-02] - rejects the directory and creates nothing"
        It "[Error] T-LIB-MKT-04: prints the relative directory error and no path"
          When call make_temp
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: relative temp directory: rel"
          The path "${FIXTURE_DIR}/rel" should be empty directory
        End
      End
    End
  End
End

Describe "T-LIB-MTB: make_temp_beside"
  Include "${_LIB}"

  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture'

  Describe "Given: an existing target file"
    setup_target() {
      printf '%s\n' '{"a":1}' >"${FIXTURE_DIR}/data.json"
    }
    BeforeEach 'setup_target'

    Describe "When: make_temp_beside is called with the target"
      Describe "Then: [T-01-01] - creates a sibling temp of the target and prints its path"
        It "[Normal] T-LIB-MTB-01: creates <target>.tmp.?????? and leaves the target unchanged"
          When call make_temp_beside "${FIXTURE_DIR}/data.json"
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/data.json.tmp.[A-Za-z0-9][A-Za-z0-9][A-Za-z0-9][A-Za-z0-9][A-Za-z0-9][A-Za-z0-9]"
          The output should satisfy is_regular_file
          The contents of file "${FIXTURE_DIR}/data.json" should eq '{"a":1}'
        End
      End
    End
  End

  Describe "Given: a target in a directory that does not exist"
    Describe "When: make_temp_beside is called with the target"
      Describe "Then: [T-01-01] - fails and prints no path"
        It "[Error] T-LIB-MTB-03: returns non-zero with the mktemp message"
          When call make_temp_beside "${FIXTURE_DIR}/missing/data.json"
          The status should be failure
          The output should eq ""
          The stderr should be present
        End
      End
    End
  End

  Describe "Given: a target path with an upper-case drive letter and mktemp only prints its arguments"
    BeforeEach 'print_mktemp_args'

    Describe "When: make_temp_beside is called with the target"
      Describe "Then: [T-01-02] - does not convert the target path"
        It "[Edge] T-LIB-MTB-02: keeps the target path as given"
          When call make_temp_beside /W/Temp/data.json
          The status should be success
          The output should eq "/W/Temp/data.json.tmp.XXXXXX"
        End
      End
    End
  End
End

Describe "T-LIB-TLD: Loading tempfile.lib.sh"
  # Source $1 in a new bash, and print each expected function that is not defined.
  missing_functions_after_source() {
    bash -c '
      . "$1" || exit
      for name in jq_read write_json_file normalize_dir_path make_temp make_temp_beside; do
        declare -F "$name" >/dev/null || echo "$name"
      done
    ' bash "$1"
  }

  # Source the library in a new bash, and print what it changed in that shell.
  source_in_fresh_bash() {
    env -u SCRIPT_ROOT bash -c '
      before="${SHELLOPTS}/${BASHOPTS}"
      . "$1" || exit
      [[ $before == "${SHELLOPTS}/${BASHOPTS}" ]] || echo "options changed"
      [[ -z ${SCRIPT_ROOT+x} ]] || echo "variables set"
    ' bash "$1"
  }

  Describe "Given: SCRIPT_ROOT is unset"
    Describe "When: the library is sourced"
      Describe "Then: [T-03-01] - leaves the caller unchanged"
        It "[Normal] T-LIB-TLD-01: changes no shell option, sets no SCRIPT_ROOT, prints nothing"
          When run source_in_fresh_bash "${_LIB}"
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: utils.lib.sh sources tempfile.lib.sh"
    Describe "When: only utils.lib.sh is sourced"
      Describe "Then: [T-01-02] - defines every function of both libraries"
        It "[Edge] T-LIB-TLD-02: defines every function and prints no error"
          When run missing_functions_after_source "${_LIB%/*}/utils.lib.sh"
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: no other library is loaded"
    BeforeEach 'setup_fixture'
    AfterEach 'cleanup_fixture'

    # Source the library alone in a new bash, call every public function, and print
    # each utils.lib.sh function that is defined.
    use_alone_in_fresh_bash() {
      TMPDIR="${FIXTURE_DIR}" bash -c '
        . "$1" || exit
        temp_name >/dev/null && file="$(make_temp)" && make_temp_beside "$file" >/dev/null || exit
        for name in jq_read write_json_file normalize_dir_path; do
          ! declare -F "$name" || exit 1
        done
      ' bash "${_LIB}"
    }

    Describe "When: only tempfile.lib.sh is sourced"
      Describe "Then: [T-01-02] - works without any other library"
        It "[Edge] T-LIB-TLD-03: every temp function succeeds and no utils function is defined"
          When run use_alone_in_fresh_bash
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End
