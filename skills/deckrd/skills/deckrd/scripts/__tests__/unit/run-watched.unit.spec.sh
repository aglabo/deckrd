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
_USAGE='Usage: run-watched.sh [--timeout SEC] [--stdin-file FILE] -- <command> [args...]'
# shell code recording its process under "$1": the pid, and 4242 as its Windows pid
_RECORD='echo $$ >"$1/pid"; mkdir "$1/proc/$$" && echo 4242 >"$1/proc/$$/winpid"'
# a command that records itself, then sleeps past the limit
_RECORD_SLEEP="$_RECORD"'; exec sleep 30'
# a command with a child of its own; it records itself once the child runs
_RECORD_PARENT='sleep 30 & '"$_RECORD"'; wait'
# as _RECORD_PARENT, with the child recorded as a member of the group (Windows pid 4343), and another process
# recorded in group 1 (Windows pid 5555)
_RECORD_GROUP='sleep 30 & mkdir "$1/proc/$!" "$1/proc/999999"
  echo 4343 >"$1/proc/$!/winpid"; echo $$ >"$1/proc/$!/pgid"
  echo 5555 >"$1/proc/999999/winpid"; echo 1 >"$1/proc/999999/pgid"
  '"$_RECORD"'; wait'

# --- Internal helpers ---

# setup_tmp - create the per-example directory the wrapper runs in
setup_tmp() { _TMP=$(make_spec_tmpdir); }

# make_adir - create a directory to be named where a file is expected
make_adir() { mkdir "$_TMP/adir"; }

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

# wait_gone - wait up to 1 s for process "$1" to end
wait_gone() {
  local i
  for ((i = 0; i < 20; i++)); do
    kill -0 "$1" 2>/dev/null || return 0
    sleep 0.05
  done
}

# write_fake - write a fake command "$1" under "$_TMP/bin"; the other arguments are the lines of its sh body
write_fake() {
  local file="$_TMP/bin/$1"
  shift
  mkdir -p "$_TMP/bin" && printf '%s\n' '#!/bin/sh' "$@" >"$file" && chmod +x "$file"
}

# run_grandchild - run a shell that starts a background sleep and waits for it, then report on that sleep
#
# The sleep writes nowhere, so a survivor cannot hold the output open; a survivor is stopped here after it was reported
#
# @arg $1 string Shell code run before the sleep is started (may be empty)
# @stdout dead or alive; "no pid" when the sleep was never started
# @exitcode * The status of run_bounded
run_grandchild() {
  local pidfile="$_TMP/grandchild" rc=0 pid
  run_bounded --timeout 1 -- bash -c "$1"'
    sleep 30 >/dev/null 2>&1 & echo $! >"$1"; wait' _ "$pidfile" || rc=$?
  if [[ -s $pidfile ]]; then
    pid=$(<"$pidfile")
    wait_gone "$pid"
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
  write_fake gnutimeout 'echo "$*"' || return
  PATH="$_TMP/bin:$PATH" run_wrapper "$@"
}

# run_on_host - run_bounded as on a host whose uname prints "$1", with a fake taskkill.exe first on PATH
#
# The fake appends "MSYS_NO_PATHCONV=<value> <args> <alive|dead>" to "$_TMP/taskkill.log"; alive means the process
# recorded in "$_TMP/pid" was running at the call. "$_TMP/proc" stands in for /proc (RUN_WATCHED_PROC_DIR)
#
# @arg $1 string What the fake uname prints
# @arg $@ string The wrapper arguments
# @exitcode * The status of run_bounded
run_on_host() {
  fake_host "$1" || return
  shift
  PATH="$_TMP/bin:$PATH" RUN_WATCHED_PROC_DIR="$_TMP/proc" run_bounded "$@"
}

# fake_host - write the fake uname and taskkill.exe of run_on_host
#
# @arg $1 string What the fake uname prints
fake_host() {
  mkdir -p "$_TMP/proc" || return
  write_fake uname "echo '$1'" || return
  write_fake taskkill.exe 'state=dead' \
    'kill -0 "$(cat "${0%/*}/../pid" 2>/dev/null)" 2>/dev/null && state=alive' \
    'echo "MSYS_NO_PATHCONV=${MSYS_NO_PATHCONV-} $* $state" >>"${0%/*}/../taskkill.log"'
}

