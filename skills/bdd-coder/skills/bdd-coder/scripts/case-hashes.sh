#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/case-hashes.sh
# @(#) : Case block hasher for tasks.md
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

set -euo pipefail

# A non-blank line that starts in column 0, which ends a Case block
_BLOCK_END='^[^[:space:]]'
# A Case ID: T-XX-YY-ZZ with parts of 2 digits
_CASE_ID='^T(-[0-9]{2}){3}$'

#
# @description Print the command usage
# @stdout Usage text
# @exitcode 0 always
#
usage() {
  echo 'Usage: case-hashes.sh [-h|--help] <tasks_md> <CaseID>...'
}

#
# @description Print a line without its trailing whitespace, CR included. A blank line
#   prints nothing. What counts as whitespace follows the locale of the caller
# @arg $1 string The line
# @stdout The trimmed line
# @exitcode 0 always
#
print_trimmed() {
  local line="${1%"${1##*[![:space:]]}"}"
  [[ -z $line ]] || printf '%s\n' "$line"
}

#
# @description Print a block that starts at a Case line, up to the next non-blank line
#   that starts in column 0. The marker of the Case line is printed unchecked.
#   Matches in the locale of the caller
# @arg $1 string The Case line
# @arg $@ string The lines after the Case line, from the second argument on
# @stdout The lines of the block
# @exitcode 0 always
#
print_block() {
  local line
  # Every marker is 5 characters long: "- [?]"
  print_trimmed "- [ ]${1:5}"
  for line in "${@:2}"; do
    [[ ! $line =~ $_BLOCK_END ]] || break
    print_trimmed "$line"
  done
}

#
# @description Print the normalized block of a Case: its Case line and the following
#   lines up to the next non-blank line that starts in column 0. The marker of the
#   Case line is printed unchecked. Trailing whitespace, CR included, and blank lines
#   are dropped. Whitespace inside a line and indentation are kept. The function and
#   the functions it calls run in the C locale, so that only ASCII whitespace counts
#   as whitespace under any caller locale. Other characters, U+3000 included, are
#   content
# @arg $1 string The Case ID
# @arg $@ string The lines of the tasks file, from the second argument on
# @stdout The lines of the block
# @exitcode 0 always
#
case_block() {
  local LC_ALL=C
  local head="^- \[[ xX]\] \*\*$1\*\*:"
  shift
  while (($# > 0)); do
    if [[ $1 =~ $head ]]; then
      print_block "$@"
      return
    fi
    shift
  done
}

#
# @description Print the hash of the block of each Case. The hash is the one that
#   git hash-object gives for the normalized block, each line ending in LF
# @arg $1 string The tasks file
# @arg $@ string The Case IDs, from the second argument on
# @stdout `<CaseID> <hash>` per Case ID, in argument order, or `<CaseID> missing` for
#   a Case that is not in the file
# @exitcode 0 A line is printed for every Case ID
#
case_hashes() {
  local id block hash
  local -a lines
  mapfile -t lines < "$1"
  for id in "${@:2}"; do
    block="$(case_block "$id" ${lines[@]+"${lines[@]}"})"
    if [[ -z $block ]]; then
      echo "${id} missing"
      continue
    fi
    hash="$(git hash-object --stdin <<< "$block")"
    echo "${id} ${hash}"
  done
}

#
# @description Check that every argument is a Case ID
# @arg $@ string The arguments to check
# @stderr The first argument that is not a Case ID
# @exitcode 0 Every argument is a Case ID
# @exitcode 1 An argument is not a Case ID
#
check_case_ids() {
  local id
  for id in "$@"; do
    [[ $id =~ $_CASE_ID ]] || {
      echo "Error: not a Case ID: ${id}" >&2
      return 1
    }
  done
}

#
# @description Check the arguments that name the tasks file and the Cases
# @arg $1 string The tasks file
# @arg $@ string The Case IDs, from the second argument on
# @stderr The error of the arguments
# @exitcode 0 The arguments are valid
# @exitcode 1 Fewer than 2 arguments are given, the tasks file is not a readable
#   file, or an argument after it is not a Case ID
#
check_arguments() {
  if (($# < 2)); then
    echo 'Error: a tasks file and at least one Case ID are required' >&2
    return 1
  fi
  if [[ ! -f $1 || ! -r $1 ]]; then
    echo "Error: cannot read the tasks file: $1" >&2
    return 1
  fi
  check_case_ids "${@:2}"
}

#
# @description Main entry point
# @arg $@ string The command line arguments
# @stdout The usage when -h or --help is given, otherwise the output of case_hashes
# @stderr The error of the arguments
# @exitcode 0 The hashes are printed, or help was requested
# @exitcode 1 The arguments are invalid (see check_arguments). Nothing is printed
#   on stdout
#
main() {
  if [[ ${1-} == -h || ${1-} == --help ]]; then
    usage
    return 0
  fi
  check_arguments "$@" || return 1
  case_hashes "$@"
}

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  main "$@"
fi
