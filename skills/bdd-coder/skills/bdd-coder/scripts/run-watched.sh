#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/run-watched.sh
# @(#) : run a command under a time limit
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file run-watched.sh
# @brief Run a command under a time limit
# @description
#   Usage: run-watched.sh [--timeout SEC] [--stdin-file FILE] -- <command> [args...]
#   Default: 600 s. The value follows the flag as its own argument (--timeout 5); --timeout=5 is an unknown option.
#   SEC is a whole number from 1 to 999999999 without sign or leading zero (^[1-9][0-9]{0,8}$).
#   A bad option, a flag without its value, a bad value, a missing -- and a missing command are reported on stderr
#   (run-watched.sh: <message>, then the usage) with status 2, and nothing is run.
#   A --stdin-file FILE that is missing, unreadable or not a regular file (a directory, a device) is a bad value.
#   The caller's stdin is never passed to the command: it reads /dev/null, or FILE when --stdin-file FILE is given.
#   stdout, stderr and the exit status of the command pass through. It runs on Git Bash (Windows) and Linux/WSL, and
#   the host is told apart by uname.
#
#   Linux/WSL: the shell is replaced by: gnutimeout -k 5 SEC <command> [args...] < FILE (default /dev/null)
#   gnutimeout is used when it is on PATH, else timeout takes the same arguments. When the time limit is reached the
#   command gets TERM, and KILL 5 s later if it is still running.
#
#   Windows (uname MINGW*, MSYS* or CYGWIN*): timeout is not used, as it signals the Git Bash child only and leaves
#   the processes started through it (pnpm, WSL) running. The command runs in its own process group, with stdin from
#   FILE (default /dev/null). When the time limit is reached, or the wrapper receives HUP, INT or TERM, the Windows
#   process tree of the command is ended with taskkill.exe /T /F while the parents are still alive, then every other
#   member of the group, then the group.
#   There is no TERM and no grace time: the command cannot clean up. It needs bash 5.1 or later (wait -p).
#
#   Limits:
#   - The limit is on total run time. Silence is not judged.
#   - Linux/WSL: HUP, INT and TERM behaviour follows the timeout implementation in use (GNU or uutils).
#   - Linux/WSL: on a uutils timeout host without gnutimeout, descendants that ignore TERM survive the time limit
#     (KILL reaches only the command itself).
#   - Linux/WSL: if the command exits on TERM but a descendant ignores TERM, that descendant is left running
#     (timeout sends no KILL once the command has exited).
#   - Windows: a descendant that left the process group and is no longer in the Windows tree of one of its members
#     survives.
#   - Windows: descendants of a command that ends by itself are left running.
#
# @example
#   bash run-watched.sh --timeout 60 -- echo hello   # -> hello
#
# @exitcode 2 Invalid usage; nothing was run
# @exitcode 124 The command reached the time limit (Linux/WSL: and ended on TERM)
# @exitcode 126 The command was found but could not be executed
# @exitcode 127 The command was not found
# @exitcode 129 Windows: the wrapper received HUP
# @exitcode 130 Windows: the wrapper received INT
# @exitcode 137 Linux/WSL: the time limit was reached and KILL was needed
# @exitcode 143 Windows: the wrapper received TERM
# @exitcode * The exit status of the command
#
# @author atsushifx
# @version 0.3.0
# @license MIT

set -uo pipefail

TIMEOUT_SEC=600
CMD=()
STDIN_FILE=/dev/null
USAGE='Usage: run-watched.sh [--timeout SEC] [--stdin-file FILE] -- <command> [args...]'
# Replaced only by the tests, which have no Windows pid to read
PROC_DIR=${RUN_WATCHED_PROC_DIR:-/proc}

