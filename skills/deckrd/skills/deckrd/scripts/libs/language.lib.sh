#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/language.lib.sh
# @(#) : Language library - the supported programming languages (init, project, module)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

if [[ -n ${_LANGUAGE_LIB_LOADED:-} ]]; then
  return 0
fi
readonly _LANGUAGE_LIB_LOADED=1

# Programming languages accepted by --prog. The one list for init, project, and module.
SUPPORTED_LANGUAGES=(typescript go python rust shell)

##
# @description Check a language against SUPPORTED_LANGUAGES (no output)
# @arg $1 string Language to check
# @return 0 if supported, 1 otherwise
validate_language() {
  local lang="$1" supported
  for supported in "${SUPPORTED_LANGUAGES[@]}"; do
    [[ $lang == "$supported" ]] && return 0
  done
  return 1
}

##
# @description Normalize language aliases (bash -> shell)
# @arg $1 string Language name
# @stdout The normalized language name
normalize_language() {
  case "$1" in
    bash) echo "shell" ;;
    *) echo "$1" ;;
  esac
}

##
# @description validate_language, with the error line for callers that report it
# @arg $1 string Language to check
# @stderr `Error: Unsupported language: <lang>. Supported: <list>` when unsupported
# @return 0 if supported, 1 otherwise
require_language() {
  validate_language "$1" && return 0
  echo "Error: Unsupported language: ${1}. Supported: ${SUPPORTED_LANGUAGES[*]}" >&2
  return 1
}
