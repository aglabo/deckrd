#!/usr/bin/env bash
# ai-runner-stderr-separation.unit.spec.sh - ShellSpec tests for stdout/stderr separation in run_ai
#
# Unit test design:
#   - unit is the right layer: only the redirect wiring is checked, without starting a real AI CLI.
#     timeout and the CLI command are replaced with shell functions that print distinguishable
#     markers to both stdout and stderr, to see which marker reaches which path.
#   - stdout is compared by exact match. A partial match would pass even with noise mixed into the body.
#   - Keep one set of mocks; differences in the case preconditions appear only in the state variables passed by Before.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# cspell:words RASE sonnet

# ============================================================================
# Test infrastructure
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# Test target
# ============================================================================

# shellcheck source=../../ai-runner.lib.sh
. "${DECKRD_LIB_DIR}/ai-runner.lib.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _BODY_SENTINEL - marker for the response body the AI CLI writes to stdout. Must not be a substring of _NOISE_SENTINEL
_BODY_SENTINEL='AI-RESPONSE-BODY'

# _NOISE_SENTINEL - marker for the diagnostics the AI CLI writes to stderr. Must not be a substring of _BODY_SENTINEL
_NOISE_SENTINEL='CLI-DIAGNOSTIC-NOISE'

# _EXIT_CLI_FAILURE - exit status for an abnormal CLI exit. Differs from every one of 1 / 2 / 3 / 4 / 124 that run_ai itself returns
_EXIT_CLI_FAILURE='3'

# _EXIT_CLI_TIMEOUT - exit status meaning the CLI run was aborted. Matches 124, which timeout(1) returns on abort
_EXIT_CLI_TIMEOUT='124'

# Functions

# _arrange_cli - set the response body the timeout mock prints and the exit status it returns to the case precondition
#
# Only the amount of body and the exit status differ between cases, so instead of adding mocks,
# the state variables the mock reads are swapped to set up each precondition.
#
# @arg $1 string  response body the mock writes to stdout. Writes nothing if empty
# @arg $2 string  exit status the mock returns
# @return 0 always
_arrange_cli() {
  _mock_body="$1"
  _mock_exit="$2"
}

# _restore_mock_state - remove the state variables _arrange_cli set so they do not carry over between cases
#
# @return 0 always
_restore_mock_state() {
  unset _mock_body _mock_exit
}

# _run_ai_with_errexit - call run_ai with errexit enabled and a fixed prompt on stdin
#
# The real caller (generate-doc.sh) calls run_ai as a pipeline element under `set -eo pipefail`,
# and errexit is still active in the pipeline element subshell. Whether errexit steals the path that
# reports the CLI result can only be observed by cases with errexit enabled.
# set -e is a shell-wide setting and is not confined to function scope, so this helper is called from
# `When run` (a subshell) so as not to leak the setting into ShellSpec's own shell.
#
# @arg $@  arguments passed to run_ai as is
_run_ai_with_errexit() {
  set -e
  run_ai_piped "$@"
}

# ============================================================================
# Test body
# ============================================================================

# Confirms that the stderr of the AI CLI does not mix into the stdout returned by run_ai of ai-runner.lib.sh.
# The stdout of run_ai is a path with a single meaning, "the AI response body";
# CLI progress, warnings, and diagnostics must reach the caller stderr instead.
# Each case changes only the amount of response body and the CLI exit status, and checks the contents of the 2 paths.
Describe "T-LIB-RASE: ai-runner.lib.sh run_ai stdout/stderr separation"

  After "_restore_mock_state"

  # timeout - mock replacing timeout(1). Writes the response body to stdout and a diagnostic marker to stderr, and does not start the CLI.
  # run_ai also reads stdin under timeout, so this mock is hit twice per call.
  # Imitating the read side (cat) would turn the response body into the prompt, so that side passes through to the real one,
  # and only the call that starts the CLI is replaced
  timeout() {
    shift
    if [[ "$1" == "cat" ]]; then
      "$@"
      return
    fi

    [[ -n "${_mock_body:-}" ]] && echo "${_mock_body}"
    echo "${_NOISE_SENTINEL}" >&2
    return "${_mock_exit:-0}"
  }

  # claude - CLI mock to satisfy the command -v guard of run_ai. Not called, because the timeout mock does not start it
  claude() {
    return 0
  }

  Describe "Given: the AI CLI writes the response body to stdout and diagnostics to stderr, then exits normally"
    Before "_arrange_cli '$_BODY_SENTINEL' 0"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RASE-01: only the response body is left on stdout and diagnostics reach stderr"
        When call run_ai_piped "sonnet"
        The status should equal 0
        The output should equal "$_BODY_SENTINEL"
        The stderr should include "$_NOISE_SENTINEL"
      End
    End
  End

  Describe "Given: the AI CLI writes nothing to stdout and only diagnostics to stderr"
    Before "_arrange_cli '' 0"

    # Even if the CLI returns exit 0, run_ai does not treat it as success without a response body (exit 4).
    # codex-cli 0.157 reports a refusal to start as exit 0 + empty stdout, so passing that as success
    # would show the caller only "succeeded with an empty response".
    # This case looks at path separation, so stdout staying empty and
    # the CLI diagnostic reaching stderr do not change
    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-RASE-02: without a response body, stdout stays empty and the exit is 4"
        When call run_ai_piped "sonnet"
        The status should equal 4
        The output should equal ""
        The stderr should include "$_NOISE_SENTINEL"
        The stderr should include "without a response"
      End
    End
  End

  Describe "Given: the AI CLI writes diagnostics to stderr and exits non-zero"
    Before "_arrange_cli '$_BODY_SENTINEL' '$_EXIT_CLI_FAILURE'"

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASE-03: even on a non-zero exit, stdout holds only the response body and the exit status is returned as is"
        When call run_ai_piped "sonnet"
        The status should equal "$_EXIT_CLI_FAILURE"
        The output should equal "$_BODY_SENTINEL"
        The stderr should include "$_NOISE_SENTINEL"
      End

      It "Then: [Error] T-LIB-RASE-04: even with errexit enabled, the response body and exit status are returned as is"
        When run _run_ai_with_errexit "sonnet"
        The status should equal "$_EXIT_CLI_FAILURE"
        The output should equal "$_BODY_SENTINEL"
        The stderr should include "$_NOISE_SENTINEL"
      End
    End
  End

  # Group that looks only at the case where the CLI run is aborted. The mock is made to write a response body because,
  # with an empty body, the mock's own `[[ ]] &&` would die first under errexit, and
  # the mock would be measured instead of run_ai. The abort path returns without printing $output,
  # so stdout staying empty does not change even if a body is written
  Describe "Given: the AI CLI does not finish within the time limit"
    Before "_arrange_cli '$_BODY_SENTINEL' '$_EXIT_CLI_TIMEOUT'"

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASE-05: even with errexit enabled, the abort diagnostic is printed and 124 is returned"
        When run _run_ai_with_errexit "sonnet"
        The status should equal "$_EXIT_CLI_TIMEOUT"
        The entire output should equal ""
        The stderr should include "timeout after"
      End
    End
  End
End
