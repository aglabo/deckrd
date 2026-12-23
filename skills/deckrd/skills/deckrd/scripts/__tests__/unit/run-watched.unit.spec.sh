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
# Silent child that records its pid and a background grandchild's pid in "$1"
_TREE_CMD='echo $$ > "$1/child"; sleep 60 & echo $! > "$1/grandchild"; wait'
# Report for run_kill_case: waits up to 1 s for the pid in the pid file late to die, then prints |LATE=alive or |LATE=dead
_LATE_REPORT='for _ in $(seq 50); do kill -0 "$(< "$PIDDIR/late")" 2> /dev/null || break; command sleep 0.02; done; kill -0 "$(< "$PIDDIR/late")" 2> /dev/null && printf "|LATE=alive" || printf "|LATE=dead"'

# READY scene for run_stop_case: the command is reaped (CHILD_PID is an ended pid) and a snapshot holds a live parent P with its child D
_READY_SNAP='sh -c "sleep 60 & echo \$! > \"\$1/late\"; wait" sh "$PIDDIR" > /dev/null 2>&1 &
P=$!
for _ in $(seq 100); do [[ -s $PIDDIR/late ]] && break; command sleep 0.02; done
D=$(< "$PIDDIR/late")
command sleep 0 &
CHILD_PID=$!
wait "$CHILD_PID"
CHILD_REAPED=1
SNAP_PIDS=("$P" "$D")'

# READY scene for run_stop_case: an unrelated live process holds the pid of the reaped command, the snapshot is empty
_READY_DECOY='command sleep 60 > /dev/null 2>&1 &
D=$!
echo "$D" > "$PIDDIR/decoy"
CHILD_PID=$D
CHILD_REAPED=1
SNAP_PIDS=()'

# READY scene for run_stop_case: as _READY_SNAP, and the snapshot also holds X, an unrelated orphan whose parent is not in it (a reused pid)
_READY_SNAP_STRAY="$_READY_SNAP"'
(command sleep 60 > /dev/null 2>&1 & echo $! > "$PIDDIR/decoy")
command sleep 0.2
X=$(< "$PIDDIR/decoy")
SNAP_PIDS+=("$X")'

# READY scene for run_stop_case: a live command C, and a live holder H of a FIFO that find reports only after kill_command has ended
_READY_LATE_HOLDER='command sleep 60 > /dev/null 2>&1 &
CHILD_PID=$!
command sleep 60 > /dev/null 2>&1 &
H=$!
echo "$H" > "$PIDDIR/late"
KC_DONE=0
eval "$(declare -f kill_command | sed "1s/^kill_command/real_kill_command/")"
kill_command() { real_kill_command; KC_DONE=1; }
find() { ((KC_DONE)) && printf "/proc/%s/fd/1\n" "$H"; return 0; }'

# READY scene for run_stop_case: a live command C and no find on PATH (command -v find fails)
_READY_NO_FIND='command sleep 60 > /dev/null 2>&1 &
CHILD_PID=$!
command() { [[ $1 == -v && $2 == find ]] && return 1; builtin command "$@"; }'

# READY scene for run_stop_case: a live command C, a find that only logs its calls and finds nothing, kill_command that logs its end
_READY_FIND_LOG='command sleep 60 > /dev/null 2>&1 &
CHILD_PID=$!
eval "$(declare -f kill_command | sed "1s/^kill_command/real_kill_command/")"
kill_command() { real_kill_command; printf "KC-END\n" >> "$LOG"; }
find() { printf "find\n" >> "$LOG"; }'

# READY scene for run_stopped_case: two stand-in relays, each a shell that runs a dd on its own FIFO (pid file dd<n>)
# A writer holds each FIFO for 1 s, so a dd that nothing kills ends by itself after that.
_READY_RELAYS_DD='for n in 1 2; do
  mkfifo "$PIDDIR/f$n"
  command sleep 1 > "$PIDDIR/f$n" &
  sh -c '\''dd bs=65536 count=1 < "$1" > /dev/null 2>&1 & echo $! > "$2"; wait; exec sleep 60'\'' sh "$PIDDIR/f$n" "$PIDDIR/dd$n" > /dev/null 2>&1 &
  RELAY_PIDS+=("$!")
done
for _ in $(seq 100); do [[ -s $PIDDIR/dd1 && -s $PIDDIR/dd2 ]] && break; command sleep 0.02; done'

# READY scene for run_stop_case: the command is alive; a stubbed ps lists it with the parent PS_PARENT (self means this shell)
_READY_STUB_PS='command sleep 60 > /dev/null 2>&1 &
CHILD_PID=$!
echo "$CHILD_PID" > "$PIDDIR/decoy"
ps() { printf "UID PID PPID\nu %s %s\n" "$CHILD_PID" "$([[ $PS_PARENT == self ]] && echo $$ || echo "$PS_PARENT")"; }'

# --- Internal helpers ---

# Functions

# setup_tmpbase - create the per-example temp base handed to the wrapper through TMPDIR
setup_tmpbase() { TMPBASE=$(mktemp -d); }

# cleanup_tmpbase - remove the per-example temp base
cleanup_tmpbase() { rm -rf "$TMPBASE"; }

# link_tools - link the tools the wrapper and the examples need into the directory "$1"
#
# @arg $1 string The directory that becomes PATH
# @arg $2 string (optional) A tool to leave out
link_tools() {
  local cmd path
  for cmd in bash sh sleep dd mkfifo mkdir mktemp rm cat timeout ps date sha256sum cut find; do
    [[ $cmd == "${2:-}" ]] && continue
    path=$(command -v "$cmd") && ln -s "$path" "$1/$cmd"
  done
}

# list_watch_dirs - print the wrapper directories (run-watched.*) found in TMPBASE, one per line
list_watch_dirs() { find "$TMPBASE" -mindepth 1 -maxdepth 1 -name 'run-watched.*' | sort; }

# wait_pidfiles - wait up to 5 s until both pid files of the silent command exist and are non-empty
#
# @return 0 when both are ready, 95 when they are still missing or empty
wait_pidfiles() {
  local i
  for ((i = 0; i < 50; i++)); do
    [[ -s $PIDDIR/child && -s $PIDDIR/grandchild ]] && return 0
    sleep 0.1
  done
  return 95
}

# start_wrapper - start the wrapper in the background so that a signal sent to its pid reaches it
#
# Job control (set -m) keeps INT from being ignored in the background job. Nothing is put in front of bash: the
# uutils `timeout` (Ubuntu 26.04) does not pass INT on and replaces the status after TERM. A watchdog kills it after 20 s.
#
# @arg $@ The wrapper arguments
# @set SIGNALABLE_PID The pid of the wrapper
# @set WATCHDOG_PID The pid of the watchdog, for wait_wrapper
start_wrapper() {
  set -m
  PATH=${WRAPPER_PATH:-$PATH} TMPDIR=$TMPBASE bash "$_SCRIPT" "$@" > /dev/null 2>&1 &
  SIGNALABLE_PID=$!
  (sleep 20 && kill -KILL "$SIGNALABLE_PID") > /dev/null 2>&1 &
  WATCHDOG_PID=$!
  set +m
}

# wait_wrapper - wait for the wrapper of start_wrapper and stop its watchdog
#
# @return exit status of the wrapper
wait_wrapper() {
  local status=0
  wait "$SIGNALABLE_PID" || status=$?
  kill -KILL -- "-$WATCHDOG_PID" 2> /dev/null
  wait "$WATCHDOG_PID" 2> /dev/null
  return "$status"
}

# signal_watched - run the wrapper over a silent command with a background grandchild, send it a signal, then check the cleanup
#
# Starts the wrapper with start_wrapper, waits until both pid files exist, sends the signal
# to the wrapper and waits for it. The pids come from the pid files the command wrote.
# The command is $WATCHED_CMD when set, else _TREE_CMD.
#
# @arg $1 string Signal name (TERM or INT)
# @return exit status of the wrapper; 95 if the pid files are not ready after the wait, 97 if it ran 8 s or more, 98 if a process is left, 99 if the directory is left
signal_watched() {
  local pid start guard=0
  start_wrapper --idle 30 -- sh -c "${WATCHED_CMD:-$_TREE_CMD}" sh "$PIDDIR"
  wait_pidfiles || guard=95
  kill "-$1" "$SIGNALABLE_PID"
  start=$SECONDS
  wait_wrapper
  local status=$?
  [[ $guard -eq 0 ]] || return "$guard"
  [[ $((SECONDS - start)) -lt 8 ]] || return 97
  for pid in $(cat "$PIDDIR/child" "$PIDDIR/grandchild"); do
    ! kill -0 "$pid" 2> /dev/null || return 98
  done
  [[ -z $(list_watch_dirs) ]] || return 99
  return "$status"
}

# term_during_grace - let the command exit leaving a TERM-ignoring grandchild that holds its stdout pipe, send TERM to the wrapper during the KILL grace, then check
#
# The command exits at once. The grandchild holds the pipe, so the 3 s drain runs first and then the normal-exit cleanup runs the 5 s
# TERM-then-KILL wait on the grandchild; TERM is sent 4 s after the pid files exist, which is inside that wait.
#
# @return exit status of the wrapper; 97 if it ran 9 s or more, 98 if a process is left, 99 if the directory is left
term_during_grace() {
  local pid start status
  start_wrapper --idle 30 -- sh -c 'trap "" TERM; echo $$ > "$1/child"; sleep 60 & echo $! > "$1/grandchild"' sh "$PIDDIR"
  wait_pidfiles || :
  sleep 4
  start=$SECONDS
  kill -TERM "$SIGNALABLE_PID"
  wait_wrapper
  status=$?
  [[ $((SECONDS - start)) -lt 9 ]] || return 97
  for pid in $(cat "$PIDDIR/child" "$PIDDIR/grandchild"); do
    ! kill -0 "$pid" 2> /dev/null || return 98
  done
  [[ -z $(list_watch_dirs) ]] || return 99
  return "$status"
}

# count_expansions - count the script lines that expand the array "$1" bare and in the bash 4.3-safe guarded form
#
# @arg $1 string The array name
# @stdout "<lines with a bare expansion>:<lines with the guarded expansion>"
count_expansions() {
  local bare guarded
  bare=$(grep -cE "(^|[^+])\"\\\$\{$1\[@\]\}\"" "$_SCRIPT")
  guarded=$(grep -cF "\${$1[@]+\"\${$1[@]}\"}" "$_SCRIPT")
  printf '%s:%s' "$bare" "$guarded"
}

# run_then_count - run the wrapper over the given command, then print "<exit status>:<number of run-watched directories left>"
#
# @arg $@ string The command and its arguments
# @stdout The status and the directory count
run_then_count() {
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- "$@" > /dev/null 2>&1
  local status=$?
  printf '%s:%s' "$status" "$(list_watch_dirs | wc -l)"
}

# run_start_failure - run the wrapper with --idle 60 over a command that cannot start (or ends at once), then print a report
#
# @arg $@ string The command and its arguments (after `--`)
# @stdout "RC=<status>|FAST=<yes if under 5 s>|OUT=<stdout bytes>|DIRS=<run-watched directories left>" on the first line, then the wrapper's stderr
run_start_failure() {
  local start=$SECONDS rc out fast=no
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 60 -- "$@" 2> "$TMPBASE/report.err")
  rc=$?
  ((SECONDS - start < 5)) && fast=yes
  printf 'RC=%s|FAST=%s|OUT=%s|DIRS=%s\n' "$rc" "$fast" "${#out}" "$(list_watch_dirs | wc -l)"
  cat "$TMPBASE/report.err"
}

# make_noexec_file - write a script with a shebang to the path "$1" and give it mode 644 (no execute right)
#
# @arg $1 string The path of the file
make_noexec_file() {
  printf '#!/bin/sh\nexit 0\n' > "$1"
  chmod 644 "$1"
}

# mode_bit_ignored - succeed when a file made by make_noexec_file is still executable here (the condition of `Skip if` for the not-executable example)
#
# Git Bash on NTFS reports a script with a shebang as executable whatever its mode, so the example would not test anything there.
mode_bit_ignored() {
  local f rc
  f=$(mktemp) || return 0
  make_noexec_file "$f"
  [[ -x $f ]]
  rc=$?
  rm -f "$f"
  return "$rc"
}

# noexec_mode_ignored - succeed when the path name "$1" is noexec and the mode bit is ignored here (the condition of `Skip if` for the row of the error-path table)
#
# Only the noexec row needs the mode bit; every other path name makes the condition fail, so its row runs.
#
# @arg $1 string The path name of the row (badopt, nocmd, notfound, noexec, idle, int or term)
noexec_mode_ignored() {
  [[ $1 == noexec ]] && mode_bit_ignored
}

# run_noexec_failure - run_start_failure over a file without the execute right made under TMPBASE
run_noexec_failure() {
  make_noexec_file "$TMPBASE/noexec.sh"
  run_start_failure "$TMPBASE/noexec.sh"
}

# run_report_case - run the wrapper with the given arguments over `sleep 30` (it is killed as idle), then print a report
#
# @arg $@ string The wrapper options (before `--`)
# @stdout "RC=<status>|ELAPSED=<s>|OUT=<stdout bytes>" on the first line, then the wrapper's stderr
run_report_case() {
  local start=$SECONDS rc out
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" "$@" -- sleep 30 2> "$TMPBASE/report.err")
  rc=$?
  printf 'RC=%s|ELAPSED=%s|OUT=%s\n' "$rc" "$((SECONDS - start))" "${#out}"
  cat "$TMPBASE/report.err"
}

# run_report_printing - as run_report_case, over a command that prints hi after about 2 s and then stays silent
#
# @arg $@ string The wrapper options (before `--`)
# @stdout "RC=<status>|ELAPSED=<s>|OUT=<stdout bytes>" on the first line, then the wrapper's stderr
run_report_printing() {
  local start=$SECONDS rc out
  out=$(TMPDIR=$TMPBASE timeout -s KILL 30 bash "$_SCRIPT" "$@" -- sh -c 'sleep 2; echo hi; sleep 30' 2> "$TMPBASE/report.err")
  rc=$?
  printf 'RC=%s|ELAPSED=%s|OUT=%s\n' "$rc" "$((SECONDS - start))" "${#out}"
  cat "$TMPBASE/report.err"
}

# first_line_of - print the number of the first line of "$2" that matches the extended regex "$1"; 0 when none matches
#
# @arg $1 string The regex
# @arg $2 string The text
# @stdout The line number
first_line_of() {
  local n
  n=$(printf '%s\n' "$2" | grep -nE -m1 -- "$1" | cut -d: -f1)
  printf '%s' "${n:-0}"
}

# The matchers below are used with `should satisfy`: the subject is the report of run_report_case, in the variable named like the matcher

# has_status_line - succeed when the report holds a status line of the documented format for the label build
has_status_line() {
  [[ $(first_line_of '^\[watch\] build: running [0-9]+s, last output [0-9]+s ago$' "${has_status_line:-}") -gt 0 ]]
}

# status_before_kill - succeed when the report has a running line and the first one comes before the killed line
status_before_kill() {
  local run killed
  run=$(first_line_of '^\[watch\] sleep: running ' "${status_before_kill:-}")
  killed=$(first_line_of '^\[watch\] sleep: no output for 3s, killed$' "${status_before_kill:-}")
  [[ $run -gt 0 && $killed -gt $run ]]
}

# stdout_is_empty - succeed when the report says the wrapper wrote nothing on stdout, and it did print status lines
stdout_is_empty() {
  [[ ${stdout_is_empty:-} == *'|OUT=0'$'\n'* && ${stdout_is_empty:-} == *'] sleep: running '* ]]
}

# killed_without_status - succeed when the report says exit 124, the kill line is there, and no running line was printed
killed_without_status() {
  [[ ${killed_without_status:-} == RC=124\|* && ${killed_without_status:-} == *'] sleep: no output for 3s, killed'* && ${killed_without_status:-} != *': running '* ]]
}

