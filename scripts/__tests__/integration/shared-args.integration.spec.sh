#!/usr/bin/env bash
# src: scripts/__tests__/integration/shared-args.integration.spec.sh
# @(#) : BDD integration tests for the args.lib.sh copy used by scripts/
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# The behavior of the library is tested on the deckrd side; this spec only keeps the copy identical to it.

# Prints a library without its "# src:" line, the only line allowed to differ
_body_of() {
  grep -v '^# src:' "${SHELLSPEC_PROJECT_ROOT}/$1"
}

Describe "T-SCR-ARL: scripts/libs/args.lib.sh"
  Describe "Given: the deckrd args.lib.sh as the source of truth"
    Describe "When: the two files are compared"
      Describe "Then: [T-01-01] - they differ only in the src line"
        It "[Normal] T-SCR-ARL-01: the copy has the same body"
          When call _body_of scripts/libs/args.lib.sh
          The status should be success
          The output should eq "$(_body_of skills/deckrd/skills/deckrd/scripts/libs/args.lib.sh)"
        End
      End
    End
  End
End
