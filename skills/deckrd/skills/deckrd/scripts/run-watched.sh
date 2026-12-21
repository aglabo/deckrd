#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/run-watched.sh
# @(#) : run a command and pass its output and exit status through
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file run-watched.sh
# @brief Run a command, passing its stdout, stderr and exit status through
# @description
#   Usage: run-watched.sh [--idle SEC] [--interval SEC] [--label NAME] -- <command> [args...]
#   Defaults: idle 180 s, interval 10 s.
#   The value follows the flag as its own argument (--idle 5); the = form (--idle=5) is not supported and is an unknown option.
#   The idle limit can also come from the environment variable DECKRD_WATCH_IDLE (seconds), read once at start; --idle SEC
#   wins over it, and with neither the default 180 s applies. An empty DECKRD_WATCH_IDLE counts as unset (the default 180 s).
#   --idle and --interval take whole seconds, a positive integer of 1 to 999999999 without sign or leading zero
#   (^[1-9][0-9]{0,8}$, so bash arithmetic never wraps); the value is checked once, after the arguments were parsed, so the
#   flag and DECKRD_WATCH_IDLE are covered in one place and a bad one is reported before anything is created or run. A bad option, a flag without its value, a missing -- and a missing
#   command are reported the same way: the message on stderr (run-watched.sh: <message>), then the usage, exit status 2.
#   It must run on Git Bash (Windows) and Linux/WSL.
#   Every file it creates (FIFOs, one chunk-counter marker and one dd scratch file per stream) lives in
#   ${TMPDIR:-/tmp}/run-watched.<hash>, a per-process directory (mode 700, made under umask 077) named with
#   generate_hash 8 from libs/naming.lib.sh. The output is never copied: the directory stays a few KB for any amount
#   of output. The directory is removed on a normal exit, an idle kill, INT and TERM; the command's process group
#   or tree is stopped first (TERM, 5 s, then KILL). It needs dd, mkfifo and ps besides bash (checked first; a missing one gives exit 1).
#   The idle time is measured on output that was delivered: the marker moves after a chunk was written to the wrapper's
#   own stdout. A stalled consumer that does not read for the whole idle time looks like silence, so the command is
#   killed and the wrapper exits 124. This is intended.
#   --idle is measured in whole seconds (SECONDS), not in loop ticks: the command is killed when more than --idle seconds
#   have passed since its last output (strictly more, because SECONDS has a 1 s granularity, so a kill never comes before
#   --idle seconds of real silence). The poll stays at 0.2 s. SECONDS follows the wall clock, so a forward step of the clock
#   can make a quiet command look idle (for example after a resume from sleep).
#   Note that a status line written by the wrapper can interleave in the middle of a partial stderr line of the command,
#   because it goes straight to the wrapper's own stderr.
#   After the command has exited, the relays get POST_EXIT_DRAIN_SEC seconds (3) of real time to deliver what a descendant
#   that still holds the pipes writes; the drain also ends when nothing was delivered for --idle seconds (both in whole
#   seconds, counted the same way), so the drain is bounded by 3 to about 4 s of real time. The drain idle time counts from
#   the start of the drain, so the total silence can reach --idle plus the drain time.
#   Then the remaining descendants are stopped and the wrapper exits with the command's own status. With setsid only the
#   process group is signalled, and only while it has members. Without setsid the descendants collected once a second
#   while the command was alive are used (a pid of the command itself is never walked after it was reaped, because it may
#   have been reused), each only if it is still a child of a collected parent, and every process holding the FIFOs is
#   found through /proc. Before KILL the scan is made again and only its result is signalled, and after the stop the
#   FIFOs are scanned once more.
#   Limits: on the path without setsid a process that outlives the command, whose parent has exited, and that holds none of
#   the wrapper's FIFOs is not signalled (it cannot be told from a reused pid); this includes children that would die on
#   TERM. The walk of the command's tree starts only while the command is still a child of this shell. Without setsid
#   anything forked in the last second before the command exits may be missed. With setsid every member of the process group is stopped, which
#   excludes descendants that left the group themselves (a new session or group).
#
# @example
#   bash run-watched.sh --idle 2 -- echo hello   # -> hello
#
# @exitcode 2 Invalid usage: unknown option, flag without value, invalid --idle, --interval or DECKRD_WATCH_IDLE value, missing -- or no command; nothing was run or created
# @exitcode 124 The command was silent for --idle seconds and was killed
# @exitcode 126 The command was found but could not be executed (for example no execute right); the error is written to stderr and no idle kill is reported
# @exitcode 127 The command was not found; the error is written to stderr, the status is not 124 and no killed message is printed
# @exitcode 130 INT received
# @exitcode 143 TERM received
# @exitcode * The exit status of the command
#
# @author atsushifx
# @version 0.1.0
# @license MIT

