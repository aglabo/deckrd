#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/reserve-n-id.sh
# @(#) : natural task ID reserver
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

set -euo pipefail

# The most IDs one call reserves. IDs are N-%03d, so 1000 is the first count that
# leaves the 3-digit width, and it is far more than a task list needs
readonly _MAX_COUNT=1000

#
# @description Check the arguments of reserve_n_id. The digits are counted before the
#   count is compared, so that a huge value never reaches the arithmetic
# @arg $1 string The local data directory
# @arg $2 string The count
# @stderr The rejected argument
# @exitcode 0 The directory is not empty and the count is a positive integer up to 1000
# @exitcode 1 Otherwise
#
_check_args() {
  [[ -n $1 ]] || {
    echo 'Error: the local data directory is required' >&2
    return 1
  }
  [[ $2 =~ ^[1-9][0-9]*$ ]] || {
    echo "Error: count must be a positive integer: $2" >&2
    return 1
  }
  if ((${#2} > ${#_MAX_COUNT})) || (($2 > _MAX_COUNT)); then
    echo "Error: count must be at most ${_MAX_COUNT}: $2" >&2
    return 1
  fi
}

#
# @description Print the largest number among the reservation entries (N-NNN) of a
#   directory. The numbers are read as decimals, so zero padding is not octal
# @arg $1 string The reservation directory
# @stdout The largest number, or 0 when there is no entry
# @exitcode 0 always
#
_max_reserved_number() {
  local entry max=0
  for entry in "$1"/N-*; do
    [[ ${entry##*/} =~ ^N-([0-9]+)$ ]] || continue
    ((10#${BASH_REMATCH[1]} <= max)) || max=$((10#${BASH_REMATCH[1]}))
  done
  echo "$max"
}

#
# @description Reserve the first free number after the last one tried. The entry is
#   an empty file made under noclobber, which opens it exclusively and fails when
#   another session holds it, in which case the next number is tried. The exit
#   status of mkdir is not used, as uutils mkdir lets the loser of a race succeed
# @arg $1 string The reservation directory
# @set number The last number tried, which is the reserved one on success (caller's)
# @set id     The reserved ID (caller's)
# @stderr That an entry cannot be created although nothing holds it
# @exitcode 0 An ID is reserved
# @exitcode 1 The entry cannot be created
#
_reserve_next() {
  while true; do
    number=$((number + 1))
    printf -v id 'N-%03d' "$number"
    ! (set -o noclobber && : > "$1/$id") 2> /dev/null || return 0
    [[ -e $1/$id ]] || {
      echo "Error: cannot reserve ${id} under $1" >&2
      return 1
    }
  done
}

#
# @description Reserve natural task IDs after the largest reserved one. Each ID is a
#   file <local_dir>/id-reservations/N-NNN, kept so that it is never reused.
#   Numbers over 999 take more digits. IDs reserved before a failure stay reserved
# @arg $1 string The absolute path of the deckrd local data directory
# @arg $2 number How many IDs to reserve, a positive integer up to 1000 (1 when omitted)
# @stdout The reserved IDs, one per line, in ascending order
# @stderr The rejected argument, or the directory or entry that cannot be created
# @exitcode 0 All the IDs are reserved
# @exitcode 1 An argument is rejected, or a reservation cannot be written
#
reserve_n_id() {
  local dir="${1-}" count="${2-1}"
  _check_args "$dir" "$count" || return 1
  local store="${dir}/id-reservations"
  mkdir -p "$store" || {
    echo "Error: cannot create the reservation directory: ${store}" >&2
    return 1
  }
  local number id i
  number="$(_max_reserved_number "$store")"
  for ((i = 0; i < count; i++)); do
    _reserve_next "$store" || return 1
    echo "$id"
  done
}

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  reserve_n_id "$@"
fi
