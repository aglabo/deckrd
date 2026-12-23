#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/tempfile.lib.unit.spec.sh
# @(#) : BDD unit tests for the tempfile.lib.sh temp file library
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Make an empty fixture directory and set FIXTURE_DIR to it.
# BAD_DIR is a path in it that normalize_path() rejects; it is not created.
setup_fixture() {
  FIXTURE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")
  BAD_DIR="${FIXTURE_DIR}/bad(name)"
}

# Remove the fixture directory.
cleanup_fixture() {
  rm -rf "${FIXTURE_DIR}"
}

Describe "T-RUN-TMP: temp_name"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/tempfile.lib.sh"

  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture'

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
    BeforeEach "TMPDIR='W:\\deckrd-tmp\\tmpdir'"

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - prints the directory in the bash form"
        It "[Normal] T-RUN-TMP-10: converts the Windows-form TMPDIR"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/deckrd-tmp/tmpdir/agla-temp.??????"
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
          The stderr should eq "Error: path not accessible: deckrd-tmp/rel"
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a name that is not allowed"
    BeforeEach 'TMPDIR="${BAD_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - fails with the normalize_path message"
        It "[Error] T-RUN-TMP-12: rejects the name and prints no path"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${BAD_DIR}"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP holds a name that is not allowed"
    BeforeEach 'unset TMPDIR' 'TEMP="${BAD_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - fails with the normalize_path message"
        It "[Error] T-RUN-TMP-22: rejects the TEMP name, prints no path and creates nothing"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${BAD_DIR}"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a name that is not allowed and TEMP is usable"
    BeforeEach 'TMPDIR="${BAD_DIR}"' 'TEMP="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - does not fall back to TEMP"
        It "[Edge] T-RUN-TMP-23: rejects TMPDIR, prints no path and creates nothing"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${BAD_DIR}"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TEMP is in the Windows form"
    BeforeEach 'unset TMPDIR' "TEMP='W:\\deckrd-tmp\\temp'"

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - prints the directory in the bash form"
        It "[Edge] T-RUN-TMP-09: converts the Windows-form TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/deckrd-tmp/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TEMP is in the Windows form with a trailing backslash"
    BeforeEach 'unset TMPDIR' "TEMP='W:\\deckrd-tmp\\temp\\'"

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - leaves no trailing separator before the name"
        It "[Edge] T-RUN-TMP-13: prints a single separator before the name"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/w/deckrd-tmp/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR contains a space"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/with space"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - keeps the space in one path"
        It "[Edge] T-RUN-TMP-14: prints one path under the directory with a space"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/with space/agla-temp.??????"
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
    BeforeEach 'TMPDIR="/c/Users/ATSUSH~1/Temp"'

    Describe "When: temp_name is called"
      Describe 'Then: [T-01-04] - keeps the "~" of the short name'
        It "[Normal] T-RUN-TMP-26: prints a candidate path under the short-name directory"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/c/Users/ATSUSH~1/Temp/agla-temp.??????"
          The stderr should eq ""
        End
      End
    End
  End
End

Describe "T-RUN-MT: make_temp"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/tempfile.lib.sh"

  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture'

  # Succeed when the subject is a regular file.
  is_regular_file() {
    [ -f "${is_regular_file:?}" ]
  }

  # Succeed when the subject is a directory.
  is_directory() {
    [ -d "${is_directory:?}" ]
  }

  # Succeed when the subject is a regular file, and remove it; for files made outside FIXTURE_DIR.
  is_regular_file_then_remove() {
    [ -f "${is_regular_file_then_remove:?}" ] && rm -f "${is_regular_file_then_remove}"
  }

  # Succeed when the subject is a directory, and remove it; for directories made outside FIXTURE_DIR.
  is_directory_then_remove() {
    [ -d "${is_directory_then_remove:?}" ] && rmdir "${is_directory_then_remove}"
  }

  # Redefine temp_name to print the marker path in the fixture directory.
  stub_temp_name() {
    temp_name() {
      echo "${FIXTURE_DIR}/marker"
    }
  }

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

  Describe "Given: TMPDIR is unset"
    BeforeEach 'unset TMPDIR'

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

  Describe "Given: TMPDIR is empty"
    BeforeEach 'TMPDIR=""'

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
    setup_spaced_tmpdir() {
      TMPDIR="${FIXTURE_DIR}/with space"
      mkdir "${TMPDIR}"
    }
    BeforeEach 'setup_spaced_tmpdir'

    Describe "When: make_temp is called"
      Describe "Then: [T-02-03] - creates the file under that directory"
        It "[Edge] T-RUN-MT-07: prints one path when TMPDIR contains a space"
          When call make_temp
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/with space/agla-temp.??????"
          The output should satisfy is_regular_file
        End
      End
    End
  End
End