set -uo pipefail

IDLE_SEC=${DECKRD_WATCH_IDLE:-180}
IDLE_SRC=DECKRD_WATCH_IDLE
INTERVAL_SEC=10
LABEL=''
CMD=()
TICK_SEC=0.2
TICKS_PER_SEC=5
KILL_GRACE_SEC=5
RELAY_DRAIN_TICKS=5
POST_EXIT_DRAIN_SEC=3
USAGE='Usage: run-watched.sh [--idle SEC] [--interval SEC] [--label NAME] -- <command> [args...]'
STATUS=0
WATCH_DIR=''
OUTPUT_MARK=''
MKDIR_RETRIES=10
CHILD_PID=''
CHILD_REAPED=0
SNAP_PIDS=()
SNAP_TICK=0
KILL_TARGET=''
RELAY_PIDS=()
CLEANED=0
START_SEC=0
ACTIVITY_SEC=0
STATUS_SEC=0
PS_REUSE=''

#
# @description Find the script directory and source libs/naming.lib.sh; runs before anything is created
#   The directory comes from parameter expansion, not dirname: a bare file name has no slash, and PATH may be restricted
# @set _SCRIPT_DIR The absolute directory of this script
# @stderr run-watched.sh: cannot load <path> when the directory or the library is unusable
# @exitcode 0 on success, 1 when the library cannot be loaded
#
load_libs() {
  local dir=${BASH_SOURCE[0]%/*}
  [[ $dir == "${BASH_SOURCE[0]}" ]] && dir=.
  _SCRIPT_DIR=$(CDPATH='' cd -- "$dir" 2> /dev/null && pwd)
  # shellcheck source=libs/naming.lib.sh disable=SC1091
  [[ -n $_SCRIPT_DIR ]] && source "${_SCRIPT_DIR}/libs/naming.lib.sh" 2> /dev/null && return 0
  printf 'run-watched.sh: cannot load %s/libs/naming.lib.sh\n' "${_SCRIPT_DIR:-$dir}" >&2
  return 1
}

load_libs || exit 1

#
# @description Print an error message and the usage on stderr, then exit 2; nothing has been created yet when it is called
# @arg $1 string The message, printed after "run-watched.sh: "
# @stderr run-watched.sh: <message>, then the usage line
# @exitcode 2 always
#
die_usage() {
  printf 'run-watched.sh: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

#
# @description Stop with the usage when an option that takes a value has none (it is the last argument)
# @arg $1 int The number of arguments left, the option included
# @arg $2 string The option name, printed with %q so one error line is all that is written
# @exitcode 0 when a value follows, 2 (through die_usage) otherwise
#
need_value() {
  local msg
  (($1 >= 2)) && return 0
  printf -v msg '%q requires a value' "$2"
  die_usage "$msg"
}

#
# @description Store the value of one option that takes a value
# @arg $1 string The option name: --idle, --interval or --label
# @arg $2 string The value
# @set IDLE_SEC Seconds without output before the command is judged idle
# @set IDLE_SRC The name shown in the error for IDLE_SEC: --idle once the flag was given
# @set INTERVAL_SEC Seconds between checks
# @set LABEL Name shown in the status lines
# @exitcode 0 always
#
set_option() {
  case "$1" in
    --idle) IDLE_SEC=$2 IDLE_SRC=--idle ;;
    --interval) INTERVAL_SEC=$2 ;;
    --label) LABEL=$2 ;;
  esac
}

#
# @description Stop with the usage for an argument before `--` that is not an option of the wrapper
# @arg $1 string The argument: one starting with - is an unknown option (printed with %q, so a newline or an ESC in it
#   stays on one line and harmless), any other means `--` is missing
# @exitcode 2 always (through die_usage)
#
reject_arg() {
  local msg
  if [[ $1 == -* ]]; then
    printf -v msg 'unknown option: %q' "$1"
    die_usage "$msg"
  fi
  die_usage "missing -- before the command"
}

#
# @description Take the command from what follows the options: `--`, then at least one word
# @arg $@ string The arguments left after the options
# @set CMD The command and its arguments
# @exitcode 0 on success, 2 (through die_usage) when `--` is missing
#
split_command() {
  [[ ${1:-} == -- ]] || die_usage "missing -- before the command"
  shift
  (($# > 0)) || die_usage "no command after --"
  CMD=("$@")
}

#
# @description Parse the options up to `--`; the rest is the command
# @arg $@ string The command line arguments
# @set IDLE_SEC Seconds without output before the command is judged idle
# @set IDLE_SRC The name shown in the error for IDLE_SEC: --idle once the flag was given
# @set INTERVAL_SEC Seconds between checks
# @set LABEL Name shown in the status lines
# @set CMD The command and its arguments
# @exitcode 0 on success, 2 (through die_usage) for an unknown option, a missing value, a missing -- or no command
#
parse_args() {
  while [[ $# -gt 0 && $1 != -- ]]; do
    case "$1" in
      --idle | --interval | --label)
        need_value "$#" "$1"
        set_option "$1" "$2"
        shift 2
        ;;
      *) reject_arg "$1" ;;
    esac
  done
  split_command "$@"
}

#
# @description Relay one stream unchanged, one chunk at a time, and record that a chunk arrived
#   Each pass copies one read() worth of bytes with dd (byte-exact, no newline handling), then overwrites the
#   marker file with the chunk count. The marker stays a few bytes however much output passes.
#   dd reports "0+0 records in" at end of input; any other first line that is not a record count also ends the loop
# @arg $1 string FIFO to read
# @arg $2 string Marker file holding the chunk count
# @arg $3 string Scratch file for the dd status
# @stdout The bytes read from the FIFO
# @exitcode 0 always
#
relay() {
  local n=0 recs=''
  exec 3< "$1"
  while :; do
    dd bs=65536 count=1 <&3 2> "$3"
    read -r recs < "$3"
    [[ $recs == [0-9]*+[0-9]* && $recs != 0+0* ]] || break
    printf '%d\n' "$((++n))" > "$2"
  done
}

#
# @description Start the command with each stream relayed through a FIFO by relay, which records only that output arrived
#   The marker, scratch and FIFO files are created under umask 077, so they are private even where chmod does nothing
# @set WATCH_DIR Per-process directory (made by make_watch_dir) holding the FIFOs and the markers
# @set CHILD_PID Process id of the command
# @set KILL_TARGET Argument for kill: the command's process group when setsid exists, else its pid
# @set RELAY_PIDS Process ids of the two relays
# @exitcode 0 always
#
start_command() {
  (
    umask 077
    : > "${WATCH_DIR}/out.mark"
    : > "${WATCH_DIR}/out.dd"
    : > "${WATCH_DIR}/err.mark"
    : > "${WATCH_DIR}/err.dd"
    mkfifo "${WATCH_DIR}/out.fifo" "${WATCH_DIR}/err.fifo"
  )
  relay "${WATCH_DIR}/out.fifo" "${WATCH_DIR}/out.mark" "${WATCH_DIR}/out.dd" &
  RELAY_PIDS=("$!")
  relay "${WATCH_DIR}/err.fifo" "${WATCH_DIR}/err.mark" "${WATCH_DIR}/err.dd" >&2 &
  RELAY_PIDS+=("$!")
  local launcher=()
  command -v setsid > /dev/null 2>&1 && launcher=(setsid --)
  "${launcher[@]+"${launcher[@]}"}" "${CMD[@]}" > "${WATCH_DIR}/out.fifo" 2> "${WATCH_DIR}/err.fifo" &
  CHILD_PID=$!
  KILL_TARGET=$CHILD_PID
  [[ ${#launcher[@]} -gt 0 ]] && KILL_TARGET="-${CHILD_PID}"
}

#
# @description Read the chunk counters of both streams; they change whenever the command writes output
#   Only builtins run here, so a tick forks nothing
# @set OUTPUT_MARK The two counters joined by a colon
# @exitcode 0 always
#
read_marks() {
  local out='' err=''
  read -r out < "${WATCH_DIR}/out.mark"
  read -r err < "${WATCH_DIR}/err.mark"
  OUTPUT_MARK="${out}:${err}"
}

#
# @description Read the process table: PID is field 2 and PPID field 3 of `ps -ef`, which Git Bash and Linux share
# @set PS_PIDS The process ids
# @set PS_PPIDS The parent process id of each entry of PS_PIDS
# @exitcode 0 always
#
read_ps() {
  local _uid pid ppid
  PS_PIDS=()
  PS_PPIDS=()
  while read -r _uid pid ppid _; do
    PS_PIDS+=("$pid")
    PS_PPIDS+=("$ppid")
  done < <(ps -ef 2> /dev/null)
}

#
# @description Collect the given pids and the pids of all their descendants, parents first
#   The process table is read fresh unless PS_REUSE is set for the call: walk_command sets it so that the tree is built
#   from the table it has just checked, not from a second read taken a moment later
# @arg $@ string The root pids
# @env PS_REUSE When non-empty the table of the last read_ps is used as it is; initialised to empty with the globals, so a value
#   exported by the caller never reaches a call that does not set it itself
# @set TARGET_PIDS The pids to stop
# @exitcode 0 always
#
collect_tree() {
  local i=0 j
  [[ -n ${PS_REUSE:-} ]] || read_ps
  TARGET_PIDS=("$@")
  while ((i < ${#TARGET_PIDS[@]})); do
    for j in "${!PS_PIDS[@]}"; do
      [[ ${PS_PPIDS[j]} == "${TARGET_PIDS[i]}" ]] && TARGET_PIDS+=("${PS_PIDS[j]}")
    done
    ((i++))
  done
}

#
# @description Find the parent of a process in the table read by read_ps
# @arg $1 string The pid
# @set PARENT_PID The parent pid; empty when the pid is not in the table
# @exitcode 0 always
#
parent_of() {
  local j
  PARENT_PID=''
  for j in "${!PS_PIDS[@]}"; do
    [[ ${PS_PIDS[j]} == "$1" ]] && PARENT_PID=${PS_PPIDS[j]}
  done
}

#
# @description Keep in TARGET_PIDS only the pids that are still children of a pid of the list or of the allowed root
#   A pid collected earlier whose parent link is gone may have been reused by an unrelated process, so it is dropped.
#   The relay stop passes this shell ($$) as the root; the snapshot filter passes none, so a pid whose parent is the
#   wrapper itself (a transient child) is dropped
# @arg $1 string (optional) The pid whose children are kept too; without it only the list counts
# @set TARGET_PIDS The pids that passed the check
# @exitcode 0 always
#
keep_tied() {
  local list=" ${TARGET_PIDS[*]-} " kept=() pid root=${1:--}
  read_ps
  for pid in "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}"; do
    parent_of "$pid"
    [[ -n $PARENT_PID && ($PARENT_PID == "$root" || $list == *" $PARENT_PID "*) ]] && kept+=("$pid")
  done
  TARGET_PIDS=("${kept[@]+"${kept[@]}"}")
}

#
# @description Add to TARGET_PIDS the processes that hold one of this wrapper's FIFOs, except the relays and their dd
#   This finds descendants that were orphaned when the command exited, which the tree under the command pid no longer
#   reaches (a reused command pid cannot mislead it: the FIFO path is unique to this wrapper). It reads /proc/<pid>/fd
#   with find (Linux, WSL and Git Bash); without /proc or find it adds nothing
# @set TARGET_PIDS The previous list plus the holders
# @exitcode 0 always
#
add_pipe_holders() {
  command -v find > /dev/null 2>&1 || return 0
  local keep=("${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}") pid skip
  collect_tree "${RELAY_PIDS[@]+"${RELAY_PIDS[@]}"}"
  skip=" ${TARGET_PIDS[*]} "
  TARGET_PIDS=("${keep[@]+"${keep[@]}"}")
  while IFS=/ read -r _ _ pid _; do
    [[ $skip == *" $pid "* ]] || TARGET_PIDS+=("$pid")
  done < <(find /proc/[0-9]*/fd -lname "*/${WATCH_DIR##*/}/*.fifo" 2> /dev/null)
}

