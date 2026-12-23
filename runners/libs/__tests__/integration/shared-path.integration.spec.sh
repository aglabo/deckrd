#!/usr/bin/env bash
# src: ./runners/libs/__tests__/integration/shared-path.integration.spec.sh
# @(#) : BDD integration tests for the path.lib.sh copy used by scripts/
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# The behavior of path.lib.sh is covered by runners/libs/__tests__/unit/path.lib.unit.spec.sh;
# this spec only keeps the copy identical to it.

# Prints a library without its "# src:" line, the only line allowed to differ
_body_of() {
  grep -v '^# src:' "${SHELLSPEC_PROJECT_ROOT}/$1"
}

Describe "T-SCR-PTH: scripts/libs/path.lib.sh"
  Describe "Given: the runners path.lib.sh as the source of truth"
    Describe "When: the two files are compared"
      Describe "Then: [T-01-01] - they differ only in the src line"
        It "[Normal] T-SCR-PTH-01: the copy has the same body"
          When call _body_of scripts/libs/path.lib.sh
          The status should be success
          The output should eq "$(_body_of runners/libs/path.lib.sh)"
        End
      End
    End
  End
End
