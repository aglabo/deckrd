#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/libs/path.lib.sh - Path library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/path.lib.sh"

# shellcheck shell=bash

if [[ -n ${_PATH_LOADED:-} ]]; then
  return 0
fi
readonly _PATH_LOADED=1

# _is_absolute - Succeed for "/..." and "X:/..."
_is_absolute() {
  local LC_ALL=C
  [[ $1 == /* || $1 == [A-Za-z]:/* ]]
}

# _resolve_dots - Resolve "." and ".." of an absolute path by string processing
#
# The file system is not looked at and symbolic links are not followed. Repeated and
# trailing "/" are removed; the root "/", "//" (UNC) or "X:/" is kept, and ".." at
# the root stays at the root.
#
# @arg $1 string absolute path with "/" separators
# @stdout the resolved path
# @return 0 always
_resolve_dots() {
  local LC_ALL=C
  local __root=/ __rest __name __kept=""
  case $1 in
    [A-Za-z]:/*) __root=${1:0:3} ;;
    //[!/]*) __root=// ;;
  esac
  __rest=${1#"$__root"}

  while [[ -n $__rest ]]; do
    __name=${__rest%%/*}
    __rest=${__rest#"$__name"}
    __rest=${__rest#/}
    case $__name in
      '' | .) ;;
      ..) __kept=${__kept%/*} ;;
      *) __kept="${__kept}/${__name}" ;;
    esac
  done
  printf '%s%s\n' "$__root" "${__kept#/}"
}

# normalize_path - Print a path normalized, only when it is strictly under a directory
#
# Both arguments have "\" turned into "/" and "." / ".." resolved as strings. A relative
# <path> starts at <allowed_dir>. The result must be strictly under <allowed_dir>: the
# directory itself (also from an empty <path>) is rejected.
# Nothing else is done: ${NAME} is not expanded, name characters are not checked,
# symbolic links are not followed, and the file system is not read.
#
# @note The comparison is by string: "C:/x", "c:/x" and "/c/x" are different directories.
# @arg $1 string path, relative or absolute ("/..." or "X:/...")
# @arg $2 string allowed directory, absolute
# @stdout the normalized path
# @stderr "Error: allowed directory is not absolute: <allowed_dir>"
# @stderr "Error: path not accessible: <path>"
# @return 1 when <allowed_dir> is relative or empty, or the path is not under it, else 0
normalize_path() {
  local __path="${1//\\//}" __allowed="${2//\\//}"
  if ! _is_absolute "$__allowed"; then
    printf 'Error: allowed directory is not absolute: %s\n' "$2" >&2
    return 1
  fi
  __allowed="$(_resolve_dots "$__allowed")"
  _is_absolute "$__path" || __path="${__allowed}/${__path}"
  __path="$(_resolve_dots "$__path")"
  # "?*" also rejects the root itself when allowed_dir is a root
  if [[ $__path != "${__allowed%/}"/?* ]]; then
    printf 'Error: path not accessible: %s\n' "$1" >&2
    return 1
  fi
  printf '%s\n' "$__path"
}

# convert_drive_letter - Print a drive letter path in the form of the current shell
#
# Only "X:" at the head is replaced; everything after it is kept as is.
# A path that does not start with an ASCII drive letter and ":/" or ":\" is printed unchanged.
#   Git Bash (<uname -s> starts with "MINGW" or "MSYS"):    "/<lowercased x>"
#   WSL (<uname -r> contains "microsoft", ignoring case):  "<mount root>/<lowercased x>"
#   other shells: the path is printed unchanged
# uname is run for each value that is omitted or empty.
#
# @arg $1 string path ("X:/..." or "X:\...")
# @arg $2 string value of "uname -s" (default: output of "uname -s")
# @arg $3 string value of "uname -r" (default: output of "uname -r")
# @arg $4 string WSL mount root; one trailing "/" is dropped (default: "/mnt")
# @stdout the converted path
# @return 0 always
convert_drive_letter() {
  local LC_ALL=C
  local __drive=${1:0:1} __os=${2:-$(uname -s)} __release=${3:-$(uname -r)} __root=""
  if [[ $1 != [A-Za-z]:[/\\]* ]]; then
    printf '%s\n' "$1"
    return 0
  fi
  if [[ $__os != MINGW* && $__os != MSYS* ]]; then
    if [[ ${__release,,} != *microsoft* ]]; then
      printf '%s\n' "$1"
      return 0
    fi
    __root=${4:-/mnt}
    __root=${__root%/}
  fi
  printf '%s/%s%s\n' "$__root" "${__drive,,}" "${1:2}"
}

# to_shell_path - Print a path with "/" only, its drive letter in the form of the current shell
#
# Every "\" is turned into "/", then the leading drive letter is converted by
# convert_drive_letter. Everything else is kept: ".", "..", repeated and trailing "/",
# relative paths and an empty path. Only strings are processed: nothing is expanded and
# the file system is not read.
#
# @note No path is rejected. It is not a safety check and does not replace normalize_path.
# @arg $1 string path
# @arg $2 string value of "uname -s" (default: output of "uname -s")
# @arg $3 string value of "uname -r" (default: output of "uname -r")
# @arg $4 string WSL mount root (default: "/mnt")
# @stdout the converted path
# @return 0 always
to_shell_path() {
  convert_drive_letter "${1//\\//}" "${2:-}" "${3:-}" "${4:-}"
}