#
# @description Succeed when the command has been reaped or no longer exists, so its pid may belong to another process
# @exitcode 0 when the pid must not be used any more, 1 while the command is still alive
#
command_gone() {
  ((CHILD_REAPED)) || ! kill -0 "$CHILD_PID" 2> /dev/null
}

#
# @description Collect the tree of the command, but only while the command is still a child of this shell
#   A fresh ps read is made first, and the tree is built from that same table. The pid of an ended command may have been
#   reused, and its new owner is not a child of this shell; then nothing is walked, so nothing of it can be signalled
# @set TARGET_PIDS The command and its descendants, parents first; empty when the pid is not a child of this shell
# @exitcode 0 always
#
walk_command() {
  read_ps
  parent_of "$CHILD_PID"
  TARGET_PIDS=()
  [[ $PARENT_PID == "$$" ]] && PS_REUSE=1 collect_tree "$CHILD_PID"
  return 0
}

#
# @description Collect the descendants of the command: its live tree, or after it ended the snapshot taken while it was alive
#   A reaped pid is never walked: the pid may have been reused by an unrelated process
# @set TARGET_PIDS The pids to stop
# @exitcode 0 always
#
collect_descendants() {
  if command_gone; then
    TARGET_PIDS=("${SNAP_PIDS[@]+"${SNAP_PIDS[@]}"}")
    keep_tied
  else
    walk_command
  fi
}

