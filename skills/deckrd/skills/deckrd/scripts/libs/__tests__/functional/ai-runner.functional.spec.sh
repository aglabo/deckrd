#!/usr/bin/env bash
# ai-runner.spec.sh - ShellSpec functional tests for run_ai argument validation
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/ai-runner.lib.sh"
. "$SCRIPT"

Describe "ai-runner.sh"
  Describe "T-LIB-RAF: run_ai"
    Describe "Given: invalid arguments"
      Describe "When: run_ai is called"
        It "Then: [Error] T-LIB-RAF-01: no model argument returns exit 1 and 'model is required'"
          When call run_ai
          The status should equal 1
          The output should equal ""
          The error should include "model is required"
        End

        It "Then: [Error] T-LIB-RAF-02: an unknown model returns exit 1 and 'unknown model'"
          When call run_ai "unknown/model"
          The status should equal 1
          The output should equal ""
          The error should include "unknown model"
        End
      End
    End
  End
End
