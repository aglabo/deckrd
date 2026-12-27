#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/functional/run-watched-gitbash.functional.spec.sh
# @(#) : BDD functional tests for run-watched.sh on a real Git Bash
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- Test base ---

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- Code under test ---

# _SCRIPT can be overridden to run the cases against another copy of the script
_SCRIPT="${DECKRD_SPEC_RUN_WATCHED:-${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/run-watched.sh}"

# --- Internal helpers ---

# not_git_bash - succeed outside Git Bash, where there is no Windows process tree
not_git_bash() { [[ $OSTYPE != msys* && $OSTYPE != cygwin* ]]; }

# setup_tmp - create the per-example directory
setup_tmp() { _TMP=$(make_spec_tmpdir); }

# cleanup_tmp - remove the per-example directory
cleanup_tmp() { rm -rf "$_TMP"; }

# run_grandchild - run a shell that starts a background sleep under the wrapper, then report on that sleep
#
# A survivor is stopped here, by its pid, after it was reported
#
# @arg $1 string Shell code run before the sleep is started (may be empty)
# @stdout dead or alive; "no pid" when the sleep was never started
# @exitcode * The status of the wrapper
run_grandchild() {
  local pidfile="$_TMP/grandchild" rc=0 pid
  bash "$_SCRIPT" --timeout 1 -- bash -c "$1"'
    sleep 30 >/dev/null 2>&1 & echo $! >"$1"; wait' _ "$pidfile" || rc=$?
  if [[ -s $pidfile ]]; then
    pid=$(<"$pidfile")
    sleep 1
    if kill -KILL "$pid" 2>/dev/null; then echo alive; else echo dead; fi
  else
    echo 'no pid'
  fi
  return "$rc"
}

# run_native_grandchild - run a Windows command that starts another one under the wrapper, then report on that one
#
# cmd.exe starts powershell.exe, which records its own Windows pid and sleeps. A survivor is stopped here, by that pid
#
# @stdout dead or alive; "no pid" when powershell.exe never recorded itself
# @exitcode * The status of the wrapper
run_native_grandchild() {
  local pidfile="$_TMP/native" rc=0 pid
  printf '%s\n' '$PID | Set-Content "$PSScriptRoot\native"' 'Start-Sleep 60' >"$_TMP/child.ps1"
  bash "$_SCRIPT" --timeout 8 -- cmd.exe //c powershell.exe -NoProfile -ExecutionPolicy Bypass \
    -File "$(cygpath -w "$_TMP/child.ps1")" >/dev/null 2>&1 || rc=$?
  if [[ -s $pidfile ]]; then
    pid=$(tr -dc '0-9' <"$pidfile")
    sleep 1
    if MSYS_NO_PATHCONV=1 taskkill.exe /F /PID "$pid" >/dev/null 2>&1; then echo alive; else echo dead; fi
  else
    echo 'no pid'
  fi
  return "$rc"
}

Describe "T-NL-RWDG: run-watched.sh on Git Bash"
  Skip if "not Git Bash" not_git_bash
  Before 'setup_tmp'
  After 'cleanup_tmp'

  Describe "Given: a real Git Bash and a command with a background descendant"
    Describe "When: the time limit is reached"
      Describe "Then: [T-01-03] - no descendant survives"
        Parameters
          "01" "stops on TERM" ''
          "02" "ignores TERM" 'trap "" TERM'
        End

        It "[Edge] T-NL-RWDG-01-$1: a background sleep that $2, --timeout 1 -> exits 124, the sleep is dead"
          When run run_grandchild "$3"
          The status should equal 124
          The output should equal 'dead'
          The stderr should be defined
        End
      End

      Describe "Then: [T-01-03] - no Windows descendant survives"
        It "[Edge] T-NL-RWDG-02: a Windows grandchild under --timeout 8 -> exits 124, the grandchild is dead"
          When run run_native_grandchild
          The status should equal 124
          The output should equal 'dead'
        End
      End
    End
  End

  Describe "Given: a real Git Bash and a --stdin-file"
    Describe "When: the command reads its stdin"
      Describe "Then: [T-01-05] - the command receives the file contents up to EOF"
        It "[Normal] T-NL-RWDG-03: --stdin-file in.txt -- cat -> prints the file contents, exits 0"
          printf 'line1\nline2' >"$_TMP/in.txt"
          When run bash "$_SCRIPT" --timeout 5 --stdin-file "$_TMP/in.txt" -- cat
          The status should equal 0
          The output should equal $'line1\nline2'
          The stderr should equal ''
        End
      End
    End
  End
End