# elapsed_between - succeed when the report says exit 124 after at least "$1" s and less than "$2" s (real time, measured with SECONDS)
#
# Used as `should satisfy elapsed_between <lo> <hi>`; the subject is the report of run_report_case, in the variable elapsed_between.
#
# @arg $1 int The lowest accepted ELAPSED
# @arg $2 int The first ELAPSED that is too long
elapsed_between() {
  local head=${elapsed_between:-} elapsed
  head=${head%%$'\n'*}
  elapsed=${head#*ELAPSED=}
  elapsed=${elapsed%%|*}
  [[ $head == RC=124\|* && $elapsed -ge $1 && $elapsed -lt $2 ]]
}

# shared_report - print the report "$1" unchanged, so several examples can check one run (a report kept by BeforeAll)
#
# @arg $1 string The report
shared_report() { printf '%s' "$1"; }

# run_idle_kill_once - run run_report_case --idle 3 --interval 1 once, in its own temp base; the report is kept in IDLE_KILL_REPORT
run_idle_kill_once() {
  unset_watch_idle
  setup_tmpbase
  IDLE_KILL_REPORT=$(run_report_case --idle 3 --interval 1)
  cleanup_tmpbase
}

# run_silent_once - run run_report_case --idle 2 once, in its own temp base; the report is kept in SILENT_REPORT
run_silent_once() {
  unset_watch_idle
  setup_tmpbase
  SILENT_REPORT=$(run_report_case --idle 2)
  cleanup_tmpbase
}

# run_not_found_once - run run_start_failure over a command name that exists nowhere once, in its own temp base; the report is kept in NOT_FOUND_REPORT
run_not_found_once() {
  setup_tmpbase
  NOT_FOUND_REPORT=$(run_start_failure deckrd-no-such-cmd-92)
  cleanup_tmpbase
}

# run_printing_once - run run_report_printing --idle 3 --interval 1 once, in its own temp base; the report is kept in PRINTING_REPORT
run_printing_once() {
  unset_watch_idle
  setup_tmpbase
  PRINTING_REPORT=$(run_report_printing --idle 3 --interval 1)
  cleanup_tmpbase
}

# unset_watch_idle - drop DECKRD_WATCH_IDLE inherited from the environment, so only the examples that set it are affected
unset_watch_idle() { unset DECKRD_WATCH_IDLE; }

# run_report_with_env - run_report_case with DECKRD_WATCH_IDLE set to "$1" for the wrapper
#
# @arg $1 string The value of DECKRD_WATCH_IDLE
# @arg $@ string The wrapper options (before `--`), after $1
run_report_with_env() {
  export DECKRD_WATCH_IDLE=$1
  shift
  run_report_case "$@"
}

# run_default_idle - print IDLE_SEC after parse_args ran over the script copy (no main call) with no option
#
# @stdout The value of IDLE_SEC
run_default_idle() {
  env COPYDIR="$COPYDIR" bash -c 'source "$COPYDIR/run-watched.sh"; parse_args -- true; printf "%s" "$IDLE_SEC"'
}

# fresh_age_after_output - succeed when a status line from 2 s or later into the run says the last output was 0 s or 1 s ago
#
# Before the output the age equals the running time, so such a line can only come after the output.
fresh_age_after_output() {
  [[ $(first_line_of '^\[watch\] sh: running ([2-9]|[1-9][0-9]+)s, last output [01]s ago$' "${fresh_age_after_output:-}") -gt 0 ]]
}

# setup_stub_copy - copy the script and its libs to COPYDIR; its generate_hash prints aaaaaaaa first, then bbbbbbbb
#
# The call number STUB_TERM_ON (when set) sends TERM to the wrapper before the name is printed. STUB_SEQ counts the calls.
setup_stub_copy() {
  COPYDIR=$(mktemp -d)
  mkdir "$COPYDIR/libs"
  cp "$_SCRIPT" "$COPYDIR/run-watched.sh"
  cp "${_SCRIPT%/*}/libs/naming.lib.sh" "$COPYDIR/libs/naming.lib.sh"
  cat >> "$COPYDIR/libs/naming.lib.sh" << 'STUB'
generate_hash() {
  local n=0
  [[ -f $STUB_SEQ ]] && n=$(cat "$STUB_SEQ")
  printf '%s' $((n + 1)) > "$STUB_SEQ"
  ((n + 1 == ${STUB_TERM_ON:-0})) && kill -TERM $$
  ((n == 0)) && printf 'aaaaaaaa' || printf 'bbbbbbbb'
}
STUB
  STUB_SEQ="$COPYDIR/seq"
  export STUB_SEQ
}

# cleanup_stub_copy - remove COPYDIR
cleanup_stub_copy() { rm -rf "$COPYDIR"; }

# seed_taken_name - create the directory run-watched.aaaaaaaa holding a keep marker, as if another wrapper owned it
seed_taken_name() {
  mkdir "$TMPBASE/run-watched.aaaaaaaa"
  : > "$TMPBASE/run-watched.aaaaaaaa/keep"
}

# run_collision - run the stubbed copy while run-watched.aaaaaaaa already exists
#
# @stdout "<names seen by the command>|<exit status>|<names left>|<marker file state>"
run_collision() {
  seed_taken_name
  local seen status
  seen=$(TMPDIR=$TMPBASE bash "$COPYDIR/run-watched.sh" --idle 5 -- sh -c 'ls "$TMPDIR" | tr "\n" " "')
  status=$?
  printf '%s|%s|%s|%s' "$seen" "$status" "$(list_watch_dirs | tr '\n' ' ' | sed "s#${TMPBASE}/##g")" "$([[ -f $TMPBASE/run-watched.aaaaaaaa/keep ]] && echo keep || echo lost)"
}

# run_term_while_taken - run the stubbed copy; its second generate_hash call sends TERM to the wrapper, after the first name was found taken
#
# @stdout "<exit status>|<marker file state>|<number of generate_hash calls>"
run_term_while_taken() {
  seed_taken_name
  STUB_TERM_ON=2 TMPDIR=$TMPBASE timeout -s KILL 20 bash "$COPYDIR/run-watched.sh" --idle 5 -- echo hi > /dev/null 2>&1
  local status=$?
  printf '%s|%s|%s' "$status" "$([[ -f $TMPBASE/run-watched.aaaaaaaa/keep ]] && echo keep || echo lost)" "$(< "$STUB_SEQ")"
}

# run_short_and_long - run a 1 s and a 4 s wrapper at once; print the directory count after the short one ends, then after the long one
#
# @stdout "<count after short>:<count after long>"
run_short_and_long() {
  local short long after_short
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 10 -- sleep 1 > /dev/null 2>&1 &
  short=$!
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 10 -- sleep 4 > /dev/null 2>&1 &
  long=$!
  wait "$short"
  after_short=$(list_watch_dirs | wc -l)
  wait "$long"
  printf '%s:%s' "$after_short" "$(list_watch_dirs | wc -l)"
}

# setup_pids - create the directory the silent command writes its pid files to
setup_pids() { PIDDIR=$(mktemp -d); }

# run_from_dir - run the wrapper by the given path with the given directory as cwd (set in a subshell, so this process keeps its own); stdout and exit status pass through
#
# @arg $1 string The directory to run from
# @arg $2 string The script path as typed there
# @stdout The command's stdout
run_from_dir() {
  (cd -- "$1" && TMPDIR=$TMPBASE timeout -s KILL 20 bash "$2" --idle 2 -- echo hi 2> /dev/null)
}

# cwd_after_run_from_dir - run run_from_dir, then report whether the working directory of this process is unchanged
#
# @stdout same or changed
cwd_after_run_from_dir() {
  local before=$PWD
  run_from_dir "${_SCRIPT%/*}" run-watched.sh > /dev/null
  [[ $PWD == "$before" ]] && printf 'same' || printf 'changed'
}

# run_without_libs - run a copy of the script that has no libs/ beside it
#
# @stdout "<exit status>|<stderr>|<number of run-watched directories left>"
run_without_libs() {
  local copy err status
  copy=$(mktemp -d)
  cp "$_SCRIPT" "$copy/run-watched.sh"
  err=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$copy/run-watched.sh" --idle 2 -- echo hi 2>&1 > /dev/null)
  status=$?
  printf '%s|%s|%s' "$status" "${err//"$copy"/<copy>}" "$(list_watch_dirs | wc -l)"
  rm -rf "$copy"
}

# run_with_mkdir_stub - run the wrapper with a mkdir stub first on PATH that mimics Git Bash
#
# With -m the stub creates the directory, prints "cannot change permissions" and exits 1; a plain call works.
# Every call is logged.
#
# @stdout "<command stdout>|<exit status>|<calls with -m>|<calls in all>|<directories left>"
run_with_mkdir_stub() {
  local stubdir real out status
  stubdir=$(mktemp -d)
  real=$(command -v mkdir)
  cat > "$stubdir/mkdir" << STUB
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$stubdir/log"
if [[ "\$1" == -m ]]; then
  "$real" -- "\${@: -1}"
  echo "mkdir: cannot change permissions of '\${@: -1}'" >&2
  exit 1
fi
exec "$real" "\$@"
STUB
  chmod +x "$stubdir/mkdir"
  out=$(PATH=$stubdir:$PATH TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- echo hi 2> /dev/null)
  status=$?
  printf '%s|%s|%s|%s|%s' "$out" "$status" "$(grep -c -e '^-m' "$stubdir/log")" "$(wc -l < "$stubdir/log")" "$(list_watch_dirs | wc -l)"
  rm -rf "$stubdir"
}

# run_and_list - run the wrapper over "$1", the command lists its own wrapper directory just before it ends
#
# @arg $1 string The shell command to run (the listing is appended to it)
# @stdout "<stdout>|<stderr>|<exit status>|<names in the directory, space separated>"
run_and_list() {
  local out status
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 5 -- sh -c "$1"'; ls "$TMPDIR"/run-watched.*/ > "$TMPDIR/listing"' 2> "$TMPBASE/stderr")
  status=$?
  printf '%s|%s|%s|%s' "$out" "$(< "$TMPBASE/stderr")" "$status" "$(tr '\n' ' ' < "$TMPBASE/listing")"
}

# run_silent_killed - run a silent command under --idle 2 and report how the wrapper ended
#
# @stdout "<exit status>|<stderr>|<number of run-watched directories left>"
run_silent_killed() {
  local err status
  err=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- sleep 30 2>&1 > /dev/null)
  status=$?
  printf '%s|%s|%s' "$status" "$err" "$(list_watch_dirs | wc -l)"
}

# run_pair - start two wrappers at once (--idle "$1") over the shell commands "$2" and "$3", then collect both results
#
# One second after the start the number of run-watched directories is counted.
#
# @arg $1 int The --idle value of both wrappers
# @arg $2 string Shell command of wrapper A
# @arg $3 string Shell command of wrapper B
# @stdout "<A stdout>|<A stderr>|<A status>|<B stdout>|<B stderr>|<B status>|<directories at 1 s>", newlines turned into spaces
run_pair() {
  local pa pb sa sb dirs
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle "$1" -- sh -c "$2" > "$TMPBASE/a.out" 2> "$TMPBASE/a.err" &
  pa=$!
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle "$1" -- sh -c "$3" > "$TMPBASE/b.out" 2> "$TMPBASE/b.err" &
  pb=$!
  sleep 1
  dirs=$(list_watch_dirs | wc -l)
  wait "$pa"
  sa=$?
  wait "$pb"
  sb=$?
  printf '%s|%s|%s|%s|%s|%s|%s' "$(tr '\n' ' ' < "$TMPBASE/a.out")" "$(tr '\n' ' ' < "$TMPBASE/a.err")" "$sa" \
    "$(tr '\n' ' ' < "$TMPBASE/b.out")" "$(tr '\n' ' ' < "$TMPBASE/b.err")" "$sb" "$dirs"
}

# run_big_stream - pass random bytes through the wrapper on one stream and compare them with the source
#
# The source file and the capture file live in TMPBASE.
#
# @arg $1 string Stream the command writes to (out or err)
# @arg $2 int Number of bytes
# @stdout "<same or differ>|<bytes captured>"
run_big_stream() {
  local src=$TMPBASE/src got=$TMPBASE/got
  head -c "$2" /dev/urandom > "$src"
  if [[ $1 == out ]]; then
    TMPDIR=$TMPBASE timeout -s KILL 100 bash "$_SCRIPT" --idle 20 -- cat "$src" > "$got" 2> /dev/null
  else
    TMPDIR=$TMPBASE timeout -s KILL 100 bash "$_SCRIPT" --idle 20 -- sh -c 'cat "$1" >&2' sh "$src" 2> "$got" > /dev/null
  fi
  [[ $(cksum < "$src") == "$(cksum < "$got")" ]] && printf 'same|' || printf 'differ|'
  wc -c < "$got" | tr -d ' '
}

# count_big_files - print how many files of the wrapper directories in TMPBASE are larger than 4096 bytes
count_big_files() { find "$TMPBASE" -mindepth 2 -maxdepth 2 -path "$TMPBASE/run-watched.*" -type f -size +4096c | wc -l; }

# count_files - print how many files the wrapper directories in TMPBASE hold
count_files() { find "$TMPBASE" -mindepth 2 -maxdepth 2 -path "$TMPBASE/run-watched.*" -type f | wc -l; }

# run_big_sampled - run 20 MB on stdout and 5 MB on stderr at once, sampling the wrapper directory while it runs
#
# The command also counts the oversize files itself just before it exits (the directory is removed afterwards).
#
# @stdout "<sampled or unsampled>|<oversize files seen while it ran>|<oversize files counted by the command at its end>"
run_big_sampled() {
  local pid sampled=0 over=0 n
  head -c 20971520 /dev/urandom > "$TMPBASE/src20"
  head -c 5242880 /dev/urandom > "$TMPBASE/src5"
  TMPDIR=$TMPBASE timeout -s KILL 100 bash "$_SCRIPT" --idle 20 -- sh -c 'cat "$1" & cat "$2" >&2 & wait; find "$TMPDIR"/run-watched.* -type f -size +4096c | wc -l > "$TMPDIR/final_over"' sh "$TMPBASE/src20" "$TMPBASE/src5" > /dev/null 2>&1 &
  pid=$!
  while kill -0 "$pid" 2> /dev/null; do
    n=$(count_files)
    ((n > 0)) && ((sampled++))
    over=$((over + $(count_big_files)))
  done
  wait "$pid"
  ((sampled >= 3)) && printf 'sampled|%s|%s' "$over" "$(< "$TMPBASE/final_over")" || printf 'unsampled|%s|%s' "$over" "$(< "$TMPBASE/final_over")"
}

# run_with_chmod_stub - run the wrapper with a chmod stub first on PATH that always fails (as where chmod is a no-op)
#
# The wrapper runs in a subshell with an explicit umask 022, so a caller umask of 077 cannot make the modes look right.
#
# @arg $1 string Shell command the wrapper runs; it can inspect its own wrapper directory
# @stdout The command's stdout, newlines turned into spaces
run_with_chmod_stub() {
  local stubdir out
  stubdir=$(mktemp -d)
  printf '#!/usr/bin/env bash\nexit 1\n' > "$stubdir/chmod"
  chmod +x "$stubdir/chmod"
  out=$(
    umask 022
    PATH=$stubdir:$PATH TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 5 -- sh -c "$1" 2> /dev/null
  )
  printf '%s' "$out" | tr '\n' ' '
  rm -rf "$stubdir"
}

# count_umask_mkdir - count the subshells of the script that run umask 077 and then mkdir -- "$cand"
#
# grep -o prints one line per match, so the count is the number of matches, not the number of lines holding one.
# The script is read with its newlines turned into spaces, so the layout (one line or several) does not matter.
#
# @stdout The count
count_umask_mkdir() { tr '\n' ' ' < "$_SCRIPT" | grep -oE '\( *umask 077;? *mkdir -- "\$cand" *\)' | wc -l | tr -d ' '; }

# setup_script_copy - copy the script without its final main call, the libs and a watch harness to COPYDIR
#
# The harness sources the copy, so a test can run single functions of the script with stubbed collaborators.
setup_script_copy() {
  COPYDIR=$(mktemp -d)
  mkdir "$COPYDIR/libs"
  sed '$d' "$_SCRIPT" > "$COPYDIR/run-watched.sh"
  cp "${_SCRIPT%/*}/libs/naming.lib.sh" "$COPYDIR/libs/naming.lib.sh"
  cat > "$COPYDIR/harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.05
IDLE_SEC=1
CMD=(stub)
KILLS=0
N=0
kill_command() { KILLS=$((KILLS + 1)); kill "$CHILD_PID" 2> /dev/null; }
eval "read_marks() { N=\$((N + 1)); $MARKS_BODY; }"
eval "$CHILD_CMD" &
CHILD_PID=$!
watch_command 2> /dev/null
printf 'KILLS=%s|STATUS=%s' "$KILLS" "$STATUS"
[[ -z ${SHOW_REAPED:-} ]] || printf '|REAPED=%s' "$CHILD_REAPED"
HARNESS
  cat > "$COPYDIR/kill-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.01
KILL_GRACE_SEC=1
LOG=$COPYDIR/kill.log
SLEEPS=0
kill() { printf '%s\n' "$*" >> "$LOG"; [[ $1 == -TERM ]] && eval "${ON_TERM:-:}"; builtin kill "$@" 2> /dev/null; }
sleep() { SLEEPS=$((SLEEPS + 1)); eval "${SLEEP_BODY:-command sleep 0.01}"; }
eval "$CHILD_CMD" &
CHILD_PID=$!
eval "${READY:-:}"
kill_command
printf 'KILL_SENT=%s' "$(grep -c -e '-KILL' "$LOG")"
eval "${REPORT:-:}"
HARNESS
  cat > "$COPYDIR/relay-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.01
RELAY_DRAIN_TICKS=1
CT=0
collect_tree() { CT=$((CT + 1)); TARGET_PIDS=("$@"); eval "$CT_BODY"; }
sleep 60 > /dev/null 2>&1 &
RELAY_PIDS=("$!")
sleep 60 > /dev/null 2>&1 &
LATE=$!
stop_relays
for _ in $(seq 50); do any_alive "$LATE" "${RELAY_PIDS[@]}" || break; command sleep 0.02; done
any_alive "${RELAY_PIDS[@]}" && relay=alive || relay=dead
any_alive "$LATE" && late=alive || late=dead
printf 'PASSES=%s|RELAY=%s|LATE=%s' "$CT" "$relay" "$late"
builtin kill -KILL "$LATE" "${RELAY_PIDS[@]}" 2> /dev/null
exit 0
HARNESS
  cat > "$COPYDIR/stop-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.01
KILL_GRACE_SEC=1
LOG=$COPYDIR/stop.log
: > "$LOG"
kill() { printf 'kill %s\n' "$*" >> "$LOG"; builtin kill "$@" 2> /dev/null; }
sleep() { command sleep 0.01; }
state_of() { for _ in $(seq 50); do builtin kill -0 "$1" 2> /dev/null || break; command sleep 0.02; done; builtin kill -0 "$1" 2> /dev/null && printf alive || printf dead; }
eval "$(declare -f collect_tree | sed '1s/^collect_tree/real_collect_tree/')"
collect_tree() { printf 'collect %s\n' "$*" >> "$LOG"; real_collect_tree "$@"; }
eval "${READY:-:}"
stop_command 2> "$COPYDIR/stop.err"
printf 'RC=%s|WALKS=%s|SIGNALS=%s' "$?" "$(grep '^collect' "$LOG" | grep -cw -- "$CHILD_PID")" "$(grep -cE '^kill -(TERM|KILL)' "$LOG")"
eval "${REPORT:-:}"
HARNESS
  cat > "$COPYDIR/order-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.01
RELAY_DRAIN_TICKS=1
LOG=$COPYDIR/order.log
: > "$LOG"
kill() { printf '%s\n' "$*" >> "$LOG"; builtin kill "$@" 2> /dev/null; }
collect_tree() { printf 'collect\n' >> "$LOG"; TARGET_PIDS=("$@"); }
eval "${READY:-:}"
stop_relays
printf 'ORDER=%s' "$(grep -E '^(-STOP|-KILL|collect)' "$LOG" | sed -E 's/ .*//' | tr '\n' ' ')"
eval "${REPORT:-:}"
HARNESS
  cat > "$COPYDIR/stopped-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.01
RELAY_DRAIN_TICKS=1
LOG=$COPYDIR/stopped.log
: > "$LOG"
STOPPED=0
kill() {
  printf '%s\n' "$*" >> "$LOG"
  [[ $1 == -STOP ]] && STOPPED=1
  [[ $1 == -KILL ]] && ((${FAIL_KILL:-0})) && return 1
  builtin kill "$@" 2> /dev/null
}
ps() { ((STOPPED && ${PS_EMPTY:-0})) && return 0; command ps "$@"; }
st() {
  local i s
  for ((i = 0; i < ${2:-50}; i++)); do
    builtin kill -0 "$1" 2> /dev/null || { printf dead; return 0; }
    command sleep 0.02
  done
  s=$(command ps -o stat= -p "$1" 2> /dev/null)
  [[ ${s:0:1} == T ]] && printf stopped || printf running
}
eval "${READY:-:}"
stop_relays
eval "${REPORT:-:}"
builtin kill -KILL "${RELAY_PIDS[@]}" 2> /dev/null
exit 0
HARNESS
  cat > "$COPYDIR/drain-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.05
IDLE_SEC=$IDLE
POST_EXIT_DRAIN_SEC=$DRAIN
N=0
eval "read_marks() { N=\$((N + 1)); $MARKS_BODY; }"
command sleep 60 > /dev/null 2>&1 &
RELAY_PIDS=("$!")
start=$SECONDS
drain_relays
printf 'ELAPSED=%s' "$((SECONDS - start))"
builtin kill -KILL "${RELAY_PIDS[@]}" 2> /dev/null
exit 0
HARNESS
  cat > "$COPYDIR/keep-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
ps() { printf 'UID PID PPID\nu 4242 %s\n' "$$"; }
TARGET_PIDS=(4242)
keep_tied
printf 'NOARG=%s' "${#TARGET_PIDS[@]}"
TARGET_PIDS=(4242)
keep_tied "$$"
printf '|ROOT=%s' "${#TARGET_PIDS[@]}"
HARNESS
  cat > "$COPYDIR/race-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
TICK_SEC=0.01
RELAY_DRAIN_TICKS=1
kill() { [[ $1 == -STOP ]] && eval "${ON_STOP:-:}"; builtin kill "$@" 2> /dev/null; }
eval "${READY:-:}"
stop_relays
eval "${REPORT:-:}"
HARNESS
  cat > "$COPYDIR/tick-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
sh -c 'sleep 60 & echo $! > "$1/late"; wait' sh "$PIDDIR" > /dev/null 2>&1 &
CHILD_PID=$!
for _ in $(seq 100); do [[ -s $PIDDIR/late ]] && break; command sleep 0.02; done
D=$(< "$PIDDIR/late")
SNAP_TICK=0
snapshot_tick
[[ ${SNAP_PIDS[*]} == "$D" ]] && printf 'FIRST=descendant-only' || printf 'FIRST=other:%s' "${SNAP_PIDS[*]}"
FIRST_PIDS=("${SNAP_PIDS[@]}")
walk_command() { TARGET_PIDS=(); }
SNAP_TICK=0
snapshot_tick
[[ ${SNAP_PIDS[*]} == "${FIRST_PIDS[*]}" ]] && printf '|SECOND=unchanged' || printf '|SECOND=changed:%s' "${SNAP_PIDS[*]-}"
builtin kill -KILL "$CHILD_PID" "$D" 2> /dev/null
exit 0
HARNESS
  cat > "$COPYDIR/throttle-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
WALKS=0
walk_command() { WALKS=$((WALKS + 1)); TARGET_PIDS=(); }
TICKS_PER_SEC=5
SNAP_TICK=0
for _ in 1 2 3 4 5 6; do snapshot_tick; done
printf 'WALKS=%s' "$WALKS"
HARNESS
  cat > "$COPYDIR/walk-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
READS=0
read_ps() {
  READS=$((READS + 1))
  if ((READS == 1)); then
    PS_PIDS=(4242 99991)
    PS_PPIDS=("$$" 4242)
  else
    PS_PIDS=(4242)
    PS_PPIDS=("$$")
  fi
}
CHILD_PID=4242
walk_command
printf 'READS=%s|TARGET=%s' "$READS" "${TARGET_PIDS[*]-}"
HARNESS
  cat > "$COPYDIR/reuse-harness.sh" << 'HARNESS'
source "$COPYDIR/run-watched.sh"
READS=0
FRESH_PIDS=()
FRESH_PPIDS=()
KILLLOG=$COPYDIR/kill.log
: > "$KILLLOG"
read_ps() { READS=$((READS + 1)); PS_PIDS=("${FRESH_PIDS[@]+"${FRESH_PIDS[@]}"}"); PS_PPIDS=("${FRESH_PPIDS[@]+"${FRESH_PPIDS[@]}"}"); }
kill() { printf '%s\n' "$*" >> "$KILLLOG"; return 1; }
find() { return 0; }
sleep() { :; }
killed_pids() { grep -o '[0-9]\{4,\}' "$KILLLOG" | sort -u | paste -sd' '; }
case $MODE in
  kr)
    FRESH_PIDS=(4242 99991) FRESH_PPIDS=(1 4242)
    PS_PIDS=(4242 77777) PS_PPIDS=(1 4242)
    kill_relay_tree 4242
    printf 'KILLED=%s' "$(killed_pids)"
    ;;
  aph)
    find() { echo /proc/99991/fd/3; }
    RELAY_PIDS=(4242)
    TARGET_PIDS=()
    FRESH_PIDS=(4242 99991) FRESH_PPIDS=(1 1)
    PS_PIDS=(4242 99991) PS_PPIDS=(1 4242)
    add_pipe_holders
    printf 'TARGET=%s' "${TARGET_PIDS[*]-}"
    ;;
  init)
    INIT=${PS_REUSE-UNSET}
    collect_tree 4242
    printf 'PS_REUSE=[%s]|READS=%s' "$INIT" "$READS"
    ;;
