#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-stdin-guard.unit.spec.sh
# @(#) : ShellSpec tests for the stdin guard of run_ai
#
# Unit test design:
#   - unit is the right layer: only the stdin check before run_ai starts the AI CLI is verified.
#     No real AI CLI is started; timeout(1) is replaced with a pass-through mock that hands control to the shell-function CLI mock.
#   - Whether the CLI was started is observed only by the presence of the marker the CLI mock writes to stdout.
#   - Whether the prompt reached the CLI stdin is observed only by whether the output of the CLI mock
#     that echoes stdin to stdout matches the prompt exactly.
#   - The guard writes nothing to stdout. ShellSpec drops the trailing newline in `The output`, so it cannot tell
#     "no output" from "one empty line"; compare with `The entire output`.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# cspell:words RASI sonnet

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

# _EMPTY_STDOUT - the only value allowed on stdout in the guard path. Compared with `The entire output`
_EMPTY_STDOUT=''

# _EXIT_STDIN_GUARD - exit status of the stdin guard. A value that does not collide with 1 / 2 / 124 of run_ai
_EXIT_STDIN_GUARD='3'

# _CLI_LAUNCHED_MARKER - marker the claude mock writes to stdout. If it appears, the guard was bypassed
_CLI_LAUNCHED_MARKER='CLI-WAS-LAUNCHED'

# _STDIN_PROMPT - prompt body passed on stdin. Must not be a substring of _CLI_LAUNCHED_MARKER
_STDIN_PROMPT='STDIN-PROMPT-BODY'

# _EXIT_READ_TIMEOUT - exit status when the read is aborted. Aligned with 124 returned by timeout(1)
_EXIT_READ_TIMEOUT='124'

# _MOCK_READ_FAILURE_STATUS - exit status the mock returns when the read fails for a reason other than abort.
# Differs from every one of 0 / 1 / 2 / 3 / 124 that run_ai returns. If passed through, this value would show,
# so getting 3 is itself the evidence that a read failure is mapped to 3
_MOCK_READ_FAILURE_STATUS='42'

# Functions
#
# ShellSpec inherits the stdin of `When call` from the environment. Calling run_ai without giving stdin
# leaves the premise to the environment, and from a terminal cat stops waiting for input.
# In this group the stdin state is itself the premise, so each case fixes it explicitly with a helper.

# _run_ai_with_empty_stdin - call run_ai with stdin fixed to 0 bytes (/dev/null)
#
# @arg $@  arguments passed to run_ai as is
_run_ai_with_empty_stdin() {
  run_ai "$@" </dev/null
}

# _run_ai_with_stdin_prompt - call run_ai with a non-empty prompt (_STDIN_PROMPT) on stdin
#
# @arg $@  arguments passed to run_ai as is
_run_ai_with_stdin_prompt() {
  run_ai "$@" <<<"$_STDIN_PROMPT"
}

# _run_ai_with_errexit_stdin_prompt - call run_ai with errexit enabled and a non-empty prompt
# (_STDIN_PROMPT) on stdin
#
# The real caller (generate-doc.sh) calls run_ai as a pipeline element under
# `set -eo pipefail`. errexit is still active in the pipeline element subshell, so it must be
# confirmed that read failure handling does not change with errexit enabled.
# set -e is a shell-wide setting and is not confined to function scope, so this helper is called from
# `When run` (a subshell) so as not to leak the setting into ShellSpec's own shell.
#
# @arg $@  arguments passed to run_ai as is
_run_ai_with_errexit_stdin_prompt() {
  set -e
  _run_ai_with_stdin_prompt "$@"
}

# ============================================================================
# Test body
# ============================================================================

# _run_ai_with_stdin_text - call run_ai with the given text on stdin
#
# @arg $1  stdin text
# @arg $@  remaining arguments passed to run_ai as is
_run_ai_with_stdin_text() {
  local text="$1"
  shift
  run_ai "$@" <<<"$text"
}