#
# @description Choose what to signal: the process group when setsid exists, else the process tree and the holders of the FIFOs
# @set TARGET_PIDS Arguments for kill
# @exitcode 0 always
#
collect_targets() {
  if [[ $KILL_TARGET == -* ]]; then
    TARGET_PIDS=("$KILL_TARGET")
  else
    collect_descendants
    add_pipe_holders
  fi
}

#
# @description Succeed while any of the given pids is alive
# @arg $@ string The pids to check
# @exitcode 0 when one is alive, 1 when all are gone
#
any_alive() {
  local pid
  for pid in "$@"; do
    kill -0 -- "$pid" 2> /dev/null && return 0
  done
  return 1
}

#
# @description Scan once more and send KILL only to what that scan finds
#   The pids of the first scan stay out of it: one of them may have ended during the grace period and its number may belong
#   to an unrelated process by now. Only the descendants of the command (or its process group) and the holders of this
#   wrapper's own FIFOs are signalled
# @exitcode 0 always
#
kill_survivors() {
  collect_targets
  kill -KILL -- "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}" 2> /dev/null
}

#
# @description Stop the command and its descendants with TERM, then KILL if they outlast the grace period
#   The tree is collected a second time after TERM, so children forked in between are waited for too. That list only decides
#   how long to wait: the KILL goes to the pids of a new scan (kill_survivors), and not at all when everything has ended
# @exitcode 0 always
#
kill_command() {
  collect_targets
  kill -TERM -- "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}" 2> /dev/null
  collect_tree "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}"
  local i ticks=$((KILL_GRACE_SEC * TICKS_PER_SEC))
  for ((i = 0; i <= ticks; i++)); do
    any_alive "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}" || return 0
    ((i < ticks)) && sleep "$TICK_SEC"
  done
  kill_survivors
}

