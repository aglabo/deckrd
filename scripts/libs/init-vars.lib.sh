#!/usr/bin/env bash
# src: scripts/libs/init-vars.lib.sh
# @(#) : common runner variable initialization library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# Guard against double sourcing
[[ -n ${_LIB_INIT_VARS_LOADED:-} ]] && return 0
readonly _LIB_INIT_VARS_LOADED=1

# _AGLA_LIB_DIR: directory of this library; the other libraries are sourced from it.
# Always taken from this file, so that the environment cannot redirect what is sourced
_AGLA_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# PATH_ENVIRON, init_path_environ()
# shellcheck source=runners/libs/path.lib.sh disable=SC1091 # path.lib.sh is in the same directory as this file
. "${_AGLA_LIB_DIR}/path.lib.sh"

#
# @description Set the variables shared by the runner scripts.
#              Runs when this file is sourced, and can be called again
# @arg $1 string Path of the runner script; the caller of this function when omitted
# @set SCRIPT_ROOT Directory of the runner script
# @set PROJECT_ROOT Git repository root; a non-empty value is kept
# @set PATH_ENVIRON See init_path_environ()
# @exitcode 0 on success
#
init_vars() {
  local __caller="${1-${BASH_SOURCE[1]-}}"

  # shellcheck disable=SC2034 # read by the runner scripts that source this file
  SCRIPT_ROOT="$(cd "$(dirname "$__caller")" && pwd)"

  # PROJECT_ROOT: git repository root, or this file's own grandparent as fallback
  # git is anchored with -C to this lib's own directory, not the caller's cwd:
  # a runner invoked by absolute path from inside another repository would
  # otherwise pick up that repository's root.
  # This lib lives in <project>/runners/libs/, so two levels up is the project root.
  # Deriving it from SCRIPT_ROOT instead would assume every caller sits directly
  # under <project>/runners/, which breaks for callers such as runners/exec/.
  # The subshell is required: without it `||` would bind to `cd` alone and `pwd`
  # would always run, appending a second line when git succeeds.
  PROJECT_ROOT="${PROJECT_ROOT:-$(git -C "$_AGLA_LIB_DIR" rev-parse --show-toplevel 2> /dev/null || (cd "${_AGLA_LIB_DIR}/../.." && pwd) )}"

  init_path_environ
}

# BASH_SOURCE[1] is the runner script that sources this file
init_vars "${BASH_SOURCE[1]-}"
