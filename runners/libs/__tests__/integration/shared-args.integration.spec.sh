#!/usr/bin/env bash
# src: ./runners/libs/__tests__/integration/shared-args.integration.spec.sh
# @(#) : BDD integration tests for the args.lib.sh copy used by scripts/
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- test body ---
# @description scripts/libs/args.lib.sh is a copy of the deckrd args.lib.sh, whose behavior is tested on the
#              deckrd side. Scenario: the two files differ only in the src line.
Describe "T-SCR-ARL: scripts/libs/args.lib.sh"
  Describe "Given: the deckrd args.lib.sh as the source of truth"
    Describe "When: the two files are compared"
      Describe "Then: [T-01-01] - they differ only in the src line"
        It "[Normal] T-SCR-ARL-01: the copy has the same body"
          When call body_of scripts/libs/args.lib.sh
          The status should be success
          The output should eq "$(body_of skills/deckrd/skills/deckrd/scripts/libs/args.lib.sh)"
        End
      End
    End
  End
End