#
# @description Choose the relays that are still children of this shell
#   A relay pid that ended may have been reused by an unrelated process; such a pid is not a child of this shell
# @set TARGET_PIDS The live relays
# @exitcode 0 always
#
own_relays() {
  TARGET_PIDS=("${RELAY_PIDS[@]+"${RELAY_PIDS[@]}"}")
  keep_tied "$$"
}

#
# @description Stop the relays and the processes below them, whatever the process table shows
#   The relays are stopped first (kill -STOP), so they cannot fork another dd; then the tree is collected, so a dd forked
#   just before the stop is found too. The relays get the KILL whether or not that scan found anything: a failing or empty ps
#   must not leave a relay stopped with the wrapper's stdout or stderr open. When the KILL cannot be sent, CONT is sent
#   instead. Then the rest of the tree gets the KILL
# @arg $@ string The live relays
# @exitcode 0 always
#
kill_relay_tree() {
  local relays=("$@") tree=() pid
  kill -STOP -- "${relays[@]}" 2> /dev/null
  collect_tree "${relays[@]}"
  keep_tied "$$"
  for pid in "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}"; do
    [[ " ${relays[*]} " == *" $pid "* ]] || tree+=("$pid")
  done
  kill -KILL -- "${relays[@]}" 2> /dev/null || kill -CONT -- "${relays[@]}" 2> /dev/null
  ((${#tree[@]})) && kill -KILL -- "${tree[@]}" 2> /dev/null
  return 0
}

#
# @description Give the relays a moment to flush, then stop them and the dd each one is running
#   A descendant that escaped may still hold the pipes; a killed relay would leave its dd holding stdout and stderr.
#   The order is kill -STOP, then the tree is collected, then the KILL (see kill_relay_tree).
#   Only live children of this shell are signalled
# @exitcode 0 always
#
stop_relays() {
  local i relays
  for ((i = 0; i < RELAY_DRAIN_TICKS; i++)); do
    any_alive "${RELAY_PIDS[@]+"${RELAY_PIDS[@]}"}" || return 0
    sleep "$TICK_SEC"
  done
  own_relays
  relays=("${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}")
  ((${#relays[@]})) || return 0
  kill_relay_tree "${relays[@]}"
}

#
# @description Report on stderr that the command was killed for being silent
# @stderr The kill message
#
report_killed() {
  printf '[watch] %s: no output for %ss, killed\n' "${LABEL:-${CMD[0]}}" "$IDLE_SEC" >&2
}

#
# @description Re-check just before an idle kill: the output marker is still the one seen at the last change and the command is alive
#   A command that writes or exits right at the idle limit is not killed
# @arg $1 string The marker seen at the last change
# @set OUTPUT_MARK The marker read now
# @exitcode 0 when the marker is unchanged and the command is alive, 1 otherwise
#
still_idle() {
  read_marks
  [[ $OUTPUT_MARK == "$1" ]] && kill -0 "$CHILD_PID" 2> /dev/null
}

#
# @description Without setsid, once per second, remember the descendants of the command while it is alive
#   After the command has ended its pid may be reused, so stop_command works from this list and never walks that pid again.
#   With setsid the process group covers the descendants and nothing is collected
# @set SNAP_PIDS The descendants found at the last snapshot, without the command itself
# @exitcode 0 always
#
snapshot_tick() {
  [[ $KILL_TARGET == -* ]] && return 0
  ((SNAP_TICK++ % TICKS_PER_SEC)) && return 0
  walk_command
  ((${#TARGET_PIDS[@]})) || return 0
  SNAP_PIDS=("${TARGET_PIDS[@]:1}")
}

#
# @description Print the status line on the wrapper's own stderr once INTERVAL_SEC seconds have passed since the last one
#   It is the wrapper's output, not the command's: it bypasses the relays, so it never moves the output marker or the idle count,
#   and it never goes to stdout. Both times are whole seconds from the shell's SECONDS clock
# @set STATUS_SEC The time of the last status line
# @stderr [watch] <label>: running <N>s, last output <M>s ago
# @exitcode 0 always
#
status_tick() {
  ((SECONDS - STATUS_SEC >= INTERVAL_SEC)) || return 0
  STATUS_SEC=$SECONDS
  printf '[watch] %s: running %ss, last output %ss ago\n' "${LABEL:-${CMD[0]}}" "$((SECONDS - START_SEC))" "$((SECONDS - ACTIVITY_SEC))" >&2
}

#
# @description Wait until the command ends or stays silent for more than IDLE_SEC seconds (SECONDS clock); every INTERVAL_SEC seconds a status line is printed
# @set STATUS The exit status of the command, or 124 when it was killed
# @set CHILD_REAPED 1 once the command was waited for, so its pid is never used again
# @set START_SEC The time the watch began; ACTIVITY_SEC the time of the last output seen; STATUS_SEC the last status line
# @exitcode 0 always
#
watch_command() {
  local last
  read_marks
  last=$OUTPUT_MARK
  START_SEC=$SECONDS ACTIVITY_SEC=$SECONDS STATUS_SEC=$SECONDS
  while kill -0 "$CHILD_PID" 2> /dev/null; do
    snapshot_tick
    sleep "$TICK_SEC"
    read_marks
    if [[ $OUTPUT_MARK != "$last" ]]; then
      last=$OUTPUT_MARK
      ACTIVITY_SEC=$SECONDS
    fi
    status_tick
    if ((SECONDS - ACTIVITY_SEC > IDLE_SEC)) && still_idle "$last"; then
      kill_command
      report_killed
      wait "$CHILD_PID" 2> /dev/null
      CHILD_REAPED=1
      stop_relays
      STATUS=124
      return 0
    fi
  done
  wait "$CHILD_PID"
  STATUS=$?
  CHILD_REAPED=1
}

#
# @description Create the per-process directory run-watched.<hash> under TMPDIR, retrying with a new hash when the name is taken
#   Plain mkdir then a tolerant chmod 700: Git Bash mkdir -m creates the directory and then fails. WATCH_DIR is set only after
#   mkdir succeeded, so a signal can never make cleanup remove a directory another wrapper owns
# @set WATCH_DIR The created directory; empty when none was created
# @exitcode 0 on success, 1 when no directory could be created
#
make_watch_dir() {
  local base="${TMPDIR:-/tmp}" cand i
  for ((i = 0; i < MKDIR_RETRIES; i++)); do
    cand="${base}/run-watched.$(generate_hash 8)"
    (
      umask 077
      mkdir -- "$cand"
    ) 2> /dev/null || continue
    WATCH_DIR=$cand
    chmod 700 -- "$cand" 2> /dev/null
    return 0
  done
  printf 'run-watched.sh: cannot create a directory under %s\n' "$base" >&2
  return 1
}

#
# @description Scan the holders of this wrapper's FIFOs once more and send KILL to each one found
#   A holder that an earlier find missed is caught here; with the process group only the group is signalled, so nothing is scanned
# @exitcode 0 always
#
sweep_holders() {
  [[ $KILL_TARGET == -* ]] && return 0
  TARGET_PIDS=()
  add_pipe_holders
  ((${#TARGET_PIDS[@]})) || return 0
  kill -KILL -- "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}" 2> /dev/null
}

#
# @description Stop the command's process group or tree if anything of it is still alive, then sweep the FIFO holders
#   After the command has ended on its own only the descendants collected while it was alive are signalled (see snapshot_tick)
# @exitcode 0 always
#
stop_command() {
  [[ -n $CHILD_PID ]] || return 0
  collect_targets
  if any_alive "${TARGET_PIDS[@]+"${TARGET_PIDS[@]}"}"; then
    kill_command
    sweep_holders
  fi
  return 0
}

#
# @description Stop the command and the relays, then remove the per-process directory; runs once
#   INT and TERM are ignored from the start, so a signal during the waits (up to 5 s) cannot cut the cleanup short
# @exitcode 0 always
#
cleanup() {
  trap '' INT TERM
  ((CLEANED)) && return 0
  CLEANED=1
  stop_command
  stop_relays
  [[ -n $WATCH_DIR ]] && rm -rf -- "$WATCH_DIR"
  return 0
}

#
# @description Trap handler for INT and TERM: clean up (which ignores further signals), exit with 128 plus the signal number
# @arg $1 int The exit status
#
on_signal() {
  cleanup
  exit "$1"
}

#
# @description Install the EXIT, INT and TERM traps
# @exitcode 0 always
#
install_traps() {
  trap cleanup EXIT
  trap 'on_signal 130' INT
  trap 'on_signal 143' TERM
}

#
# @description Check that the commands the wrapper needs are on PATH; runs before anything is created
# @stderr run-watched.sh: required command not found: <name>
# @exitcode 0 when all are found, 1 for the first one that is missing
#
require_commands() {
  local name
  for name in dd mkfifo ps; do
    command -v "$name" > /dev/null 2>&1 && continue
    printf 'run-watched.sh: required command not found: %s\n' "$name" >&2
    return 1
  done
}

#
# @description Run the command under the idle watch
# @exitcode * The exit status of the command, or 124 when it was killed
#
run_command() {
  require_commands || return 1
  install_traps
  make_watch_dir || return 1
  start_command
  watch_command
  drain_relays
  return "$STATUS"
}

#
# @description After the command has exited, wait for the relays to end, at most POST_EXIT_DRAIN_SEC seconds of real time
#   A descendant that still holds the pipes keeps the relays alive; whatever they deliver meanwhile is passed through.
#   The idle watch applies as well: the drain ends when no chunk was delivered for IDLE_SEC seconds. Both bounds use SECONDS,
#   so each is exceeded strictly (a kill or stop never comes early) and counted in whole seconds, not in ticks.
#   Descendants and relays are stopped afterwards by cleanup; STATUS is not touched
# @exitcode 0 always
#
drain_relays() {
  local start=$SECONDS quiet_since=$SECONDS last
  read_marks
  last=$OUTPUT_MARK
  while ((SECONDS - start <= POST_EXIT_DRAIN_SEC && SECONDS - quiet_since <= IDLE_SEC)); do
    any_alive "${RELAY_PIDS[@]+"${RELAY_PIDS[@]}"}" || return 0
    sleep "$TICK_SEC"
    read_marks
    if [[ $OUTPUT_MARK != "$last" ]]; then
      last=$OUTPUT_MARK
      quiet_since=$SECONDS
    fi
  done
}

#
# @description Stop with the usage when the value "$1" is not an integer from 1 to 999999999
#   The text is tested with the regular expression ^[1-9][0-9]{0,8}$ and never reaches an arithmetic expression unchecked: no sign,
#   no leading zero (it would be octal in `((`), no space, no `$`, no `x`, at most 9 digits (2^63 or more wraps negative in `((`)
# @arg $1 string The value
# @arg $2 string The name of its source (--idle, --interval or DECKRD_WATCH_IDLE), shown in the error
# @stderr run-watched.sh: invalid value for <source>: <value, quoted with %q>, then the usage line
# @exitcode 0 when valid, 2 (through die_usage) otherwise
#
check_positive() {
  local msg
  [[ $1 =~ ^[1-9][0-9]{0,8}$ ]] && return 0
  printf -v msg 'invalid value for %s: %q' "$2" "$1"
  die_usage "$msg"
}

#
# @description Check the limits once, on their final values, after parse_args and before anything is created
# @exitcode 0 when all are valid, 2 (through die_usage) otherwise
#
validate_limits() {
  check_positive "$IDLE_SEC" "$IDLE_SRC"
  check_positive "$INTERVAL_SEC" --interval
}

#
# @description Entry point
# @arg $@ string The command line arguments
# @exitcode * The exit status of the command
#
main() {
  parse_args "$@"
  validate_limits
  run_command
}

main "$@"
