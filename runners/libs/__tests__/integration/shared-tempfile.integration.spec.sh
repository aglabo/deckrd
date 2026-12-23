#!/usr/bin/env bash
# src: ./runners/libs/__tests__/integration/shared-tempfile.integration.spec.sh
# @(#) : BDD integration tests for the tempfile.lib.sh copy used by scripts/
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# The behavior of the library is tested on the runners side; this spec keeps the copy identical to it
# and checks that the copy loads the libraries of its own directory.

# Prints a library without its "# src:" line, the only line allowed to differ
_body_of() {
  grep -v '^# src:' "${SHELLSPEC_PROJECT_ROOT}/$1"
}

Describe "T-SCR-TMP: scripts/libs/tempfile.lib.sh"
  Describe "Given: the runners tempfile.lib.sh as the source of truth"
    Describe "When: the two files are compared"
      Describe "Then: [T-03-01] - they differ only in the src line"
        It "[Normal] T-SCR-TMP-01: the copy has the same body"
          When call _body_of scripts/libs/tempfile.lib.sh
          The status should be success
          The output should eq "$(_body_of runners/libs/tempfile.lib.sh)"
        End
      End
    End
  End

  Describe "Given: a fresh shell"
    # Source the scripts copy and print the directory its libraries are sourced from
    _lib_dir_of_copy() {
      bash -c '. "$1" && printf "%s\n" "${_AGLA_LIB_DIR:-}"' _ \
        "${SHELLSPEC_PROJECT_ROOT}/scripts/libs/tempfile.lib.sh"
    }

    Describe "When: the copy is sourced"
      Describe "Then: [T-01-04] - loads the libraries of scripts/libs"
        It "[Normal] T-SCR-TMP-02: sets the library directory to scripts/libs"
          When call _lib_dir_of_copy
          The status should be success
          The lines of output should eq 1
          The output should end with "/scripts/libs"
        End
      End
    End
  End
End
