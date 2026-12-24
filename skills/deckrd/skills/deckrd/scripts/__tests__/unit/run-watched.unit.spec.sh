#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/run-watched.unit.spec.sh
# @(#) : BDD unit tests for run-watched.sh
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

_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/run-watched.sh"
_USAGE='Usage: run-watched.sh [--timeout SEC] -- <command> [args...]'

# --- Internal helpers ---

# setup_tmp - create the per-example directory the wrapper runs in
setup_tmp() { _TMP=$(make_spec_tmpdir); }

# cleanup_tmp - remove the per-example directory
cleanup_tmp() { rm -rf "$_TMP"; }

# run_wrapper - run the wrapper with "$_TMP" as its working directory
#
# @arg $@ string The wrapper arguments
run_wrapper() { (cd "$_TMP" && bash "$_SCRIPT" "$@"); }

# run_bounded - run_wrapper, turning a run of 20 s or more into status 99
#
# @arg $@ string The wrapper arguments
# @exitcode 99 The run took 20 s or more
# @exitcode * The status of the wrapper
run_bounded() {
  local start=$SECONDS rc=0
  run_wrapper "$@" || rc=$?
  ((SECONDS - start < 20)) || rc=99
  return "$rc"
}

# run_grandchild - run a shell that starts a background sleep and waits for it, then report on that sleep
#
# The sleep writes nowhere, so a survivor cannot hold the output open; a survivor is stopped here after it was reported
#
# @arg $1 string Shell code run before the sleep is started (may be empty)
# @stdout dead or alive; "no pid" when the sleep was never started
# @exitcode * The status of run_bounded
run_grandchild() {
  local pidfile="$_TMP/grandchild" rc=0 pid i
  run_bounded --timeout 1 -- bash -c "$1"'
    sleep 30 >/dev/null 2>&1 & echo $! >"$1"; wait' _ "$pidfile" || rc=$?
  if [[ -s $pidfile ]]; then
    pid=$(<"$pidfile")
    for ((i = 0; i < 20; i++)); do
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.05
    done
    if kill "$pid" 2>/dev/null; then echo alive; else echo dead; fi
  else
    echo 'no pid'
  fi
  return "$rc"
}

# run_with_fake_gnutimeout - run_wrapper with a fake gnutimeout, which only prints its arguments, first on PATH
#
# @arg $@ string The wrapper arguments
# @stdout The arguments the fake gnutimeout received
# @exitcode * The status of the wrapper
run_with_fake_gnutimeout() {
  mkdir "$_TMP/bin" || return
  printf '#!/bin/sh\necho "$*"\n' >"$_TMP/bin/gnutimeout"
  chmod +x "$_TMP/bin/gnutimeout"
  PATH="$_TMP/bin:$PATH" run_wrapper "$@"
}

# mode_bit_ignored - succeed on Git Bash, which runs a file even without the execute right (no 126 there)
mode_bit_ignored() { [[ $OSTYPE == msys* || $OSTYPE == cygwin* ]]; }

