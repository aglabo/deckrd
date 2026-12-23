#!/usr/bin/env bash
# src: ./runners/libs/tempfile.lib.sh
# @(#) : Temporary file library
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# USAGE: source this file, do NOT execute directly.

# shellcheck shell=bash

if [[ -n ${_LIB_TEMPFILE_LOADED:-} ]]; then
  return 0
fi
readonly _LIB_TEMPFILE_LOADED=1

# normalize_path(); init-vars.lib.sh of this directory also loads path.lib.sh
# shellcheck source=runners/libs/init-vars.lib.sh disable=SC1091 # init-vars.lib.sh is in the same directory as this file
. "$(dirname "${BASH_SOURCE[0]}")/init-vars.lib.sh"

# temp_name - Print a candidate temp file path
#
# Prints "<dir>/<prefix>-temp.XXXXXX" with the X characters replaced, and creates
# nothing. <prefix> is $1, or agla when $1 is omitted or empty. <dir> is TMPDIR,
# else TEMP, else /tmp; an unset or empty variable is skipped. <dir> is printed in
# the bash form ("C:\dir" as "/c/dir") made by
# normalize_path(), with <dir> itself as the allowed directory. A relative <dir>,
# or one holding a name normalize_path() does not allow, is an error.
# A <prefix> holding anything but ASCII letters, ASCII digits, "_" or "-" is an
# error, checked before <dir>.
# The name is not reserved: another process can take it before the caller does.
# Callers that create the file or directory must use make_temp instead.
#
# @arg $1 name prefix (optional; agla when omitted or empty)
#
# @stdout the candidate path
# @stderr "Error: invalid prefix: <prefix>" when <prefix> is rejected
# @stderr the normalize_path message when <dir> is rejected
# @return 1 when <prefix> or <dir> is rejected, else the status of mktemp
temp_name() {
  # Keep [:alnum:] ASCII-only in every locale
  local LC_ALL=C
  if [[ ${1-} == *[![:alnum:]_-]* ]]; then
    printf 'Error: invalid prefix: %s\n' "$1" >&2
    return 1
  fi
  local __dir="${TMPDIR:-${TEMP:-/tmp}}"
  __dir="$(normalize_path "$__dir" --allow "$__dir")" || return 1
  mktemp -u "${__dir%/}/${1:-agla}-temp.XXXXXX"
}

# make_temp - Create a temp file or directory and print its path
#
# Creates "${TMPDIR:-/tmp}/agla-temp.XXXXXX" with the X characters replaced in one
# mktemp call, so the name cannot be taken between naming and creating.
# /tmp is used when TMPDIR is unset or empty. The caller removes the result.
# Does not use temp_name, whose name is not reserved.
#
# @arg $1 -d to create a directory instead of a file (optional)
#
# @stdout the created path
# @stderr the mktemp message on failure
# @return the status of mktemp
make_temp() {
  mktemp "$@" "${TMPDIR:-/tmp}/agla-temp.XXXXXX"
}