esac
HARNESS
}

# run_watch_case - run watch_command of the script copy over a background command with a stubbed read_marks
#
# kill_command is a stub that counts its calls and stops the command; read_marks is the given body, N counts its calls.
#
# @arg $1 string Body of read_marks (it sets OUTPUT_MARK)
# @arg $2 string The command to watch
# @stdout "KILLS=<kill_command calls>|STATUS=<STATUS>", then "|REAPED=<CHILD_REAPED>" when SHOW_REAPED is set
run_watch_case() { env MARKS_BODY="$1" CHILD_CMD="$2" COPYDIR="$COPYDIR" bash "$COPYDIR/harness.sh"; }

# run_drain_case - run drain_relays of the script copy over one live relay stand-in (sleep 60) with a stubbed read_marks, in real time
#
# @arg $1 string Body of read_marks (it sets OUTPUT_MARK; N counts its calls)
# @arg $2 string IDLE_SEC
# @arg $3 string POST_EXIT_DRAIN_SEC
# @stdout "ELAPSED=<whole seconds drain_relays took, measured with SECONDS>"
run_drain_case() { env MARKS_BODY="$1" IDLE="$2" DRAIN="$3" COPYDIR="$COPYDIR" bash "$COPYDIR/drain-harness.sh"; }

# drain_elapsed_between - succeed when the drain report "ELAPSED=<s>" has a value from "$2" to "$3" seconds
#
# @arg $1 string The report
# @arg $2 string The lowest accepted value
# @arg $3 string The highest accepted value
drain_elapsed_between() {
  local elapsed=${1#ELAPSED=}
  [[ $1 == ELAPSED=[0-9]* && $elapsed -ge $2 && $elapsed -le $3 ]]
}

# drain_quiet_ok - succeed when the drain of a quiet relay with IDLE_SEC=1 took 1 s to 3 s of real time
drain_quiet_ok() { drain_elapsed_between "${drain_quiet_ok:-}" 1 3; }

# drain_cap_ok - succeed when the drain of a relay that keeps delivering with POST_EXIT_DRAIN_SEC=3 took 3 s to 5 s of real time
drain_cap_ok() { drain_elapsed_between "${drain_cap_ok:-}" 3 5; }

# run_kill_case - run kill_command of the script copy over a background command; every kill call is logged
#
# sleep is a stub that counts its calls (SLEEPS) and runs the given body; the grace loop calls it once per tick.
# Optional hooks: ON_TERM runs just before the TERM is sent, REPORT runs after kill_command and prints more.
#
# @arg $1 string Body of the sleep stub (empty: a short real sleep)
# @arg $2 string The command to stop
# @stdout "KILL_SENT=<number of kill calls with -KILL>" followed by the output of REPORT
run_kill_case() { env SLEEP_BODY="$1" CHILD_CMD="$2" COPYDIR="$COPYDIR" PIDDIR="${PIDDIR:-}" bash "$COPYDIR/kill-harness.sh" 2> /dev/null; }

# run_relay_case - run stop_relays of the script copy with a stubbed collect_tree, one stand-in relay and one stand-in dd (LATE)
#
# collect_tree counts its calls (CT), sets TARGET_PIDS to its arguments and then runs the given body.
#
# @arg $1 string Body of the collect_tree stub (it may add LATE to TARGET_PIDS)
# @stdout "PASSES=<collect_tree calls>|RELAY=<alive or dead>|LATE=<alive or dead>"
run_relay_case() { env CT_BODY="$1" COPYDIR="$COPYDIR" bash "$COPYDIR/relay-harness.sh" 2> /dev/null; }

# run_stop_case - run stop_command of the script copy after the command was reaped; collect_tree and kill calls are logged
#
# READY runs first and sets the scene (CHILD_PID, CHILD_REAPED, SNAP_PIDS, stand-in processes); REPORT adds to the output
# and may call state_of <pid>, which waits up to 1 s for the process to die and prints dead or alive.
#
# @arg $1 string Body of READY
# @arg $2 string (optional) Body of REPORT
# @stdout "RC=<return status>|WALKS=<collect_tree calls that named CHILD_PID>|SIGNALS=<TERM and KILL calls>" followed by the output of REPORT (stderr of stop_command goes to $COPYDIR/stop.err for REPORT to read)
run_stop_case() { env READY="$1" REPORT="${2:-}" COPYDIR="$COPYDIR" PIDDIR="$PIDDIR" bash "$COPYDIR/stop-harness.sh" 2> /dev/null; }

# run_order_case - run stop_relays of the script copy with a stubbed collect_tree; the STOP, collect and KILL calls are logged in order
#
# READY runs first and sets RELAY_PIDS (stand-in relays); REPORT adds to the output.
#
# @arg $1 string Body of READY
# @arg $2 string (optional) Body of REPORT
# @stdout "ORDER=<-STOP, collect and -KILL events in the order they happened, space separated>" followed by the output of REPORT
run_order_case() { env READY="$1" REPORT="${2:-}" COPYDIR="$COPYDIR" PIDDIR="$PIDDIR" bash "$COPYDIR/order-harness.sh" 2> /dev/null; }

# run_race_case - run stop_relays of the script copy with the real collect_tree and kill, over a stand-in relay that forks a child on USR1
#
# The stand-in relay is a shell that runs `sleep 60 &` (the stand-in dd, pid in the pid file late) when it gets USR1.
# ON_STOP runs just before the first kill -STOP, so the child is forked right before the stop.
#
# @stdout "RELAY=<alive or dead>|DD=<alive, dead or no-pid>"
run_race_case() {
  env READY='sh -c '\''trap "sleep 60 > /dev/null 2>&1 & echo \$! > \"\$1/late\"" USR1; while :; do sleep 0.05; done'\'' sh "$PIDDIR" > /dev/null 2>&1 &
RELAY_PIDS=("$!")
command sleep 0.2' \
    ON_STOP='builtin kill -USR1 "${RELAY_PIDS[0]}"; for _ in $(seq 100); do [[ -s $PIDDIR/late ]] && break; command sleep 0.02; done' \
    REPORT='st() { [[ $1 =~ ^[0-9]+$ ]] || { printf no-pid; return 0; }; for _ in $(seq 50); do builtin kill -0 "$1" 2> /dev/null || break; command sleep 0.02; done; builtin kill -0 "$1" 2> /dev/null && printf alive || printf dead; }
printf "RELAY=%s|DD=%s" "$(st "${RELAY_PIDS[0]}")" "$(st "$(cat "$PIDDIR/late" 2> /dev/null)")"' \
    COPYDIR="$COPYDIR" PIDDIR="$PIDDIR" bash "$COPYDIR/race-harness.sh" 2> /dev/null
}

# run_stopped_case - run stop_relays of the script copy over two stand-in relays (_READY_RELAYS_DD) with the real collect_tree
#
# The kill stub logs every call. With PS_EMPTY=1 ps prints nothing once the STOP was sent; with FAIL_KILL=1 a KILL call fails.
# st <pid> [ticks] prints dead, stopped (state T) or running after waiting up to ticks * 0.02 s (default 50) for the pid to die.
#
# @arg $1 string Body of REPORT
# @stdout The output of REPORT
run_stopped_case() {
  env READY="$_READY_RELAYS_DD" REPORT="$1" PS_EMPTY="${PS_EMPTY:-0}" FAIL_KILL="${FAIL_KILL:-0}" COPYDIR="$COPYDIR" PIDDIR="$PIDDIR" bash "$COPYDIR/stopped-harness.sh" 2> /dev/null
}

# run_keep_case - run keep_tied of the script copy over one pid whose parent is this shell (stubbed ps), without and with the root $$
#
# @stdout "NOARG=<pids kept by keep_tied with no argument>|ROOT=<pids kept by keep_tied with the argument $$>"
run_keep_case() { env COPYDIR="$COPYDIR" bash "$COPYDIR/keep-harness.sh" 2> /dev/null; }

# run_tick_case - run snapshot_tick of the script copy over a live child of the harness shell that has one descendant (sleep 60)
#
# The throttle counter is reset first, so the call walks; the child and the descendant are killed at the end.
#
# Then walk_command is stubbed to find nothing and snapshot_tick is called again with the counter reset.
#
# @stdout "FIRST=descendant-only" when SNAP_PIDS holds the descendant pid and nothing else, "FIRST=other:<SNAP_PIDS>" otherwise;
#   then "|SECOND=unchanged" when the second call left SNAP_PIDS as it was, "|SECOND=changed:<SNAP_PIDS>" otherwise
run_tick_case() { env COPYDIR="$COPYDIR" PIDDIR="$PIDDIR" bash "$COPYDIR/tick-harness.sh" 2> /dev/null; }

# make_stub_bindir - make a PATH directory that holds the linked tools and the stub setsid of make_stub_setsid
#
# @stdout The directory (the caller removes it)
make_stub_bindir() {
  local bindir
  bindir=$(mktemp -d)
  link_tools "$bindir"
  make_stub_setsid "$bindir"
  printf '%s' "$bindir"
}

# read_setsid_calls - print the arguments the stub setsid recorded in this example
#
# @stdout The recorded calls, or none when the stub was never called
read_setsid_calls() {
  if [[ -s $TMPBASE/setsid.calls ]]; then
    printf '%s' "$(< "$TMPBASE/setsid.calls")"
  else
    printf 'none'
  fi
}

# make_dash_bindir - make a PATH directory for the command `-x`
#
# `-x` is a stub executable that runs the body line "$1" and exits 5. The directory holds the linked tools and `-x`; with "stub" as
# "$2" it also holds the stub setsid of make_stub_setsid. The caller removes it.
#
# @arg $1 string The body line of `-x`
# @arg $2 string (optional) stub: add the stub setsid
# @stdout The directory
make_dash_bindir() {
  local bindir
  if [[ ${2:-} == stub ]]; then
    bindir=$(make_stub_bindir)
  else
    bindir=$(mktemp -d)
    link_tools "$bindir"
  fi
  printf '%s\n' '#!/bin/sh' "$1" 'exit 5' > "$bindir/-x"
  chmod +x "$bindir/-x"
  printf '%s' "$bindir"
}

# run_dash_case - run the wrapper over the command `-x`
#
# `-x` is a stub executable that prints ran-x and exits 5. PATH holds only the linked tools and `-x`.
#
# @stdout "RC=<status>|OUT=<stdout>|ERR=<stderr>"
run_dash_case() {
  local bindir out rc
  bindir=$(make_dash_bindir 'echo ran-x')
  out=$(PATH=$bindir TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- -x 2> "$TMPBASE/dash.err")
  rc=$?
  printf 'RC=%s|OUT=%s|ERR=%s' "$rc" "$out" "$(< "$TMPBASE/dash.err")"
  rm -rf "$bindir"
}

# make_stub_setsid - write a stub setsid into the directory "$1" that records every call and then runs the command like the real one
#
# The stub appends its arguments to $TMPDIR/setsid.calls. It records only the calls that run it: a probe such as `command -v setsid` is not seen.
#
# @arg $1 string The directory that becomes PATH (link_tools has filled it)
make_stub_setsid() {
  printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$TMPDIR/setsid.calls"' 'case $1 in --) shift ;; esac' '"$@"' 'exit $?' > "$1/setsid"
  chmod +x "$1/setsid"
}

# run_dash_args_case - run the wrapper over `-x a b` with a stub setsid first on PATH that records every call
#
# `-x` is a stub executable that writes its arguments to $TMPDIR/x.args and exits 5. PATH holds only the linked tools, `-x` and the
# stub of make_stub_setsid. ARGS is empty when -x was never run.
#
# @stdout "RC=<status>|ARGS=<arguments -x got>|CALLS=<arguments the stub setsid got, or none when it was never called>"
run_dash_args_case() {
  local bindir rc args='' calls
  bindir=$(make_dash_bindir 'printf "%s" "$*" > "$TMPDIR/x.args"' stub)
  PATH=$bindir TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- -x a b > /dev/null 2>&1
  rc=$?
  [[ -f $TMPBASE/x.args ]] && args=$(< "$TMPBASE/x.args")
  calls=$(read_setsid_calls)
  printf 'RC=%s|ARGS=%s|CALLS=%s' "$rc" "$args" "$calls"
  rm -rf "$bindir"
}

# run_stub_setsid_case - run the wrapper over `sh -c 'echo hi; exit 3'` with a stub setsid first on PATH that records every call
#
# The stub appends its arguments to $TMPDIR/setsid.calls and then runs the command like the real one. PATH holds only the linked
# tools and the stub.
#
# @stdout "RC=<status>|OUT=<stdout>|CALLS=<arguments the stub got, or none when it was never called>"
run_stub_setsid_case() {
  local bindir out rc calls
  bindir=$(make_stub_bindir)
  out=$(PATH=$bindir TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- sh -c 'echo hi; exit 3' 2> /dev/null)
  rc=$?
  calls=$(read_setsid_calls)
  printf 'RC=%s|OUT=%s|CALLS=%s' "$rc" "$out" "$calls"
  rm -rf "$bindir"
}

# run_stub_setsid_error_case - run the wrapper on one error path with a stub setsid first on PATH that records every call, then print a report
#
# The stub is the one of run_stub_setsid_case. The int and term paths start the wrapper in the background, wait for the pid files of the
# tree command (_TREE_CMD) and signal the wrapper the way signal_watched does. DIRS counts the run-watched directories left in TMPBASE.
# ALIVE lists the pids of the pid files in PIDDIR that still answer kill -0 (a comma follows each; none for the paths that start no command).
# Prints "unknown path" and returns 64 for any other name, and RC=95 when the pid files of int and term are not ready.
#
# @arg $1 string The path: badopt, nocmd (exit 2), notfound (127), noexec (126), idle (124), int (130) or term (143)
# @stdout "RC=<status>|CALLS=<arguments the stub got, or none>|DIRS=<directories left>|ALIVE=<live pids, or none>"
run_stub_setsid_error_case() {
  local bindir pid rc calls dirs alive=none sig='' guard=0 args=()
  bindir=$(make_stub_bindir)
  case $1 in
    badopt) args=(--bogus -- sh -c 'echo hi') ;;
    nocmd) args=(--idle 5 --) ;;
    notfound) args=(--idle 60 -- deckrd-no-such-cmd-86) ;;
    noexec)
      make_noexec_file "$TMPBASE/noexec.sh"
      args=(--idle 60 -- "$TMPBASE/noexec.sh")
      ;;
    idle) args=(--idle 2 -- sh -c "$_TREE_CMD" sh "$PIDDIR") ;;
    int | term)
      args=(--idle 30 -- sh -c "$_TREE_CMD" sh "$PIDDIR")
      sig=${1^^}
      ;;
    *)
      printf 'unknown path: %s' "$1"
      rm -rf "$bindir"
      return 64
      ;;
  esac
  WRAPPER_PATH=$bindir start_wrapper "${args[@]}"
  if [[ -n $sig ]]; then
    wait_pidfiles || guard=95
    kill "-$sig" "$SIGNALABLE_PID"
  fi
  wait_wrapper
  rc=$?
  ((guard)) && rc=$guard
  calls=$(read_setsid_calls)
  dirs=$(list_watch_dirs | wc -l)
  for pid in $(cat "$PIDDIR/child" "$PIDDIR/grandchild" 2> /dev/null); do
    ! kill -0 "$pid" 2> /dev/null || alive=${alive/none/}$pid,
  done
  printf 'RC=%s|CALLS=%s|DIRS=%s|ALIVE=%s' "$rc" "$calls" "$dirs" "$alive"
  rm -rf "$bindir"
}

