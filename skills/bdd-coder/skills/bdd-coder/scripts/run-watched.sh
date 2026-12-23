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
#   Usage: run-watched.sh [--timeout SEC] -- <command> [args...]
#   Default: 600 s. The value follows the flag as its own argument (--timeout 5); --timeout=5 is an unknown option.
#   SEC is a whole number from 1 to 999999999 without sign or leading zero (^[1-9][0-9]{0,8}$).
#   A bad option, a flag without its value, a bad value, a missing -- and a missing command are reported on stderr
#   (run-watched.sh: <message>, then the usage) with status 2, and nothing is run.
#   Otherwise the shell is replaced by: gnutimeout -k 5 SEC <command> [args...] < /dev/null
#   gnutimeout is used when it is on PATH, else timeout takes the same arguments.
#   stdout, stderr and the exit status of the command pass through. When the time limit is reached the command gets
#   TERM, and KILL 5 s later if it is still running. It runs on Git Bash (Windows) and Linux/WSL.
#   Limits:
#   - The limit is on total run time. Silence is not judged.
#   - stdin cannot be passed to the command; it always reads /dev/null.
#   - INT and TERM behaviour follows the timeout implementation in use (GNU or uutils).
#   - On a uutils timeout host without gnutimeout, descendants that ignore TERM survive the time limit
#     (KILL reaches only the command itself).
#   - If the command exits on TERM but a descendant ignores TERM, that descendant is left running
#     (timeout sends no KILL once the command has exited).
#
# @example
#   bash run-watched.sh --timeout 60 -- echo hello   # -> hello
#
# @exitcode 2 Invalid usage; nothing was run
# @exitcode 124 The command reached the time limit and ended on TERM
# @exitcode 126 The command was found but could not be executed
# @exitcode 127 The command was not found
# @exitcode 137 The time limit was reached and KILL was needed
# @exitcode * The exit status of the command
#
# @author atsushifx
# @version 0.2.1
# @license MIT

set -uo pipefail

TIMEOUT_SEC=600
CMD=()
USAGE='Usage: run-watched.sh [--timeout SEC] -- <command> [args...]'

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
# @description Parse the options up to `--`; the rest is the command
# @arg $@ string The command line arguments
# @set TIMEOUT_SEC The time limit in seconds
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
      *) reject_arg "$1" ;;
    esac
  done
  split_command "$@"
}

#
# @description Entry point: parse, then replace this shell with gnutimeout when it is on PATH, else timeout
# @arg $@ string The command line arguments
# @exitcode * The exit status of gnutimeout or timeout
#
main() {
  parse_args "$@"
  local limiter=timeout
  command -v gnutimeout > /dev/null && limiter=gnutimeout
  exec "$limiter" -k 5 "$TIMEOUT_SEC" "${CMD[@]}" < /dev/null
}

main "$@"
