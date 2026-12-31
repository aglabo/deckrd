#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/naming.lib.sh
# @(#) : Naming library - pick a random adjective
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

if [[ -n ${_NAMING_LIB_LOADED:-} ]]; then
  return 0
fi
readonly _NAMING_LIB_LOADED=1

_ADJECTIVES=(
  ancient bold brave calm clear cool dark deep dire dusty
  early fair fast firm free full good grand great grim hard
  high keen kind late lazy lean light lone lost mild neat
  nice noble odd pale plain proud pure quiet rare rich rough
  round safe sharp short shy slim slow smart soft solid stark
  stern still stone swift tall tame thin tiny tidy tough true
  vast warm wide wild wise young
)

# adjective_random - Pick a random adjective from _ADJECTIVES
#
# @stdout One adjective word (e.g. "bold")
# @return 0 on success, 1 on error (empty array)
adjective_random() {
  if [[ ${#_ADJECTIVES[@]} -eq 0 ]]; then
    echo "Error: adjective_random: _ADJECTIVES array is empty" >&2
    return 1
  fi

  printf '%s\n' "${_ADJECTIVES[$RANDOM % ${#_ADJECTIVES[@]}]}"
}