# Confirms that run_ai of ai-runner.lib.sh checks stdin before starting the AI CLI.
# stdin is the only way run_ai receives the prompt, and if an unprovided stdin is
# passed on to the CLI as is, a caller mistake turns into an unrelated-looking CLI error.
# The guard does not start the CLI, writes nothing to stdout, and conveys the reason only by exit status and stderr.
Describe "T-LIB-RASI: ai-runner.lib.sh run_ai stdin guard"

  # timeout - pass-through mock of timeout(1). Discards the seconds in the first argument and runs the rest as is.
  # The real timeout(1) execs an external binary, so it does not see the shell function claude.
  # Only with pass-through is the claude mock called, so whether the CLI started can be observed
  # shellcheck disable=SC2329 # called indirectly from run_ai. Replacement in a lower group is confined to the ShellSpec scope
  timeout() {
    shift
    "$@"
  }

  # claude - mock of the CLI that resolve_ai_cli "sonnet" resolves to. Writes a started marker to stdout.
  # If the guard works it is not called, and stdout stays empty
  # shellcheck disable=SC2329 # called indirectly from "${_AI_CMD[@]}" in run_ai
  claude() {
    echo "$_CLI_LAUNCHED_MARKER"
  }

  Describe "Given: run_ai is called with empty stdin"
    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASI-01: empty stdin does not start the CLI and returns 3"
        When call _run_ai_with_empty_stdin "sonnet"
        The status should equal "$_EXIT_STDIN_GUARD"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "empty prompt on stdin"
      End
    End

    Describe "When: stdin holds only newlines"
      It "Then: [Edge] T-LIB-RASI-08: newline-only stdin does not start the CLI and returns 3"
        When call _run_ai_with_stdin_text $'\n\n' "sonnet"
        The status should equal "$_EXIT_STDIN_GUARD"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "empty prompt on stdin"
      End
    End
  End

  Describe "Given: stdin is a terminal"

    # _ai_stdin_is_tty - mock that fixes the terminal check to true. The stdin of the ShellSpec environment is
    # never a terminal, so `[[ -t 0 ]]` cannot be hit directly. This is the only reason the check is split out into a function
    _ai_stdin_is_tty() {
      return 0
    }

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASI-02: a terminal stdin does not start the CLI and returns 3"
        When call _run_ai_with_stdin_prompt "sonnet"
        The status should equal "$_EXIT_STDIN_GUARD"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "piped via stdin"
      End
    End
  End

  Describe "Given: stdin has a prompt"

    # claude - mock that returns the CLI stdin to stdout as is. Whether run_ai passed the received prompt
    # through to the CLI stdin is observed by whether the returned stdout matches the prompt
    claude() {
      cat
    }

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-RASI-03: the stdin prompt reaches the CLI stdin unchanged"
        When call _run_ai_with_stdin_prompt "sonnet"
        The status should equal 0
        The output should equal "$_STDIN_PROMPT"
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-RASI-09: whitespace around the prompt reaches the CLI unchanged"
        When call _run_ai_with_stdin_text "  padded  " "sonnet"
        The status should equal 0
        The output should equal "  padded  "
      End
    End
  End

  # A read failure happens due to the producer side and cannot be created directly from the test.
  # The only input to the guard is the exit status of timeout(1) wrapping the read,
  # so the 2 groups below set up only that value as the premise. Neither mock reads stdin or
  # writes to stdout, so if execution reached the CLI start, the claude mock marker would appear on stdout.
  #
  # Each group exercises the same premise with errexit disabled and enabled. The real caller
  # (generate-doc.sh) calls run_ai as a pipeline element under `set -eo pipefail`, and
  # errexit is still active in the pipeline element subshell. Whether errexit steals the read diagnostic and exit status
  # can only be observed by cases with errexit enabled.

  Describe "Given: reading stdin does not finish within the time limit"

    # timeout - mock of timeout(1) that aborted the read. Returns only 124, which the real one returns on abort
    # shellcheck disable=SC2329 # called indirectly from run_ai. The ShellSpec scope differs from the next group definition
    timeout() {
      return "$_EXIT_READ_TIMEOUT"
    }

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASI-04: an aborted read does not start the CLI and returns 124"
        When call _run_ai_with_stdin_prompt "sonnet"
        The status should equal "$_EXIT_READ_TIMEOUT"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "timeout"
        # Also check that it was the read, not the CLI run, that was aborted.
        # Without checking the wording, it cannot be told apart from the timeout path of the CLI run
        The stderr should include "while reading the prompt from stdin"
      End

      It "Then: [Error] T-LIB-RASI-06: even with errexit enabled, the abort diagnostic is printed and 124 is returned"
        When run _run_ai_with_errexit_stdin_prompt "sonnet"
        The status should equal "$_EXIT_READ_TIMEOUT"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "while reading the prompt from stdin"
      End
    End
  End

  Describe "Given: reading stdin fails for a reason other than abort"

    # timeout - mock of timeout(1) whose read ended for a reason other than abort.
    # The real one returns the exit status of the child process as is, so values other than 124 also come here
    timeout() {
      return "$_MOCK_READ_FAILURE_STATUS"
    }

    Describe "When: error cases"
      It "Then: [Error] T-LIB-RASI-05: a failed read does not start the CLI and returns 3"
        When call _run_ai_with_stdin_prompt "sonnet"
        The status should equal "$_EXIT_STDIN_GUARD"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "failed to read prompt"
      End

      It "Then: [Error] T-LIB-RASI-07: even with errexit enabled, the read failure diagnostic is printed and 3 is returned"
        When run _run_ai_with_errexit_stdin_prompt "sonnet"
        The status should equal "$_EXIT_STDIN_GUARD"
        The entire output should equal "$_EMPTY_STDOUT"
        The stderr should include "failed to read prompt"
      End
    End
  End

  Describe "Given: stdin is not a terminal"
    # _stdin_is_tty_on_dev_null - call the real terminal check with stdin fixed to /dev/null
    _stdin_is_tty_on_dev_null() {
      _ai_stdin_is_tty </dev/null
    }

    Describe "When: _ai_stdin_is_tty is called"
      It "Then: [Normal] T-LIB-RASI-10: /dev/null is not a terminal"
        When call _stdin_is_tty_on_dev_null
        The status should equal 1
      End
    End
  End

  # Arguments that the claude CLI gets after the model
  _CLAUDE_TAIL_ARGS='--strict-mcp-config --mcp-config {"mcpServers":{}} -p'

  Describe "Given: a CLI that prints its arguments"
    # shellcheck disable=SC2329
    claude() { echo "$*"; }
    # shellcheck disable=SC2329
    opencode() { echo "$*"; }

    Parameters
      '01' 'opencode/' 'run --model opencode/'
      '02' 'default' "$_CLAUDE_TAIL_ARGS"
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-RASI-11-$1: run_ai $2 starts the CLI with '$3'"
        When call _run_ai_with_stdin_prompt "$2"
        The status should equal 0
        The output should equal "$3"
      End
    End

    Describe "When: run_ai is called twice in one shell"
      # shellcheck disable=SC2329
      run_opus_then_default() {
        _run_ai_with_stdin_prompt "opus" && _run_ai_with_stdin_prompt "default"
      }

      Describe "Then: [T-02-02-02] - each call builds its own argv"
        It "Then: [Edge] T-LIB-RASI-13: --model of the first call is not in the second"
          When call run_opus_then_default
          The status should equal 0
          The line 1 of output should equal "--model opus ${_CLAUDE_TAIL_ARGS}"
          The line 2 of output should equal "$_CLAUDE_TAIL_ARGS"
          The lines of output should equal 2
        End
      End
    End
  End
End

# _read_ai_prompt_with_text - call _read_ai_prompt with the given text on stdin
#
# @arg $1  stdin text
# @arg $@  remaining arguments passed to _read_ai_prompt as is
_read_ai_prompt_with_text() {
  local text="$1"
  shift
  _read_ai_prompt "$@" <<<"$text"
}

Describe "T-LIB-RAP: ai-runner.lib.sh _read_ai_prompt"
  # shellcheck disable=SC2329
  _ai_stdin_is_tty() { return 1; }

  Describe "Given: a piped prompt"
    It "[Normal] T-LIB-RAP-01: the prompt is written to stdout"
      When call _read_ai_prompt_with_text hello sonnet 5
      The status should equal 0
      The stdout should equal "hello"
      The stderr should equal ""
    End
  End
End
