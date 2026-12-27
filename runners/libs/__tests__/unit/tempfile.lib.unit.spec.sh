#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/tempfile.lib.unit.spec.sh
# @(#) : BDD unit tests for the tempfile.lib.sh temp file library
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- internal helpers ---
# @description Make an empty fixture directory. BAD_DIR is a path in it that normalize_path rejects;
#              it is not created.
# @noargs
# @set FIXTURE_DIR string Fixture directory
# @set BAD_DIR string Rejected path
setup_fixture() {
  make_fixture_dir || return
  BAD_DIR="${FIXTURE_DIR}/./bad(name)"
}

# @description Succeed when the subject is a regular file.
# @noargs
# @exitcode 0 The subject is a regular file
# @exitcode 1 It is not
is_regular_file() {
  [ -f "${is_regular_file:?}" ]
}

# @description Succeed when the subject is a directory.
# @noargs
# @exitcode 0 The subject is a directory
# @exitcode 1 It is not
is_directory() {
  [ -d "${is_directory:?}" ]
}

# @description Succeed when the subject is a regular file, and remove it; for files made outside
#              FIXTURE_DIR.
# @noargs
# @exitcode 0 The file existed and is removed
# @exitcode 1 It is not a regular file
is_regular_file_then_remove() {
  [ -f "${is_regular_file_then_remove:?}" ] && rm -f "${is_regular_file_then_remove}"
}

# @description Succeed when the subject is a directory, and remove it; for directories made outside
#              FIXTURE_DIR.
# @noargs
# @exitcode 0 The directory existed and is removed
# @exitcode 1 It is not an empty directory
is_directory_then_remove() {
  [ -d "${is_directory_then_remove:?}" ] && rmdir "${is_directory_then_remove}"
}

# @description Set a directory variable and create the directory.
# @arg $1 string Variable name (TMPDIR or TEMP)
# @arg $2 string Directory
# @exitcode * Exit status of mkdir
setup_dir_var() {
  printf -v "$1" '%s' "$2"
  mkdir "$2"
}

# @description Define a temp_name that prints the marker path in the fixture directory.
# @noargs
# @exitcode 0 The stub is defined
stub_temp_name() {
  temp_name() {
    echo "${FIXTURE_DIR}/marker"
  }
}

# @description Define a mktemp that appends its arguments to <fixture>/mktemp.log, then runs the
#              command.
# @noargs
# @exitcode 0 The spy is defined
record_mktemp() {
  mktemp() {
    printf '%s\n' "$*" >>"${FIXTURE_DIR}/mktemp.log"
    command mktemp "$@"
  }
}

# @description Define a mktemp that only prints its arguments, for a directory that does not exist.
# @noargs
# @exitcode 0 The stub is defined
print_mktemp_args() {
  mktemp() {
    printf '%s\n' "$*"
  }
}

# @description Set TEMP to the fixture directory in the backslash form with a trailing backslash.
# @noargs
# @set TEMP string Backslash form of FIXTURE_DIR
setup_trailing_backslash_temp() {
  unset TMPDIR
  TEMP="${FIXTURE_DIR//\//\\}\\"
}

# @description Enter the fixture directory and set TMPDIR to the existing relative directory rel.
# @noargs
# @set TMPDIR string rel
# @exitcode 1 The fixture directory cannot be entered
setup_relative_tmpdir() {
  cd "${FIXTURE_DIR}" || return 1
  mkdir rel
  TMPDIR=rel
}

# @description Go back to the project root.
# @noargs
# @exitcode 1 The project root cannot be entered
leave_fixture_dir() {
  cd "${SHELLSPEC_PROJECT_ROOT}" || return 1
}

# @description Print the names in the fixture directory.
# @noargs
# @stdout Names, including hidden ones
list_fixture_dir() {
  ls -A "${FIXTURE_DIR}"
}

