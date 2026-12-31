#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-stdout-contract.unit.spec.sh
# @(#) : ShellSpec tests for the stdout contract of run_ai
#
# Unit test design:
#   - unit is the right layer: only that the 5 error paths of run_ai write nothing to stdout is verified.
#     No real AI CLI is started; only the minimum premises each path needs (PATH / CLI mock / timeout mock) are set up.
#   - stdout is compared by exact match. A partial match always counts the empty string as included, so the contract is not protected.
#   - Error notification is carried only by the exit status and the stderr message. stdout is for the response body only.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# cspell:words RASC sonnet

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

# _EMPTY_STDOUT - the only value allowed on stdout in the error paths. It represents the contract itself.
# ShellSpec drops the trailing newline in `The output`, so it cannot tell "no output" from "one empty line".
# The contract is fixed strictly, so compare with `The entire output`
_EMPTY_STDOUT=''

# _EXIT_INVALID_MODEL - exit status when model validation fails
_EXIT_INVALID_MODEL='1'

# _EXIT_CLI_NOT_FOUND - exit status when the CLI is not found
_EXIT_CLI_NOT_FOUND='2'

# _EXIT_EMPTY_RESPONSE - exit status when the CLI returned exit 0 but the response was empty
_EXIT_EMPTY_RESPONSE='4'

# _EXIT_TIMEOUT - exit status when timeout(1) reports that the time limit was exceeded
_EXIT_TIMEOUT='124'

# _UNKNOWN_MODEL - model identifier that the case of resolve_ai_cli does not pick up. Rejected before CLI resolution
_UNKNOWN_MODEL='no-such-model'

# _UNSUPPORTED_MODEL - model identifier whose CLI resolves to copilot but _build_ai_command refuses to build
_UNSUPPORTED_MODEL='github/unknown-model'

# Functions

# _arrange_no_cli - move PATH away and replace it with /nonexistent, so command -v cannot find the CLI
#
# resolve_ai_cli is a shell function, so the model still resolves without PATH, and
# the failure point is narrowed to the command -v guard only.
#
# @return 0 always
_arrange_no_cli() {
  _saved_path="$PATH"
  # shellcheck disable=SC2123
  PATH=/nonexistent
}

# _restore_path - restore the PATH that _arrange_no_cli moved away and remove the variable holding it
#
# @return 0 always
_restore_path() {
  PATH="$_saved_path"
  unset _saved_path
}

# ============================================================================
# Test body
# ============================================================================

