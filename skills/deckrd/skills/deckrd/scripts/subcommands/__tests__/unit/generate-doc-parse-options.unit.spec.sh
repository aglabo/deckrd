#!/usr/bin/env bash
# generate-doc-parse-options.unit.spec.sh - ShellSpec tests for the verbose flag in parse_options
#
# Unit test design:
#   - generate-doc.sh is sourced. main sits inside the trailing
#     [[ "${BASH_SOURCE[0]}" == "$0" ]] guard, so it does not start.
#     parse_options can be called as is after sourcing.
#   - Only checks that --verbose is wired to the verbose key of the config store.
#     Whether the dump is actually suppressed needs a subprocess run, so the functional spec covers it.
#   - Each case resets the store to the schema defaults with config_init before calling parse_options.
#     Without the reset, verbose=1 set by a previous case leaks into the next one,
#     and the default-value case passes only by accident.
#   - The default-value case and the flag case share one helper
#     and differ only in the arguments they forward. Splitting the oracle in two
#     would let one side be updated alone and silently drift apart.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# cspell:words shellspec subcommands

# shellcheck disable=SC1090,SC1091,SC2287

# ============================================================================
# Test infrastructure
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP" --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# Code under test
# ============================================================================

# shellcheck source=../generate-doc.sh
. "${SUBCOMMANDS_DIR}/generate-doc.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _VERBOSE_ON - value the config verbose key takes when --verbose is given
readonly _VERBOSE_ON='1'

# _VERBOSE_OFF - schema default when --verbose is not given
readonly _VERBOSE_OFF='0'

# Functions

# _parse_and_read_verbose - reset the store to defaults, call parse_options, and read verbose
#
# Precondition: generate-doc.sh is already sourced (config_init / parse_options /
#       config_get are callable).
# Side effect: re-initializes the config store with the schema defaults.
#
# @arg $@ string arguments forwarded as is to parse_options (optional)
# @stdout value of verbose in config
# @return exit status of config_get
_parse_and_read_verbose() {
  config_init
  parse_options "$@"
  config_get "verbose"
}

# _parse_and_read_force - reset the store to defaults, call parse_options, and read force
#
# @arg $@ string arguments forwarded as is to parse_options (optional)
# @stdout value of force in config
# @return exit status of config_get
_parse_and_read_force() {
  config_init
  parse_options "$@"
  config_get "force"
}

# ============================================================================
# Tests
# ============================================================================

# parse_options maps command-line options into the config store.
# The verbose flag only decides whether the settings dump is printed and touches no other key.
Describe "T-SUB-PO: verbose flag of generate-doc.sh parse_options"

  Describe "Given: a config store where parse_options is called without --verbose"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-PO-02: no arguments -> verbose stays at the schema default 0"
        When run _parse_and_read_verbose
        The status should equal 0
        The output should equal "$_VERBOSE_OFF"
      End
    End
  End

  Describe "Given: a config store where parse_options is called with --verbose"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-PO-01: --verbose -> verbose becomes 1"
        When run _parse_and_read_verbose --verbose
        The status should equal 0
        The output should equal "$_VERBOSE_ON"
      End
    End
  End
End

# The force flag decides whether an existing tasks output may be overwritten.
Describe "T-SUB-POF: force flag of generate-doc.sh parse_options"

  Describe "When: normal case"
    It "Then: [Normal] T-SUB-POF-01: no arguments -> force stays at the schema default 0"
      When run _parse_and_read_force
      The status should equal 0
      The output should equal '0'
    End

    It "Then: [Normal] T-SUB-POF-02: --force -> force becomes 1"
      When run _parse_and_read_force --force
      The status should equal 0
      The output should equal '1'
    End
  End
End

# show_usage is the first help text a user reads.
# Examples are real working calls with @, and Document Types lists the canonical long names.
Describe "T-SUB-SU: generate-doc.sh show_usage"

  Describe "Given: the output of show_usage"
    Describe "When: normal case (example format)"
      It "Then: [Normal] T-SUB-SU-01: examples are written with @-prefixed doc types"
        When run show_usage
        The status should equal 0
        The output should include 'generate-doc.sh @requirements "user input" --lang ja'
        The output should include 'generate-doc.sh @specifications @docs/input.md --ai-model claude-sonnet-4-5 --lang en'
        The output should include 'echo "My requirements" | generate-doc.sh @requirements --lang ja'
      End
    End

    Describe "When: error case (removed option)"
      It "Then: [Error] T-SUB-SU-02: does not advertise the removed --model option"
        When run show_usage
        The output should not include '--model '
      End
    End

    Describe "When: edge case (Document Types coverage)"
      It "Then: [Edge] T-SUB-SU-03: Document Types lists rev"
        When run show_usage
        The output should match pattern '*
  rev *'
      End

      It "Then: [Edge] T-SUB-SU-04: Document Types lists decision-record"
        When run show_usage
        The output should match pattern '*
  decision-record *'
      End

      It "Then: [Edge] T-SUB-SU-05: states that the long names are canonical"
        When run show_usage
        The output should include 'canonical'
      End
    End

    Describe "When: normal case (universal-dictionary listing)"
      It "Then: [Normal] T-SUB-SU-06: Document Types lists universal-dictionary (alias: dict)"
        When run show_usage
        The status should equal 0
        The output should match pattern '*
  universal-dictionary *'
      End
    End

    Describe "When: error case (alias on its own line)"
      It "Then: [Error] T-SUB-SU-07: the alias dict is not a separate Document Types line"
        When run show_usage
        The output should not match pattern '*
  dict *'
      End
    End

    Describe "When: normal case (force option listing)"
      It "Then: [Normal] T-SUB-SU-08: Options lists --force"
        When run show_usage
        The status should equal 0
        The output should include '  --force '
      End
    End
  End
End
