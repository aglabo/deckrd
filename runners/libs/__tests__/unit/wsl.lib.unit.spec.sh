#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/wsl.lib.unit.spec.sh
# @(#) : BDD unit tests for wsl.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- internal helpers ---

# constants
# Windows-side current directory passed to exec_in_wsl()
_EIW_WIN_CWD='C:\ws\deckrd'
# Script passed to exec_in_wsl() to run on the WSL side
_EIW_SCRIPT='runners/exec/shellspec-exec.sh'

# functions
# Control the inherited variables and print the argv that wsl.exe receives
setup_wsl_stub() {
  unset INTEGRATION_TEST SHELLSPEC_KEEP_DIR
  SKIP_INTEGRATION_TESTS=1
  # shellcheck disable=SC2329 # Called indirectly from exec_in_wsl()
  wsl.exe() { printf '[%s]' "$@"; }
}

# --- test body ---

# Delegation of a script to WSL
Describe "T-LIB-EIW: exec_in_wsl()"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/wsl.lib.sh"

  BeforeEach 'setup_wsl_stub'

  Describe "Given: a host where wsl.exe receives the delegated command"
    Describe "When: SHELLSPEC_KEEP_DIR is set"
      Describe "Then: [T-01-01] - forwards the variable into WSL"
        It "[Normal] T-LIB-EIW-06: passes SHELLSPEC_KEEP_DIR as one env element before bash"
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SHELLSPEC_KEEP_DIR=1
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT" unit
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][SHELLSPEC_KEEP_DIR=1][bash][${_EIW_SCRIPT}][unit]"
        End
      End
    End

    Describe "When: SHELLSPEC_KEEP_DIR is at a value boundary"
      Describe "Then: [T-01-02] - passes a value verbatim and omits an empty one"
        It "[Edge] T-LIB-EIW-07: passes a value holding a space and a semicolon as one element"
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SHELLSPEC_KEEP_DIR='a b;c'
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][SHELLSPEC_KEEP_DIR=a b;c][bash][${_EIW_SCRIPT}]"
        End

        It "[Edge] T-LIB-EIW-08: adds no element when SHELLSPEC_KEEP_DIR is unset"
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][bash][${_EIW_SCRIPT}]"
        End

        It "[Edge] T-LIB-EIW-09: adds no element when SHELLSPEC_KEEP_DIR is empty"
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SHELLSPEC_KEEP_DIR=''
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][bash][${_EIW_SCRIPT}]"
        End
      End
    End
  End
End
