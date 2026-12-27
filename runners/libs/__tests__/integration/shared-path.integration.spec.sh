#!/usr/bin/env bash
# src: ./runners/libs/__tests__/integration/shared-path.integration.spec.sh
# @(#) : BDD integration tests for the path.lib.sh copy used by scripts/
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- test body ---
# @description scripts/libs/path.lib.sh is a copy of the runners one, whose behavior is covered by
#              runners/libs/__tests__/unit/path.lib.*.unit.spec.sh. Scenario: the two files differ only in
#              the src line.
Describe "T-SCR-PTH: scripts/libs/path.lib.sh"
  Describe "Given: the runners path.lib.sh as the source of truth"
    Describe "When: the two files are compared"
      Describe "Then: [T-01-01] - they differ only in the src line"
        It "[Normal] T-SCR-PTH-01: the copy has the same body"
          When call body_of scripts/libs/path.lib.sh
          The status should be success
          The output should eq "$(body_of runners/libs/path.lib.sh)"
        End
      End
    End
  End
End