# run_throttle_case - run snapshot_tick of the script copy six times in a row with walk_command stubbed to count its calls
#
# The counter starts at 0 and is not reset between the calls; TICKS_PER_SEC is 5, so only calls 1 and 6 may walk.
#
# @stdout "WALKS=<walk_command calls>"
run_throttle_case() { env COPYDIR="$COPYDIR" bash "$COPYDIR/throttle-harness.sh" 2> /dev/null; }

# run_walk_case - run walk_command of the script copy with a stubbed read_ps: the first read lists the command (a child of this shell) with one descendant, every later read lists the command alone
#
# @stdout "READS=<read_ps calls>|TARGET=<TARGET_PIDS>"
run_walk_case() { env COPYDIR="$COPYDIR" bash "$COPYDIR/walk-harness.sh" 2> /dev/null; }

# run_reuse_case - run kill_command, kill_relay_tree, add_pipe_holders or collect_tree of the script copy with PS_REUSE=1 exported (or as the second argument says)
#
# kill (it records its arguments), find and sleep are stubs; read_ps replaces the process table with the fresh one.
#
# @arg $1 string kr or aph: that function runs over a stale table pre-seeded in PS_PIDS and PS_PPIDS, and the fresh table differs
#   from it; init: collect_tree runs once right after the script was sourced
# @arg $2 string (optional) The PS_REUSE of the caller: unset (not in the environment), empty (exported as ''), default 1
# @stdout init: "PS_REUSE=[<value after sourcing, UNSET if not set>]|READS=<reads of collect_tree>"; kr:
#   "KILLED=<pids of 4 or more digits that kill got, sorted>"; aph: "TARGET=<TARGET_PIDS>"
run_reuse_case() {
  local caller=(PS_REUSE=1)
  case ${2:-} in
    unset) caller=(-u PS_REUSE) ;;
    empty) caller=(PS_REUSE=) ;;
  esac
  env "${caller[@]}" MODE="$1" COPYDIR="$COPYDIR" bash "$COPYDIR/reuse-harness.sh" 2> /dev/null
}

# header_text - print the header comment of the script (up to `set -uo`) as one line, without the comment marks
#
# @stdout The header text
header_text() { sed -n '1,/^set -uo/p' "$_SCRIPT" | tr -d '#' | tr '\n' ' ' | tr -s ' '; }

# run_without_command - run the wrapper with a PATH that holds the tools it needs except the command "$1"
#
# The PATH is a directory of symlinks. The wrapped command writes the file ran in TMPBASE when it runs.
#
# @arg $1 string The command to hide from PATH
# @stdout "<exit status>|<stderr>|<number of run-watched directories left>|<ran or not-run>"
run_without_command() {
  local bindir err status bash_path
  bindir=$(mktemp -d)
  bash_path=$(command -v bash)
  link_tools "$bindir" "$1"
  err=$(PATH=$bindir TMPDIR=$TMPBASE timeout -s KILL 20 "$bash_path" "$_SCRIPT" --idle 2 -- sh -c 'echo ran > "$1"' sh "$TMPBASE/ran" 2>&1 > /dev/null)
  status=$?
  printf '%s|%s|%s|%s' "$status" "$err" "$(list_watch_dirs | wc -l)" "$([[ -e $TMPBASE/ran ]] && echo ran || echo not-run)"
  rm -rf "$bindir"
}

# run_slow_reader - run the wrapper over a command that writes 1 MB, into a pipe whose reader waits before it reads
#
# 1 MB does not fit into the pipe, so the relay blocks until the reader reads.
#
# @arg $1 int Seconds the reader waits before it reads
# @arg $2 int The --idle value
# @stdout "<wrapper exit status>|<stderr>"
run_slow_reader() {
  local st
  TMPDIR=$TMPBASE timeout -s KILL 30 bash "$_SCRIPT" --idle "$2" -- head -c 1000000 /dev/zero 2> "$TMPBASE/err" | { sleep "$1"; cat > /dev/null; }
  st=${PIPESTATUS[0]}
  printf '%s|%s' "$st" "$(< "$TMPBASE/err")"
}

# cleanup_pids - kill the numeric pids recorded in the pid files of this example that are still alive, then remove the pid directory
#
# The pid files are child, grandchild, decoy and late; only files of PIDDIR are read.
cleanup_pids() {
  local pid
  for pid in $(cat "$PIDDIR/child" "$PIDDIR/grandchild" "$PIDDIR/decoy" "$PIDDIR/late" 2> /dev/null); do
    [[ $pid =~ ^[0-9]+$ ]] && kill -0 "$pid" 2> /dev/null && kill -KILL "$pid" 2> /dev/null
  done
  rm -rf "$PIDDIR"
}

# cleanup_kills_live - record a live sleep in the pid file child, run cleanup_pids and report whether the sleep is dead
#
# @stdout dead or alive
cleanup_kills_live() {
  local pid
  sleep 60 > /dev/null 2>&1 &
  pid=$!
  disown "$pid"
  printf '%s\n' "$pid" > "$PIDDIR/child"
  cleanup_pids
  for _ in $(seq 50); do kill -0 "$pid" 2> /dev/null || break; sleep 0.02; done
  kill -0 "$pid" 2> /dev/null && printf 'alive' || printf 'dead'
  kill -KILL "$pid" 2> /dev/null
  return 0
}

# cleanup_kill_count - write "$1" into the pid file child, run cleanup_pids with a logging kill, print how many KILL signals it sent
#
# @arg $1 string The content of the pid file
# @stdout The number of kill calls with -KILL
cleanup_kill_count() {
  local log
  log=$(mktemp)
  printf '%s\n' "$1" > "$PIDDIR/child"
  (
    kill() { printf '%s\n' "$*" >> "$log"; builtin kill "$@"; }
    cleanup_pids 2> /dev/null
  )
  grep -c -e '-KILL' "$log"
  rm -f "$log"
  return 0
}

# cleanup_kill_count_dead - cleanup_kill_count over the pid of a process that has already ended
#
# @stdout The number of kill calls with -KILL
cleanup_kill_count_dead() { cleanup_kill_count "$(dead_pid)"; }

# cleanup_spares_other - run cleanup_pids while the pid file of another example holds a live pid; report whether that process survived
#
# @stdout alive or dead
cleanup_spares_other() {
  local other pid
  other=$(mktemp -d)
  sleep 60 > /dev/null 2>&1 &
  pid=$!
  disown "$pid"
  printf '%s\n' "$pid" > "$other/child"
  cleanup_pids
  kill -0 "$pid" 2> /dev/null && printf 'alive' || printf 'dead'
  kill -KILL "$pid" 2> /dev/null
  rm -rf "$other"
  return 0
}

# both_dead - succeed when the processes of the pid files child and grandchild in PIDDIR are both dead
#
# It fails when a pid file is missing, empty or not numeric, so it cannot pass vacuously.
both_dead() {
  local file pid
  for file in child grandchild; do
    pid=$(cat "$PIDDIR/$file" 2> /dev/null)
    [[ $pid =~ ^[0-9]+$ ]] || return 1
    ! kill -0 "$pid" 2> /dev/null || return 1
  done
}

# dead_pid - print the pid of a process that has already ended
dead_pid() {
  local pid
  sleep 0 &
  pid=$!
  wait "$pid"
  printf '%s' "$pid"
}

# run_both_dead - write the pid files child ($1) and grandchild ($2) of this example, run both_dead and print its exit status
#
# @arg $1 string Content of the pid file child (a dash writes no file)
# @arg $2 string Content of the pid file grandchild (a dash writes no file)
# @stdout The exit status of both_dead
run_both_dead() {
  [[ $1 == - ]] || printf '%s' "$1" > "$PIDDIR/child"
  [[ $2 == - ]] || printf '%s' "$2" > "$PIDDIR/grandchild"
  both_dead 2> /dev/null
  printf '%s' "$?"
}

# setup_orphan - create the pid directory and the temp base for the orphan examples
setup_orphan() {
  PIDDIR=$(mktemp -d)
  TMPBASE=$(mktemp -d)
}

# cleanup_orphan - kill what the pid files name, then remove the directories of the orphan examples
cleanup_orphan() {
  cleanup_pids
  rm -rf "$TMPBASE"
}

# run_orphan - run the wrapper over a command that prints hi, leaves `sleep 60` holding the pipes and exits 7
#
# The pid of the sleep goes to the pid file late. The run is limited to 20 s by `timeout -s KILL`.
#
# @stdout "<exit status>|<stdout>|<fast or slow>"; fast means it ended in under 8 s
run_orphan() {
  local out status start=$SECONDS
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- sh -c 'echo hi; sleep 60 & echo $! > "$1/late"; exit 7' sh "$PIDDIR" 2> /dev/null)
  status=$?
  printf '%s|%s|%s' "$status" "$out" "$([[ $((SECONDS - start)) -lt 8 ]] && echo fast || echo slow)"
}

# pid_state - wait up to 1 s for the pid "$1" to die, then print alive or dead
#
# @arg $1 string The pid (digits only; anything else prints no-pid)
# @stdout alive, dead or no-pid
pid_state() {
  [[ $1 =~ ^[0-9]+$ ]] || { printf 'no-pid'; return 0; }
  local i
  for i in $(seq 50); do kill -0 "$1" 2> /dev/null || break; sleep 0.02; done
  kill -0 "$1" 2> /dev/null && printf 'alive' || printf 'dead'
}

# run_orphan_with_decoy - start an unrelated sleep, run run_orphan, then report how the status, the left sleep and the unrelated sleep ended
#
# The pid of the unrelated sleep goes to the pid file decoy, so cleanup_pids removes it by its own pid.
#
# @stdout "<exit status>|late=<alive or dead>|decoy=<alive or dead>"
run_orphan_with_decoy() {
  local decoy result
  sleep 60 > /dev/null 2>&1 &
  decoy=$!
  disown "$decoy"
  printf '%s\n' "$decoy" > "$PIDDIR/decoy"
  result=$(run_orphan)
  printf '%s|late=%s|decoy=%s' "${result%%|*}" "$(pid_state "$(cat "$PIDDIR/late" 2> /dev/null)")" "$(pid_state "$decoy")"
}

# run_snapshot_case - run the wrapper over a command that leaves a grandchild which does not hold the pipes
#
# The command starts a shell (stdin, stdout and stderr closed to /dev/null) that runs `sleep 60`, stays 1.5 s so that the
# watch loop can take a snapshot, and exits 3. The pid of the `sleep 60` goes to the pid file late.
# With the argument decoy an unrelated sleep (pid file decoy) is started first.
#
# @arg $1 string (optional) decoy to start an unrelated sleep first
# @stdout "<exit status>|late=<alive or dead>", plus "|decoy=<alive or dead>" with the argument decoy
run_snapshot_case() {
  local decoy='' status out
  if [[ ${1:-} == decoy ]]; then
    sleep 60 > /dev/null 2>&1 &
    decoy=$!
    disown "$decoy"
    printf '%s\n' "$decoy" > "$PIDDIR/decoy"
  fi
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 5 -- sh -c 'sh -c "sleep 60 & echo \$! > \"\$1/late\"; wait" sh "$1" > /dev/null 2>&1 < /dev/null & sleep 1.5; exit 3' sh "$PIDDIR" > /dev/null 2>&1
  status=$?
  out="${status}|late=$(pid_state "$(cat "$PIDDIR/late" 2> /dev/null)")"
  [[ -z $decoy ]] || out+="|decoy=$(pid_state "$decoy")"
  printf '%s' "$out"
}

# run_holder_case - run the wrapper over a command that exits and leaves a subshell holding the output pipes
#
# The run is limited to 20 s by `timeout -s KILL`. The pid of the subshell goes to the pid file late.
#
# @arg $1 string Shell command to run; it gets the pid directory as $1 and must write the pid file late
# @stdout "<exit status>|<stdout, newlines turned into spaces>|<fast or slow>|late=<alive or dead>"; fast means it ended in under 8 s
run_holder_case() {
  local out status start=$SECONDS
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 5 -- sh -c "$1" sh "$PIDDIR" 2> /dev/null)
  status=$?
  printf '%s|%s|%s|late=%s' "$status" "$(printf '%s' "$out" | tr '\n' ' ')" "$([[ $((SECONDS - start)) -lt 8 ]] && echo fast || echo slow)" "$(pid_state "$(cat "$PIDDIR/late" 2> /dev/null)")"
}

# run_detached_case - run the wrapper over a command that starts an orphaned sleep with all its streams closed to /dev/null, then exits
#
# A subshell starts the sleep and exits at once, so the sleep holds none of the wrapper's FIFOs and the wrapper cannot tie it to the command.
# The pid of the sleep goes to the pid file late; the test removes it by that pid.
#
# @stdout "<exit status>|late=<alive or dead>|<number of run-watched directories left>"
run_detached_case() {
  local status
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 5 -- sh -c '( sleep 60 > /dev/null 2>&1 < /dev/null & echo $! > "$1/late" )' sh "$PIDDIR" > /dev/null 2>&1
  status=$?
  printf '%s|late=%s|%s' "$status" "$(pid_state "$(cat "$PIDDIR/late" 2> /dev/null)")" "$(list_watch_dirs | wc -l)"
}

# run_echo_timed - run echo hello under run-watched.sh with --idle 2 and time it
#
# @stdout "<exit status>|<stdout>|<fast or slow>"; fast means it ended in under 4 s (2 s of margin over the earlier bound, for a slow host)
run_echo_timed() {
  local out status start=$SECONDS
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- echo hello 2> /dev/null)
  status=$?
  printf '%s|%s|%s' "$status" "$out" "$([[ $((SECONDS - start)) -lt 4 ]] && echo fast || echo slow)"
}

# run_late_line - run a command whose descendant prints late 1 s after the command exited with 7
#
# @stdout "<exit status>|<stdout>"
run_late_line() {
  local out status
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- sh -c '(sleep 1; echo late) & exit 7' 2> /dev/null)
  status=$?
  printf '%s|%s' "$status" "$out"
}

# _USAGE - the usage line the wrapper prints on stderr after an error message
_USAGE='Usage: run-watched.sh [--idle SEC] [--interval SEC] [--label NAME] -- <command> [args...]'
# _MARK - fake command: it leaves a marker file in TMPDIR, so a wrapper that ran it can be told
_MARK='touch "$TMPDIR/ran"'
# _NL_OPT - an option name with a newline: a raw %s would make two error lines
_NL_OPT=$'--x\nfake'

# run_rejected - run the wrapper with the given arguments and print a report of what it did
#
# @arg $@ string The wrapper arguments
# @stdout "RC=<status>|OUT=<stdout bytes>|DIRS=<run-watched directories left>|RAN=<1 when the marker exists>" on the first line, then the wrapper's stderr
run_rejected() {
  local rc ran=0
  TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" "$@" > "$TMPBASE/rej.out" 2> "$TMPBASE/rej.err"
  rc=$?
  [[ -e $TMPBASE/ran ]] && ran=1
  printf 'RC=%s|OUT=%s|DIRS=%s|RAN=%s\n' "$rc" "$(wc -c < "$TMPBASE/rej.out" | tr -d ' ')" "$(list_watch_dirs | wc -l)" "$ran"
  cat "$TMPBASE/rej.err"
}

# rejected_report - the report run_rejected prints for an exit 2 with the message "$1" and nothing else
#
# @arg $1 string The message after "run-watched.sh: "
rejected_report() {
  printf 'RC=2|OUT=0|DIRS=0|RAN=0\nrun-watched.sh: %s\n%s' "$1" "$_USAGE"
}

# run_rejected_limit - run_rejected over the marker command with a bad limit given as the option "$1" (--idle or --interval) or as DECKRD_WATCH_IDLE
#
# @arg $1 string --idle, --interval or DECKRD_WATCH_IDLE
# @arg $2 string The value
run_rejected_limit() {
  if [[ $1 == DECKRD_WATCH_IDLE ]]; then
    run_rejected_env "$2" -- sh -c "$_MARK"
  else
    run_rejected "$1" "$2" -- sh -c "$_MARK"
  fi
}

# run_rejected_env - run_rejected with DECKRD_WATCH_IDLE set to "$1" for the wrapper
#
# @arg $1 string The value of DECKRD_WATCH_IDLE
# @arg $@ string The wrapper arguments, after $1
run_rejected_env() {
  export DECKRD_WATCH_IDLE=$1
  shift
  run_rejected "$@"
}