Describe "T-NL-RWD: run-watched.sh"
  Before 'setup_tmp'
  After 'cleanup_tmp'

  Describe "Given: a command that runs within the time limit"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-01] - stdout, stderr and the exit status pass through"
        Parameters
          "01" 0
          "02" 3
        End

        It "[Normal] T-NL-RWD-01-$1: status $2 -> prints out on stdout and err on stderr, exits $2"
          When run run_wrapper -- sh -c 'echo out; echo err >&2; exit "$1"' _ "$2"
          The status should equal "$2"
          The output should equal 'out'
          The stderr should equal 'err'
        End
      End

      Describe "Then: [T-01-02] - neither a short --timeout nor silence changes the result"
        Parameters
          "01" 5 'echo hi'
          "02" 10 'sleep 3; echo hi'
        End

        It "[Normal] T-NL-RWD-02-$1: --timeout $2 -- bash -c '$3' -> prints hi, exits 0"
          When run run_wrapper --timeout "$2" -- bash -c "$3"
          The status should equal 0
          The output should equal 'hi'
          The stderr should equal ''
        End
      End
    End
  End

  Describe "Given: a command that cannot be run"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-03] - the status says why the command was not run"
        It "[Error] T-NL-RWD-03: a file without execute right -> exits 126"
          Skip if "Git Bash ignores the execute bit" mode_bit_ignored
          printf 'x\n' >"$_TMP/noexec"
          chmod 644 "$_TMP/noexec"
          When run run_wrapper -- "$_TMP/noexec"
          The status should equal 126
          The stderr should be present
        End

        It "[Error] T-NL-RWD-04: a command that does not exist -> exits 127"
          When run run_wrapper -- deckrd-no-such-command
          The status should equal 127
          The stderr should be present
        End
      End
    End
  End

  Describe "Given: a caller that has text on stdin"
    Describe "When: the command reads its stdin"
      Describe "Then: [T-01-04] - the command does not receive the caller's stdin"
        It "[Edge] T-NL-RWD-05: cat -> ends at once with no output, exits 0"
          Data "from-caller"
          When run run_wrapper --timeout 5 -- cat
          The status should equal 0
          The output should equal ''
          The stderr should equal ''
        End
      End
    End
  End

  Describe "Given: arguments for run-watched.sh"
    Describe "When: the wrapper does not accept them"
      Describe "Then: [T-02-01] - they are rejected with status 2, and nothing is run"
        Parameters
          # an unknown option
          "01" "unknown option: --bogus" --bogus -- touch ran.mark
          "02" "unknown option: --idle" --idle 5 -- touch ran.mark
          "03" "unknown option: --interval" --interval 1 -- touch ran.mark
          "04" "unknown option: --label" --label x -- touch ran.mark
          # a missing or malformed --timeout value
          "05" "--timeout requires a value" --timeout
          "06" "invalid value for --timeout: abc" --timeout abc -- touch ran.mark
          "07" "invalid value for --timeout: -1" --timeout -1 -- touch ran.mark
          "08" "invalid value for --timeout: 1.5" --timeout 1.5 -- touch ran.mark
          "09" "invalid value for --timeout: 5s" --timeout 5s -- touch ran.mark
          "10" "invalid value for --timeout: 08" --timeout 08 -- touch ran.mark
          # a missing -- or a missing command
          "11" "missing -- before the command" touch ran.mark
          "12" "missing -- before the command"
          "13" "no command after --" --timeout 5 --
          # a --timeout value outside 1 to 999999999
          "14" "invalid value for --timeout: ''" --timeout "" -- touch ran.mark
          "15" "invalid value for --timeout: 0" --timeout 0 -- touch ran.mark
          "16" "invalid value for --timeout: 1000000000" --timeout 1000000000 -- touch ran.mark
          "17" "invalid value for --timeout: --" --timeout -- touch ran.mark
        End

        It "[Error] T-NL-RWD-06-$1: $2 -> status 2, reason and usage, command not run"
          When run run_wrapper "${@:3}"
          The status should equal 2
          The output should equal ''
          The line 1 of stderr should equal "run-watched.sh: $2"
          The line 2 of stderr should equal "$_USAGE"
          The lines of stderr should equal 2
          The path "$_TMP/ran.mark" should not be exist
        End
      End
    End

    Describe "When: --timeout is at a boundary of its range"
      Describe "Then: [T-02-02] - the value is accepted"
        Parameters
          "01" 1
          "02" 999999999
        End

        It "[Edge] T-NL-RWD-07-$1: --timeout $2 -> status 0, no stderr, command run"
          When run run_wrapper --timeout "$2" -- touch ran.mark
          The status should equal 0
          The stderr should equal ''
          The path "$_TMP/ran.mark" should be exist
        End
      End
    End
  End

  Describe "Given: a command that runs past the time limit"
    Describe "When: it is silent"
      Describe "Then: [T-03-01] - it is stopped with status 124"
        It "[Error] T-NL-RWD-08: sleep 30 under --timeout 1 -> exits 124 in under 20 s"
          When run run_bounded --timeout 1 -- sleep 30
          The status should equal 124
          The stderr should equal ''
        End
      End
    End

    Describe "When: it keeps printing"
      Describe "Then: [T-03-02] - the limit is on total run time"
        It "[Edge] T-NL-RWD-09: a line every 0.2 s under --timeout 2 -> exits 124 in under 20 s"
          When run run_bounded --timeout 2 -- bash -c 'while ((SECONDS < 30)); do echo tick; sleep 0.2; done'
          The status should equal 124
          The output should include 'tick'
          The stderr should equal ''
        End
      End
    End

    # stderr is not fixed here: the calling shell may report the KILL on it
    Describe "When: it ignores TERM"
      Describe "Then: [T-03-03] - KILL stops it"
        It "[Edge] T-NL-RWD-10: sleep 30 ignoring TERM under --timeout 1 -> exits 137 in under 20 s"
          When run run_bounded --timeout 1 -- bash -c 'trap "" TERM; exec sleep 30'
          The status should equal 137
          The stderr should be defined
        End
      End
    End

    Describe "When: it has a grandchild process"
      Describe "Then: [T-03-04] - no grandchild is left"
        Parameters
          "01" "both stop on TERM" '' 124
          "02" "both ignore TERM" 'trap "" TERM' 137
        End

        It "[Edge] T-NL-RWD-11-$1: $2 -> exits $4, grandchild dead"
          When run run_grandchild "$3"
          The status should equal "$4"
          The output should equal 'dead'
          The stderr should be defined
        End
      End
    End
  End

  Describe "Given: a gnutimeout command first on PATH"
    Describe "When: a command runs under run-watched.sh"
      Describe "Then: [T-04-01] - gnutimeout is the command that runs the time limit"
        It "[Normal] T-NL-RWD-12: --timeout 7 -- echo hello -> gnutimeout receives -k 5 7 echo hello, exits 0"
          When run run_with_fake_gnutimeout --timeout 7 -- echo hello
          The status should equal 0
          The output should equal '-k 5 7 echo hello'
          The stderr should equal ''
        End
      End
    End
  End
End
