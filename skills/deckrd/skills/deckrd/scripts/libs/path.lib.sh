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
