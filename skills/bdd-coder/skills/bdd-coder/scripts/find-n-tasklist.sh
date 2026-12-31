#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/find-n-tasklist.sh
# @(#) : natural task list finder
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

set -euo pipefail

# ERE of a Scenario number: 01-99, then 100 and higher with no leading zero (no 00)
_SCENARIO_NO='(0[1-9]|[1-9][0-9]+)'

#
# @description Check the arguments of find_n_tasklist
# @arg $1 string The temp directory
# @arg $2 string The natural task ID. Its digits are ASCII 0-9 only, in any locale
# @stderr The rejected argument
# @exitcode 0 The directory is not empty and the ID is N-<Target> or
#   N-<Target>-<Scenario>. The Target number takes three or more digits. The
#   Scenario number is 01-99, then 100 and higher with no leading zero; 00 is
#   not allowed
# @exitcode 1 Otherwise
#
_check_args() {
  local LC_ALL=C
  [[ -n $1 ]] || {
    echo 'Error: the temp directory is required' >&2
    return 1
  }
  local form="^N-[0-9]{3,}(-${_SCENARIO_NO})?\$"
  [[ $2 =~ $form ]] || {
    echo "Error: the ID must be N-<Target> or N-<Target>-<Scenario> (Target: 3 or more digits; Scenario: 01-99, then 100 and higher; 00 is not allowed): $2" >&2
    return 1
  }
}

#
# @description Check that a path that is not a directory can be taken as absent:
#   an unsearchable directory above it hides whether it exists
# @arg $1 string The path
# @exitcode 0 The nearest existing ancestor is searchable or not a directory
# @exitcode 2 The nearest existing ancestor is an unsearchable directory
#
_check_absent() {
  local ancestor="$1"
  until [[ -e $ancestor || $ancestor == [./] ]]; do
    ancestor="$(dirname -- "$ancestor")"
  done
  [[ ! -d $ancestor || -x $ancestor ]] || return 2
}

#
# @description Print the *.tasklist.md files under a directory that have a
#   "  - Task ID: `<ID>`" line starting at the line head. A Target ID (N-<Target>)
#   matches the lines of its Scenarios only, whose number is _SCENARIO_NO
#   (grep -E). The closing backquote ends the ID, so a longer number does not
#   match. The line end is not anchored, so CRLF files match too. Symlinks to
#   directories and files are followed, and --include applies to the name of the
#   link. A broken symlink named *.tasklist.md fails the search
# @arg $1 string The task list directory, which may not exist
# @arg $2 string The checked natural task ID
# @stdout The matching paths, one per file
# @stderr The messages of grep
# @exitcode 0 The search ran, or the directory does not exist
# @exitcode 2 or more grep failed, with its exit code, or the directory cannot
#   be checked because a directory above it is unsearchable (2)
#
_list_matches() {
  local pattern="$2"
  [[ $2 == N-*-* ]] || pattern="$2-${_SCENARIO_NO}"
  [[ -d $1 ]] || {
    _check_absent "$1"
    return
  }
  grep -RlE --include='*.tasklist.md' "^  - Task ID: \`${pattern}\`" "$1" || {
    local status=$?
    [[ $status -eq 1 ]] || return "$status"
  }
}

#
# @description Find the one task list file that holds a natural task ID, searching
#   <temp_dir>/tasklist recursively
# @arg $1 string The temp directory
# @arg $2 string The natural task ID, N-<Target> or N-<Target>-<Scenario>.
#   The Target number takes three or more digits. The Scenario number is 01-99,
#   then 100 and higher with no leading zero; 00 is not allowed. A third
#   argument is rejected, even an empty one
# @stdout The path of the file, only on success
# @stderr The rejected argument or the number of arguments, that no file has the
#   ID, the files that have it, or that the search failed
# @exitcode 0 Exactly one file has the ID
# @exitcode 1 An argument is rejected, or there are more than two arguments
# @exitcode 2 No file has the ID, so the request has to be decomposed again
# @exitcode 3 More than one file has the ID
# @exitcode 4 The search failed, such as on an unreadable or unsearchable
#   directory, so whether a file has the ID is unknown
#
find_n_tasklist() {
  [[ $# -le 2 ]] || {
    echo "Error: too many arguments: $#" >&2
    return 1
  }
  local dir="${1-}" id="${2-}"
  _check_args "$dir" "$id" || return 1
  local files
  files="$(_list_matches "${dir}/tasklist" "$id")" || {
    echo "Error: could not search the task lists for ${id}" >&2
    return 4
  }
  [[ -n $files ]] || {
    echo "Error: no task list has ${id}; decompose the request again" >&2
    return 2
  }
  [[ $files != *$'\n'* ]] || {
    printf 'Error: more than one task list has %s:\n%s\n' "$id" "$files" >&2
    return 3
  }
  echo "$files"
}

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  find_n_tasklist "$@"
fi