# taskkill_log - print the calls the fake taskkill.exe received
taskkill_log() { [[ ! -f "$_TMP/taskkill.log" ]] || cat "$_TMP/taskkill.log"; }

# recorded_state - print dead or alive for the process recorded in "$_TMP/pid"
recorded_state() {
  if kill -0 "$(<"$_TMP/pid")" 2>/dev/null; then echo alive; else echo dead; fi
}

# descendants_of - print the pids of all descendants of process "$1", read from /proc
descendants_of() {
  local stat line pid ppid
  for stat in /proc/[0-9]*/stat; do
    read -r line 2>/dev/null <"$stat" || continue
    read -r _ ppid _ <<<"${line##*) }"
    [[ $ppid == "$1" ]] || continue
    pid=${stat%/stat}
    echo "${pid#/proc/}"
    descendants_of "${pid#/proc/}"
  done
}

# report_left - print "left <n>", n counting the pids still running after up to 1 s; those are then stopped
#
# @arg $@ int The pids
report_left() {
  local pid left=0
  for pid; do
    wait_gone "$pid"
    ! kill -KILL "$pid" 2>/dev/null || left=$((left + 1))
  done
  echo "left $left"
}

# signal_on_host - start the wrapper as on host "$1", send it signal "$2" once the command recorded its pid
#
# Job control is on while it starts, so that INT is not ignored by the wrapper
#
# @arg $1 string What the fake uname prints
# @arg $2 string The signal name; 0 sends none, and the command ends by itself
# @arg $@ string The wrapper arguments
# @stdout "left <n>" for the processes the wrapper had started; "nothing to watch" before it when the command
#   recorded no pid or the wrapper had no descendant
# @exitcode 99 The wrapper took 20 s or more to end after the signal
# @exitcode * The status of the wrapper
signal_on_host() {
  local host=$1 sig=$2 wrapper i start rc=0 pids
  shift 2
  fake_host "$host" || return
  set -m
  (cd "$_TMP" && PATH="$_TMP/bin:$PATH" RUN_WATCHED_PROC_DIR="$_TMP/proc" exec bash "$_SCRIPT" "$@") >"$_TMP/out" 2>/dev/null &
  wrapper=$!
  set +m
  for ((i = 0; i < 100; i++)); do
    [[ -s "$_TMP/pid" ]] && break
    sleep 0.1
  done
  sleep 0.5
  pids=$(descendants_of "$wrapper")
  # without this, "left 0" would also be printed for a wrapper that started nothing
  [[ -s "$_TMP/pid" && -n $pids ]] || echo 'nothing to watch'
  start=$SECONDS
  kill -s "$sig" "$wrapper"
  wait "$wrapper" 2>/dev/null || rc=$?
  ((SECONDS - start < 20)) || rc=99
  # shellcheck disable=SC2086
  report_left $pids
  return "$rc"
}

# run_with_fake_timeout - run_on_host Linux with a fake timeout, which only prints its arguments, first on PATH
#
# @arg $@ string The wrapper arguments
# @stdout The arguments the fake timeout received
# @exitcode * The status of the wrapper
run_with_fake_timeout() {
  write_fake timeout 'echo "$*"' || return
  run_on_host Linux "$@"
}

# gnutimeout_on_path - succeed when the host has its own gnutimeout, which would be chosen over timeout
gnutimeout_on_path() { command -v gnutimeout >/dev/null; }

# mode_bit_ignored - succeed on Git Bash, which runs a file even without the execute right (no 126 there)
mode_bit_ignored() { [[ $OSTYPE == msys* || $OSTYPE == cygwin* ]]; }