# run_accepted - run the wrapper with the given arguments and print "RC=<status>|OUT=<stdout>|ERR=<stderr>"
#
# @arg $@ string The wrapper arguments
run_accepted() {
  local out rc
  out=$(TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" "$@" 2> "$TMPBASE/acc.err")
  rc=$?
  printf 'RC=%s|OUT=%s|ERR=%s' "$rc" "$out" "$(< "$TMPBASE/acc.err")"
}

# run_accepted_env - run_accepted with DECKRD_WATCH_IDLE set to "$1" for the wrapper
#
# @arg $1 string The value of DECKRD_WATCH_IDLE
# @arg $@ string The wrapper arguments, after $1
run_accepted_env() {
  export DECKRD_WATCH_IDLE=$1
  shift
  run_accepted "$@"
}

# NL - a newline, for the expected reports
NL=$'\n'

# --- Tests ---

Describe "T-NL-RWD: run-watched.sh"
  BeforeEach unset_watch_idle
  Describe "Given: a command that prints to stdout"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-01-01] - stdout passes through unchanged"
        It "[Normal] T-NL-RWD-01: prints hello on stdout and nothing on stderr"
          When run command bash "$_SCRIPT" --idle 2 -- echo hello
          The output should equal "hello"
          The error should equal ""
        End
      End
    End
  End

  Describe "Given: a command that prints to stderr"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-02-01] - stderr passes through on stderr only"
        It "[Normal] T-NL-RWD-02: prints oops on stderr and nothing on stdout"
          When run command bash "$_SCRIPT" --idle 2 -- sh -c 'echo oops >&2'
          The output should equal ""
          The error should equal "oops"
        End
      End
    End
  End

  Describe "Given: a command that exits 0"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-03-01] - exits 0"
        It "[Normal] T-NL-RWD-03: exits with status 0"
          When run command bash "$_SCRIPT" --idle 2 -- echo ok
          The output should equal "ok"
          The status should equal 0
        End
      End
    End
  End

  Describe "Given: a command that exits 3"
    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-04-01] - exits with the same non-zero status"
        It "[Error] T-NL-RWD-04: exits with status 3"
          When run command bash "$_SCRIPT" --idle 2 -- sh -c 'exit 3'
          The status should equal 3
        End
      End
    End
  End

  Describe "Given: a command that keeps writing output for longer than --idle"
    Describe "When: it runs under run-watched.sh with --idle 3"
      Describe "Then: [T-01-01-01] - it is not killed"
        It "[Normal] T-NL-RWD-05: exits 0 with all five lines and no killed message"
          When run command bash "$_SCRIPT" --idle 3 -- sh -c 'for i in 1 2 3 4 5; do echo line$i; sleep 1; done'
          The status should equal 0
          The output should equal "line1
line2
line3
line4
line5"
          The error should not include "killed"
        End
      End
    End
  End

  Describe "Given: a command that writes nothing (one run of 'sleep 30' with --idle 2 and no --label, shared by the examples of this group)"
    BeforeAll run_silent_once
    Describe "When: it runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-01-01] - it is killed and the wrapper exits 124"
        It "[Error] T-NL-RWD-06: exits with status 124"
          When call shared_report "$SILENT_REPORT"
          The output should start with "RC=124|"
          The output should include "killed"
        End
      End
      Describe "Then: [T-01-02-01] - the kill message names the command"
        It "[Error] T-NL-RWD-07: prints the message with the command name on stderr"
          When call shared_report "$SILENT_REPORT"
          The output should include "[watch] sleep: no output for 2s, killed"
          The output should include "|OUT=0"
          The output should start with "RC=124|"
        End
      End
      Describe "Then: [T-01-03-01] - the run ends in about idle plus a few seconds, with room for a slow host"
        It "[Normal] T-NL-RWD-09: ends after at least 2 s and less than 20 s"
          When call shared_report "$SILENT_REPORT"
          The output should satisfy elapsed_between 2 20
        End
      End
    End
  End

  Describe "Given: a command that writes nothing and --label build"
    Describe "When: it runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-02-02] - the kill message names the label"
        It "[Error] T-NL-RWD-08: prints the message with the label on stderr"
          When run command bash "$_SCRIPT" --idle 2 --label build -- sleep 30
          The error should include "[watch] build: no output for 2s, killed"
          The output should equal ""
          The status should equal 124
        End
      End
    End
  End

  Describe "Given: a silent command that is killed at --idle 3, with --interval 1 unless the example says otherwise"
    BeforeAll run_idle_kill_once
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase
    Describe "When: it runs under run-watched.sh until the idle kill"
      Describe "Then: [T-01-01-01] - status lines go to stderr with the documented format"
        It "[Normal] T-NL-RWD-97-01: stderr has a line 'running <N>s, last output <M>s ago' for the label"
          When call run_report_case --idle 3 --interval 1 --label build
          The output should satisfy has_status_line
        End
      End
      Describe "Then: [T-01-02-01] - the first status line comes before the kill message"
        It "[State] T-NL-RWD-97-02: the first running line is before 'no output for 3s, killed' in stderr"
          When call shared_report "$IDLE_KILL_REPORT"
          The output should satisfy status_before_kill
        End
      End
      Describe "Then: [T-01-03-01] - status lines never reach stdout"
        It "[Normal] T-NL-RWD-97-03: stdout is empty while status lines were printed"
          When call shared_report "$IDLE_KILL_REPORT"
          The output should satisfy stdout_is_empty
        End
      End
      Describe "Then: [T-01-04-01] - status lines do not reset the idle timer"
        It "[State] T-NL-RWD-97-04: exits 124 after at least 3 s and less than 15 s"
          When call shared_report "$IDLE_KILL_REPORT"
          The output should satisfy elapsed_between 3 15
        End
      End
      Describe "Then: [T-01-05-01] - no status line before the kill when the default interval exceeds --idle"
        It "[Edge] T-NL-RWD-97-05: exits 124 and stderr has no running line"
          When call run_report_case --idle 3
          The output should satisfy killed_without_status
        End
      End
    End
    Describe "When: it runs under run-watched.sh until the idle kill, measured in real time (the same run as above)"
      Describe "Then: [T-01-01-01] - the kill comes at 3 s or later and before 10 s"
        It "[Normal] T-NL-RWD-96-01: exits 124 after at least 3 s and less than 10 s of real time"
          When call shared_report "$IDLE_KILL_REPORT"
          The output should satisfy elapsed_between 3 10
        End
      End
      Describe "Then: [T-01-01-02] - the killed line still says no output for 3s"
        It "[Normal] T-NL-RWD-96-02: stderr has the line '[watch] sleep: no output for 3s, killed'"
          When call shared_report "$IDLE_KILL_REPORT"
          The output should include "[watch] sleep: no output for 3s, killed"
        End
      End
    End
  End

  Describe "Given: a command that prints once at about 2 s and is then silent, run with --idle 3 --interval 1"
    BeforeAll run_printing_once
    Describe "When: it runs under run-watched.sh until the idle kill"
      Describe "Then: [T-01-02-01] - the idle time restarts at the output"
        It "[State] T-NL-RWD-96-03: exits 124 at least 5 s after the start, that is 3 s after the output"
          When call shared_report "$PRINTING_REPORT"
          The output should satisfy elapsed_between 5 12
        End
      End
      Describe "Then: [T-01-02-02] - a status line after the output shows a fresh age"
        It "[State] T-NL-RWD-96-04: a status line from 2 s on says 'last output 0s ago' or '1s ago'"
          When call shared_report "$PRINTING_REPORT"
          The output should satisfy fresh_age_after_output
        End
      End
    End
  End

  Describe "Given: a command line that run-watched.sh must reject (fake commands only, TMPDIR in a fresh dir)"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase
    Describe "When: the options or the separator are malformed"
      Describe "Then: [T-01-01-01] - an unknown option exits 2 with the usage"
        It "[Error] T-NL-RWD-94-01: --bogus gives 'unknown option: --bogus' and the usage, with no side effect"
          When call run_rejected --bogus -- sh -c "$_MARK"
          The output should equal "$(rejected_report 'unknown option: --bogus')"
        End
      End
      Describe "Then: [T-01-01-02] - a flag as the last argument with no value exits 2 with the usage"
        Parameters
          --idle
          --interval
          --label
        End
        It "[Error] T-NL-RWD-94-02: $1 alone gives '$1 requires a value' and the usage, with no 'unbound variable' text"
          When call run_rejected "$1"
          The output should equal "$(rejected_report "$1 requires a value")"
        End
      End
      Describe "Then: [T-01-01-03] - a missing -- separator exits 2 with the usage"
        It "[Error] T-NL-RWD-94-03: 'echo hi' without -- gives 'missing -- before the command' and the usage, and hi is not printed"
          When call run_rejected echo hi
          The output should equal "$(rejected_report 'missing -- before the command')"
        End
      End
      Describe "Then: [T-01-01-04] - no command after -- exits 2 with the usage"
        It "[Error] T-NL-RWD-94-04: '--idle 5 --' gives 'no command after --' and the usage, with no side effect"
          When call run_rejected --idle 5 --
          The output should equal "$(rejected_report 'no command after --')"
        End
      End
      Describe "Then: [T-01-01-05] - an option name with a newline is printed as one quoted error line"
        It "[Error] T-NL-RWD-93-01: an option name with a newline gives one error line 'unknown option: \$'--x\\nfake'' and the usage, with no side effect"
          When call run_rejected "$_NL_OPT" -- echo hi
          The output should equal "$(rejected_report "unknown option: \$'--x\\nfake'")"
        End
      End
    End
    Describe "When: the value of --idle, --interval or DECKRD_WATCH_IDLE is not a positive integer"
      Describe "Then: [T-01-02-01] - --idle, --interval and DECKRD_WATCH_IDLE with an invalid value exit 2 with the usage"
        Parameters:dynamic
          for opt in --idle --interval DECKRD_WATCH_IDLE; do
            %data "$opt" "a word" abc abc
            %data "$opt" "a fraction" 1.5 1.5
            %data "$opt" "zero" 0 0
            %data "$opt" "a negative number" -5 -5
            %data "$opt" "a leading zero (octal in arithmetic)" 010 010
            %data "$opt" "a space inside" "1 2" '1\ 2'
            %data "$opt" "a trailing letter" 3x 3x
            %data "$opt" "a leading plus" +5 +5
            %data "$opt" "a dollar sign" '$x' '\$x'
            %data "$opt" "2^63, which wraps negative in arithmetic" 9223372036854775808 9223372036854775808
            %data "$opt" "20 digits, which wraps to a positive number" 99999999999999999999 99999999999999999999
          done
          %data --idle "an empty value" "" "''"
          %data --interval "an empty value" "" "''"
        End
        It "[Error] T-NL-RWD-94-05: $1 with $2 gives 'invalid value for $1: $4' and the usage, with no side effect"
          When call run_rejected_limit "$1" "$3"
          The output should equal "$(rejected_report "invalid value for $1: $4")"
        End
      End
    End
    Describe "When: the limits are valid positive integers"
      Describe "Then: [T-01-03-01] - 1 and 10 are accepted, and so is the upper bound 999999999"
        Parameters
          "--idle 10 --interval 1" "" "--idle 10 --interval 1"
          "--idle 999999999" "" "--idle 999999999"
          "--interval 999999999" "" "--interval 999999999"
          "DECKRD_WATCH_IDLE 999999999" 999999999 ""
        End
        It "[Normal] T-NL-RWD-94-08: $1 runs the command: exit 0, stdout hi, no 'invalid value'"
          # shellcheck disable=SC2086
          When call run_accepted_env "$2" $3 -- echo hi
          The output should start with "RC=0|OUT=hi|"
          The output should not include "invalid value"
        End
      End
    End
    Describe "When: DECKRD_WATCH_IDLE is empty or is replaced by --idle"
      Describe "Then: [T-01-04-01] - an empty DECKRD_WATCH_IDLE falls back to 180 and is not an error"
        It "[Edge] T-NL-RWD-94-09: DECKRD_WATCH_IDLE= runs the command: exit 0, stdout hello, stderr empty"
          When call run_accepted_env "" -- echo hello
          The output should equal "RC=0|OUT=hello|ERR="
        End
      End
      Describe "Then: [T-01-04-02] - --idle replaces an invalid DECKRD_WATCH_IDLE"
        It "[Edge] T-NL-RWD-94-10: DECKRD_WATCH_IDLE=abc with --idle 5 runs the command: exit 0, stdout hello, no 'invalid value'"
          When call run_accepted_env abc --idle 5 -- echo hello
          The output should start with "RC=0|OUT=hello|"
          The output should not include "invalid value"
        End
      End
    End
  End

  Describe "Given: the idle limit comes from DECKRD_WATCH_IDLE (DECKRD_WATCH_IDLE is unset before every example of the file)"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase
    Describe "When: DECKRD_WATCH_IDLE=2 is set and no --idle is given over a silent command"
      Describe "Then: [T-01-01-01] - it is killed at about 2 s with 124"
        It "[Normal] T-NL-RWD-95-01: exits 124 after at least 2 s and less than 8 s, the line says 'no output for 2s'"
          When call run_report_with_env 2
          The output should satisfy elapsed_between 2 8
          The output should include "[watch] sleep: no output for 2s, killed"
        End
      End
    End
    Describe "When: DECKRD_WATCH_IDLE=60 is set and --idle 2 is given over a silent command"
      Describe "Then: [T-01-02-01] - the flag wins and the kill comes at about 2 s"
        It "[Normal] T-NL-RWD-95-02: exits 124 after at least 2 s and less than 8 s, the line says 'no output for 2s'"
          When call run_report_with_env 60 --idle 2
          The output should satisfy elapsed_between 2 8
          The output should include "[watch] sleep: no output for 2s, killed"
        End
      End
    End
  End

  Describe "Given: a copy of the script without its main call, DECKRD_WATCH_IDLE unset and no --idle"
    BeforeEach setup_script_copy
    AfterEach cleanup_stub_copy
    Describe "When: parse_args runs over the command only"
      Describe "Then: [T-01-03-01] - the idle limit is the default 180"
        It "[Edge] T-NL-RWD-95-03: IDLE_SEC is 180"
          When call run_default_idle
          The output should equal 180
        End
      End
    End
  End

  Describe "Given: a copy of the script with drain_relays and a live relay stand-in (real time, SECONDS not stubbed)"
    BeforeEach setup_script_copy
    AfterEach cleanup_stub_copy
    Describe "When: drain_relays waits for the relay"
      Describe "Then: [T-01-03-01] - it returns after 1 s to 3 s of real time, not after 5 ticks"
        It "[Edge] T-NL-RWD-96-05: ELAPSED is from 1 to 3 with the real clock"
          When call run_drain_case 'OUTPUT_MARK=1:' 1 30
          The output should satisfy drain_quiet_ok
        End
      End
      Describe "Then: [T-01-03-02] - with output at every read and POST_EXIT_DRAIN_SEC=3 it returns after 3 s to 5 s of real time, not after 15 ticks"
        It "[Edge] T-NL-RWD-96-06: ELAPSED is from 3 to 5 with the real clock (IDLE_SEC=30, the relay keeps delivering)"
          When call run_drain_case 'OUTPUT_MARK=$N:' 30 3
          The output should satisfy drain_cap_ok
        End
      End
    End
  End

  Describe "Given: a pid directory and a directory of linked tools"
    setup_bindir() {
      PIDDIR=$(mktemp -d)
      BINDIR=$(mktemp -d)
      link_tools "$BINDIR"
    }
    cleanup_bindir() {
      cleanup_pids
      rm -rf "$BINDIR"
    }
    # run_watched_cmd - run the wrapper with --idle 2 over the shell command "$1" (pid directory as its $1), output discarded
    run_watched_cmd() {
      timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- sh -c "$1" sh "$PIDDIR" > /dev/null 2>&1
    }
    BeforeEach setup_bindir
    AfterEach cleanup_bindir

    Describe "Given: the command has a background grandchild"
      Describe "When: it runs under run-watched.sh with --idle 2 and writes nothing"
        Describe "Then: [T-01-01-01] - neither the child nor the grandchild is left"
          run_tree() {
            run_watched_cmd "$_TREE_CMD"
            local status=$?
            both_dead || return 1
            return "$status"
          }
          It "[Normal] T-NL-RWD-11: exits 124 and both processes are dead"
            When call run_tree
            The status should equal 124
          End
        End
      End
    End

    Describe "Given: a detached grandchild that keeps the output pipes open"
      Describe "When: it runs under run-watched.sh with --idle 2 and writes nothing"
        Describe "Then: [T-01-02-01] - the wrapper returns in bounded time"
          run_detached() {
            local start=$SECONDS
            run_watched_cmd 'echo $$ > "$1/child"; (sleep 60 & echo $! > "$1/grandchild"); sleep 60'
            local status=$?
            [[ $((SECONDS - start)) -lt 20 ]] || return 1
            return "$status"
          }
          It "[Normal] T-NL-RWD-12: exits 124 in less than 20 s"
            When call run_detached
            The status should equal 124
          End
        End
      End
    End

    Describe "Given: a detached grandchild that keeps the output pipes open and the wrapper's stdout is a pipe"
      Describe "When: it runs under run-watched.sh with --idle 2 and writes nothing"
        Describe "Then: [T-01-02-01] - the stdout pipe is closed in bounded time, no relay helper holds it"
          run_detached_piped() {
            local start=$SECONDS out
            out=$(timeout -s KILL 20 bash "$_SCRIPT" --idle 2 -- sh -c 'echo $$ > "$1/child"; (sleep 60 & echo $! > "$1/grandchild"); sleep 60' sh "$PIDDIR" 2> /dev/null)
            [[ $((SECONDS - start)) -lt 10 ]]
          }
          It "[Error] T-NL-RWD-53: the capture of stdout ends in less than 10 s"
            When call run_detached_piped
            The status should be success
          End
        End
      End
    End

    Describe "Given: the child and its grandchild ignore TERM"
      Describe "When: it runs under run-watched.sh with --idle 2 and writes nothing"
        Describe "Then: [T-01-03-01] - both are killed after the grace period"
          run_ignoring_term() {
            local start=$SECONDS elapsed status
            run_watched_cmd "trap '' TERM; $_TREE_CMD"
            status=$?
            elapsed=$((SECONDS - start))
            both_dead || return 1
            [[ $elapsed -ge 6 && $elapsed -le 15 ]] || return 1
            return "$status"
          }
          It "[Error] T-NL-RWD-13: exits 124 in 6 to 15 s and both processes are dead"
            When call run_ignoring_term
            The status should equal 124
          End
        End
      End
    End

    Describe "Given: an unrelated process with the same command name as the grandchild"
      Describe "When: it runs under run-watched.sh with --idle 2 and writes nothing"
        Describe "Then: [T-01-04-01] - only the pids the wrapper started are killed"
          run_with_decoy() {
            (sleep 60 > /dev/null 2>&1 & echo $! > "$PIDDIR/decoy")
            run_watched_cmd "$_TREE_CMD"
            local status=$?
            kill -0 "$(cat "$PIDDIR/decoy")" 2> /dev/null || return 1
            return "$status"
          }
          It "[Edge] T-NL-RWD-14: exits 124 and the unrelated process is still alive"
            When call run_with_decoy
            The status should equal 124
          End
        End
      End
    End

    Describe "Given: the script is started by its bare file name and PATH holds only the BINDIR tools (no dirname)"
      Describe "When: it runs from its own directory"
        Describe "Then: [T-01-05-02] - stdout and exit code are those of the command"
          BeforeEach setup_tmpbase
          AfterEach cleanup_tmpbase
          run_bare_name() {
            (cd -- "${_SCRIPT%/*}" && PATH=$BINDIR TMPDIR=$TMPBASE bash run-watched.sh --idle 2 -- echo hi)
          }
          It "[Edge] T-NL-RWD-36: prints hi, nothing on stderr, and exits 0"
            When call run_bare_name
            The output should equal "hi"
            The error should equal ""
            The status should equal 0
          End
        End
      End
    End
  End

  Describe "Given: a per-example TMPDIR"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "Given: a command that lists its TMPDIR while it runs"
      Describe "When: it runs under run-watched.sh"
        Describe "Then: [T-02-01-01] - one run-watched.<hash> directory exists"
          run_listing() {
            TMPDIR=$TMPBASE bash "$_SCRIPT" --idle 5 -- sh -c 'ls "$TMPDIR"'
          }
          It "[Normal] T-NL-RWD-16: the directory name is run-watched. plus 8 hex characters"
            When call run_listing
            The status should equal 0
            The output should match pattern "run-watched.[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]"
          End
        End
      End
    End

    Describe "Given: two wrappers started at the same time"
      Describe "When: both are running"
        Describe "Then: [T-02-01-02] - they hold two different directories"
          run_two_and_count() {
            local p1 p2
            TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 10 -- sleep 2 > /dev/null 2>&1 &
            p1=$!
            TMPDIR=$TMPBASE timeout -s KILL 20 bash "$_SCRIPT" --idle 10 -- sleep 2 > /dev/null 2>&1 &
            p2=$!
            sleep 1
            list_watch_dirs | wc -l
            wait "$p1" "$p2"
          }
          It "[Normal] T-NL-RWD-17: two distinct run-watched directories exist"
            When call run_two_and_count
            The output should equal "2"
          End
        End
      End
    End

    Describe "Given: the source of run-watched.sh"
      Describe "When: it is searched for hash code"
        Describe "Then: [T-02-01-03] - it takes the hash from naming.lib.sh and has none of its own"
          It "[Normal] T-NL-RWD-18: it sources naming.lib.sh and calls generate_hash 8"
            When call grep -E 'libs/naming\.lib\.sh|generate_hash 8' "$_SCRIPT"
            The status should equal 0
            The output should include "libs/naming.lib.sh"
            The output should include "generate_hash 8"
          End

          It "[Normal] T-NL-RWD-19: it has no hash routine of its own"
            When call grep -E 'sha[0-9]*sum|md5sum|cksum|openssl|\$RANDOM' "$_SCRIPT"
            The status should equal 1
          End
        End
      End
    End

    Describe "Given: a silent command with a background grandchild is running"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "When: TERM is sent to the wrapper"
        Describe "Then: [T-02-02-01] - the wrapper exits 143 and leaves nothing"
          It "[Normal] T-NL-RWD-20: exits 143 within 8 s, both processes are dead and the directory is gone"
            When call signal_watched TERM
            The status should equal 143
          End
        End
      End

      Describe "When: INT is sent to the wrapper"
        Describe "Then: [T-02-02-02] - the wrapper exits 130 and leaves nothing"
          It "[Normal] T-NL-RWD-21: exits 130 within 8 s, both processes are dead and the directory is gone"
            When call signal_watched INT
            The status should equal 130
          End
        End
      End
    End

    Describe "Given: a silent command that never writes the pid files"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "When: TERM is sent to the wrapper through signal_watched"
        Describe "Then: [T-02-01-01] - the helper returns 95 because the pid files are missing"
          run_without_pidfiles() { WATCHED_CMD='sleep 30' signal_watched TERM; }
          It "[Error] T-NL-RWD-37: returns 95 instead of passing vacuously"
            When call run_without_pidfiles
            The status should equal 95
          End
        End
      End
    End

    Describe "Given: a command that ends by itself"
      Describe "When: it runs to the end under run-watched.sh"
        Describe "Then: [T-02-03-01] - the directory is gone after a normal run"
          It "[Normal] T-NL-RWD-23: exits 0 and no run-watched directory is left"
            When call run_then_count echo hello
            The output should equal "0:0"
          End
        End
      End

      Describe "When: it stays silent and is killed for being idle"
        Describe "Then: [T-02-03-02] - the directory is gone after an idle kill"
          It "[Normal] T-NL-RWD-24: exits 124 and no run-watched directory is left"
            When call run_then_count sleep 30
            The output should equal "124:0"
          End
        End
      End
    End

    Describe "Given: the first generated directory name is already taken"
      BeforeEach setup_stub_copy
      AfterEach cleanup_stub_copy

      Describe "When: the wrapper starts"
        Describe "Then: [T-02-04-01] - it retries with a new hash and leaves the taken directory alone"
          It "[Error] T-NL-RWD-25: it uses run-watched.bbbbbbbb, exits 0 and keeps run-watched.aaaaaaaa"
            When call run_collision
            The output should equal "run-watched.aaaaaaaa run-watched.bbbbbbbb |0|run-watched.aaaaaaaa |keep"
          End
        End
      End
    End

    Describe "Given: two wrappers run at once and one finishes first"
      Describe "When: the short one has ended and the long one is still running"
        Describe "Then: [T-02-05-01] - only the finished wrapper's directory is gone"
          It "[Edge] T-NL-RWD-26: one directory is left while the long one runs, none after it ends"
            When call run_short_and_long
            The output should equal "1:0"
          End
        End
      End
    End
  End

  Describe "Given: the script is started by a relative path from another directory"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs from the parent of its own directory"
      Describe "Then: [T-01-01-01] - stdout and exit code are those of the command"
        It "[Normal] T-NL-RWD-27: prints hi and exits 0"
          When call run_from_dir "${_SCRIPT%/*/*}" scripts/run-watched.sh
          The output should equal "hi"
          The status should equal 0
        End
      End
    End
  End

  Describe "Given: a copy of the script where libs/naming.lib.sh does not exist"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs"
      Describe "Then: [T-01-02-01] - exit 1, one error line on stderr, nothing created"
        It "[Error] T-NL-RWD-28: prints run-watched.sh: cannot load <path>, exits 1 and leaves no directory"
          When call run_without_libs
          The output should equal "1|run-watched.sh: cannot load <copy>/libs/naming.lib.sh|0"
        End
      End
    End
  End

  Describe "Given: the script is started by its bare file name from its own directory"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs with no slash in the path"
      Describe "Then: [T-01-03-01] - stdout and exit code are those of the command"
        It "[Edge] T-NL-RWD-29: prints hi and exits 0"
          When call run_from_dir "${_SCRIPT%/*}" run-watched.sh
          The output should equal "hi"
          The status should equal 0
        End
      End
    End
  End

  Describe "Given: TERM arrives on the retry, after the first generated directory name was found taken by another wrapper"
    BeforeEach setup_tmpbase
    BeforeEach setup_stub_copy
    AfterEach cleanup_stub_copy
    AfterEach cleanup_tmpbase

    Describe "When: the wrapper handles the signal"
      Describe "Then: [T-01-02-01] - it exits 143 and leaves the other wrapper's directory alone"
        It "[Error] T-NL-RWD-31: exits 143 and the keep marker is still there"
          When call run_term_while_taken
          The output should start with "143|keep|"
          The output should end with "|2"
        End
      End
    End
  End

  Describe "Given: a command that ignores TERM and leaves a grandchild, and the wrapper is in its normal-exit cleanup"
    BeforeEach setup_tmpbase
    BeforeEach setup_pids
    AfterEach cleanup_pids
    AfterEach cleanup_tmpbase

    Describe "When: TERM is sent to the wrapper during the 5 s KILL grace"
      Describe "Then: [T-01-03-01] - the cleanup still finishes: both pids dead, directory gone"
        It "[State] T-NL-RWD-32: ends within 9 s with both processes dead and no directory left"
          When call term_during_grace
          The status should be success
        End
      End
    End
  End

  Describe "Given: the source of run-watched.sh"
    Describe "When: the RELAY_PIDS expansions are counted"
      Describe "Then: [T-01-04-01] - every expansion uses the guarded form for bash 4.3 and older"
        It "[Edge] T-NL-RWD-33: no bare expansion, four guarded ones"
          When call count_expansions RELAY_PIDS
          The output should equal "0:4"
        End
      End
    End
  End

  Describe "Given: the source of run-watched.sh"
    Describe "When: the TARGET_PIDS expansions are counted"
      Describe "Then: [T-01-04-02] - every expansion uses the guarded form for bash 4.3 and older"
        It "[Edge] T-NL-RWD-34: no bare expansion, ten guarded ones"
          When call count_expansions TARGET_PIDS
          The output should equal "0:10"
        End
      End
    End
  End

  Describe "Given: run_from_dir is called from a directory other than the script directory"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it returns"
      Describe "Then: [T-01-05-01] - the working directory of the caller is unchanged"
        It "[Normal] T-NL-RWD-35: the cwd is the same as before the call"
          When call cwd_after_run_from_dir
          The output should equal "same"
        End
      End
    End
  End

  Describe "Given: a mkdir that creates the directory and then fails when called with -m (Git Bash)"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: the wrapper runs echo hi"
      Describe "Then: [T-01-01-01] - the command runs and no mkdir -m call is made"
        It "[Normal] T-NL-RWD-30: prints hi, exits 0, makes 1 plain mkdir call and leaves no directory"
          When call run_with_mkdir_stub
          The output should equal "hi|0|0|1|0"
        End
      End
    End
  End

  Describe "Given: a command that prints hello to stdout and lists its wrapper directory"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-01-01] - stdout passes through and a marker replaces out.log"
        It "[Normal] T-NL-RWD-38: prints hello, exits 0, the directory holds out.mark and no out.log"
          When call run_and_list 'printf hello'
          The output should start with "hello||0|"
          The output should include "out.mark"
          The output should not include "out.log"
        End
      End
    End
  End

  Describe "Given: a command that prints oops to stderr and lists its wrapper directory"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-01-02] - stderr passes through and a marker replaces err.log"
        It "[Normal] T-NL-RWD-39: prints oops on stderr only, exits 0, the directory holds err.mark and no err.log"
          When call run_and_list 'printf oops >&2'
          The output should start with "|oops|0|"
          The output should include "err.mark"
          The output should not include "err.log"
        End
      End
    End
  End

  Describe "Given: the source of run-watched.sh"
    Describe "When: it is searched for a wc -c call"
      Describe "Then: [T-01-01-03] - there is none, so a tick forks no wc"
        It "[Edge] T-NL-RWD-40: no line holds wc -c"
          When call grep -c 'wc -c' "$_SCRIPT"
          The output should equal "0"
          The status should equal 1
        End
      End
    End
  End

  Describe "Given: a command that prints a line to stdout every second for 6 s"
    Describe "When: it runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-02-01] - the watch loop sees the stdout marker change and does not kill it"
        It "[Normal] T-NL-RWD-41: exits 0 with six lines on stdout and no killed message"
          When run command bash "$_SCRIPT" --idle 2 -- sh -c 'for i in 1 2 3 4 5 6; do echo x; sleep 1; done'
          The status should equal 0
          The output should equal "x
