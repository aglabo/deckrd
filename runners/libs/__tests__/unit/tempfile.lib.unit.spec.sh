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
setup_fixture() {
  FIXTURE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")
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
  End

  Describe "Given: TMPDIR is unset"
    BeforeEach 'unset TMPDIR'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-RUN-TMP-03: prints a candidate path under /tmp when TMPDIR is unset"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is empty"
    BeforeEach 'TMPDIR=""'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-RUN-TMP-04: prints a candidate path under /tmp when TMPDIR is empty"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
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