# read_bit_ignored - succeed where a file cannot be made unreadable: Git Bash, and root
read_bit_ignored() { mode_bit_ignored || ((EUID == 0)); }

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

  Describe "Given: a caller that has text on stdin and a --stdin-file"
    Describe "When: the command reads its stdin"
      Describe "Then: [T-01-10] - the command receives the file contents, not the caller's stdin"
        It "[Normal] T-NL-RWD-25: Linux, --stdin-file in.txt -- cat -> prints the file contents, exits 0"
          printf 'line1\nline2\n' >"$_TMP/in.txt"
          Data "from-caller"
          When run run_on_host Linux --timeout 5 --stdin-file in.txt -- cat
          The status should equal 0
          The output should equal $'line1\nline2'
          The stderr should equal ''
        End
      End
    End
  End

  Describe "Given: arguments for run-watched.sh"
    Describe "When: the wrapper does not accept them"
      Describe "Then: [T-02-01] - they are rejected with status 2, and nothing is run"
        Before 'make_adir'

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
          # a missing or bad --stdin-file value
          "18" "--stdin-file requires a value" --stdin-file
          "19" "invalid value for --stdin-file: no-such-file" --stdin-file no-such-file -- touch ran.mark
          "20" "invalid value for --stdin-file: adir" --stdin-file adir -- touch ran.mark
          "21" "invalid value for --stdin-file: ''" --stdin-file "" -- touch ran.mark
          "22" 'invalid value for --stdin-file: no\ such' --stdin-file "no such" -- touch ran.mark
          "23" "invalid value for --stdin-file: /dev/null" --stdin-file /dev/null -- touch ran.mark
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

      Describe "Then: [T-02-03] - an unreadable --stdin-file is rejected, and nothing is run"
        It "[Error] T-NL-RWD-27: a --stdin-file without read permission -> status 2, reason and usage, command not run"
          Skip if "the host cannot make a file unreadable" read_bit_ignored
          printf 'x\n' >"$_TMP/no read.txt"
          chmod 000 "$_TMP/no read.txt"
          When run run_wrapper --stdin-file 'no read.txt' -- touch ran.mark
          The status should equal 2
          The output should equal ''
          The line 1 of stderr should equal 'run-watched.sh: invalid value for --stdin-file: no\ read.txt'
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

  Describe "Given: a Windows host"
    Describe "When: the command ends within the time limit"
      Describe "Then: [T-01-01] - the process tree is not ended"
        It "[Normal] T-NL-RWD-13: MINGW, sh -c 'exit 3' -> exits 3, taskkill.exe not called"
          When run run_on_host MINGW64_NT-10.0 --timeout 30 -- bash -c "$_RECORD; exit 3" _ "$_TMP"
          The status should equal 3
          The stderr should equal ''
          The result of function taskkill_log should equal ''
        End
      End
    End
  End

  Describe "Given: a Windows host and a command past the time limit"
    Describe "When: the time limit is reached"
      Describe "Then: [T-01-02] - the process tree is ended while it is alive"
        It "[Error] T-NL-RWD-14: MINGW, sleep 30 under --timeout 1 -> exits 124, taskkill.exe /T /F on the winpid"
          When run run_on_host MINGW64_NT-10.0 --timeout 1 -- bash -c "$_RECORD_SLEEP" _ "$_TMP"
          The status should equal 124
          The stderr should equal ''
          The result of function taskkill_log should equal 'MSYS_NO_PATHCONV=1 /T /F /PID 4242 alive'
        End

        It "[Edge] T-NL-RWD-15: a command ignoring TERM -> exits 124, not 137, and is dead"
          When run run_on_host MINGW64_NT-10.0 --timeout 1 -- bash -c 'trap "" TERM; '"$_RECORD_SLEEP" _ "$_TMP"
          The status should equal 124
          The stderr should be defined
          The result of function recorded_state should equal 'dead'
        End

        It "[Edge] T-NL-RWD-24: a second member of the process group -> taskkill.exe on its winpid too, not on others"
          When run run_on_host MINGW64_NT-10.0 --timeout 2 -- bash -c "$_RECORD_GROUP" _ "$_TMP"
          The status should equal 124
          The stderr should be defined
          The line 1 of result of function taskkill_log should equal 'MSYS_NO_PATHCONV=1 /T /F /PID 4242 alive'
          The line 2 of result of function taskkill_log should equal 'MSYS_NO_PATHCONV=1 /T /F /PID 4343 alive'
          The lines of result of function taskkill_log should equal 2
        End
      End
    End
  End

  Describe "Given: a host that is not Windows"
    Describe "When: the time limit is reached"
      Describe "Then: [T-01-03] - the process tree is not ended by taskkill"
        It "[Edge] T-NL-RWD-16: Linux, sleep 30 under --timeout 1 -> exits 124, taskkill.exe not called"
          When run run_on_host Linux --timeout 1 -- bash -c "$_RECORD_SLEEP" _ "$_TMP"
          The status should equal 124
          The result of function taskkill_log should equal ''
        End
      End
    End
  End

  Describe "Given: a Windows host and a command that ends by itself"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-04] - stdout, stderr and the exit status pass through"
        Parameters
          "01" MINGW64_NT-10.0 0
          "02" MSYS_NT-10.0 3
        End

        It "[Normal] T-NL-RWD-17-$1: $2, status $3 -> prints out on stdout and err on stderr, exits $3"
          When run run_on_host "$2" -- sh -c 'echo out; echo err >&2; exit "$1"' _ "$3"
          The status should equal "$3"
          The output should equal 'out'
          The stderr should equal 'err'
        End
      End
    End
  End

  Describe "Given: a Windows host and a caller that has text on stdin"
    Describe "When: the command reads its stdin"
      Describe "Then: [T-01-05] - the command does not receive the caller's stdin"
        It "[Edge] T-NL-RWD-18: CYGWIN, cat -> ends at once with no output, exits 0"
          Data "from-caller"
          When run run_on_host CYGWIN_NT-10.0 --timeout 5 -- cat
          The status should equal 0
          The output should equal ''
          The stderr should equal ''
        End
      End
    End
  End

  Describe "Given: a Windows host, a caller that has text on stdin and a --stdin-file"
    Describe "When: the command reads its stdin"
      Describe "Then: [T-01-11] - the command receives the file contents up to EOF"
        It "[Normal] T-NL-RWD-26: MINGW, --stdin-file in.txt -- cat -> prints the file contents, exits 0"
          printf 'line1\nline2' >"$_TMP/in.txt"
          Data "from-caller"
          When run run_on_host MINGW64_NT-10.0 --timeout 5 --stdin-file "$_TMP/in.txt" -- cat
          The status should equal 0
          The output should equal $'line1\nline2'
          The stderr should equal ''
        End
      End
    End
  End

  Describe "Given: a Windows host and a command that does not exist"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-06] - the status says the command was not found"
        It "[Error] T-NL-RWD-19: MINGW, deckrd-no-such-command -> exits 127"
          When run run_on_host MINGW64_NT-10.0 -- deckrd-no-such-command
          The status should equal 127
          The stderr should include 'deckrd-no-such-command'
        End
      End
    End
  End

  Describe "Given: a Windows host and a command that ends by itself under watch"
    Describe "When: it ends within the time limit"
      Describe "Then: [T-01-08] - nothing is left behind"
        It "[Normal] T-NL-RWD-21: MINGW, echo out; exit 3 -> exits 3, prints out, no taskkill.exe, nothing left"
          When run signal_on_host MINGW64_NT-10.0 0 --timeout 30 -- bash -c "$_RECORD"'; echo out; sleep 1; exit 3' _ "$_TMP"
          The status should equal 3
          The output should equal 'left 0'
          The contents of file "$_TMP/out" should equal 'out'
          The result of function taskkill_log should equal ''
        End
      End
    End
  End

  Describe "Given: a Windows host and a command that is running"
    Describe "When: run-watched.sh receives a signal"
      Describe "Then: [T-01-07] - the process tree is ended and nothing is left"
        Parameters
          "01" MINGW64_NT-10.0 TERM 143
          "02" MSYS_NT-10.0 INT 130
          "03" CYGWIN_NT-10.0 TERM 143
          "04" MINGW64_NT-10.0 HUP 129
        End

        It "[Error] T-NL-RWD-20-$1: $2, $3 -> exits $4, taskkill.exe /T /F on the winpid, nothing left"
          When run signal_on_host "$2" "$3" --timeout 30 -- bash -c "$_RECORD_PARENT" _ "$_TMP"
          The status should equal "$4"
          The output should equal 'left 0'
          The result of function taskkill_log should equal 'MSYS_NO_PATHCONV=1 /T /F /PID 4242 alive'
        End
      End
    End
  End

  Describe "Given: a host that is not Windows and a command that is running"
    Describe "When: run-watched.sh receives TERM"
      Describe "Then: [T-01-09] - taskkill.exe is not used and nothing is left"
        It "[Edge] T-NL-RWD-22: Linux, TERM -> exits 143 in under 20 s, no taskkill.exe, nothing left"
          When run signal_on_host Linux TERM --timeout 30 -- bash -c "$_RECORD_SLEEP" _ "$_TMP"
          The status should equal 143
          The output should equal 'left 0'
          The result of function taskkill_log should equal ''
        End
      End
    End
  End

  Describe "Given: a host that is not Windows and has no gnutimeout"
    Describe "When: a command runs under run-watched.sh"
      Describe "Then: [T-04-02] - timeout is the command that runs the time limit"
        It "[Normal] T-NL-RWD-23: Linux, --timeout 7 -- echo hello -> timeout receives -k 5 7 echo hello, exits 0"
          Skip if "gnutimeout is on PATH" gnutimeout_on_path
          When run run_with_fake_timeout --timeout 7 -- echo hello
          The status should equal 0
          The output should equal '-k 5 7 echo hello'
          The stderr should equal ''
          The result of function taskkill_log should equal ''
        End
      End
    End
  End

  Describe "Given: a host that is not Windows and a --stdin-file"
    Describe "When: the command ends within the time limit"
      Describe "Then: [T-01-12] - stdout, stderr and the exit status pass through"
        It "[Normal] T-NL-RWD-28: Linux, --stdin-file, exit 3 -> prints out on stdout and err on stderr, exits 3"
          printf 'from-file' >"$_TMP/in.txt"
          When run run_on_host Linux --stdin-file "$_TMP/in.txt" -- sh -c 'echo out; echo err >&2; exit 3'
          The status should equal 3
          The output should equal 'out'
          The stderr should equal 'err'
        End
      End
    End
  End

  Describe "Given: a host that is not Windows, a command past the time limit and a --stdin-file"
    Describe "When: the time limit is reached"
      Describe "Then: [T-01-13] - the command is stopped with status 124"
        It "[Error] T-NL-RWD-29: Linux, --stdin-file, sleep 30 under --timeout 1 -> exits 124 in under 20 s"
          printf 'from-file' >"$_TMP/in.txt"
          When run run_on_host Linux --timeout 1 --stdin-file "$_TMP/in.txt" -- sleep 30
          The status should equal 124
          The output should equal ''
          The stderr should equal ''
        End
      End
    End
  End

  Describe "Given: a Windows host, a command that ends by itself and a --stdin-file"
    Describe "When: it ends within the time limit"
      Describe "Then: [T-01-14] - stdout, stderr and the exit status pass through"
        It "[Normal] T-NL-RWD-30: MINGW, --stdin-file, exit 3 -> prints out on stdout and err on stderr, exits 3"
          printf 'from-file' >"$_TMP/in.txt"
          When run run_on_host MINGW64_NT-10.0 --stdin-file "$_TMP/in.txt" -- sh -c 'echo out; echo err >&2; exit 3'
          The status should equal 3
          The output should equal 'out'
          The stderr should equal 'err'
        End
      End
    End
  End

  Describe "Given: a Windows host, a command past the time limit and a --stdin-file"
    Describe "When: the time limit is reached"
      Describe "Then: [T-01-15] - the process tree is ended while it is alive"
        It "[Error] T-NL-RWD-31: MINGW, --stdin-file, sleep 30 under --timeout 1 -> exits 124, taskkill.exe /T /F"
          printf 'from-file' >"$_TMP/in.txt"
          When run run_on_host MINGW64_NT-10.0 --timeout 1 --stdin-file "$_TMP/in.txt" -- bash -c "$_RECORD_SLEEP" _ "$_TMP"
          The status should equal 124
          The stderr should equal ''
          The result of function taskkill_log should equal 'MSYS_NO_PATHCONV=1 /T /F /PID 4242 alive'
        End
      End
    End
  End

  Describe "Given: a caller that has text on stdin and an empty --stdin-file"
    Describe "When: the command reads its stdin"
      Describe "Then: [T-01-16] - the command reaches EOF at once"
        It "[Edge] T-NL-RWD-32: cat; exit 3 -> exits 3 in under 20 s with no output"
          : >"$_TMP/empty.txt"
          Data "from-caller"
          When run run_bounded --timeout 30 --stdin-file empty.txt -- sh -c 'cat; exit 3'
          The status should equal 3
          The output should equal ''
          The stderr should equal ''
        End
      End
    End
  End
End