x
x
x
x
x"
          The error should not include "killed"
        End
      End
    End
  End

  Describe "Given: a command that prints a line to stderr every second for 6 s"
    Describe "When: it runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-02-02] - the watch loop sees the stderr marker change and does not kill it"
        It "[Normal] T-NL-RWD-42: exits 0 with six lines on stderr and no killed message"
          When run command bash "$_SCRIPT" --idle 2 -- sh -c 'for i in 1 2 3 4 5 6; do echo x >&2; sleep 1; done'
          The status should equal 0
          The output should equal ""
          The error should equal "x
x
x
x
x
x"
        End
      End
    End
  End

  Describe "Given: a command that writes nothing"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-02-03] - the unchanged markers get it killed and the directory removed"
        It "[Error] T-NL-RWD-43: exits 124 with the killed line on stderr and no directory left"
          When call run_silent_killed
          The output should equal "124|[watch] sleep: no output for 2s, killed|0"
        End
      End
    End
  End

  Describe "Given: two wrappers started at once, each with its own output"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: both run to the end"
      Describe "Then: [T-01-03-01] - each one passes through only its own stdout and stderr"
        It "[State] T-NL-RWD-44: A prints A-out and A-err, B prints B-out and B-err, both exit 0 and two directories existed"
          When call run_pair 4 'echo A-out; echo A-err >&2; sleep 2' 'echo B-out; echo B-err >&2; sleep 2'
          The output should equal "A-out |A-err |0|B-out |B-err |0|2"
        End
      End
    End
  End

  Describe "Given: two wrappers started at once, one silent and one that prints every second for 5 s"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: both run under --idle 3"
      Describe "Then: [T-01-03-02] - only the silent one is killed, the chatty one is not"
        It "[State] T-NL-RWD-45: A exits 124, B exits 0 with all five lines and two directories existed"
          When call run_pair 3 'sleep 30' 'for i in 1 2 3 4 5; do echo B$i; sleep 1; done'
          The output should equal "|[watch] sh: no output for 3s, killed |124|B1 B2 B3 B4 B5 ||0|2"
        End
      End
    End
  End

  Describe "Given: a command that writes 20 MB of random bytes to stdout"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-04-01] - the bytes arrive on stdout unchanged"
        It "[Edge] T-NL-RWD-46: cksum and byte count equal those of the source (20971520 bytes)"
          When call run_big_stream out 20971520
          The output should equal "same|20971520"
        End
      End
    End
  End

  Describe "Given: a command that writes 5 MB of random bytes to stderr"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs under run-watched.sh"
      Describe "Then: [T-01-04-02] - the bytes arrive on stderr unchanged"
        It "[Edge] T-NL-RWD-47: cksum and byte count equal those of the source (5242880 bytes)"
          When call run_big_stream err 5242880
          The output should equal "same|5242880"
        End
      End
    End
  End

  Describe "Given: a command that writes 20 MB to stdout and 5 MB to stderr at once and counts big files before it exits"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: the wrapper directory is sampled repeatedly while it runs"
      Describe "Then: [T-01-04-03] - no file in it is larger than 4096 bytes, while it runs and at the end"
        It "[Edge] T-NL-RWD-48: at least 3 samples saw files, none was over 4096 bytes, and the command counts 0 oversize files at its end"
          When call run_big_sampled
          The output should equal "sampled|0|0"
        End
      End
    End
  End

  Describe "Given: a chmod that always fails"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: the wrapper runs a command that prints the mode of its wrapper directory"
      Describe "Then: [T-01-05-01] - the directory is still mode 700"
        It "[Error] T-NL-RWD-50: stat -c %a prints 700"
          When call run_with_chmod_stub 'stat -c %a "$TMPDIR"/run-watched.*'
          The output should equal "700"
        End
      End
    End
  End

  Describe "Given: a chmod that always fails"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: the wrapper runs a command that prints the modes of its marker files"
      Describe "Then: [T-01-05-02] - neither marker is readable by group or others"
        It "[Error] T-NL-RWD-51: both markers are mode 600"
          When call run_with_chmod_stub 'stat -c %a "$TMPDIR"/run-watched.*/*.mark'
          The output should equal "600 600"
        End
      End
    End
  End

  Describe "Given: the source of run-watched.sh"
    Describe "When: it is searched for the umask mkdir subshell"
      Describe "Then: [T-01-05-03] - make_watch_dir creates the directory under umask 077"
        It "[Edge] T-NL-RWD-52: exactly one subshell holds umask 077 followed by mkdir -- \"\$cand\""
          When call count_umask_mkdir
          The output should equal "1"
        End
      End
    End
  End

  Describe "Given: a command that prints a line and exits 0 about 1 s before the idle limit"
    Describe "When: it runs under run-watched.sh with --idle 3"
      Describe "Then: [T-01-01-01] - it exits 0 and is not reported as killed"
        It "[Normal] T-NL-RWD-54: exits 0 with hi on stdout and no killed message"
          When run command bash "$_SCRIPT" --idle 3 -- sh -c 'echo hi; sleep 2'
          The status should equal 0
          The output should equal "hi"
          The error should not include "killed"
        End
      End
    End
  End

  Describe "Given: a copy of the script with stubbed collaborators (read_marks, kill_command, kill, sleep)"
    BeforeEach setup_script_copy
    AfterEach cleanup_stub_copy

    Describe "When: the marker stays unchanged and the command stays alive while the stub moves SECONDS past the idle limit"
      Describe "Then: [T-01-01-02] - the command is killed and the status is 124"
        It "[Error] T-NL-RWD-55: SECONDS is stubbed past the limit: kill_command is called once and STATUS is 124"
          When call run_watch_case '((N == 3)) && SECONDS=$((SECONDS + 2)); OUTPUT_MARK=1:' 'sleep 5'
          The output should equal "KILLS=1|STATUS=124"
        End
      End
    End

    Describe "When: the stub moves SECONDS past the idle limit and the marker changes before the kill"
      Describe "Then: [T-01-01-03] - the kill is skipped"
        It "[Edge] T-NL-RWD-56: SECONDS is stubbed past the limit but the marker changed: kill_command is not called and the command ends by itself"
          When call run_watch_case '((N == 3)) && SECONDS=$((SECONDS + 2)); if ((N <= 3)); then OUTPUT_MARK=1:; else OUTPUT_MARK=$N:; fi' 'sleep 1'
          The output should equal "KILLS=0|STATUS=0"
        End
      End
    End

    Describe "When: the stub moves SECONDS past the idle limit and the command exits before the kill"
      Describe "Then: [T-01-01-04] - no kill is sent to the dead command"
        It "[State] T-NL-RWD-57: SECONDS is stubbed past the limit but the command is gone: kill_command is not called"
          When call run_watch_case 'if ((N == 3)); then SECONDS=$((SECONDS + 2)); kill "$CHILD_PID"; while kill -0 "$CHILD_PID" 2> /dev/null; do command sleep 0.01; done; fi; OUTPUT_MARK=1:' 'sleep 5'
          The output should start with "KILLS=0|"
        End
      End
    End

    Describe "When: the command exits during the last tick of the KILL grace"
      Describe "Then: [T-01-01-04] - no KILL is sent to the dead command"
        It "[State] T-NL-RWD-58: kill_command sends TERM but no KILL"
          When call run_kill_case '((SLEEPS == 5)) && { builtin kill -KILL "$CHILD_PID"; while kill -0 "$CHILD_PID" 2> /dev/null; do command sleep 0.01; done; }' 'exec sh -c "trap \"\" TERM; while :; do :; done"'
          The output should equal "KILL_SENT=0"
        End
      End
    End

    Describe "When: the command forks a child between the first collection and the TERM"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "Then: [T-01-02-01] - the second collection includes the child and the KILL reaches it"
        It "[Normal] T-NL-RWD-59: the late child is dead after kill_command"
          export ON_TERM='builtin kill -USR1 "$CHILD_PID"; for _ in $(seq 100); do [[ -s $PIDDIR/late ]] && break; command sleep 0.02; done'
          export READY='command sleep 0.2'
          export REPORT=$_LATE_REPORT
          When call run_kill_case '' 'exec sh -c '\''trap "" TERM; trap "sleep 60 > /dev/null 2>&1 & echo \$! > \"\$1/late\"" USR1; while :; do :; done'\'' sh "$PIDDIR"'
          The output should equal "KILL_SENT=1|LATE=dead"
        End
      End
    End

    Describe "When: the root exits at the TERM and leaves a child that ignores TERM"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "Then: [T-01-02-02] - no error, and the orphaned child that holds the wrapper's FIFO still gets the KILL"
        It "[Error] T-NL-RWD-60: the orphaned child is dead after kill_command and nothing is printed on stderr"
          export FIFO_DIR="$COPYDIR/run-watched.stub"
          mkdir "$FIFO_DIR"
          mkfifo "$FIFO_DIR/out.fifo"
          export READY='WATCH_DIR=$FIFO_DIR; for _ in $(seq 100); do [[ -s $PIDDIR/late ]] && break; command sleep 0.02; done'
          export REPORT=$_LATE_REPORT
          When call run_kill_case '' 'exec sh -c '\''trap "exit 0" TERM; (trap "" TERM; exec sleep 60) 0<> "$2/out.fifo" > /dev/null 2>&1 & echo $! > "$1/late"; wait'\'' sh "$PIDDIR" "$FIFO_DIR"'
          The output should equal "KILL_SENT=1|LATE=dead"
        End
      End
    End

    Describe "When: the first scan lists a pid that is an unrelated process by the time of the KILL step"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "Then: [T-01-04-02] - the KILL goes only to the pids of the scan made just before it"
        It "[Error] T-NL-RWD-94: unit example of the guard: the stale pid of the first scan (it ignores TERM) is alive, the command is dead"
          export READY='(trap "" TERM; exec sleep 60) > /dev/null 2>&1 &
