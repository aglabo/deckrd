#!/usr/bin/env bash
# src: runners/libs/utils.lib.sh
# @(#) : common utility library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# Refuse to load before init-vars.lib.sh. Checked before the guard below, so that
# sourcing again after init-vars.lib.sh still loads this file
if [[ -z ${_AGLA_LIB_DIR:-} ]]; then
  echo "Error: utils.lib.sh: source init-vars.lib.sh first" >&2
  return 1
fi

# Guard against double sourcing
[[ -n ${_LIB_UTILS_LOADED:-} ]] && return 0
readonly _LIB_UTILS_LOADED=1

# normalize_path()
# shellcheck source=runners/libs/path.lib.sh disable=SC1091 # path.lib.sh is in the same directory as this file
. "${_AGLA_LIB_DIR}/path.lib.sh"

# Exit code for a config file that is not found (EX_CONFIG, the BSD configuration error code)
readonly EXIT_CONFIG_NOT_FOUND=78

#
# @description Print the first path that is an existing file. Each path is passed through
#              normalize_path(). The mode decides what happens to a rejected path, such as
#              an empty one: "skip" goes on to the next path without a message, "strict"
#              stops with the message of normalize_path(). In both modes a path whose leading
#              ${NAME} is unset or unusable is skipped.
#              The caller decides what to do when no file is found
# @arg $1 string Mode: skip or strict
# @arg $@ string Config file paths in lookup order; relative paths are relative to PROJECT_ROOT.
#                A path may start with ${NAME}, such as ${XDG_CONFIG_HOME} or ${HOME}
# @stdout Normalized path of the first existing file; an empty string when there is none;
#         nothing on error
# @stderr "Error: invalid mode: <mode>" when the mode is unknown
# @stderr The message of normalize_path() for a rejected path in strict mode
# @exitcode 0 File found
# @exitcode 1 Unknown mode, or a rejected path in strict mode
# @exitcode 78 (EXIT_CONFIG_NOT_FOUND) No file found
#
resolve_configs() {
  local __mode="${1-}" __candidate __expanded __path

  case $__mode in
    skip | strict) shift ;;
    *)
      echo "Error: invalid mode: ${__mode}" >&2
      return 1
      ;;
  esac

  for __candidate in "$@"; do
    # A candidate built on a variable that is not available does not apply here
    if [[ -n $__candidate ]]; then
      __expanded="$(_resolve_environ "$__candidate")" || continue
      _anchor_path "$__expanded" > /dev/null || continue
    fi
    if [[ $__mode == strict ]]; then
      __path="$(normalize_path "$__candidate")" || return 1
    else
      __path="$(normalize_path "$__candidate" 2> /dev/null)" || continue
    fi
    if [[ -f $__path ]]; then
      echo "$__path"
      return 0
    fi
  done
  echo ''
  return "$EXIT_CONFIG_NOT_FOUND"
}

#
# @description Report a failure of resolve_configs() and pass its status on. A runner calls it
#              as: resolve_configs ... || report_config_error $? <name> || return
# @arg $1 number Status of resolve_configs()
# @arg $2 string Config file name shown when no file was found
# @stderr "Error: config file not found: <name>" when the status is 78
# @exitcode $1 Always
#
report_config_error() {
  [[ $1 != "$EXIT_CONFIG_NOT_FOUND" ]] || echo "Error: config file not found: $2" >&2
  return "$1"
}