# --- test body ---
# @description temp_name prints a candidate temp path and creates nothing.
#              Scenarios: prefixes, the order of TMPDIR, TEMP and /tmp, and unusable directories.
Describe "T-RUN-TMP: temp_name"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/tempfile.lib.sh"

  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture_dir'

  Describe "Given: TMPDIR is a fixture directory"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - prints a candidate path and creates nothing"
        It "[Normal] T-RUN-TMP-01: prints one candidate path under TMPDIR"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should not end with "XXXXXX"
        End

        It "[Normal] T-RUN-TMP-02: creates nothing"
          When call temp_name
          The output should not be blank
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End

    Describe "When: temp_name is called with a prefix"
      Describe "Then: [T-01-01] - prints a candidate path with the given prefix"
        It "[Normal] T-RUN-TMP-16: uses the given prefix and creates nothing"
          When call temp_name deckrd
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should not end with "XXXXXX"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End

      Describe "Then: [T-01-01] - treats an empty prefix as omitted"
        It "[Edge] T-RUN-TMP-24: uses agla for an empty prefix and creates nothing"
          When call temp_name ""
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should not end with "XXXXXX"
          The stderr should eq ""
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End

      Describe "Then: [T-01-02] - uses a one-character prefix as given"
        It "[Edge] T-RUN-TMP-17: prints a candidate path with a one-character prefix"
          When call temp_name a
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/a-temp.??????"
        End
      End

      Describe "Then: [T-01-01] - rejects a prefix with a disallowed character"
        It "[Error] T-RUN-TMP-18: rejects a path separator and creates nothing"
          When call temp_name a/b
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: a/b"
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Error] T-RUN-TMP-19: rejects a symbol and creates nothing"
          When call temp_name 'a$b'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: invalid prefix: a$b'
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End

      Describe "Then: [T-01-02] - allows only ASCII letters, digits, "_" and "-" in every locale"
        It "[Edge] T-RUN-TMP-20: rejects a non-ASCII letter in a UTF-8 locale"
          LC_ALL=C.UTF-8
          When call temp_name $'a\xc3\xa9'
          The status should eq 1
          The output should eq ""
          The stderr should eq $'Error: invalid prefix: a\xc3\xa9'
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Edge] T-RUN-TMP-21: accepts every allowed character class"
          When call temp_name Az09_-
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/Az09_--temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both set"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/tmpdir"' 'TEMP="${FIXTURE_DIR}/temp"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - picks TMPDIR first"
        It "[Normal] T-RUN-TMP-05: prints a candidate path under TMPDIR, not under TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/tmpdir/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is a fixture directory"
    BeforeEach 'unset TMPDIR' 'TEMP="${FIXTURE_DIR}/temp"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - picks TEMP next"
        It "[Normal] T-RUN-TMP-06: prints a candidate path under TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is an empty fixture directory"
    BeforeEach 'unset TMPDIR' 'TEMP="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - creates nothing under TEMP"
        It "[Normal] T-RUN-TMP-07: prints a path under TEMP and leaves it empty"
          When call temp_name
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is empty and TEMP is a fixture directory"
    BeforeEach 'TMPDIR=""' 'TEMP="${FIXTURE_DIR}/temp"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - skips the empty TMPDIR"
        It "[Edge] T-RUN-TMP-08: prints a candidate path under TEMP when TMPDIR is empty"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both unset"
    BeforeEach 'unset TMPDIR TEMP'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-RUN-TMP-03: prints a candidate path under /tmp when TMPDIR and TEMP are unset"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both empty"
    BeforeEach 'TMPDIR=""' 'TEMP=""'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-RUN-TMP-04: prints a candidate path under /tmp when TMPDIR and TEMP are empty"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is empty"
    BeforeEach 'unset TMPDIR' 'TEMP=""'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - falls back to /tmp"
        It "[Edge] T-RUN-TMP-25: prints a candidate path under /tmp when TMPDIR is unset and TEMP is empty"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is in the Windows form"
    BeforeEach "TMPDIR='W:\\deckrd-tmp\\tmpdir'" 'use_wsl_uname'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - prints the directory in the bash form"
        It "[Normal] T-RUN-TMP-10: converts the Windows-form TMPDIR"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/mnt/w/deckrd-tmp/tmpdir/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is a relative path"
    BeforeEach 'TMPDIR="deckrd-tmp/rel"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - fails with the normalize_path message"
        It "[Error] T-RUN-TMP-11: rejects a relative TMPDIR and prints no path"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: deckrd-tmp/rel"
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a "." segment"
    BeforeEach 'TMPDIR="${BAD_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - fails with the normalize_path message"
        It "[Error] T-RUN-TMP-12: rejects the "." segment and prints no path"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP holds a "." segment"
    BeforeEach 'unset TMPDIR' 'TEMP="${BAD_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - fails with the normalize_path message"
        It "[Error] T-RUN-TMP-22: rejects the TEMP name, prints no path and creates nothing"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a "." segment and TEMP is usable"
    BeforeEach 'TMPDIR="${BAD_DIR}"' 'TEMP="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - does not fall back to TEMP"
        It "[Edge] T-RUN-TMP-23: rejects TMPDIR, prints no path and creates nothing"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TEMP is in the Windows form"
    BeforeEach 'unset TMPDIR' "TEMP='W:\\deckrd-tmp\\temp'" 'use_wsl_uname'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - prints the directory in the bash form"
        It "[Edge] T-RUN-TMP-09: converts the Windows-form TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/mnt/w/deckrd-tmp/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TEMP is in the Windows form with a trailing backslash"
    BeforeEach 'unset TMPDIR' "TEMP='W:\\deckrd-tmp\\temp\\'" 'use_wsl_uname'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - leaves no trailing separator before the name"
        It "[Edge] T-RUN-TMP-13: prints a single separator before the name"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/mnt/w/deckrd-tmp/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR contains a space"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/with space"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - rejects the space"
        It "[Error] T-RUN-TMP-14: rejects a directory whose name holds a space"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${FIXTURE_DIR}/with space"
        End
      End
    End
  End

  Describe "Given: TMPDIR is the root directory"
    BeforeEach 'TMPDIR="/"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - prints a path with a single leading slash"
        It "[Edge] T-RUN-TMP-15: prints a candidate path directly under /"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a Windows short name"
    BeforeEach 'TMPDIR="/c/Users/RUNNER~1/Temp"'

    Describe "When: temp_name is called"
      Describe 'Then: [T-01-04] - keeps the "~" of the short name'
        It "[Normal] T-RUN-TMP-26: prints a candidate path under the short-name directory"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/c/Users/RUNNER~1/Temp/agla-temp.??????"
          The stderr should eq ""
        End
      End
    End
  End