DECOY=$!
echo "$DECOY" > "$PIDDIR/decoy"
SC=0
collect_targets() { SC=$((SC + 1)); TARGET_PIDS=("$CHILD_PID"); ((SC == 1)) && TARGET_PIDS+=("$DECOY"); return 0; }'
          export REPORT='printf "|CHILD=%s|DECOY=%s" "$(builtin kill -0 "$CHILD_PID" 2> /dev/null && echo alive || echo dead)" "$(builtin kill -0 "$DECOY" 2> /dev/null && echo alive || echo dead)"'
          When call run_kill_case '' 'exec sh -c "trap \"\" TERM; while :; do :; done"'
          The output should equal "KILL_SENT=1|CHILD=dead|DECOY=alive"
        End
      End
    End

    Describe "When: a command that ignores TERM is killed with the tree collection and the FIFO scan stubbed to log their calls"
      Describe "Then: [T-01-04-03] - both run again after the grace wait and before the KILL"
        It "[Edge] T-NL-RWD-95: the log shows collect and find once more between the last sleep and kill -KILL"
          export READY='find() { printf "find\n" >> "$LOG"; }
eval "$(declare -f collect_tree | sed "1s/^collect_tree/real_collect_tree/")"
collect_tree() { printf "collect\n" >> "$LOG"; real_collect_tree "$@"; }'
          export REPORT='printf "|ORDER=%s" "$(grep -E "^(collect|find|sleep|-TERM|-KILL)" "$LOG" | sed -E "s/^(collect|find|sleep|-TERM|-KILL).*/\1/" | uniq | tr "\n" " ")"'
          When call run_kill_case 'printf "sleep\n" >> "$LOG"; command sleep 0.01' 'exec sh -c "trap \"\" TERM; while :; do :; done"'
          The output should include "sleep collect find -KILL"
        End
      End
    End

    Describe "When: the new scan finds one descendant of the command and, through a stubbed find, one holder of a FIFO"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "Then: [T-01-04-04] - both get the KILL and an unrelated process that ignores TERM does not"
        It "[State] T-NL-RWD-96: the command A and the holder H are dead, the unrelated X is alive"
          export READY='(trap "" TERM; exec sleep 60) > /dev/null 2>&1 &
H=$!
(trap "" TERM; exec sleep 60) > /dev/null 2>&1 &
X=$!
printf "%s\n" "$H" > "$PIDDIR/late"
printf "%s\n" "$X" > "$PIDDIR/decoy"
find() { printf "/proc/%s/fd/1\n" "$H"; }'
          export REPORT='st() { for _ in $(seq 50); do builtin kill -0 "$1" 2> /dev/null || break; command sleep 0.02; done; builtin kill -0 "$1" 2> /dev/null && printf alive || printf dead; }
printf "|A=%s|H=%s|X=%s" "$(st "$CHILD_PID")" "$(st "$H")" "$(st "$X")"'
          When call run_kill_case '' 'exec sh -c "trap \"\" TERM; while :; do :; done"'
          The output should equal "KILL_SENT=1|A=dead|H=dead|X=alive"
        End
      End
    End

    Describe "When: stop_relays stops live relays"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "Then: [T-01-05-01] - the relays are stopped first, then the tree is collected, then the KILL is sent"
        It "[Normal] T-NL-RWD-97: the order is -STOP collect -KILL"
          When call run_order_case 'command sleep 60 > /dev/null 2>&1 &
RELAY_PIDS=("$!")'
          The output should equal "ORDER=-STOP collect -KILL "
        End
      End

      Describe "Then: [T-01-05-03] - relays that are already gone get neither STOP nor KILL"
        It "[Edge] T-NL-RWD-99: no signal is sent to the ended relays"
          When call run_order_case 'command sleep 0 &
RELAY_PIDS=("$!")
wait "$!"'
          The output should equal "ORDER="
        End
      End

      Describe "Then: [T-01-05-03] - a relay pid that now belongs to an unrelated process is not signalled"
        It "[Edge] T-NL-RWD-99-01: unit example of the guard: the unrelated orphan holding a relay pid gets neither STOP nor KILL"
          When call run_order_case '(command sleep 60 > /dev/null 2>&1 & echo $! > "$PIDDIR/decoy")
