#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/resolve-docs-dir.sh
# @(#) : deckrd docs directory resolver
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file resolve-docs-dir.sh
# @brief Print the deckrd docs directory in the form that documents record
# @description
#   The skills run this script to learn `<docs_dir>`. The directory itself comes from
#   resolve_deckrd_docs_dir (bootstrap.lib.sh); this script only chooses the form.
#   The result depends on the caller: the current directory (the project root is its git
#   toplevel, or the directory itself outside git, when PROJECT_ROOT is unset) and the
#   environment (PROJECT_ROOT, DECKRD_DOCS, DECKRD_DOCS_DIR). Run it from within the project.
#   bdd-coder holds an identical copy; change both together.
#   It must run on bash 3.2 (macOS): no 4.x syntax, and guard empty arrays under set -u.
#
# @example
#   bash resolve-docs-dir.sh   # -> docs/.deckrd
#
# @exitcode 0 The directory is printed
# @exitcode 1 An argument is rejected, or the directory cannot be resolved
#
# @author atsushifx
# @version 0.1.0
# @license MIT

set -euo pipefail

# bootstrap.lib.sh rejects or rewrites the docs variables. This script checks them itself
# (and --help needs neither), so the library is sourced with them empty
_RAW_DOCS="${DECKRD_DOCS-}"
_RAW_DOCS_DIR="${DECKRD_DOCS_DIR-}"
DECKRD_DOCS='' DECKRD_DOCS_DIR=''

_SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=libs/bootstrap.lib.sh disable=SC1091
. "${_SCRIPT_DIR}/libs/bootstrap.lib.sh" --no-finalize
unset _SCRIPT_DIR
DECKRD_DOCS="${_RAW_DOCS}"
DECKRD_DOCS_DIR="${_RAW_DOCS_DIR}"
# shellcheck source=libs/utils.lib.sh disable=SC1091
. "${DECKRD_LIB_DIR}/utils.lib.sh"

#
# @description Print the command usage
# @stdout Usage text
# @exitcode 0 always
#
usage() {
  echo 'Usage: resolve-docs-dir.sh [-h|--help]'
}

#
# @description Check whether the path made of the given components is a symlink
# @arg $1 string The leading separator, `/` or `//`
# @arg $@ string Path components
# @exitcode 0 The path is a symlink
# @exitcode 1 Otherwise
#
_is_link() {
  local lead="$1" IFS='/'
  shift
  [[ -L "${lead}$*" ]]
}

#
# @description Drop the last component of the caller's `kept` array, for a `..`
# @arg $1 string The leading separator, `/` or `//`
# @set kept array The caller's components, one shorter (unchanged when empty)
# @exitcode 0 The `..` is applied
# @exitcode 1 The last component is a symlink
#
_pop_part() {
  ((${#kept[@]} > 0)) || return 0
  ! _is_link "$1" "${kept[@]}" || return 1
  unset "kept[$((${#kept[@]} - 1))]"
}

#
# @description Apply one path component to the caller's `kept` array
# @arg $1 string The leading separator, `/` or `//`
# @arg $2 string Component
# @set kept array The caller's components
# @exitcode 0 The component is applied
# @exitcode 1 A `..` follows a symlink
#
_push_part() {
  case "$2" in
    '' | .) ;;
    ..) _pop_part "$1" ;;
    *) kept+=("$2") ;;
  esac
}

