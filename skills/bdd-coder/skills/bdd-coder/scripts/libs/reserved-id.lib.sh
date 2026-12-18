#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh - Per-module ID numbering
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   Sourcing calls bootstrap, which locks the runtime variables: set them before.
#   . "$(dirname "${BASH_SOURCE[0]}")/libs/reserved-id.lib.sh"

if [[ -n ${_RESERVED_ID_LIB_LOADED:-} ]]; then
  return 0
fi

# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/bootstrap.lib.sh"
bootstrap || return 1

readonly _RESERVED_ID_LIB_LOADED=1

# _print_highest - Print the highest of the numbers on standard input
#
# A line that is not a number is ignored. A leading zero does not make a number octal.
#
# @stdin One candidate per line
# @stdout The highest number read as decimal, or 0 when there is none
# @return 0 on success
_print_highest() {
  local number highest=0
  while IFS= read -r number; do
    [[ $number =~ ^[0-9]+$ ]] || continue
    ((10#$number > highest)) && highest=$((10#$number))
  done
  echo "$highest"
}

# _find_highest_file_number - Print the highest number in the file names
#
# @arg $1 string tasks/ directory of a module
# @arg $2 string Name prefix before the number (task-, N-)
# @arg $3 string Name suffix after the slug (.tasks.md, .tasklist.md)
# @stdout The highest number read as decimal, or 0 when there is none
# @return 0 on success
_find_highest_file_number() {
  local path name
  for path in "$1/$2"*"$3"; do
    [[ -f $path ]] || continue
    name="${path##*/"$2"}"
    echo "${name%%-*}"
  done | _print_highest
}

# _find_highest_task_id - Print the highest T-xx in the task files and tasks.md
#
# Only task headings and Case lines, checked or not, count as T-xx (R-030).
#
# @arg $1 string tasks/ directory of a module
# @stdout The highest number read as decimal, or 0 when there is none
# @return 0 on success
_find_highest_task_id() {
  local path line
  local task_line='^(## T-([0-9]+):|#### T-([0-9]+)-[0-9]+:|- \[[ x]\] \*\*T-([0-9]+)-[0-9]+-[0-9]+\*\*)'
  for path in "$1"/task-*.tasks.md "$1/tasks.md"; do
    [[ -f $path ]] || continue
    while IFS= read -r line || [[ -n $line ]]; do
      [[ $line =~ $task_line ]] || continue
      echo "${BASH_REMATCH[2]}${BASH_REMATCH[3]}${BASH_REMATCH[4]}"
    done < "$path"
  done | _print_highest
}

# _lock_wait_limit - Print the number of seconds to wait for a lock
#
# DECKRD_LOCK_WAIT only shortens the wait: a value above 180 gives 180 (DR-68).
#
# @env DECKRD_LOCK_WAIT Seconds to wait (default 180, at most 180)
# @stdout The wait limit in seconds
# @return 0 on success
_lock_wait_limit() {
  local limit="${DECKRD_LOCK_WAIT:-180}"
  ((limit > 180)) && limit=180
  echo "$limit"
}

# _acquire_lock - Create the lock file, waiting while another call holds it
#
# noclobber makes the creation exclusive: it fails when the file already exists.
# The wait adds up the seconds slept, up to the limit of _lock_wait_limit.
#
# @arg $1 string Lock file
# @return 0 when the lock file is created, 2 when the wait limit is reached
_acquire_lock() {
  local limit waited=0
  limit="$(_lock_wait_limit)"
  until (set -o noclobber && : > "$1") 2> /dev/null; do
    ((waited < limit)) || return 2
    sleep 1
    ((waited += 1))
  done
}

# _select_kind - Set the index file name, the padding width, and the number finder of a kind
#
# @arg $1 string Kind (task-file, task-id, n-id)
# @set file width find_highest  Variables that the caller declares as local
# @stderr The unknown kind
# @return 0 on success, 1 on a missing or unknown kind
_select_kind() {
  case "$1" in
    task-file) file=tasks.index width=2 find_highest=(_find_highest_file_number task- .tasks.md) ;;
    task-id) file=tasks.t-id.index width=2 find_highest=(_find_highest_task_id) ;;
    n-id) file=tasks.n-tasklist.index width=3 find_highest=(_find_highest_file_number N- .tasklist.md) ;;
    *)
      echo "Error: missing or unknown kind: '$1'" >&2
      return 1
      ;;
  esac
}

# _lock_index - Select the index of a kind, prepare the module directories, and take the lock
#
# A missing tasks/ or temp/ directory of the module is created first (R-002).
# The lock file temp/<index file name>.lock must be held from before the index is read
# until it is replaced (R-003). The caller removes it.
#
# @arg $1 string Module directory
# @arg $2 string Kind (task-file, task-id, n-id)
# @set width index lock find_highest  Variables that the caller declares as local
# @stderr The unknown kind, the directory that cannot be created,
#   or the index file and the lock file when the lock is not obtained
# @return 0 on success, 1 on a missing or unknown kind,
#   2 when a directory cannot be created, or the lock is not obtained within the wait limit
_lock_index() {
  local file dir
  _select_kind "$2" || return
  for dir in "$1/tasks" "$1/temp"; do
    mkdir -p "$dir" && continue
    echo "Error: cannot create directory: '${dir}'" >&2
    return 2
  done
  index="$1/tasks/${file}"
  lock="$1/temp/${file}.lock"
  _acquire_lock "$lock" && return 0
  echo "Error: cannot lock index '${index}'; lock file: '${lock}'" >&2
  return 2
}