End

# @description make_temp creates a temp file or directory and prints its path.
#              Scenarios: prefixes and options, mktemp failures, the order of TMPDIR, TEMP and /tmp, and
#              unusable directories.
Describe "T-RUN-MT: make_temp"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/tempfile.lib.sh"

  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture_dir'

  Describe "Given: TMPDIR is a fixture directory"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}"'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-01] - creates the file or directory and prints its path"
        It "[Normal] T-RUN-MT-01: creates a file when no argument is given"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Normal] T-RUN-MT-02: creates a directory with -d"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should satisfy is_directory
        End
      End
    End

    Describe "When: make_temp is called with a prefix"
      Describe "Then: [T-01-01] - creates the file or directory named with the prefix"
        It "[Normal] T-RUN-MT-12: creates a file with the given prefix"
          When call make_temp deckrd
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Normal] T-RUN-MT-30: accepts every allowed character class"
          When call make_temp Az09_-
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/Az09_--temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Edge] T-RUN-MT-41: uses agla for an empty prefix and creates a file"
          When call make_temp ""
          The status should be success
          The stderr should eq ""
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should not end with "XXXXXX"
          The output should satisfy is_regular_file
        End

        It "[Edge] T-RUN-MT-42: uses agla for an empty prefix and creates a directory with -d"
          When call make_temp -d ""
          The status should be success
          The stderr should eq ""
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should not end with "XXXXXX"
          The output should satisfy is_directory
        End

        It "[Normal] T-RUN-MT-13: creates a directory with -d and the given prefix"
          When call make_temp -d deckrd
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should satisfy is_directory
        End
      End
    End

    Describe "When: make_temp is called with a mktemp option"
      Describe "Then: [T-01-03] - passes no mktemp option other than -d"
        It "[Edge] T-RUN-MT-14: takes -u as the prefix, not as the dry-run option"
          When call make_temp -u
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/-u-temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Edge] T-RUN-MT-15: ignores -u after the prefix"
          When call make_temp deckrd -u
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End

    Describe "When: make_temp is called with a disallowed prefix"
      Describe "Then: [T-01-01] - rejects the prefix and creates nothing"
        It "[Error] T-RUN-MT-25: rejects a path separator and creates nothing"
          When call make_temp a/b
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: a/b"
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Error] T-RUN-MT-26: rejects a path separator with -d"
          When call make_temp -d a/b
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: a/b"
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Error] T-RUN-MT-27: rejects a symbol and creates nothing"
          When call make_temp 'a$b'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: invalid prefix: a$b'
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Error] T-RUN-MT-28: rejects a symbol with -d and creates nothing"
          When call make_temp -d 'a$b'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: invalid prefix: a$b'
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End

      Describe "Then: [T-01-02] - allows only ASCII letters and digits in every locale"
        It "[Edge] T-RUN-MT-29: rejects a non-ASCII letter in a UTF-8 locale"
          LC_ALL=C.UTF-8
          When call make_temp $'a\xc3\xa9'
          The status should eq 1
          The output should eq ""
          The stderr should eq $'Error: invalid prefix: a\xc3\xa9'
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: temp_name is redefined to print a marker path"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}"' 'stub_temp_name'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-01] - creates the file without temp_name"
        It "[Normal] T-RUN-MT-03: does not go through temp_name"
          When call make_temp
          The status should be success
          The output should not eq "${FIXTURE_DIR}/marker"
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End

    Describe "When: make_temp is called with a prefix and mktemp calls are recorded"
      BeforeEach 'record_mktemp'

      Describe "Then: [T-01-04] - names and creates in one mktemp call without temp_name"
        It "[Normal] T-RUN-MT-16: calls mktemp once, without -u"
          When call make_temp deckrd
          The status should be success
          The output should not eq "${FIXTURE_DIR}/marker"
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The contents of file "${FIXTURE_DIR}/mktemp.log" should eq "${FIXTURE_DIR}/deckrd-temp.XXXXXX"
        End
      End
    End
  End

  Describe "Given: TMPDIR does not exist"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/missing"'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-02] - propagates the mktemp failure"
        It "[Error] T-RUN-MT-04: fails with the mktemp message and prints no path"
          When call make_temp
          The status should be failure
          The output should be blank
          The stderr should include "mktemp:"
        End

        It "[Error] T-RUN-MT-08: creates nothing when no argument is given"
          When call make_temp
          The status should be failure
          The stderr should be present
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Error] T-RUN-MT-09: fails, prints no path and creates nothing with -d"
          When call make_temp -d
          The status should be failure
          The output should be blank
          The stderr should include "mktemp:"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are unset"
    BeforeEach 'unset TMPDIR TEMP'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-03] - falls back to /tmp"
        It "[Edge] T-RUN-MT-05: creates a file under /tmp when TMPDIR is unset"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_regular_file_then_remove
        End

        It "[Edge] T-RUN-MT-10: creates a directory under /tmp with -d when TMPDIR is unset"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_directory_then_remove
        End
      End
    End
  End

  Describe "Given: TMPDIR is empty and TEMP is unset"
    BeforeEach 'TMPDIR=""' 'unset TEMP'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-03] - falls back to /tmp"
        It "[Edge] T-RUN-MT-06: creates a file under /tmp when TMPDIR is empty"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_regular_file_then_remove
        End

        It "[Edge] T-RUN-MT-11: creates a directory under /tmp with -d when TMPDIR is empty"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_directory_then_remove
        End
      End
    End
  End

  Describe "Given: TMPDIR contains a space"
    BeforeEach 'setup_dir_var TMPDIR "${FIXTURE_DIR}/with space"'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-03] - creates nothing under that directory"
        It "[Error] T-RUN-MT-07: rejects a directory whose name holds a space"
          When call make_temp
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${FIXTURE_DIR}/with space"
          The path "${FIXTURE_DIR}/with space" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is a fixture directory"
    BeforeEach 'unset TMPDIR' 'setup_dir_var TEMP "${FIXTURE_DIR}/temp"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - creates under TEMP"
        It "[Normal] T-RUN-MT-17: creates a file under TEMP"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Normal] T-RUN-MT-18: creates a directory under TEMP with -d"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
          The output should satisfy is_directory
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both fixture directories"
    BeforeEach 'setup_dir_var TMPDIR "${FIXTURE_DIR}/tmpdir"' 'setup_dir_var TEMP "${FIXTURE_DIR}/temp"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-02] - prefers TMPDIR over TEMP"
        It "[Normal] T-RUN-MT-19: creates a file under TMPDIR"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/tmpdir/agla-temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Normal] T-RUN-MT-20: creates a directory under TMPDIR with -d"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/tmpdir/agla-temp.??????"
          The output should satisfy is_directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is the fixture directory in the backslash form"
    BeforeEach 'unset TMPDIR' 'TEMP="${FIXTURE_DIR//\//\\}"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - creates under the bash form of the directory"
        It "[Normal] T-RUN-MT-21: creates a file under the converted TEMP"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Normal] T-RUN-MT-22: creates a directory under the converted TEMP with -d"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should satisfy is_directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is a drive-letter path"
    BeforeEach 'unset TMPDIR' "TEMP='W:\\deckrd-tmp\\temp'" 'print_mktemp_args' 'use_wsl_uname'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - passes the bash form to mktemp"
        It "[Normal] T-RUN-MT-23: gives mktemp the /mnt/w form of TEMP"
          When call make_temp
          The status should be success
          The output should eq "/mnt/w/deckrd-tmp/temp/agla-temp.XXXXXX"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is in the backslash form with a trailing backslash"
    BeforeEach 'setup_trailing_backslash_temp'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-02] - leaves no extra separator before the name"
        It "[Edge] T-RUN-MT-24: prints a single separator before the name"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End
  End

  Describe "Given: TMPDIR is an existing directory whose path holds a "." segment"
    BeforeEach 'TMPDIR="${BAD_DIR}"' 'mkdir "${BAD_DIR}"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - fails and creates nothing"
        It "[Error] T-RUN-MT-31: rejects TMPDIR, prints no path and creates nothing"
          When call make_temp
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${BAD_DIR}" should be empty directory
        End

        It "[Error] T-RUN-MT-32: rejects TMPDIR with -d and creates nothing"
          When call make_temp -d
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${BAD_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is an existing directory whose path holds a "." segment"
    BeforeEach 'unset TMPDIR' 'TEMP="${BAD_DIR}"' 'mkdir "${BAD_DIR}"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - fails and creates nothing"
        It "[Error] T-RUN-MT-33: rejects TEMP, prints no path and creates nothing"
          When call make_temp
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${BAD_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is an existing relative directory"
    BeforeEach 'setup_relative_tmpdir'
    AfterEach 'leave_fixture_dir'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - fails and creates nothing"
        It "[Error] T-RUN-MT-34: rejects a relative TMPDIR, prints no path and creates nothing"
          When call make_temp
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: rel"
          The path "${FIXTURE_DIR}/rel" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a "." segment and TEMP is usable"
    BeforeEach 'TMPDIR="${BAD_DIR}"' 'TEMP="${FIXTURE_DIR}"' 'mkdir "${BAD_DIR}"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-02] - does not fall back to TEMP"
        It "[Edge] T-RUN-MT-35: rejects TMPDIR and creates nothing under TEMP"
          When call make_temp
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${BAD_DIR}" should be empty directory
          The result of function list_fixture_dir should eq "bad(name)"
        End
      End
    End
  End

  Describe "Given: TMPDIR is an existing directory with a name holding ~ and ()"
    BeforeEach 'setup_dir_var TMPDIR "${FIXTURE_DIR}/~a(b)"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-02] - creates the file in it"
        It "[Edge] T-RUN-MT-36: creates a file in a directory named with ~ and ()"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/~a(b)/agla-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End
  End

  Describe "Given: TMPDIR does not exist and TEMP is a fixture directory"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/missing"' 'TEMP="${FIXTURE_DIR}"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - does not fall back to TEMP"
        It "[Error] T-RUN-MT-37: fails with the mktemp message and creates nothing under TEMP"
          When call make_temp
          The status should be failure
          The output should be blank
          The stderr should include "mktemp:"
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Error] T-RUN-MT-38: fails with -d and creates nothing under TEMP"
          When call make_temp -d
          The status should be failure
          The output should be blank
          The stderr should include "mktemp:"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP does not exist"
    BeforeEach 'unset TMPDIR' 'TEMP="${FIXTURE_DIR}/missing"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-02] - does not fall back to /tmp"
        It "[Edge] T-RUN-MT-39: fails with the mktemp message and creates no file"
          When call make_temp
          The status should be failure
          The output should be blank
          The stderr should include "mktemp:"
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Edge] T-RUN-MT-40: fails with -d and creates no directory"
          When call make_temp -d
          The status should be failure
          The output should be blank
          The stderr should include "mktemp:"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is empty and TEMP is a fixture directory"
    BeforeEach 'TMPDIR=""' 'setup_dir_var TEMP "${FIXTURE_DIR}/temp"'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-01] - skips the empty TMPDIR"
        It "[Edge] T-RUN-MT-43: creates a file under TEMP when TMPDIR is empty"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
          The output should satisfy is_regular_file
        End

        It "[Edge] T-RUN-MT-44: creates a directory under TEMP with -d when TMPDIR is empty"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
          The output should satisfy is_directory
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both empty"
    BeforeEach 'TMPDIR=""' 'TEMP=""'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-RUN-MT-45: creates a file under /tmp when TMPDIR and TEMP are empty"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_regular_file_then_remove
        End

        It "[Edge] T-RUN-MT-46: creates a directory under /tmp with -d when TMPDIR and TEMP are empty"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_directory_then_remove
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is empty"
    BeforeEach 'unset TMPDIR' 'TEMP=""'

    Describe "When: make_temp is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-RUN-MT-47: creates a file under /tmp when TMPDIR is unset and TEMP is empty"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_regular_file_then_remove
        End

        It "[Edge] T-RUN-MT-48: creates a directory under /tmp with -d when TMPDIR is unset and TEMP is empty"
          When call make_temp -d
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
          The output should satisfy is_directory_then_remove
        End
      End
    End
  End
End
