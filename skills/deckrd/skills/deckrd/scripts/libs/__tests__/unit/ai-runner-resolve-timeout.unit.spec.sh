#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-resolve-timeout.unit.spec.sh
# @(#) : ShellSpec tests for resolve_ai_timeout in ai-runner.lib.sh
#
# Unit test design:
#   - Setting and unsetting environment variables is confined to each case Before / group After.
#     Nobody in the repository sets DECKRD_AI_TIMEOUT, so unset is the original state to restore.
#   - Sentinels differ from both the current default and the new default. If they matched,
#     a case would pass even when resolution does not work.
#   - There are no error cases. resolve_ai_timeout has no failure path and does not validate values
#     (handling of non-numeric values is the job of the timeout command), so no equivalence class of invalid input exists.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# cspell:words RAIT RATW sonnet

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

# _UNSET - marker meaning "unset that variable / do not pass that positional argument". A unique value that does not collide with real values
_UNSET='<unset>'

# _SENTINEL_ARG_TIMEOUT - sentinel passed as the positional argument. Used to confirm it is returned with top priority
_SENTINEL_ARG_TIMEOUT='45'

# _SENTINEL_ENV_TIMEOUT - sentinel put into DECKRD_AI_TIMEOUT. Always differs from _SENTINEL_ARG_TIMEOUT
_SENTINEL_ENV_TIMEOUT='77'

# _EXPECTED_DEFAULT_TIMEOUT - expected value when neither is set. Always differs from the old default 120
_EXPECTED_DEFAULT_TIMEOUT='300'

# _MOCK_TIMEOUT_PREFIX - marker for the timeout mock when it prints the received timeout seconds
_MOCK_TIMEOUT_PREFIX='MOCK_TIMEOUT_SEC:'

# Functions

# _apply_env - set DECKRD_AI_TIMEOUT to the precondition of the case
#
# Some cases check that "unset" and "empty string" are not different inputs
# for resolve_ai_timeout, so the two are told apart by the argument.
# Unset only when $_UNSET is passed; otherwise export as is, including the empty string.
#
# @arg $1 string  value for DECKRD_AI_TIMEOUT. Unset if $_UNSET
# @return 0 always
_apply_env() {
  local _timeout="$1"

  if [[ "$_timeout" == "$_UNSET" ]]; then
    unset DECKRD_AI_TIMEOUT
  else
    export DECKRD_AI_TIMEOUT="$_timeout"
  fi
}

# _restore_env - restore the environment variables the case touched to the state right after bootstrap
#
# Nobody sets DECKRD_AI_TIMEOUT, so unset is the original state.
#
# @return 0 always
_restore_env() {
  unset DECKRD_AI_TIMEOUT
}

# _resolve_with_arg - call resolve_ai_timeout, telling apart presence of the positional argument with one mechanism
#
# "No positional argument" and "an empty string" are different cases,
# so call without an argument only when $_UNSET is passed; otherwise pass the received value as is.
#
# @arg $1 string  value for the positional argument. No positional argument if $_UNSET
# @stdout the value returned by resolve_ai_timeout
# @return exit status of resolve_ai_timeout
_resolve_with_arg() {
  local _arg="$1"

  if [[ "$_arg" == "$_UNSET" ]]; then
    resolve_ai_timeout
  else
    resolve_ai_timeout "$_arg"
  fi
}

# ============================================================================
# Test body
# ============================================================================