#
# @description Remove the empty, `.` and `..` components of an absolute path. It works on
#   the string, so a `..` that follows a symlink is refused: removing both would name
#   another directory than the filesystem does
# @arg $1 string Absolute path with `/` separators
# @stdout The collapsed path, which keeps a leading UNC `//`
# @exitcode 0 The path is collapsed
# @exitcode 1 A `..` follows a symlink
#
_collapse_dots() {
  local lead='/' part
  local -a parts kept=()
  [[ $1 != //* ]] || lead='//'
  IFS='/' read -r -a parts <<< "$1"
  for part in ${parts[@]+"${parts[@]}"}; do
    _push_part "$lead" "$part" || return 1
  done
  local IFS='/'
  printf '%s%s\n' "$lead" "${kept[*]-}"
}

#
# @description Bring an absolute path to the one form used for comparison: `C:/x`,
#   `C:\x` and `/c/x` all become `/c/x`. The drive letter is
#   lowercased; the case of the rest is kept (see _case_filter). MSYS mount points such
#   as `/tmp` are not translated: such pairs compare as different
# @arg $1 string Absolute path
# @stdout The comparable path
# @exitcode 0 The path is converted
# @exitcode 1 The path cannot be collapsed (see _collapse_dots)
#
_comparable_path() {
  local path
  path="$(normalize_dir_path "$1")"
  if [[ $path =~ ^([A-Za-z]):(/.*)?$ ]]; then
    path="/$(printf '%s' "${BASH_REMATCH[1]}" | _lower)${BASH_REMATCH[2]}"
  fi
  _collapse_dots "$path"
}

#
# @description Lowercase the ASCII letters of stdin; other bytes are kept, so the length
#   does not change
# @stdin Text
# @stdout The lowercased text
# @exitcode 0 always
#
_lower() {
  LC_ALL=C tr 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' 'abcdefghijklmnopqrstuvwxyz'
}

#
# @description Check whether a path starts with a drive letter (`C:`, `C:/x`, `C:\x`)
# @arg $1 string Path
# @exitcode 0 It is a drive-letter path
# @exitcode 1 Otherwise
#
_is_drive_path() {
  [[ $1 == [A-Za-z]: || $1 == [A-Za-z]:[/\\]* ]]
}

#
# @description Name the filter that makes paths comparable. A pair with a drive-letter path
#   on either side is a Windows pair and ignores case; any other pair keeps it
# @arg $1 string Path as given
# @arg $2 string Path as given
# @stdout `_lower` or `cat`
# @exitcode 0 always
#
_case_filter() {
  if _is_drive_path "$1" || _is_drive_path "$2"; then
    echo _lower
  else
    echo cat
  fi
}

#
# @description Print a path relative to the root (`.` for the root itself). The keys decide
#   the match; the printed part comes from the path, so it keeps its letter case
# @arg $1 string Comparable path
# @arg $2 string Comparison key of the path (same length as the path)
# @arg $3 string Comparison key of the root
# @stdout One line when the path is inside the root, nothing otherwise
# @exitcode 0 The path is the root or inside it
# @exitcode 1 The path is outside the root
#
_print_inside() {
  local prefix="${3%/}/"
  case "$2" in
    "$3") printf '.\n' ;;
    "$prefix"*) printf '%s\n' "${1:${#prefix}}" ;;
    *) return 1 ;;
  esac
}

#
# @description Print a directory relative to the project root when it is inside it
#   (`.` for the root itself), and as given otherwise, or when either path cannot be
#   compared
# @arg $1 string Absolute directory
# @arg $2 string Absolute project root
# @stdout One line
# @exitcode 0 always
#
_display_path() {
  local path root fold
  if path="$(_comparable_path "$1")" && root="$(_comparable_path "$2")"; then
    fold="$(_case_filter "$1" "$2")"
    ! _print_inside "$path" "$(printf '%s' "$path" | "$fold")" "$(printf '%s' "$root" | "$fold")" || return 0
  fi
  printf '%s\n' "$1"
}

#
# @description Reject a docs directory value that cannot be used as is
# @arg $1 string Value, as given or as resolved
# @stderr The reason of the rejection
# @exitcode 0 The value is usable
# @exitcode 1 The value is rejected
#
_check_value() {
  case "$1" in
    *$'\n'* | *$'\r'*) echo 'Error: the docs directory contains a CR or newline' >&2 ;;
    '~'*) echo "Error: the docs directory starts with an unexpanded ~: $1" >&2 ;;
    *) return 0 ;;
  esac
  return 1
}

#
# @description Check that a docs directory is absolute: `/...`, `\...`, `C:/...` or `C:\...`
# @arg $1 string Resolved docs directory
# @stderr The rejected value
# @exitcode 0 The value is absolute
# @exitcode 1 The value is relative
#
_check_absolute() {
  case "$1" in
    /* | \\* | [A-Za-z]:/* | [A-Za-z]:\\*) return 0 ;;
  esac
  echo "Error: the docs directory is not an absolute path: $1" >&2
  return 1
}

#
# @description Resolve, validate and print the docs directory
# @stdout The directory on one line
# @stderr The rejected value
# @exitcode 0 The directory is printed
# @exitcode 1 The value is rejected
#
_print_docs_dir() {
  local docs
  # DECKRD_DOCS wins over DECKRD_DOCS_DIR, as in resolve_deckrd_docs_dir
  _check_value "${DECKRD_DOCS:-${_RAW_DOCS_DIR}}" || return 1
  # the appended x keeps trailing newlines, which $() would drop
  docs="$(resolve_deckrd_docs_dir && printf x)"
  docs="${docs%x}"
  _check_value "$docs" || return 1
  _check_absolute "$docs" || return 1
  _display_path "$docs" "$PROJECT_ROOT"
}

#
# @description Print the deckrd docs directory
# @arg $@ string -h or --help only
# @stdout The directory on one line, or the usage text
# @stderr The rejected argument or value
# @exitcode 0 The directory or the usage is printed
# @exitcode 1 An argument is rejected, or the value is not a usable absolute path (it has a
#   CR or newline, starts with `~`, or is relative)
#
main() {
  case "${1-}" in
    -h | --help)
      usage
      return 0
      ;;
  esac
  if (($# > 0)); then
    echo "Error: Unexpected argument: $1" >&2
    return 1
  fi
  _print_docs_dir
}

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  main "$@"
fi
