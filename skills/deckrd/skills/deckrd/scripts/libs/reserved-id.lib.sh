#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh
# @(#) : Per-module ID numbering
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

# The lines of a task file that hold a T-xx number (R-030): task headings and
# Case lines, checked or not. The number is in the group 2, 3, or 4.
readonly _TASKID_LINE_PATTERN='^(## T-([0-9]+):|#### T-([0-9]+)-[0-9]+:|- \[[ x]\] \*\*T-([0-9]+)-[0-9]+-[0-9]+\*\*)'

# _get_max_number - Print the highest of the numbers on standard input
#
# Util function of the bottom layer: it is not bound to the <prefix> naming of the interface-level functions.
#
# A line that is not a number is ignored. A leading zero does not make a number octal.
# It uses only a read loop and Bash arithmetic, so that no external command
# (sort, awk, tail) is forked: every process start is a cost, most of all on Windows.
#
# @stdin One candidate per line
# @stdout The highest number read as decimal, or 0 when there is none
# @return 0 on success
_get_max_number() {
  local number highest=0
  while IFS= read -r number; do
    [[ $number =~ ^[0-9]+$ ]] || continue
    ((10#$number > highest)) && highest=$((10#$number))
  done
  echo "$highest"
}

# _filename_get_highest - Print the highest number in the file names
#
# Counts the files whose name starts with the prefix followed by digits.
# What follows the digits is ignored, and the prefix is matched as literal text.
#
# @arg $1 string Directory that holds the files
# @arg $2 string Name prefix before the number (task-, N-)
# @stdout The highest number read as decimal, or 0 when there is none
# @return 0 on success
_filename_get_highest() {
  local path name
  for path in "$1/$2"*; do
    [[ -f $path ]] || continue
    name="${path##*/}"
    [[ ${name:${#2}} =~ ^[0-9]+ ]] || continue
    echo "${BASH_REMATCH[0]}"
  done | _get_max_number
}

# _filename_find_number - Print the file whose name holds a number
#
# @arg $1 string Directory that holds the files
# @arg $2 int Number to look for
# @arg $3 string Name prefix before the number (task-, N-)
# @arg $4 string Name suffix (.tasks.md, .tasklist.md)
# @stdout The first file named <prefix><digits>-*<suffix> with that number; nothing when there is none
# @return 0 on success
_filename_find_number() {
  local path name
  for path in "$1/$3"*"$4"; do
    [[ -f $path ]] || continue
    name="${path##*/}"
    [[ ${name:${#3}} =~ ^([0-9]+)- ]] || continue
    ((10#${BASH_REMATCH[1]} == 10#$2)) || continue
    echo "$path"
    return 0
  done
}

# _taskid_get_highest - Print the highest T-xx in the task files and tasks.md
#
# Only task headings and Case lines, checked or not, count as T-xx (R-030).
#
# @arg $1 string tasks/ directory of a module
# @stdout The highest number read as decimal, or 0 when there is none
# @return 0 on success
_taskid_get_highest() {
  local path line
  for path in "$1"/task-*.tasks.md "$1/tasks.md"; do
    [[ -f $path ]] || continue
    while IFS= read -r line || [[ -n $line ]]; do
      [[ $line =~ $_TASKID_LINE_PATTERN ]] || continue
      echo "${BASH_REMATCH[2]}${BASH_REMATCH[3]}${BASH_REMATCH[4]}"
    done < "$path"
  done | _get_max_number
}

# _taskid_find_number - Print the task file that holds a T-xx number
#
# The lines that count are those of _taskid_get_highest.
#
# @arg $1 string tasks/ directory of a module
# @arg $2 int Number to look for
# @stdout The first file that holds the number; nothing when there is none
# @return 0 on success
_taskid_find_number() {
  local path line
  for path in "$1"/task-*.tasks.md "$1/tasks.md"; do
    [[ -f $path ]] || continue
    while IFS= read -r line || [[ -n $line ]]; do
      [[ $line =~ $_TASKID_LINE_PATTERN ]] || continue
      ((10#${BASH_REMATCH[2]}${BASH_REMATCH[3]}${BASH_REMATCH[4]} == 10#$2)) || continue
      echo "$path"
      return 0
    done < "$path"
  done
}

# _lock_get_wait_limit - Print the number of seconds to wait for a lock
#
# DECKRD_LOCK_WAIT only shortens the wait: a value above 180 gives 180 (DR-68).
# A value of 4 or more digits is above 180 and is not compared as a number:
# Bash integer arithmetic wraps around on a large value.
# validate_environment has already refused a leading 0.
#
# @env DECKRD_LOCK_WAIT Seconds to wait (default 180, at most 180)
# @stdout The wait limit in seconds
# @return 0 on success
_lock_get_wait_limit() {
  local limit="${DECKRD_LOCK_WAIT:-180}"
  ((${#limit} > 3 || limit > 180)) && limit=180
  echo "$limit"
}

# _lock_acquire - Create the lock file, waiting while another call holds it
#
# noclobber makes the creation exclusive: it fails when the file already exists.
# The wait adds up the seconds slept, up to the limit of _lock_get_wait_limit.
#
# @arg $1 string Lock file
# @return 0 when the lock file is created, 2 when the wait limit is reached
_lock_acquire() {
  local limit waited=0
  limit="$(_lock_get_wait_limit)"
  until (set -o noclobber && : > "$1") 2> /dev/null; do
    ((waited < limit)) || return 2
    sleep 1
    ((waited += 1))
  done
}

# _index_select_kind - Set the index file name, the padding width, and the number finders of a kind
#
# @arg $1 string Kind (task-file, task-id, n-id)
# @set file width find_highest find_number  Variables that the caller declares as local
# @stderr The unknown kind
# @return 0 on success, 1 on a missing or unknown kind
_index_select_kind() {
  case "$1" in
    task-file)
      file=tasks.index width=2 find_highest=(_filename_get_highest task-)
      find_number=(_filename_find_number task- .tasks.md)
      ;;
    task-id)
      file=tasks.t-id.index width=2 find_highest=(_taskid_get_highest)
      find_number=(_taskid_find_number)
      ;;
    n-id)
      file=tasks.n-tasklist.index width=3 find_highest=(_filename_get_highest N-)
      find_number=(_filename_find_number N- .tasklist.md)
      ;;
    *)
      echo "Error: missing or unknown kind: '$1'" >&2
      return 1
      ;;
  esac
}

# _lock_take_index - Select the index of a kind, prepare the module directories, and take the lock
#
# A missing tasks/ or temp/ directory of the module is created first (R-002).
# The lock file temp/<index file name>.lock must be held from before the index is read
# until it is replaced (R-003). The caller removes it.
#
# @arg $1 string Module directory
# @arg $2 string Kind (task-file, task-id, n-id)
# @set width index lock find_highest find_number  Variables that the caller declares as local
# @stderr The unknown kind, the directory that cannot be created,
#   or the index file and the lock file when the lock is not obtained
# @return 0 on success, 1 on a missing or unknown kind,
#   2 when a directory cannot be created, or the lock is not obtained within the wait limit
_lock_take_index() {
  local file dir
  _index_select_kind "$2" || return
  for dir in "$1/tasks" "$1/temp"; do
    mkdir -p "$dir" && continue
    echo "Error: cannot create directory: '${dir}'" >&2
    return 2
  done
  index="$1/tasks/${file}"
  lock="$1/temp/${file}.lock"
  _lock_acquire "$lock" && return 0
  echo "Error: cannot lock index '${index}'; lock file: '${lock}'" >&2
  return 2
}

# _index_get_next_number - Print the number after the highest existing one
#
# Only _index_correct uses it: the normal issue path does not look for the highest number.
#
# @env index find_highest  Set by _lock_take_index
# @stdout The number without padding
# @return 0 on success
_index_get_next_number() {
  echo $(($("${find_highest[0]}" "${index%/*}" "${find_highest[@]:1}") + 1))
}

# _index_get_highest - Print the number of an index file
#
# The content must be a decimal number of 1 or more without a leading zero,
# followed by at most one LF or CRLF (R-006). $(< file) would drop every
# trailing line ending, so the whole file is read with read.
# read returns non-zero at end of file even on success, so its status is ignored:
# only a failed redirection of the group means that the file cannot be opened.
# It is tested with ||, because ! does not invert a failed redirection.
# content starts empty, so that a failed read counts as broken content,
# also with set -u.
#
# @arg $1 string Index file
# @stdout The number without the line ending
# @stderr The index file, with the reason: missing, cannot be read, or broken content
#   (after the message of Bash when it cannot be opened)
# @return 0 on success, 1 when the file does not exist,
#   2 when it exists but cannot be opened or read (a directory, no permission),
#   3 when its content is broken
_index_get_highest() {
  local content='' valid=$'^([1-9][0-9]*)(\r?\n)?$'
  if [[ ! -e $1 ]]; then
    echo "Error: missing index: '$1'" >&2
    return 1
  fi
  { [[ ! -d $1 ]] && { IFS= read -r -d '' content || :; }; } < "$1" || {
    echo "Error: cannot read index: '$1'" >&2
    return 2
  }
  if [[ ! $content =~ $valid ]]; then
    echo "Error: broken index: '$1'" >&2
    return 3
  fi
  echo "${BASH_REMATCH[1]}"
}

# _index_write - Replace an index file by rename, so that it is never partial
#
# A directory at the index path is refused before mktemp: mv would move the
# temporary file into it and succeed.
#
# @arg $1 string Index file
# @arg $2 int Value to store
# @stderr The index file when it cannot be written
# @return 0 on success, 2 when the index cannot be written
_index_write() {
  local next
  if [[ ! -d $1 ]] && next="$(mktemp "$1.XXXXXX")"; then
    echo "$2" > "$next" && mv "$next" "$1" && return 0
    rm -f "$next"
  fi
  echo "Error: cannot write index: '$1'" >&2
  return 2
}

# _index_correct - Set the index to the highest existing number plus 1
#
# The old content is not read. It prints nothing on success (R-005, R-028).
#
# @env index find_highest  Set by the caller, which holds the lock
# @set The index file is replaced
# @stderr The index file when it cannot be written
# @return 0 on success, 2 when the index cannot be written
_index_correct() {
  _index_write "$index" "$(_index_get_next_number)"
}

# _index_check_duplicate - Fail when a file already holds the number to be issued
#
# A duplicate is only reported, never corrected: the index stays as it is (R-014, DR-72).
#
# @arg $1 int Number to be issued
# @env index width find_number  Set by _lock_take_index
# @stderr The padded number and the file that holds it
# @return 0 when the number is free, 2 on an ID duplicate
_index_check_duplicate() {
  local path
  path="$("${find_number[0]}" "${index%/*}" "$1" "${find_number[@]:1}")"
  [[ -z $path ]] && return 0
  printf "Error: ID duplicate: number %0*d is already used by '%s'\n" "$width" "$1" "$path" >&2
  return 2
}

# _index_issue_number - Print the number of the locked index and store the next one
#
# The number of a valid index is used as it is: it is not compared with the highest
# existing number. It is only refused when a file holds that same number
# (_index_check_duplicate), and then the index is not written.
# A missing or broken index (status 1 or 3 of _index_get_highest) is set by
# _index_correct, reported on standard error, and read again (R-005, R-006).
# An index that cannot be read is not corrected.
#
# @env index width find_highest find_number  Set by _lock_take_index
# @set The index file is replaced with the number plus 1
# @stdout The number without padding
# @stderr The corrected index and value, or the reason of a failure
# @return 0 on success, 2 on an ID duplicate, or when the index cannot be read or written
_index_issue_number() {
  local number status=0 reason=missing
  number="$(_index_get_highest "$index" 2> /dev/null)" || status=$?
  case $status in
    0) ;;
    1 | 3)
      ((status == 3)) && reason=broken
      _index_correct || return
      number="$(_index_get_highest "$index")" || return 2
      echo "Corrected ${reason} index: '${index}' set to ${number}" >&2
      ;;
    *)
      echo "Error: cannot read index: '${index}'" >&2
      return 2
      ;;
  esac
  _index_check_duplicate "$number" || return
  _index_write "$index" $((number + 1)) || return
  echo "$number"
}

# _module_is_existing - Check that a normalized path names a module that exists
#
# Both elements must pass validate_module_name, and the module directory must exist.
#
# @arg $1 string Module path, normalized and with its elements joined by slashes
# @stderr The name that validate_module_name rejects; nothing for a missing slash or directory
# @return 0 on an existing <namespace>/<module>, 1 otherwise
_module_is_existing() {
  [[ $1 == */* ]] && validate_module_name "${1%/*}" && validate_module_name "${1#*/}" \
    && [[ -d "${DECKRD_DOCS_DIR}/$1" ]]
}

# _module_resolve - Print the normalized form of a module that exists
#
# The module is exactly two elements that both pass validate_module_name, and it is
# built from the output of normalize_module_path, so ns\mod is ns/mod.
# An argument with a newline is refused: normalize_module_path prints one element
# per line, so it would be read as two elements.
#
# @arg $1 string Module in the <namespace>/<module> form; a backslash is read as a slash
# @stdout The module in the <namespace>/<module> form
# @stderr The rejected module
# @return 0 on success, 1 on a missing, malformed, or nonexistent module
_module_resolve() {
  local module newline=$'\n'
  module="$(normalize_module_path "$1")" && module="${module//$newline//}"
  if [[ $1 == *"$newline"* ]] || ! _module_is_existing "$module"; then
    echo "Error: missing, malformed, or nonexistent module: '$1'" >&2
    return 1
  fi
  echo "$module"
}

# get_reserved_id - Issue the next number of the module from its index file
#
# The number is read from the index and number plus 1 is stored. A valid index is
# not compared with the highest existing number, so a free value below it is issued
# as it is. When a file already holds the number (ID duplicate), the call fails and
# the index is left unchanged; it is never corrected automatically (R-014, DR-72).
# A missing or broken index is first set to the highest existing number plus 1,
# with a message on standard error.
# The lock is removed after success and failure alike, only when this call took it.
# The module is checked and normalized by _module_resolve.
# An invalid DECKRD_LOCK_WAIT is refused by validate_environment before anything
# is created or changed (DR-71): it can be set after this library is loaded.
#
# @arg $1 string Module in the <namespace>/<module> form; a backslash is read as a slash
# @arg $2 string Kind (task-file, task-id, n-id)
# @env DECKRD_LOCK_WAIT Seconds to wait for the lock (default 180)
# @set The index file is replaced with the number plus 1
# @stdout The number, padded to 2 digits (task-file, task-id) or 3 digits (n-id)
# @stderr The corrected index and value, or the reason of a failure
# @return 0 on success, 1 on an invalid argument or DECKRD_LOCK_WAIT,
#   2 on an ID duplicate, when a directory cannot be created, the lock is not obtained
#   within the wait limit, or the index cannot be read or written
get_reserved_id() {
  local width index lock number module status=0
  local -a find_highest find_number
  validate_environment || return 1
  module="$(_module_resolve "${1:-}")" || return
  _lock_take_index "${DECKRD_DOCS_DIR}/${module}" "${2:-}" || return
  number="$(_index_issue_number)" || status=$?
  rm -f "$lock"
  ((status == 0)) || return "$status"
  printf '%0*d\n' "$width" "$number"
}

# _index_create - Create the index file of one kind when it is missing
#
# A missing index is set by _index_correct, without a message.
# The lock is removed after success and failure alike, only when this call took it.
#
# @arg $1 string Module directory
# @arg $2 string Kind (task-file, task-id, n-id)
# @env DECKRD_LOCK_WAIT Seconds to wait for the lock (default 180)
# @stderr The reason of a failure
# @return 0 on success, 1 on an unknown kind,
#   2 when a directory cannot be created, the index cannot be written,
#   or the lock is not obtained within the wait limit
_index_create() {
  local width index lock status=0
  local -a find_highest find_number
  _lock_take_index "$1" "$2" || return
  [[ -f $index ]] || _index_correct || status=$?
  rm -f "$lock"
  return "$status"
}

# create_index_files - Create the index files of a module without issuing a number
#
# A missing index is set to the highest existing number plus 1, under the same
# exclusive access as get_reserved_id (DR-51), without a message.
# An existing index is left as it is, even when it is broken or stale (DR-62).
# An invalid DECKRD_LOCK_WAIT is refused by validate_environment before anything
# is created (DR-71).
# A missing or empty module directory is refused before anything is created:
# the paths under it would start at the filesystem root.
#
# @arg $1 string Module directory
# @env DECKRD_LOCK_WAIT Seconds to wait for each lock (default 180)
# @stderr The invalid DECKRD_LOCK_WAIT, the missing module directory,
#   the directory that cannot be created,
#   the index file that cannot be written,
#   or the index file and the lock file of a lock that is not obtained
# @return 0 on success, 1 on an invalid DECKRD_LOCK_WAIT or a missing module directory,
#   2 when a directory cannot be created, an index cannot be written,
#   or a lock is not obtained within the wait limit
create_index_files() {
  local kind
  validate_environment || return 1
  if [[ -z ${1:-} ]]; then
    echo "Error: missing module directory: '${1:-}'" >&2
    return 1
  fi
  for kind in task-file task-id n-id; do
    _index_create "$1" "$kind" || return
  done
}

# normalize_module_path - Print each element of a module path on its own line
#
# Every backslash is read as a slash. A path holds one or two elements, none empty.
# The characters of an element are not checked.
#
# @arg $1 string Module path
# @stdout One element per line
# @stderr The rejected path
# @return 0 on success, 1 on an empty path, an empty element, or more than two elements
normalize_module_path() {
  local path="${1//\\//}" newline=$'\n'
  if [[ -z $path || $path == /* || $path == */ || $path == */*/* ]]; then
    echo "Error: missing or malformed module path: '$1'" >&2
    return 1
  fi
  printf '%s\n' "${path//\//$newline}"
}

# validate_module_name - Check one element of a module path against the module name pattern
#
# The pattern is MODULE_SYMBOL of bootstrap.lib.sh; it is not defined here.
# It is matched under LC_ALL=C: in other locales [a-z] can match non-ASCII letters.
#
# @arg $1 string Module name
# @env MODULE_SYMBOL  Set by bootstrap
# @stderr The rejected name
# @return 0 if the name matches the whole pattern, 1 otherwise
validate_module_name() {
  local LC_ALL=C
  if ! is_name_format "$1" "$MODULE_SYMBOL"; then
    echo "Error: invalid module name: '$1'" >&2
    return 1
  fi
}