# Timeout resolution of ai-runner.lib.sh.
# Resolved in 3 steps: positional argument -> DECKRD_AI_TIMEOUT -> default; the source of the default is folded into one place.
# Each case changes only the state of the positional argument and environment variable, and checks which step the returned value came from.
Describe "T-LIB-RAIT: ai-runner.lib.sh resolve_ai_timeout"

  After "_restore_env"

  Describe "Given: the positional argument and DECKRD_AI_TIMEOUT are set to different values"
    Before "_apply_env '$_SENTINEL_ENV_TIMEOUT'"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RAIT-01: the positional argument is returned with top priority"
        When call _resolve_with_arg "$_SENTINEL_ARG_TIMEOUT"
        The status should equal 0
        The output should equal "$_SENTINEL_ARG_TIMEOUT"
        The stderr should be blank
      End
    End
  End

  Describe "Given: no positional argument and only DECKRD_AI_TIMEOUT is set"
    Before "_apply_env '$_SENTINEL_ENV_TIMEOUT'"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RAIT-02: the DECKRD_AI_TIMEOUT value is returned"
        When call _resolve_with_arg "$_UNSET"
        The status should equal 0
        The output should equal "$_SENTINEL_ENV_TIMEOUT"
        The stderr should be blank
      End
    End
  End

  Describe "Given: neither the positional argument nor DECKRD_AI_TIMEOUT is set"
    Before "_apply_env '$_UNSET'"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RAIT-03: the default value is returned"
        When call _resolve_with_arg "$_UNSET"
        The status should equal 0
        The output should equal "$_EXPECTED_DEFAULT_TIMEOUT"
        The stderr should be blank
      End
    End
  End

  Describe "Given: the positional argument is an empty string and DECKRD_AI_TIMEOUT is set"
    Before "_apply_env '$_SENTINEL_ENV_TIMEOUT'"

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-RAIT-04: an empty string is treated as unset and the DECKRD_AI_TIMEOUT value is returned"
        When call _resolve_with_arg ""
        The status should equal 0
        The output should equal "$_SENTINEL_ENV_TIMEOUT"
        The stderr should be blank
      End
    End
  End

  Describe "Given: the positional argument and DECKRD_AI_TIMEOUT are both empty strings"
    Before "_apply_env ''"

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-RAIT-05: both empty strings are treated as unset and the default value is returned"
        When call _resolve_with_arg ""
        The status should equal 0
        The output should equal "$_EXPECTED_DEFAULT_TIMEOUT"
        The stderr should be blank
      End
    End
  End

  Describe "Given: boundary positional values"
    Before "_apply_env '$_SENTINEL_ENV_TIMEOUT'"

    It "Then: [Edge] T-LIB-RAIT-06: 0 is a value, not a missing argument"
      When call _resolve_with_arg "0"
      The status should equal 0
      The output should equal "0"
    End
  End
End

# Confirms that run_ai of ai-runner.lib.sh receives the timeout seconds from resolve_ai_timeout and
# passes them to timeout. Even if resolve_ai_timeout alone is correct, the bug is not fixed if run_ai
# still holds its own default, so the wiring itself is checked in one step.
# To avoid starting external processes, timeout and the CLI command are replaced with shell functions.
Describe "T-LIB-RATW: ai-runner.lib.sh run_ai timeout resolution wiring"

  After "_restore_env"

  # timeout - mock replacing timeout(1). Prints only the received seconds with a marker and does not start the CLI.
  # run_ai also reads stdin under timeout, so the read side (cat) passes through to the real one.
  # Without that, the seconds marker would be read as the prompt, and the observation would depend on non-emptiness
  timeout() {
    if [[ "$2" == "cat" ]]; then
      shift
      "$@"
      return
    fi

    echo "${_MOCK_TIMEOUT_PREFIX}$1"
    return 0
  }

  # claude - CLI mock to satisfy the command -v guard of run_ai. Not called, because the timeout mock does not start it
  claude() {
    return 0
  }

  Describe "Given: only DECKRD_AI_TIMEOUT is set"
    Before "_apply_env '$_SENTINEL_ENV_TIMEOUT'"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RATW-01: timeout is started with the DECKRD_AI_TIMEOUT value"
        When call run_ai_piped "sonnet"
        The status should equal 0
        The output should equal "${_MOCK_TIMEOUT_PREFIX}${_SENTINEL_ENV_TIMEOUT}"
      End
    End
  End

  Describe "Given: the positional argument and DECKRD_AI_TIMEOUT are set to different values"
    Before "_apply_env '$_SENTINEL_ENV_TIMEOUT'"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RATW-02: timeout is started with the positional argument value"
        When call run_ai_piped "sonnet" "$_SENTINEL_ARG_TIMEOUT"
        The status should equal 0
        The output should equal "${_MOCK_TIMEOUT_PREFIX}${_SENTINEL_ARG_TIMEOUT}"
      End
    End
  End

  # Also cover the default path in one step on the run_ai side.
  # Without this example, a mutation where run_ai does not call resolve_ai_timeout and
  # holds ${2:-${DECKRD_AI_TIMEOUT:-<default>}} itself cannot be detected.
  # That mutation turns resolve_ai_timeout into dead code and splits the source of the default into two again.
  Describe "Given: neither the positional argument nor DECKRD_AI_TIMEOUT is set"
    Before "_apply_env '$_UNSET'"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RATW-03: timeout is started with the default value"
        When call run_ai_piped "sonnet"
        The status should equal 0
        The output should equal "${_MOCK_TIMEOUT_PREFIX}${_EXPECTED_DEFAULT_TIMEOUT}"
      End
    End
  End
End