# Confirms that run_ai of ai-runner.lib.sh writes nothing to stdout in the error paths.
# The stdout of run_ai is a path that carries a single meaning, "the AI response body";
# the reason and severity of a failure are conveyed only by the exit status and the stderr message.
Describe "T-LIB-RASC: ai-runner.lib.sh run_ai stdout contract"

  # Among the cases of this group, those that call run_ai directly without giving stdin
  # are also the regression net for the invariant "the stdin guard comes after the existing validation".
  # They can omit stdin because they stop before the guard; do not move them to
  # run_ai_piped just to make them uniform. If moved, a mutation that moves the guard before validation
  # would pass every case, and only the protection of the order would silently disappear.
  # Only one case uses run_ai_piped, because that case
  # assumes it reaches the CLI start.
  Describe "Given: the model argument is empty"
    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASC-01: nothing is left on stdout even if the model argument is empty"
        When call run_ai ""
        The status should equal "$_EXIT_INVALID_MODEL"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "model is required"
      End
    End
  End

  Describe "Given: a model that resolve_ai_cli cannot resolve is passed"
    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASC-02: nothing is left on stdout even for an unknown model"
        When call run_ai "$_UNKNOWN_MODEL"
        The status should equal "$_EXIT_INVALID_MODEL"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "unknown model"
      End
    End
  End

  Describe "Given: a model whose CLI resolves but _build_ai_command fails is passed"

    # copilot - CLI mock to satisfy the command -v guard of run_ai. Not called, because it stops before _build_ai_command
    copilot() {
      return 0
    }

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASC-04: nothing is left on stdout even for an unsupported model"
        When call run_ai "$_UNSUPPORTED_MODEL"
        The status should equal "$_EXIT_INVALID_MODEL"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "unsupported model"
      End
    End
  End

  Describe "Given: a provider prefix with an empty model is passed"

    # claude - CLI mock to satisfy the command -v guard of run_ai. Not called, because model validation fails
    claude() {
      return 0
    }

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASC-07: anthropic/ returns exit 1 and leaves nothing on stdout"
        When call run_ai "anthropic/"
        The status should equal "$_EXIT_INVALID_MODEL"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "model name is required after provider: anthropic"
      End
    End
  End

  Describe "Given: the CLI is not on the PATH"
    Before "_arrange_no_cli"
    After "_restore_path"

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASC-03: nothing is left on stdout even if the CLI is not found"
        When call run_ai "sonnet"
        The status should equal "$_EXIT_CLI_NOT_FOUND"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "CLI not found"
      End
    End
  End

  Describe "Given: the CLI run times out"

    # timeout - mock replacing timeout(1). Writes neither body nor noise and only reports that the time limit was exceeded.
    # run_ai also reads stdin under timeout, so the read side (cat) passes through to the real one,
    # and only the call that starts the CLI reports the excess. If both exceeded,
    # the excess would be absorbed by the read path and the CLI run excess could not be checked.
    # ShellSpec evaluates each Describe, so even if a later Describe places a different mock
    # of the same name, this definition stays alive within this group. SC2329 reads that redefinition as
    # "never called", so it is silenced only here
    # shellcheck disable=SC2329
    timeout() {
      shift
      if [[ "$1" == "cat" ]]; then
        "$@"
        return
      fi

      return "$_EXIT_TIMEOUT"
    }

    # claude - CLI mock to satisfy the command -v guard of run_ai. Not called, because the timeout mock does not start it
    claude() {
      return 0
    }

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASC-05: nothing is left on stdout even on timeout"
        When call run_ai_piped "sonnet"
        The status should equal "$_EXIT_TIMEOUT"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "timeout after"
      End
    End
  End

  Describe "Given: the CLI exits 0 but returns no response"

    # timeout - mock replacing timeout(1). Does not judge the time limit and runs through as is.
    # The real timeout(1) can start only external commands and does not reach a CLI replaced by
    # a shell function. This path looks at the CLI exit status and stdout, so pass-through is needed
    timeout() {
      shift
      "$@"
    }

    # codex - CLI mock that reports a refusal to start as exit 0 + empty stdout.
    # This is the form codex-cli 0.157 takes when it returns `Not inside a trusted directory ...`
    codex() {
      return 0
    }

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASC-06: nothing is left on stdout even if the response is empty"
        When call run_ai_piped "gpt-4o"
        The status should equal "$_EXIT_EMPTY_RESPONSE"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "without a response"
      End
    End
  End

  Describe "Given: the copilot prefix with no model"

    # copilot - CLI mock that writes a marker to stdout, so a start shows there
    # shellcheck disable=SC2329
    copilot() {
      echo "CLI-WAS-LAUNCHED"
    }

    # timeout - pass-through mock of timeout(1), so that a shell-function CLI mock would be reached
    # shellcheck disable=SC2329
    timeout() {
      shift
      "$@"
    }

    Describe "When: error cases"
      Describe "Then: [T-02-01-01] - copilot is not started"
        It "Then: [Edge] T-LIB-RASC-08: copilot/ returns exit 1 and leaves nothing on stdout"
          When call run_ai_piped "copilot/"
          The status should equal "$_EXIT_INVALID_MODEL"
          The entire output should equal "$_EMPTY_STDOUT"
          The stderr should equal "Error: unsupported model for copilot: copilot/"
        End
      End
    End
  End
End

Describe "T-LIB-IAC: ai-runner.lib.sh _invoke_ai_cli"
  Describe "Given: a CLI that returns its stdin"
    It "[Normal] T-LIB-IAC-01: the CLI response is written to stdout"
      When call _invoke_ai_cli sonnet 5 hello cat
      The status should equal 0
      The stdout should equal "hello"
      The stderr should equal ""
    End
  End
End
