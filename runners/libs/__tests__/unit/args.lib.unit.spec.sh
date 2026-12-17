#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/args.lib.unit.spec.sh
# @(#) : ShellSpec unit tests for args.lib.sh pass-through and "--" handling
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/args.lib.sh"

# --- Internal helpers -------------------------------------------------------

# Declares a pass-through parser owning one flag and one value option.
_setup_passthrough() {
  args_init
  args_passthrough
  args_flag FLAG --flag
  args_value NAME "" --name -n
}

# Declares a strict parser that accepts any number of positionals.
_setup_strict() {
  args_init
  args_flag FLAG --flag
  args_rest
}

# Prints ARGS_REST as "<count>:<arg>|<arg>|..." after parsing the arguments.
_parse_and_dump() {
  parse_args "$@" || return 1
  local IFS='|'
  printf '%s:%s\n' "${#ARGS_REST[@]}" "${ARGS_REST[*]-}"
}

# --- Test cases -------------------------------------------------------------

Describe 'T-LIB-PAPT: parse_args() pass-through'
  BeforeEach '_setup_passthrough'

  Describe 'When: Normal cases'
    It '[Normal] T-LIB-PAPT-01: collects unknown options, their values and positionals in order'
      When call _parse_and_dump -color a.yml --config x "my file"
      The output should equal '5:-color|a.yml|--config|x|my file'
    End

    It '[Normal] T-LIB-PAPT-02: passes -h, --help and -- through'
      When call _parse_and_dump -h --help -- -x
      The output should equal '4:-h|--help|--|-x'
    End

    It '[Normal] T-LIB-PAPT-03: applies declared options and keeps the rest'
      When call _parse_and_dump --fix --flag -n foo a
      The output should equal '2:--fix|a'
      The variable 'OPTIONS[FLAG]' should equal 'true'
      The variable 'OPTIONS[NAME]' should equal 'foo'
    End
  End

  Describe 'When: Error cases'
    It '[Error] T-LIB-PAPT-04: rejects a declared value option without a value'
      When call parse_args --name
      The status should equal 1
      The variable ARGS_ERROR should equal '--name requires a value'
    End
  End

  Describe 'When: Edge cases'
    It '[Edge] T-LIB-PAPT-05: args_init turns pass-through off'
      args_init
      When call parse_args --unknown
      The status should equal 1
      The variable ARGS_ERROR should equal 'Unknown option: --unknown'
    End
  End
End

Describe 'T-LIB-PAEO: parse_args() end of options'
  BeforeEach '_setup_strict'

  Describe 'When: Normal cases'
    It '[Normal] T-LIB-PAEO-01: treats every argument after -- as a positional'
      When call _parse_and_dump a -- --flag -h --
      The output should equal '4:a|--flag|-h|--'
      The variable 'OPTIONS[FLAG]' should equal 'false'
    End
  End
End