#
# @description Print an error message and the usage on stderr, then exit 2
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
# @arg $2 string The option name
# @exitcode 0 when a value follows, 2 (through die_usage) otherwise
#
need_value() {
  (($1 >= 2)) && return 0
  die_usage "$2 requires a value"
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
# @exitcode 0 on success, 2 (through die_usage) when `--` or the command is missing
#
split_command() {
  [[ ${1:-} == -- ]] || die_usage "missing -- before the command"
  shift
  (($# > 0)) || die_usage "no command after --"
  CMD=("$@")
}

#
# @description Stop with the usage when the value "$1" is not an integer from 1 to 999999999
#   No sign, no leading zero, no unit suffix and no fraction
# @arg $1 string The value
# @arg $2 string The option it came from, shown in the error
# @stderr run-watched.sh: invalid value for <option>: <value, quoted with %q>, then the usage line
# @exitcode 0 when valid, 2 (through die_usage) otherwise
#
check_positive() {
  local msg
  [[ $1 =~ ^[1-9][0-9]{0,8}$ ]] && return 0
  printf -v msg 'invalid value for %s: %q' "$2" "$1"
  die_usage "$msg"
}

#
# @description Stop with the usage when the --stdin-file value "$1" is not a readable regular file
# @arg $1 string The path
# @stderr run-watched.sh: invalid value for --stdin-file: <value, quoted with %q>, then the usage line
# @exitcode 0 when valid, 2 (through die_usage) otherwise
#
check_stdin_file() {
  local msg
  [[ -f $1 && -r $1 ]] && return 0
  printf -v msg 'invalid value for --stdin-file: %q' "$1"
  die_usage "$msg"
}

#
# @description Parse the options up to `--`; the rest is the command
# @arg $@ string The command line arguments
# @set TIMEOUT_SEC The time limit in seconds
# @set STDIN_FILE The file given with --stdin-file; /dev/null without it
# @set CMD The command and its arguments
# @exitcode 0 on success, 2 (through die_usage) for an unknown option, a missing or bad value, a missing -- or no command
#
parse_args() {
  while [[ $# -gt 0 && $1 != -- ]]; do
    case "$1" in
      --timeout)
        need_value "$#" "$1"
        check_positive "$2" --timeout
        TIMEOUT_SEC=$2
        shift 2
        ;;
      --stdin-file)
        need_value "$#" "$1"
        check_stdin_file "$2"
        STDIN_FILE=$2
        shift 2
        ;;
      *) reject_arg "$1" ;;
    esac
  done
  split_command "$@"
}

#
# @description End the Windows process tree of one process, when its Windows pid can still be read
# @arg $1 string The /proc directory of the process
# @exitcode 0 always
#
end_windows_tree() {
  local winpid=''
  read -r winpid 2> /dev/null < "$1/winpid"
  [[ -z $winpid ]] || MSYS_NO_PATHCONV=1 taskkill.exe /T /F /PID "$winpid" > /dev/null 2>&1
  return 0
}

#
# @description End the command and its descendants while the parents are still alive: the Windows tree of the
#   command first, then that of every other member of its process group, then the group itself
# @arg $1 int The pid of the command, which leads its process group
#
end_tree() {
  local dir group_id
  end_windows_tree "$PROC_DIR/$1"
  for dir in "$PROC_DIR"/[0-9]*; do
    group_id=''
    read -r group_id 2> /dev/null < "$dir/pgid"
    [[ $group_id != "$1" || $dir == */"$1" ]] || end_windows_tree "$dir"
  done
  kill -KILL -- "-$1" 2> /dev/null
}

#
# @description Trap handler of run_windows: end the timer and the command tree, then exit
# @arg $1 int The exit status, 128 plus the signal number
#
on_signal() {
  trap '' HUP INT TERM
  [[ -z $timer_pid ]] || kill "$timer_pid" 2> /dev/null
  [[ -z $cmd_pid ]] || end_tree "$cmd_pid"
  exit "$1"
}

#
# @description Run the command on a Windows host, in its own process group, and end its tree at the time limit.
#   Its stdin is STDIN_FILE: the --stdin-file FILE, else /dev/null.
#   timeout is not used: it signals the command only, and the processes started through it would be left running
# @exitcode 124 The command reached the time limit
# @exitcode * The exit status of the command
#
run_windows() {
  local cmd_pid='' timer_pid='' ended_pid='' rc=0
  trap 'on_signal 129' HUP
  trap 'on_signal 130' INT
  trap 'on_signal 143' TERM
  set -m
  { exec -- "${CMD[@]}"; } < "$STDIN_FILE" &
  cmd_pid=$!
  set +m
  sleep "$TIMEOUT_SEC" > /dev/null 2>&1 &
  timer_pid=$!
  wait -n -p ended_pid "$cmd_pid" "$timer_pid" || rc=$?
  if [[ ${ended_pid:-} == "$timer_pid" ]]; then
    end_tree "$cmd_pid"
    wait "$cmd_pid" 2> /dev/null
    return 124
  fi
  kill "$timer_pid" 2> /dev/null
  return "$rc"
}

#
# @description Entry point: parse, then run_windows on a Windows host; elsewhere replace this shell with gnutimeout
#   when it is on PATH, else timeout
# @arg $@ string The command line arguments
# @exitcode * The exit status of run_windows, gnutimeout or timeout
#
main() {
  parse_args "$@"
  case $(uname) in
    MINGW* | MSYS* | CYGWIN*)
      run_windows
      return
      ;;
  esac
  local limiter=timeout
  command -v gnutimeout > /dev/null && limiter=gnutimeout
  exec "$limiter" -k 5 "$TIMEOUT_SEC" "${CMD[@]}" < "$STDIN_FILE"
}

main "$@"
