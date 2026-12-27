#!/usr/bin/env bash
# src: ./runners/__tests__/unit/run-shellspec.unit.spec.sh
# @(#) : BDD unit tests for the run-shellspec.sh runner entry point
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- internal helpers ---

# constants
# Temp directory that --gitbash hands to the body: the faked LOCALAPPDATA in the bash form.
# ShellSpec takes only a path starting with "/" as absolute
GITBASH_TEMP='/c/Users/u/AppData/Local/Temp'
# Output of the faked run_local for `main --focus "a b spec.sh"`
FOCUS_LOCAL_OUTPUT=$'run_local 2\n[--focus]\n[a b spec.sh]'

# functions
# Replace everything that leaves this shell, so that each example only observes the routing of main.
# The fakes print their arguments one per line in brackets
setup_fakes() {
  FAKE_OS='MINGW64_NT-10.0'
  LOCALAPPDATA='C:/Users/u/AppData/Local'
  unset SHELLSPEC_NO_WSL

  uname() { printf '%s\n' "$FAKE_OS"; }
  check_wsl_ready() { return 0; }
  run_local() {
    printf 'run_local %d\n' "$#"
    (($# == 0)) || printf '[%s]\n' "$@"
  }
  exec_in_wsl() {
    printf 'exec_in_wsl %d\n' "$#"
    printf '[%s]\n' "$@"
  }
}

# --- test body ---

# Routing of the runner entry point: which shell runs the ShellSpec body, with which
# arguments and environment variables
Describe "T-RUN-RSS: run-shellspec.sh"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/run-shellspec.sh"

  BeforeEach 'setup_fakes'

  Describe "Given: a Windows host where WSL would normally be used"
    Describe "When: main is called with --gitbash"
      Describe "Then: [T-01-01] - runs the body on this shell with the Git Bash environment"
        It "[Normal] T-RUN-RSS-01: removes --gitbash and forwards the other arguments to run_local"
          When call main a.spec.sh --gitbash "b c" --focus
          The status should be success
          The output should eq $'run_local 3\n[a.spec.sh]\n[b c]\n[--focus]'
        End

        It "[Normal] T-RUN-RSS-02: exports SHELLSPEC_NO_WSL, TMPDIR and TEMP to the body"
          run_local() {
            bash -c 'printf "%s\n" "SHELLSPEC_NO_WSL=${SHELLSPEC_NO_WSL-}" "TMPDIR=${TMPDIR-}" "TEMP=${TEMP-}"'
          }

          When call main --gitbash
          The status should be success
          The line 1 of output should eq "SHELLSPEC_NO_WSL=1"
          The line 2 of output should eq "TMPDIR=${GITBASH_TEMP}"
          The line 3 of output should eq "TEMP=${GITBASH_TEMP}"
        End

        It "[Edge] T-RUN-RSS-13: converts a LOCALAPPDATA with backslashes into a bash path"
          LOCALAPPDATA='C:\Users\u\AppData\Local'
          run_local() { printf '%s\n' "$TMPDIR"; }

          When call main --gitbash
          The status should be success
          The output should eq "$GITBASH_TEMP"
        End

        It "[Error] T-RUN-RSS-14: runs nothing when LOCALAPPDATA is not an absolute path"
          LOCALAPPDATA='relative'

          When call main --gitbash
          The status should eq 1
          The output should eq ""
          The stderr should start with "Error:"
        End

        It "[Error] T-RUN-RSS-15: runs nothing when LOCALAPPDATA is unset"
          unset LOCALAPPDATA

          When call main --gitbash
          The status should eq 1
          The output should eq ""
          The lines of stderr should eq 1
          The stderr should start with "Error:"
        End
      End

      Describe "Then: [T-01-02] - returns the exit code of the body"
        It "[Error] T-RUN-RSS-03: returns the non-zero exit code of run_local"
          run_local() { return 3; }

          When call main --gitbash
          The status should eq 3
        End
      End

      Describe "Then: [T-01-03] - runs the body without arguments"
        It "[Edge] T-RUN-RSS-04: calls run_local with zero arguments when --gitbash is the only one"
          When call main --gitbash
          The status should be success
          The output should eq "run_local 0"
        End
      End

      Describe "Then: [T-01-04] - leaves the variables of the caller unchanged"
        It "[Normal] T-RUN-RSS-05: keeps SHELLSPEC_NO_WSL, TMPDIR and TEMP of the sourcing shell"
          run_main_then_print_env() {
            export SHELLSPEC_NO_WSL=0 TMPDIR=/keep/tmpdir TEMP=/keep/temp
            main --gitbash > /dev/null
            printf '%s\n' "$SHELLSPEC_NO_WSL" "$TMPDIR" "$TEMP"
          }

          When call run_main_then_print_env
          The status should be success
          The line 1 of output should eq "0"
          The line 2 of output should eq "/keep/tmpdir"
          The line 3 of output should eq "/keep/temp"
        End
      End
    End

    Describe "When: main is called without --gitbash"
      Describe "Then: [T-01-01] - routes the body and forwards the arguments untouched"
        It "[Normal] T-RUN-RSS-08: runs run_local with the same arguments when SHELLSPEC_NO_WSL=1"
          SHELLSPEC_NO_WSL=1

          When call main --focus "a b spec.sh"
          The status should be success
          The output should eq "$FOCUS_LOCAL_OUTPUT"
        End

        It "[Normal] T-RUN-RSS-09: passes the same arguments to exec_in_wsl when WSL is ready"
          When call main --focus "a b spec.sh"
          The status should be success
          The line 1 of output should eq "exec_in_wsl 4"
          The line 2 of output should eq "[${PROJECT_ROOT}]"
          The line 3 of output should eq "[runners/exec/shellspec-exec.sh]"
          The line 4 of output should eq "[--focus]"
          The line 5 of output should eq "[a b spec.sh]"
          The lines of output should eq 5
        End
      End
    End

    Describe "When: main is called and WSL is not ready"
      Describe "Then: [T-01-02] - reports the WSL that is not ready and runs nothing"
        It "[Error] T-RUN-RSS-10: fails with the unavailable error when wsl.exe cannot be invoked"
          check_wsl_ready() { return 1; }

          When call main spec.sh
          The status should eq 1
          The output should eq ""
          The stderr should eq "$WSL_UNAVAILABLE_ERROR"
        End

        It "[Error] T-RUN-RSS-11: fails with the missing command names when WSL lacks them"
          check_wsl_ready() {
            printf '%s\n' 'rg jq'
            return 2
          }

          When call main spec.sh
          The status should eq 1
          The output should eq ""
          The stderr should include "WSL is missing required commands: rg jq."
        End
      End
    End
  End

  Describe "Given: a non-Windows host"
    Describe "When: main is called with --gitbash"
      Describe "Then: [T-01-01] - rejects the option without running any test"
        It "[Error] T-RUN-RSS-06: prints a one-line error naming --gitbash and returns 1"
          FAKE_OS='Linux'

          When call main --gitbash
          The status should eq 1
          The output should eq ""
          The lines of stderr should eq 1
          The stderr should start with "Error:"
          The stderr should include "--gitbash"
        End
      End
    End

    Describe "When: main is called without --gitbash"
      Describe "Then: [T-01-01] - routes the body and forwards the arguments untouched"
        It "[Normal] T-RUN-RSS-07: runs run_local with the same arguments on a non-Windows host"
          FAKE_OS='Linux'

          When call main --focus "a b spec.sh"
          The status should be success
          The output should eq "$FOCUS_LOCAL_OUTPUT"
        End
      End
    End

    Describe "When: main is called without any argument"
      Describe "Then: [T-01-03] - runs the body without arguments"
        It "[Edge] T-RUN-RSS-12: calls run_local with zero arguments"
          FAKE_OS='Linux'

          When call main
          The status should be success
          The output should eq "run_local 0"
        End
      End
    End
  End
End
