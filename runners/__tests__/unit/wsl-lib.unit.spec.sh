#!/usr/bin/env bash
# src: runners/__tests__/unit/wsl-lib.unit.spec.sh
# @(#) : BDD unit tests for runners/libs/wsl.lib.sh exec_in_wsl()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

_WSL_LIB="${SHELLSPEC_PROJECT_ROOT}/runners/libs/wsl.lib.sh"

# Recorded argv (joined with |) around the mode variables that exec_in_wsl() adds
_WSL_ARGV_HEAD='--cd|C:\work|-e|env|SKIP_INTEGRATION_TESTS=1'
_WSL_ARGV_TAIL='bash|runners/exec/shellspec-exec.sh|unit'

# @description Run exec_in_wsl in a subshell with wsl.exe replaced by a function that prints its argv
#   Both mode variables are unset first: under `test:sh integration` the parent exports
#   SKIP_INTEGRATION_TESTS=0 into this spec. No real wsl.exe is started.
# @arg $1 string Shell snippet run before sourcing (the Case's own environment)
# @stdout The argv wsl.exe received, joined with |
_wsl_argv() {
  local __env="$1"
  (
    unset INTEGRATION_TEST SKIP_INTEGRATION_TESTS
    eval "$__env"
    # shellcheck disable=SC1090
    . "$_WSL_LIB"
    wsl.exe() {
      local IFS='|'
      printf '%s\n' "$*"
    }
    exec_in_wsl 'C:\work' runners/exec/shellspec-exec.sh unit
  )
}

Describe "T-RUN-WSL: wsl.lib.sh exec_in_wsl()"
  Describe "Given: INTEGRATION_TEST is set"
    Describe "When: INTEGRATION_TEST=1"
      Describe "Then: [T-01-05-01] - the value is forwarded to the WSL side"
        It "[Normal] T-RUN-WSL-01: INTEGRATION_TEST=1 follows SKIP_INTEGRATION_TESTS, before bash"
          When call _wsl_argv 'export INTEGRATION_TEST=1'
          The output should eq "${_WSL_ARGV_HEAD}|INTEGRATION_TEST=1|${_WSL_ARGV_TAIL}"
        End
      End
    End

    Describe "When: INTEGRATION_TEST holds a space and a semicolon"
      Describe "Then: [T-01-05-03] - the value is forwarded verbatim as one argv element"
        It "[Edge] T-RUN-WSL-03: INTEGRATION_TEST=a b;c is a single element"
          When call _wsl_argv "export INTEGRATION_TEST='a b;c'"
          The output should eq "${_WSL_ARGV_HEAD}|INTEGRATION_TEST=a b;c|${_WSL_ARGV_TAIL}"
        End
      End
    End
  End

  Describe "Given: no mode variable is set"
    Describe "When: exec_in_wsl runs"
      Describe "Then: [T-01-05-02] - only the default SKIP_INTEGRATION_TESTS=1 is forwarded"
        It "[Normal] T-RUN-WSL-02: no INTEGRATION_TEST element"
          When call _wsl_argv ':'
          The output should eq "${_WSL_ARGV_HEAD}|${_WSL_ARGV_TAIL}"
        End
      End
    End
  End
End
