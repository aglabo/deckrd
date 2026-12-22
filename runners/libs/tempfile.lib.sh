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

# temp_name - Print a candidate temp file path
#
# Prints "${TMPDIR:-/tmp}/agla-temp.XXXXXX" with the X characters replaced, and
# creates nothing. /tmp is used when TMPDIR is unset or empty.
# The name is not reserved: another process can take it before the caller does.
# Callers that create the file or directory must use make_temp instead.
#
# @stdout the candidate path
# @return the status of mktemp
temp_name() {
  mktemp -u "${TMPDIR:-/tmp}/agla-temp.XXXXXX"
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
