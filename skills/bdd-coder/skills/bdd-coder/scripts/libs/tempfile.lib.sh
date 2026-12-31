#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/tempfile.lib.sh
# @(#) : Temporary file library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/tempfile.lib.sh"

# shellcheck shell=bash

if [[ -n ${_TEMPFILE_LOADED:-} ]]; then
  return 0
fi
readonly _TEMPFILE_LOADED=1

# _to_bash_drive - Convert the drive letter of a path to the bash form
#
# Turns "X:/dir" and "/X/dir" into "/x/dir", and "X:" and "/X" into "/x". Only the
# drive letter is lowercased; the rest is printed unchanged. Any other path is
# printed as is. String conversion only.
# Lowercases by table lookup, not by ",,", which bash 3.2 does not have.
#
# @arg $1 path with "/" separators
# @stdout the path
_to_bash_drive() {
  local LC_ALL=C
  local __path="$1" __upper=ABCDEFGHIJKLMNOPQRSTUVWXYZ __lower=abcdefghijklmnopqrstuvwxyz
  local __drive __rest __before
  if [[ $__path =~ ^([A-Za-z]):(/.*)?$ || $__path =~ ^/([A-Za-z])(/.*)?$ ]]; then
    __drive="${BASH_REMATCH[1]}" __rest="${BASH_REMATCH[2]}"
    __before="${__upper%%"$__drive"*}"
    # A lowercase letter is not in __upper, so __before is all of it
    ((${#__before} == ${#__upper})) || __drive="${__lower:${#__before}:1}"
    __path="/${__drive}${__rest}"
  fi
  printf '%s\n' "$__path"
}

# _temp_dir - Print the directory for temp files
#
# Picks TMPDIR, else TEMP, else /tmp; an unset or empty variable is skipped.
# Turns "\" into "/", converts a drive letter to the bash form (see
# _to_bash_drive()) and prints it without one trailing "/", so that "/" is printed
# as an empty line. The directory need not exist. No other library is used.
#
# @note Absolute means "/...", "X:/..." or "X:".
# @note "." and ".." segments are accepted and kept: they are neither rejected nor
#       resolved.
# @noargs
# @stdout the directory
# @stderr "Error: relative temp directory: <dir>" when <dir> is not absolute
# @return 1 when the directory is relative, else 0
_temp_dir() {
  local __dir="${TMPDIR:-${TEMP:-/tmp}}"
  __dir="${__dir//\\//}"
  if [[ $__dir != /* && $__dir != [A-Za-z]:/* && $__dir != [A-Za-z]: ]]; then
    printf 'Error: relative temp directory: %s\n' "$__dir" >&2
    return 1
  fi
  __dir="$(_to_bash_drive "$__dir")"
  printf '%s\n' "${__dir%/}"
}

# _check_prefix - Reject a temp name prefix with a disallowed character
#
# Allows ASCII letters, ASCII digits, "_" and "-" only, in every locale: LC_ALL=C
# keeps [:alnum:] ASCII-only. An empty prefix is allowed.
#
# @arg $1 prefix
# @stderr "Error: invalid prefix: <prefix>" when <prefix> is rejected
# @return 1 when <prefix> is rejected, else 0
_check_prefix() {
  local LC_ALL=C
  if [[ $1 == *[![:alnum:]_-]* ]]; then
    printf 'Error: invalid prefix: %s\n' "$1" >&2
    return 1
  fi
}

# temp_name - Print a candidate temp file path
#
# Prints "<dir>/<prefix>-temp.XXXXXX" with the X characters replaced, and creates
# nothing. <dir> is the directory of _temp_dir().
# A <prefix> rejected by _check_prefix() is an error, checked before <dir>.
# The name is not reserved: another process can take it before the caller does.
# Callers that create the file or directory must use make_temp instead.
#
# @arg $1 name prefix (optional; deckrd when omitted or empty)
# @stdout the candidate path
# @stderr "Error: invalid prefix: <prefix>" when <prefix> is rejected
# @stderr "Error: relative temp directory: <dir>" when <dir> is rejected
# @return 1 when <prefix> or <dir> is rejected, else the status of mktemp
temp_name() {
  _check_prefix "${1-}" || return 1
  local __dir
  __dir="$(_temp_dir)" || return 1
  mktemp -u "${__dir}/${1:-deckrd}-temp.XXXXXX"
}

# make_temp - Create a temp file or directory and print its path
#
# Creates "<dir>/<prefix>-temp.XXXXXX" with the X characters replaced in one
# mktemp call, so the name cannot be taken between naming and creating.
# <dir> is the directory of _temp_dir().
# Only a leading -d is read as an option; arguments after <prefix> are ignored,
# so no other option reaches mktemp. The caller removes the result.
# A <prefix> rejected by _check_prefix() is an error, checked before <dir>; then
# nothing is created.
#
# @arg $1 -d to create a directory instead of a file (optional)
# @arg $2 name prefix (optional; the first argument when -d is not given;
#         deckrd when omitted or empty)
# @stdout the created path
# @stderr "Error: invalid prefix: <prefix>" when <prefix> is rejected
# @stderr "Error: relative temp directory: <dir>" when <dir> is rejected
# @stderr the mktemp message on failure
# @return 1 when <prefix> or <dir> is rejected, else the status of mktemp
make_temp() {
  local __opt=""
  if [[ ${1-} == -d ]]; then
    __opt=-d
    shift
  fi
  _check_prefix "${1-}" || return 1
  local __dir
  __dir="$(_temp_dir)" || return 1
  mktemp ${__opt:+-d} "${__dir}/${1:-deckrd}-temp.XXXXXX"
}

# make_temp_beside - Create a temp file next to a target and print its path
#
# Creates "<target>.tmp.XXXXXX" with the X characters replaced, in the directory
# of <target>, so that moving it onto <target> stays atomic. _temp_dir() is not
# used and <target> need not exist; it is neither read nor changed. The caller
# removes or renames the result.
#
# @arg $1 target file path
# @stdout the created path
# @stderr the mktemp message on failure
# @return the status of mktemp
make_temp_beside() {
  mktemp "${1}.tmp.XXXXXX"
}
