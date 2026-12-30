#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/system/ai-runner.system.spec.sh
# @(#) : ShellSpec system tests for run_ai with real CLI
#
# System test design:
#   - No AI CLI stub is used. The real CLI is started as is and must return a response.
#     This is what separates system (the whole, including the environment) from functional / integration.
#   - All cases are skipped by default (SKIP_INTEGRATION_TESTS=1).
#     `pnpm run test:sh system` sets it to 0, so they run only then.
#     When naming a spec file directly, add `--integration`.
#   - The real stderr is never empty. It always carries version manager warnings,
#     login shell startup output, and the CLI's own banners and progress (codex startup banner,
#     opencode build line). run_ai does not capture the CLI stderr and
#     passes it through to the caller by contract, so this is the expected state.
#     `should be blank` and `should equal ""` cannot be written.
#   - Even so, every case puts exactly one expectation on stderr. ShellSpec reports stderr without an
#     expectation as an "output without an expectation" warning, but with that warning
#     always present (4 cases), a real stderr anomaly would show up only as a change in the count
#     and get buried. The expectation is limited to "no failure signature that must not appear".
#     An expectation on the spelling of noise would fail whenever the CLI or environment is updated,
#     even though the response was returned.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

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

# SCRIPT is re-read by the `bash -c` body of each case, so it is kept as a variable
SCRIPT="${DECKRD_LIB_DIR}/ai-runner.lib.sh"
. "$SCRIPT"

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _RUN_AI_ERROR_PREFIX - the spelling of the diagnostic run_ai itself writes to stderr. The value includes the trailing space
#
# Every run_ai diagnostic starts with `Error: `, and every branch that emits it returns non-zero.
# So this spelling must not appear in the stderr of a successful case. The real stderr always
# carries noise from the CLI and environment, so the check is limited to
# "run_ai itself said nothing". Without the trailing space it would also match CLI output starting with `Error:`,
# and the test would fail even though a response was returned.
# If a CLI that writes this spelling on success appears, do not delete this line; either narrow it to
# a specific message that does not collide (such as `Error: unknown model: `),
# or switch to a satisfy matcher using `grep -q '^Error: '` and match at the line start.
# Never escape to a spelling that can never appear. A state where only the warning disappears and nothing is checked
# is worse than the warning, because it looks covered
readonly _RUN_AI_ERROR_PREFIX='Error: '

# _CODEX_NONGIT_REFUSAL - the message codex exec prints when it refuses to start outside a git repository
#
# Appears on stderr only when --skip-git-repo-check is missing. codex-cli 0.157 reports
# this refusal as exit 0 + empty stdout, so the exit status alone cannot tell
# "refused" from "the response was empty". Checking the message itself
# makes the failure message name the cause
readonly _CODEX_NONGIT_REFUSAL='Not inside a trusted directory'

# ============================================================================
# Test body
# ============================================================================

# Runs run_ai of ai-runner.lib.sh with a real AI CLI and checks that a response is returned.
# Each case checks 3 points: "exit status is 0", "stdout is not empty", "no failure signature in stderr".
# For why stderr is checked, see System test design at the top
Describe "T-LIB-RAS: run_ai"
  Describe "Real CLI test (claude)"
    Skip if "integration tests are disabled" [ "${SKIP_INTEGRATION_TESTS:-1}" = "1" ]
    Skip if "claude is not installed" command_missing claude

    It "T-LIB-RAS-01: the sonnet alias returns a real response"
      When run bash -c "
          unset CLAUDECODE
          . \"$SCRIPT\"
          echo \"Say 'OK' and nothing else.\" | run_ai 'sonnet' 60
        "
      The status should equal 0
      The output should not equal ""
      The stderr should not include "$_RUN_AI_ERROR_PREFIX"
    End
  End

  Describe "Real CLI test"
    Skip if "integration tests are disabled" [ "${SKIP_INTEGRATION_TESTS:-1}" = "1" ]

    Parameters
      "codex" "codex" "$SPEC_CODEX_MODEL" 60
      # "gemini" "gemini" "gemini-2.5-pro" 60   # quota limit
      # "copilot" "copilot" "github/gpt-4.1" 60 # too many requests
      "opencode" "opencode" "opencode/${SPEC_OPENCODE_MODEL}" 60
    End

    It "T-LIB-RAS-02: $1 returns a real response from the $3 model"
      Skip if "$2 is not installed" command_missing "$2"
      When run bash -c "
          . \"$SCRIPT\"
          echo \"Say 'OK' and nothing else.\" | run_ai '$3' $4
        "
      The status should equal 0
      The output should not equal ""
      # Always write expectations with named variables. Under Parameters, $1..$4 are the row values,
      # so a hard-coded spelling is easily mistaken for a row value
      The stderr should not include "$_RUN_AI_ERROR_PREFIX"
    End
  End

  # Regression net for the reported bug itself. codex exec refuses to start when cwd is outside a git repository,
  # with `Not inside a trusted directory and --skip-git-repo-check was not specified.`
  # T-LIB-RAS-02 runs from the repo root, so it does not go through this path.
  # Whether the flag is accepted can be confirmed only with the real CLI, so this is placed in the system layer
  Describe "Real CLI test (codex, cwd outside a git repository)"
    Skip if "integration tests are disabled" [ "${SKIP_INTEGRATION_TESTS:-1}" = "1" ]
    Skip if "codex is not installed" command_missing codex

    # Cleanup is not swallowed. codex MCP server startup is stopped by --ignore-user-config
    # (the codex branch of _build_ai_command), so no MCP server creates and holds
    # a working file under cwd, and rm does not fail with `Device or resource busy`.
    # If cleanup fails here, suspect a regression of the flag first.
    # But detection goes through stderr, not the exit status of rm. teardown_nongit_tmpdir
    # returns 0 from its last unset, so the only clue is that ShellSpec treats
    # the stderr of an after hook as an error. In an environment with no MCP server that holds cwd,
    # the test passes even without the flag, so this net depends on the environment.
    # The after hook runs outside the example evaluation, and its stderr is collected on a path
    # separate from the example stderr. The The stderr expectation below neither replaces nor weakens this net
    Before 'setup_nongit_tmpdir'
    After 'teardown_nongit_tmpdir'

    It "T-LIB-RAS-03: codex returns a response even in a non-git cwd"
      When run bash -c "
          cd \"\$_NONGIT_TMPDIR\" || exit 1
          . \"$SCRIPT\"
          echo \"Say 'OK' and nothing else.\" | run_ai '$SPEC_CODEX_MODEL' 60
        "
      The status should equal 0
      The output should not equal ""
      # Check the refusal message itself. The status alone cannot be told apart from exit 4 (empty response),
      # and the failure message would not show the cause. If codex later writes the refusal to stdout too
      # or returns a partial response, status and output would still pass,
      # so this one line alone catches a regression of the flag by name
      The stderr should not include "$_CODEX_NONGIT_REFUSAL"
      The stderr should not include "$_RUN_AI_ERROR_PREFIX"
    End
  End
End
