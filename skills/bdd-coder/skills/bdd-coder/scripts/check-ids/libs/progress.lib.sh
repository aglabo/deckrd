#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/progress.lib.sh
# @(#) : Progress lines of the checkers
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/check-ids/libs/progress.lib.sh"
#   progress_tick ids:sh "$done" "$total"
#
# Environment:
#   DECKRD_PROGRESS_INTERVAL  Seconds between two lines (default 10). An empty or
#     non-numeric value means 10, 0 prints at every tick. A leading zero is decimal
#
# The tick path uses only builtins (no subshell, pipe or external command) and
# returns 0 in every case, so it is safe in a loop under set -euo pipefail.
# The last-print time starts at the time this file is sourced.

if [[ -n ${_LIB_PROGRESS_LOADED:-} ]]; then
  return 0
fi
readonly _LIB_PROGRESS_LOADED=1

#
# @description Set _PROGRESS_NOW to the clock in seconds (the builtin SECONDS: no
#   fork). It is the clock seam: a test redefines it to fixed values
#
_progress_now() {
  _PROGRESS_NOW=$SECONDS
}

#
# @description Set the last-print time to now
# @exitcode 0 Always
#
progress_reset() {
  _progress_now
  _PROGRESS_LAST=$_PROGRESS_NOW
  return 0
}

#
# @description Print the progress line on stderr when the interval has passed since
#   the last print (or since the reset), and remember the time of the print
# @arg $1 string The scan step
# @arg $2 string The number of finished items
# @arg $3 string The number of all items (never used in arithmetic)
# @stderr [progress] <step> <n>/<m>
# @exitcode 0 Always
#
progress_tick() {
  local interval=${DECKRD_PROGRESS_INTERVAL:-10}
  [[ $interval =~ ^[0-9]+$ ]] || interval=10
  _progress_now
  if ((_PROGRESS_NOW - _PROGRESS_LAST >= 10#$interval)); then
    printf '[progress] %s %s/%s\n' "$1" "$2" "$3" >&2
    _PROGRESS_LAST=$_PROGRESS_NOW
  fi
  return 0
}

progress_reset