# _find_next_number - Print the number after the highest existing one
#
# It seeds a missing index (R-005) and bounds a stale one (R-014).
#
# @env index find_highest  Set by _lock_index
# @stdout The number without padding
# @return 0 on success
_find_next_number() {
  echo $(($("${find_highest[0]}" "${index%/*}" "${find_highest[@]:1}") + 1))
}

# _read_index - Print the number of an index file
#
# The content must be a decimal number of 1 or more without a leading zero,
# followed by at most one LF or CRLF (R-006). $(< file) would drop every
# trailing line ending, so the whole file is read with read.
#
# @arg $1 string Index file
# @stdout The number without the line ending
# @stderr The index file when its content is broken
# @return 0 on success, 2 when the content is broken
_read_index() {
  local content valid=$'^([1-9][0-9]*)(\r?\n)?$'
  IFS= read -r -d '' content < "$1" || :
  if [[ ! $content =~ $valid ]]; then
    echo "Error: broken index: '$1'" >&2
    return 2
  fi
  echo "${BASH_REMATCH[1]}"
}

# _write_index - Replace an index file by rename, so that it is never partial
#
# @arg $1 string Index file
# @arg $2 int Value to store
# @stderr The index file when it cannot be written
# @return 0 on success, 2 when the index cannot be written
_write_index() {
  local next
  if next="$(mktemp "$1.XXXXXX")"; then
    echo "$2" > "$next" && mv "$next" "$1" && return 0
    rm -f "$next"
  fi
  echo "Error: cannot write index: '$1'" >&2
  return 2
}

# _load_number - Print the number that the index of the selected kind gives
#
# A missing index is seeded from the existing numbers of the kind.
# An index not above the highest existing number is stale (R-014).
#
# @env index find_highest  Set by _lock_index
# @set A stale index is replaced with the highest existing number plus 1
# @stdout The number without padding
# @stderr The index file when it cannot be read or written, or its content is broken or stale
# @return 0 on success, 2 when the index cannot be read, or its content is broken or stale
_load_number() {
  local number next
  next="$(_find_next_number)"
  if [[ ! -e $index ]]; then
    echo "$next"
    return 0
  fi
  if [[ ! -f $index ]]; then
    echo "Error: cannot read index: '${index}'" >&2
    return 2
  fi
  number="$(_read_index "$index")" || return
  if ((number < next)); then
    _write_index "$index" "$next" && echo "Error: stale index: '${index}'; set to ${next}" >&2
    return 2
  fi
  echo "$number"
}

# _issue_number - Print the number of the locked index and store the next one
#
# @env index find_highest  Set by _lock_index
# @set The index file is replaced with the number plus 1
# @stdout The number without padding
# @stderr The reason of a failure
# @return 0 on success, 2 when the index cannot be read or written, or is broken or stale
_issue_number() {
  local number
  number="$(_load_number)" || return
  _write_index "$index" $((number + 1)) || return
  echo "$number"
}

# get_reserved_id - Issue the next number of the module from its index file
#
# A missing index is seeded from the existing numbers of the kind.
# A stale index is not used to issue a number: it is corrected instead (R-014).
# The lock is removed after success and failure alike, only when this call took it.
#
# @arg $1 string Module in the <namespace>/<module> form
# @arg $2 string Kind (task-file, task-id, n-id)
# @env DECKRD_LOCK_WAIT Seconds to wait for the lock (default 180)
# @set The index file is replaced with the number plus 1
# @stdout The number, padded to 2 digits (task-file, task-id) or 3 digits (n-id)
# @stderr The reason of a failure
# @return 0 on success, 1 on an invalid argument,
#   2 when a directory cannot be created, the lock is not obtained within the wait limit,
#   the index cannot be read or written, or the index is broken or stale
get_reserved_id() {
  local width index lock number status=0
  local -a find_highest
  if [[ ! ${1:-} =~ ^[^/]+/[^/]+$ || ! -d "${DECKRD_DOCS_DIR}/$1" ]]; then
    echo "Error: missing, malformed, or nonexistent module: '${1:-}'" >&2
    return 1
  fi
  _lock_index "${DECKRD_DOCS_DIR}/$1" "${2:-}" || return
  number="$(_issue_number)" || status=$?
  rm -f "$lock"
  ((status == 0)) || return "$status"
  printf '%0*d\n' "$width" "$number"
}

# create_index_files - Create the index files of a module without issuing a number
#
# Each index gets the initial value and the exclusive access of get_reserved_id (DR-51).
# An existing index is left as it is, even when it is broken or stale (DR-62).
#
# @arg $1 string Module directory
# @env DECKRD_LOCK_WAIT Seconds to wait for each lock (default 180)
# @stderr The directory that cannot be created, the index file that cannot be written,
#   or the index file and the lock file of a lock that is not obtained
# @return 0 on success, 2 when a directory cannot be created, an index cannot be written,
#   or a lock is not obtained within the wait limit
create_index_files() {
  local kind width index lock status=0
  local -a find_highest
  for kind in task-file task-id n-id; do
    _lock_index "$1" "$kind" || return
    [[ -f $index ]] || _write_index "$index" "$(_find_next_number)" || status=$?
    rm -f "$lock"
    ((status == 0)) || return "$status"
  done
}