command sleep 0.2
RELAY_PIDS=("$(< "$PIDDIR/decoy")")' 'printf "|DECOY=%s" "$(builtin kill -0 "$(< "$PIDDIR/decoy")" 2> /dev/null && echo alive || echo dead)"'
          The output should equal "ORDER=|DECOY=alive"
        End
      End

      Describe "Then: [T-01-01-01] - a ps that prints nothing after the STOP does not leave a relay stopped"
        It "[Normal] T-NL-RWD-98-01: the relays and their dd are dead and none is in the stopped state"
          export PS_EMPTY=1
          When call run_stopped_case 'printf "R1=%s|R2=%s|D1=%s|D2=%s" "$(st "${RELAY_PIDS[0]}")" "$(st "${RELAY_PIDS[1]}")" "$(st "$(< "$PIDDIR/dd1")" 150)" "$(st "$(< "$PIDDIR/dd2")" 150)"'
          The output should equal "R1=dead|R2=dead|D1=dead|D2=dead"
        End
      End

      Describe "Then: [T-01-01-02] - a relay that cannot be killed gets CONT, so it is not left stopped"
        It "[Error] T-NL-RWD-98-02: one CONT call is made and both relays are running, not stopped"
          export FAIL_KILL=1
          When call run_stopped_case 'printf "R1=%s|R2=%s|CONT=%s" "$(st "${RELAY_PIDS[0]}")" "$(st "${RELAY_PIDS[1]}")" "$(grep -c -e "^-CONT" "$LOG")"'
          The output should equal "R1=running|R2=running|CONT=1"
        End
      End
    End

    Describe "When: stop_command runs while the command is alive and a stubbed ps names its parent"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "Then: [T-01-02-01] - a command that is a child of this shell is walked and stopped as before"
        It "[Normal] T-NL-RWD-98-03: unit example of the guard: the command is walked and TERM is sent, the command is dead"
          export PS_PARENT=self
          When call run_stop_case "$_READY_STUB_PS" 'printf "|C=%s" "$(state_of "$CHILD_PID")"'
          The output should equal "RC=0|WALKS=3|SIGNALS=1|C=dead"
        End
      End

      Describe "Then: [T-01-02-02] - a command pid whose parent is another process was reused: nothing is walked or signalled"
        It "[Error] T-NL-RWD-98-04: unit example of the guard: the process with the reused pid is alive, nothing is walked or signalled"
          export PS_PARENT=1
          When call run_stop_case "$_READY_STUB_PS" 'printf "|C=%s" "$(builtin kill -0 "$CHILD_PID" 2> /dev/null && echo alive || echo dead)"'
          The output should equal "RC=0|WALKS=0|SIGNALS=0|C=alive"
        End
      End
    End

    Describe "When: keep_tied filters a snapshot pid whose parent is this shell itself (a stubbed ps)"
      Describe "Then: [T-01-02-03] - without an allowed root the pid is dropped, with the root given by the relay stop it is kept"
        It "[Edge] T-NL-RWD-98-05: unit example of the snapshot filter: the transient child is dropped with no argument and kept with \$\$"
          When call run_keep_case
          The output should equal "NOARG=0|ROOT=1"
        End
      End
    End

    Describe "When: a dd is forked right before the relays are stopped (a real race, with the real collect_tree and kill)"
      BeforeEach setup_pids
      AfterEach cleanup_pids

      Describe "Then: [T-01-05-02] - the collect after the STOP finds the dd and the KILL reaches it"
        It "[Error] T-NL-RWD-98: the relay and the dd forked just before the kill -STOP are both dead"
          When call run_race_case
          The output should equal "RELAY=dead|DD=dead"
        End
      End
    End

    Describe "When: the collect after the STOP finds a dd"
      Describe "Then: [T-01-02-04] - the dd is killed together with the relay in a single pass"
        It "[State] T-NL-RWD-62: one pass ran, the dd and the relay are dead"
          When call run_relay_case '((CT == 1)) && TARGET_PIDS+=("$LATE")'
          The output should equal "PASSES=1|RELAY=dead|LATE=dead"
        End
      End
    End
  End

  Describe "Given: a PATH that lacks one of the commands the wrapper needs"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: dd is hidden"
      Describe "Then: [T-01-03-02] - one error line names dd, the exit status is 1, no directory is created and the command never runs"
        It "[Error] T-NL-RWD-64: prints run-watched.sh: required command not found: dd, exits 1, leaves no directory and does not run the command"
          When call run_without_command dd
          The output should equal "1|run-watched.sh: required command not found: dd|0|not-run"
        End
      End
    End

    Describe "When: mkfifo is hidden"
      Describe "Then: [T-01-03-03] - one error line names mkfifo and the exit status is 1"
        It "[Error] T-NL-RWD-65: prints run-watched.sh: required command not found: mkfifo and exits 1"
          When call run_without_command mkfifo
          The output should start with "1|run-watched.sh: required command not found: mkfifo|"
        End
      End
    End

    Describe "When: ps is hidden"
      Describe "Then: [T-01-03-04] - one error line names ps and the exit status is 1"
        It "[Error] T-NL-RWD-66: prints run-watched.sh: required command not found: ps and exits 1"
          When call run_without_command ps
          The output should start with "1|run-watched.sh: required command not found: ps|"
        End
      End
    End
  End

  Describe "Given: the header of run-watched.sh"
    Describe "When: it is read for how the command's tree is stopped"
      Describe "Then: [T-01-01-01] - it states that the tree is stopped by pid on every host"
        It "[Normal] T-NL-RWD-88-01: the header says the process tree is stopped by pid on every host"
          When call header_text
          The output should include "the command's process tree is stopped by pid on every host"
        End
      End
    End

    Describe "When: it is read for the limits of the stop by pid"
      Describe "Then: [T-01-03-01] - it states what is not signalled and what may be missed"
        It "[Normal] T-NL-RWD-88-03: the header says a process that outlives the command, has no parent and holds no pipe is not signalled"
          When call header_text
          The output should include "a process that outlives the command, whose parent has exited, and that holds none of the wrapper's FIFOs is not signalled"
          The output should not include "on the path without setsid"
          The output should include "it cannot be told from a reused pid"
          The output should include "this includes children that would die on TERM"
        End
        It "[Normal] T-NL-RWD-88-02: the header says a process forked in the last second before the command exits may be missed"
          When call header_text
          The output should include "A process forked in the last second before the command exits may be missed"
          The output should not include "Without setsid anything forked"
        End
      End
    End

    Describe "When: it is read for the removed word"
      Describe "Then: [T-01-02-01] - the word setsid is not in the header"
        It "[Error] T-NL-RWD-88-04: the header does not contain setsid"
          When call header_text
          The output should not include "setsid"
        End
      End
    End

    Describe "When: it is read for the status line and the idle clock"
      Describe "Then: [T-01-05-02] - it states the interleave of a status line and that --idle counts whole seconds"
        It "[Normal] T-NL-RWD-96-07: the header has the sentences on the interleave and on whole seconds"
          When call header_text
          The output should include "a status line written by the wrapper can interleave in the middle of a partial stderr line of the command"
          The output should include "--idle is measured in whole seconds (SECONDS)"
        End
      End
    End
  End

  Describe "Given: a consumer of the wrapper's stdout that does not read"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it does not read for longer than --idle 2 while the command writes 1 MB"
      Describe "Then: [T-01-04-02] - the stall looks like silence: the wrapper ends with 124 and the message"
        It "[Error] T-NL-RWD-69: exits 124 with the killed message"
          When call run_slow_reader 5 2
          The output should start with "124|"
          The output should include "[watch] head: no output for 2s, killed"
        End
      End
    End

    Describe "When: it reads after 1 s with --idle 3"
      Describe "Then: [T-01-04-03] - the wrapper exits 0 and prints no killed message"
        It "[Edge] T-NL-RWD-70: exits 0 with an empty stderr"
          When call run_slow_reader 1 3
          The output should equal "0|"
        End
      End
    End
  End

  Describe "Given: the helper cleanup_pids and a pid file of this example"
    BeforeEach setup_pids
    AfterEach cleanup_pids

    Describe "When: the pid file holds the numeric pid of a live process"
      Describe "Then: [T-01-05-01] - the process is killed"
        It "[Normal] T-NL-RWD-71: the process is dead after cleanup_pids"
          When call cleanup_kills_live
          The output should equal "dead"
        End
      End
    End

    Describe "When: the pid file holds the text abc; id"
      Describe "Then: [T-01-05-02] - nothing is killed and nothing is run"
        It "[Error] T-NL-RWD-72: cleanup_pids sends no KILL"
          When call cleanup_kill_count 'abc; id'
          The output should equal "0"
        End
      End
    End

    Describe "When: the pid file holds the numeric pid of a process that has ended"
      Describe "Then: [T-01-05-03] - no KILL is sent"
        It "[Edge] T-NL-RWD-73: cleanup_pids sends no KILL to the dead pid"
          When call cleanup_kill_count_dead
          The output should equal "0"
        End
      End
    End

    Describe "When: the pid file of another example holds a live pid"
      Describe "Then: [T-01-05-04] - that process is not killed"
        It "[State] T-NL-RWD-74: the other example's process is still alive"
          When call cleanup_spares_other
          The output should equal "alive"
        End
      End
    End
  End

  Describe "Given: the helper both_dead and the pid files of this example"
    BeforeEach setup_pids
    AfterEach cleanup_pids

    Describe "When: both pid files hold the pids of ended processes"
      Describe "Then: [T-01-06-01] - both_dead succeeds"
        It "[Normal] T-NL-RWD-75: both_dead returns 0"
          When call run_both_dead "$(dead_pid)" "$(dead_pid)"
          The output should equal "0"
        End
      End
    End

    Describe "When: the pid file grandchild is missing"
      Describe "Then: [T-01-06-02] - both_dead fails instead of passing vacuously"
        It "[Error] T-NL-RWD-76: both_dead returns 1"
          When call run_both_dead "$(dead_pid)" -
          The output should equal "1"
        End
      End
    End

    Describe "When: the pid file grandchild is empty"
      Describe "Then: [T-01-06-03] - both_dead fails"
        It "[Error] T-NL-RWD-77: both_dead returns 1"
          When call run_both_dead "$(dead_pid)" ''
          The output should equal "1"
        End
      End
    End

    Describe "When: the pid file grandchild holds the text abc"
      Describe "Then: [T-01-06-04] - both_dead fails"
        It "[Edge] T-NL-RWD-78: both_dead returns 1"
          When call run_both_dead "$(dead_pid)" abc
          The output should equal "1"
        End
      End
    End
  End

  Describe "Given: a command that leaves a descendant holding the output pipes and exits 7"
    BeforeEach setup_orphan
    AfterEach cleanup_orphan

    Describe "When: it runs under run-watched.sh with --idle 2 and an unrelated sleep runs beside it"
      Describe "Then: [T-01-02-02] - the own descendant is stopped and an unrelated sleep started by the test survives"
        It "[Error] T-NL-RWD-90: prints 7|late=dead|decoy=alive (the test removes the unrelated sleep by its own pid)"
          When call run_orphan_with_decoy
          The output should equal "7|late=dead|decoy=alive"
        End
      End
    End

    Describe "When: it runs and the grandchild of the command does not hold the pipes"
      Describe "Then: [T-01-02-03] - the grandchild collected while the command was alive is stopped after it exited"
        It "[Edge] T-NL-RWD-91: prints 3|late=dead"
          When call run_snapshot_case
          The output should equal "3|late=dead"
        End
      End

      Describe "Then: [T-01-02-04] - the grandchild is stopped and an unrelated sleep started by the test survives"
        It "[State] T-NL-RWD-92: prints 3|late=dead|decoy=alive (the test removes the unrelated sleep by its own pid)"
          When call run_snapshot_case decoy
          The output should equal "3|late=dead|decoy=alive"
        End
      End
    End

    Describe "When: it runs under run-watched.sh with --idle 2 and the descendant holds the pipes"
      Describe "Then: [T-01-02-01] - the wrapper ends within the drain time with status 7 and the line on stdout"
        It "[Normal] T-NL-RWD-81: prints 7|hi|fast"
          When call run_orphan
          The output should equal "7|hi|fast"
        End
      End
    End
  End

  Describe "Given: a command that exits 5 and leaves a subshell that keeps printing every 0.5 s after the drain of 3 s"
    BeforeEach setup_orphan
    AfterEach cleanup_orphan

    Describe "When: it runs under run-watched.sh with --idle 5 on the current PATH"
      Describe "Then: [T-01-07-01] - the wrapper ends with 5, not 124, and the printing subshell is stopped"
        It "[Normal] T-NL-RWD-99-06: prints 5|<x lines>|fast|late=dead"
          When call run_holder_case '(while :; do echo x; sleep 0.5; done) & echo $! > "$1/late"; exit 5'
          The output should start with "5|x x x"
          The output should end with "|fast|late=dead"
        End
      End
    End

    Describe "When: the holder prints for the first time 6 s after the command exited"
      Describe "Then: [T-01-07-03] - the late line is cut at the end of the drain and the wrapper does not wait for it"
        It "[Edge] T-NL-RWD-99-08: prints 0|first|fast|late=dead"
          When call run_holder_case 'echo first; (sleep 6; echo late) & echo $! > "$1/late"'
          The output should equal "0|first|fast|late=dead"
        End
      End
    End
  End

  Describe "Given: a command that starts an orphaned sleep (its parent subshell has exited, no FIFO held) and exits 0"
    BeforeEach setup_orphan
    AfterEach cleanup_orphan

    Describe "When: it runs under run-watched.sh with --idle 5"
      Describe "Then: [T-01-08-01] - the orphaned sleep survives by design, the wrapper ends with the command status and no directory is left"
        It "[Normal] T-NL-RWD-99-09: the detached sleep survives by design (the test kills it by its pid): prints 0|late=alive|0"
          When call run_detached_case
          The output should equal "0|late=alive|0"
        End
      End
    End
  End

  Describe "Given: a command without descendants"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: echo hello runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-03-01] - it ends with status 0 and adds no drain wait"
        It "[Normal] T-NL-RWD-83: prints 0|hello|fast"
          When call run_echo_timed
          The output should equal "0|hello|fast"
        End
      End
    End
  End

  Describe "Given: a command whose name starts with a dash"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: the executable -x (prints ran-x, exits 5) runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-05-01] - the command runs and its status is returned"
        It "[Edge] T-NL-RWD-87-01: prints RC=5|OUT=ran-x|ERR="
          When call run_dash_case
          The output should equal "RC=5|OUT=ran-x|ERR="
        End
      End
    End

    Describe "When: -x a b runs under run-watched.sh with --idle 2 and a stub setsid is first on PATH"
      Describe "Then: [T-01-05-02] - the command gets its arguments as they are and no setsid is run"
        It "[Edge] T-NL-RWD-86-09: prints RC=5|ARGS=a b|CALLS=none"
          When call run_dash_args_case
          The output should equal "RC=5|ARGS=a b|CALLS=none"
        End
      End
    End
  End

  Describe "Given: a descendant that prints a line 1 s after the command exited with 7"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: it runs under run-watched.sh with --idle 2"
      Describe "Then: [T-01-04-01] - the late line is passed through and the status is 7"
        It "[Edge] T-NL-RWD-84: prints 7|late"
          When call run_late_line
          The output should equal "7|late"
        End
      End
    End
  End

  Describe "Given: a copy of the script, a reaped command and a snapshot of its descendants (unit examples of the pid-reuse guard)"
    BeforeEach setup_script_copy
    BeforeEach setup_pids
    AfterEach cleanup_pids
    AfterEach cleanup_stub_copy

    Describe "When: stop_command runs after the command ended on its own"
      Describe "Then: [T-01-01-01] - the descendant collected earlier is stopped and the reaped pid is not walked"
        It "[Normal] T-NL-RWD-85: unit example of the guard: the snapshot child is dead and collect_tree never names the reaped pid"
          When call run_stop_case "$_READY_SNAP" 'printf "|D=%s" "$(state_of "$D")"'
          The output should equal "RC=0|WALKS=0|SIGNALS=1|D=dead"
        End

        It "[Normal] T-NL-RWD-86: SECONDS is not advanced: watch_command marks the command as reaped after it ended on its own"
          export SHOW_REAPED=1
          When call run_watch_case 'OUTPUT_MARK=1:' 'sleep 0.05'
          The output should equal "KILLS=0|STATUS=0|REAPED=1"
        End

        It "[Normal] T-NL-RWD-87: SECONDS is stubbed past the limit: watch_command marks the command as reaped after an idle kill"
          export SHOW_REAPED=1
          When call run_watch_case '((N == 3)) && SECONDS=$((SECONDS + 2)); OUTPUT_MARK=1:' 'sleep 5'
          The output should equal "KILLS=1|STATUS=124|REAPED=1"
        End
      End

      Describe "Then: [T-01-01-02] - an unrelated process that holds the reaped pid is not signalled"
        It "[Error] T-NL-RWD-88: unit example of the guard: the decoy with the reaped command pid is alive, nothing is walked or signalled"
          When call run_stop_case "$_READY_DECOY" 'printf "|DECOY=%s" "$(builtin kill -0 "$D" 2> /dev/null && echo alive || echo dead)"'
          The output should equal "RC=0|WALKS=0|SIGNALS=0|DECOY=alive"
        End
      End

      Describe "Then: [T-01-01-04] - a snapshot pid whose parent is gone is skipped, one under a collected parent is stopped"
        It "[State] T-NL-RWD-89: unit example of the guard: the child of the collected parent is dead, the orphan X was never signalled"
          When call run_stop_case "$_READY_SNAP_STRAY" 'printf "|D=%s|X=%s|X_SIGNALS=%s" "$(state_of "$D")" "$(builtin kill -0 "$X" 2> /dev/null && echo alive || echo dead)" "$(grep -E "^kill -(TERM|KILL)" "$LOG" | grep -cw -- "$X")"'
          The output should equal "RC=0|WALKS=0|SIGNALS=1|D=dead|X=alive|X_SIGNALS=0"
        End
      End

      Describe "Then: [T-01-06-01] - a holder that find missed before and during kill_command is found by the scan after it and killed"
        It "[Normal] T-NL-RWD-99-03: the command and the holder are both dead at the end"
          When call run_stop_case "$_READY_LATE_HOLDER" 'printf "|C=%s|H=%s" "$(state_of "$CHILD_PID")" "$(state_of "$H")"'
          The output should start with "RC=0|"
          The output should end with "|C=dead|H=dead"
        End
      End

      Describe "Then: [T-01-06-02] - without find the scan after kill_command adds nothing, signals nothing and prints nothing"
        It "[Error] T-NL-RWD-99-04: the status is 0, only the TERM for the command was sent, kill printed no error, the command is dead"
          When call run_stop_case "$_READY_NO_FIND" 'printf "|C=%s|KILL_ERRORS=%s" "$(state_of "$CHILD_PID")" "$(grep -c "kill:" "$COPYDIR/stop.err")"'
          The output should start with "RC=0|"
          The output should include "|SIGNALS=1|"
          The output should end with "|C=dead|KILL_ERRORS=0"
        End
      End

      Describe "Then: [T-01-06-04] - find is called once more after kill_command ended, and nothing holds the FIFOs so nothing is signalled by it"
        It "[State] T-NL-RWD-99-05: one find call and no KILL after the end of kill_command"
          When call run_stop_case "$_READY_FIND_LOG" 'printf "|FIND_AFTER=%s|KILL_AFTER=%s" "$(sed -n "/^KC-END/,\$p" "$LOG" | grep -c "^find")" "$(sed -n "/^KC-END/,\$p" "$LOG" | grep -c "^kill -KILL")"'
          The output should start with "RC=0|"
          The output should end with "|FIND_AFTER=1|KILL_AFTER=0"
        End
      End
    End
  End

  Describe "Given: a command that fails at once (it cannot start, or exits with an error), run with --idle 60"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase

    Describe "When: the command name exists nowhere (one run shared by the examples of this group)"
      BeforeAll run_not_found_once
      Describe "Then: [T-01-01-01] - the status is 127, stdout is empty, stderr names the command and has no killed message"
        It "[Error] T-NL-RWD-92-01: prints RC=127 and OUT=0, the error line names the command, no killed and no [watch] line"
          When call shared_report "$NOT_FOUND_REPORT"
          The line 1 of output should start with "RC=127|"
          The line 1 of output should include "|OUT=0|"
          The output should include "deckrd-no-such-cmd-92"
          The output should not include "killed"
          The output should not include "[watch]"
        End
      End

      Describe "Then: [T-01-01-02] - it ends within 5 s of the 60 s idle limit and leaves no directory behind"
        It "[Error] T-NL-RWD-92-02: prints FAST=yes and DIRS=0 in the report"
          When call shared_report "$NOT_FOUND_REPORT"
          The line 1 of output should include "|FAST=yes|"
          The line 1 of output should end with "|DIRS=0"
        End
      End
    End

    Describe "When: the command is a file without the execute right"
      Describe "Then: [T-01-02-01] - the status is 126, stderr has the error line and no killed message"
        It "[Error] T-NL-RWD-92-03: prints RC=126, the error line names the file, no killed"
          Skip if "the file system ignores the mode bit" mode_bit_ignored
          When call run_noexec_failure
          The line 1 of output should start with "RC=126|"
          The line 1 of output should include "|FAST=yes|"
          The output should include "noexec.sh"
          The output should not include "killed"
        End
      End
    End

    Describe "When: the command starts and exits 3"
      Describe "Then: [T-01-03-01] - its own status 3 is kept, not 126, 127 or 124, and there is no killed message"
        It "[FN check] T-NL-RWD-92-04: prints RC=3 and no killed"
          When call run_start_failure sh -c 'exit 3'
          The line 1 of output should start with "RC=3|"
          The output should not include "killed"
        End
      End
    End
  End

  Describe "Given: a command that ends far before --interval or is unusual in its output (fake commands, --idle 2)"
    Describe "When: it exits with 3 right after printing hi"
      Describe "Then: [T-01-01-01] - hi passes through, no status line or other output is added and the exit status is its own"
        It "[Edge] T-NL-RWD-91-01: prints only hi, writes nothing on stderr and exits 3"
          When run command bash "$_SCRIPT" --idle 2 -- sh -c 'echo hi; exit 3'
          The output should equal "hi"
          The error should equal ""
          The status should equal 3
        End
      End
    End

    Describe "When: it writes only to stderr, never to stdout, for longer than --idle"
      Describe "Then: [T-01-01-02] - stderr output counts as activity, so it is not killed"
        It "[Edge] T-NL-RWD-91-02: exits 0, stdout is empty and stderr has no killed message"
          When run command bash "$_SCRIPT" --idle 2 -- sh -c 'for i in 1 2 3 4; do echo x >&2; sleep 1; done'
          The status should equal 0
          The output should equal ""
          The error should not include "killed"
        End
      End
    End

    Describe "When: it writes x without a newline every second for longer than --idle"
      Describe "Then: [T-01-01-03] - output without a trailing newline counts as activity, so it is not killed"
        It "[Edge] T-NL-RWD-91-03: exits 0, stdout is xxxx and stderr has no killed message"
          When run command bash "$_SCRIPT" --idle 2 -- sh -c 'for i in 1 2 3 4; do printf x; sleep 1; done'
          The status should equal 0
          The output should equal "xxxx"
          The error should not include "killed"
        End
      End
    End
  End

  Describe "Given: a copy of the script and a live command that is a child of the shell and has one descendant (setsid is not used)"
    BeforeEach setup_script_copy
    BeforeEach setup_pids
    AfterEach cleanup_pids
    AfterEach cleanup_stub_copy
    Describe "When: snapshot_tick is called once"
      Describe "Then: [T-01-02-01] - SNAP_PIDS holds the descendants without the command"
        It "[State] T-NL-RWD-91-04: SNAP_PIDS is the descendant pid alone, the command pid is not in it"
          When call run_tick_case
          The output should start with "FIRST=descendant-only|"
        End
      End
    End

    Describe "When: snapshot_tick is called a second time and its walk finds nothing"
      Describe "Then: [T-01-02-02] - SNAP_PIDS stays as the first call left it"
        It "[State] T-NL-RWD-91-05: SNAP_PIDS is unchanged after the empty walk"
          When call run_tick_case
          The output should end with "|SECOND=unchanged"
        End
      End
    End
  End

  Describe "Given: a copy of the script with walk_command stubbed to count its calls"
    BeforeEach setup_script_copy
    AfterEach cleanup_stub_copy
    Describe "When: snapshot_tick is called six times in a row from a fresh counter with TICKS_PER_SEC at 5"
      Describe "Then: [T-01-12-01] - the descendant walk runs once a second, on calls 1 and 6 only"
        It "[Edge] T-NL-RWD-86-01: walks twice, not on every call"
          When call run_throttle_case
          The output should equal "WALKS=2"
        End
      End
    End
  End

  Describe "Given: a stub setsid first on PATH that records every call"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase
    Describe "When: the wrapper runs 'sh -c 'echo hi; exit 3''"
      Describe "Then: [T-01-01-01] - the stub is never run, hi passes through and the exit status is 3"
        It "[Normal] T-NL-RWD-89-01: prints RC=3 and OUT=hi, the stub setsid was never called"
          When call run_stub_setsid_case
          The output should equal "RC=3|OUT=hi|CALLS=none"
        End
      End
    End
  End

  Describe "Given: a stub setsid first on PATH that records every call, and the wrapper ends on an error path"
    BeforeEach setup_tmpbase
    BeforeEach setup_pids
    AfterEach cleanup_pids
    AfterEach cleanup_tmpbase
    Describe "When: the wrapper ends on the error path <path> (bad option, no command, not found, not executable, idle kill, INT, TERM)"
      Describe "Then: [T-01-01-01] - the stub setsid is never called and the status is the one of the path, with no directory and no process left"
        Parameters
          badopt 2
          nocmd 2
          notfound 127
          noexec 126
          idle 124
          int 130
          term 143
        End
        It "[Error] T-NL-RWD-86-02: path $1: prints RC=$2, CALLS=none, DIRS=0 and ALIVE=none"
          Skip if "the file system ignores the mode bit" noexec_mode_ignored "$1"
          When call run_stub_setsid_error_case "$1"
          The output should start with "RC=$2|CALLS=none|"
          The output should end with "|DIRS=0|ALIVE=none"
        End
      End
    End
  End

  Describe "Given: a command line with a bad or unusual option input (fake commands, TMPDIR in a fresh dir)"
    BeforeEach setup_tmpbase
    AfterEach cleanup_tmpbase
    Describe "When: --idle is followed directly by --"
      Describe "Then: [T-01-04-01] - the -- is taken as the value of --idle and rejected, nothing is made or run"
        It "[Error] T-NL-RWD-91-07: '--idle -- -- cmd' gives 'invalid value for --idle: --' and the usage, with no side effect"
          When call run_rejected --idle -- -- sh -c "$_MARK"
          The output should equal "$(rejected_report 'invalid value for --idle: --')"
        End
      End
    End

    Describe "When: the value is joined to the option with ="
      Describe "Then: [T-01-04-02] - --idle=5 is an unknown option (the = form is unsupported), nothing is made or run"
        It "[Error] T-NL-RWD-91-08: '--idle=5 -- cmd' gives 'unknown option: --idle=5' and the usage, with no side effect"
          When call run_rejected --idle=5 -- sh -c "$_MARK"
          The output should equal "$(rejected_report 'unknown option: --idle=5')"
        End
      End
    End

    Describe "When: --label is given an empty value"
      Describe "Then: [T-01-04-03] - it is accepted and the status line falls back to the command name"
        It "[Edge] T-NL-RWD-91-09: '--label '' --interval 1 -- sleep 2' exits 0 and the status line is '[watch] sleep: running'"
          When call run_accepted --label '' --interval 1 -- sleep 2
          The output should start with "RC=0|OUT=|ERR=[watch] sleep: running "
          The output should not include "[watch] : "
        End
      End
    End

    Describe "When: --idle and --interval are both invalid"
      Describe "Then: [T-01-04-04] - only --idle is reported (it is checked first), nothing is made or run"
        It "[Error] T-NL-RWD-91-10: '--idle 0 --interval abc -- cmd' gives 'invalid value for --idle: 0' and the usage, with no side effect"
          When call run_rejected --idle 0 --interval abc -- sh -c "$_MARK"
          The output should equal "$(rejected_report 'invalid value for --idle: 0')"
        End
      End
    End
  End

  Describe "Given: a copy of the script whose read_ps lists a descendant on the first read and only the command on later reads"
    BeforeEach setup_script_copy
    AfterEach cleanup_stub_copy
    Describe "When: walk_command checks that the command is a child of the shell and collects its tree"
      Describe "Then: [T-01-05-01] - the tree is built from the table that was checked, with one read of the process table"
        It "[State] T-NL-RWD-91-11: read_ps is called once and TARGET_PIDS holds the command and the descendant of that table"
          When call run_walk_case
          The output should equal "READS=1|TARGET=4242 99991"
        End
      End
    End
  End

  Describe "Given: a copy of the script and PS_REUSE=1 exported in the environment of the caller"
    BeforeEach setup_script_copy
    AfterEach cleanup_stub_copy
    Describe "When: kill_command, kill_relay_tree and add_pipe_holders are called with a counting read_ps"
      Describe "Then: [T-01-01-02] - kill_relay_tree uses the fresh process table, not the stale one pre-seeded in the table"
        It "[State] T-NL-RWD-90-03: kill_relay_tree signals the pids of the fresh table (99991), not those of the stale one (77777)"
          When call run_reuse_case kr
          The output should equal "KILLED=4242 99991"
        End
      End
      Describe "Then: [T-01-01-03] - add_pipe_holders uses the fresh process table, not the stale one pre-seeded in the table"
        It "[State] T-NL-RWD-90-04: add_pipe_holders adds the holder 99991 because the fresh table does not list it under the relay"
          When call run_reuse_case aph
          The output should equal "TARGET=99991"
        End
      End
      Describe "Then: [T-01-01-01] - PS_REUSE is initialised to empty whatever the caller had, so collect_tree reads the table"
        Parameters
          unset
          empty
        End
        It "[Normal] T-NL-RWD-90-05: with PS_REUSE $1 in the caller, PS_REUSE is empty after sourcing and collect_tree reads once"
          When call run_reuse_case init "$1"
          The output should equal "PS_REUSE=[]|READS=1"
        End
      End
    End
  End

  Describe "Given: the header of run-watched.sh (the sentences added after the reviews)"
    Describe "When: it is read for the drain, the idle limit, the clock and the = form"
      Describe "Then: [T-01-06-01] - it states the four sentences and no process group sentence"
        It "[Edge] T-NL-RWD-88-05: the header has the four sentences and no process group stop"
          When call header_text
          The output should include "the drain is bounded by 3 to about 4 s"
          The output should include "killed when more than --idle seconds"
          The output should include "SECONDS follows the wall clock"
          The output should include "a forward step of the clock can make a quiet command look idle"
          The output should include "the = form (--idle=5) is not supported"
          The output should not include "every member of the process group is stopped"
          The output should not include "process group"
        End
      End
    End
  End
End
