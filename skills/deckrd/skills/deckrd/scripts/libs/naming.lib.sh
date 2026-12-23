#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/naming.lib.sh
# @(#) : Naming library - pick a random hacker name from hackers.dic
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

# Cache directory for generated filenames
# Override _FILENAME_CACHE_DIR directly in tests to isolate from DECKRD_LOCAL_DATA
_FILENAME_CACHE_DIR="${_FILENAME_CACHE_DIR:-${DECKRD_LOCAL_DATA:-$HOME/.local/share/deckrd}/cache/filenames}"

# Max retry count for generate_filename collision avoidance
NAMING_MAX_RETRIES="${NAMING_MAX_RETRIES:-5}"

# Default dictionary for hacker_random, resolved once at source time.
# BASH_SOURCE does not resolve symlinks, so a skill that links this library
# uses its own <skill>/assets/dic/hackers.dic. PROJECT_ROOT and SKILL_ROOT
# are intentionally not consulted. CDPATH is cleared so cd prints nothing.
_NAMING_DIC_DEFAULT="$(CDPATH='' cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../assets/dic/hackers.dic"

# Hint shown when the dictionary is missing or holds only a link target path.
# Both happen when a symlink is checked out as a plain text file.
_NAMING_SYMLINK_HINT="Hint: a symlink may have been checked out as a text file (e.g. core.symlinks=false on Windows)"

# _init_filename_cache - Ensure the filename cache directory exists
#
# @return 0 on success, 1 if _FILENAME_CACHE_DIR is unset or mkdir fails
_init_filename_cache() {
  local cache_dir="${_FILENAME_CACHE_DIR}"
  if [[ -z $cache_dir ]]; then
    echo "Error: _init_filename_cache: _FILENAME_CACHE_DIR is not set" >&2
    return 1
  fi
  mkdir -p "$cache_dir"
}

# _try_create_cache_file - Atomically create a cache entry for a filename
#
# Uses noclobber to prevent TOCTOU races: if the file already exists,
# the creation fails and returns 1.
#
# @arg $1 string filename  The filename to register in the cache
# @return 0 if newly created (filename is unique and now registered)
# @return 1 if file already exists or cache directory setup fails
_try_create_cache_file() {
  local filename="${1}"

  _init_filename_cache || return 1
  (
    set -o noclobber
    : > "${_FILENAME_CACHE_DIR}/${filename}"
  ) 2> /dev/null
}

_ADJECTIVES=(
  ancient bold brave calm clear cool dark deep dire dusty
  early fair fast firm free full good grand great grim hard
  high keen kind late lazy lean light lone lost mild neat
  nice noble odd pale plain proud pure quiet rare rich rough
  round safe sharp short shy slim slow smart soft solid stark
  stern still stone swift tall tame thin tiny tidy tough true
  vast warm wide wild wise young
)

# hacker_random - Pick a random hacker name from hackers.dic
#
# @arg $1 string (optional) Path to .dic file
#                           Default: <lib_dir>/../../assets/dic/hackers.dic
# @stdout One hacker short name (e.g. "knuth")
# @return 0 on success, 1 on error (file not found, empty, or only a link target path)
hacker_random() {
  local dic="${1:-${_NAMING_DIC_DEFAULT}}"

  if [[ ! -f $dic ]]; then
    echo "Error: hacker_random: file not found: ${dic}" >&2
    echo "${_NAMING_SYMLINK_HINT}" >&2
    return 1
  fi

  local -a entries
  mapfile -t entries < <(grep -Ev '^\s*(#|$)' "$dic")

  if [[ ${#entries[@]} -eq 0 ]]; then
    echo "Error: hacker_random: no entries found in: ${dic}" >&2
    return 1
  fi

  # A symlink checked out as text leaves the link target path as the only entry
  if [[ ${#entries[@]} -eq 1 && ${entries[0]} == */* ]]; then
    echo "Error: hacker_random: dictionary holds only a path: ${dic}" >&2
    echo "${_NAMING_SYMLINK_HINT}" >&2
    return 1
  fi

  local name
  name=$(shuf -n 1 -e -- "${entries[@]}") || return 1
  printf '%s' "$name"
}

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

# generate_hash - Print a short random hex hash
#
# Mixes in the PID, $RANDOM and nanoseconds, so parallel runs differ.
# Uniqueness is not guaranteed: callers retry on collision.
# A failing date is not an error. A sha256sum failure is detected with or without pipefail.
# The stderr of printf is discarded: with SIGPIPE ignored, a sha256sum that exits
# without reading would otherwise add a "Broken pipe" line.
#
# @arg $1 int (optional) Number of hex characters, default 4
# @stdout The first $1 hex characters of the sha256
# @stderr On a failure, one error line; a rejected length is printed with %q, so a newline stays on one line
# @return 0 on success, 1 when the length is empty or not an integer from 1 to 64,
#         or when sha256sum fails or prints no sha256
generate_hash() {
  local length="${1-4}"
  if [[ ! $length =~ ^[1-9][0-9]?$ ]] || ((length > 64)); then
    printf 'Error: generate_hash: length must be an integer from 1 to 64: %q\n' "${length}" >&2
    return 1
  fi
  local digest
  if ! digest=$(printf '%s-%s-%s' "$$" "$RANDOM" "$(date +%N)" 2> /dev/null | sha256sum 2> /dev/null) \
    || [[ ! $digest =~ ^[0-9a-f]{64} ]]; then
    echo "Error: generate_hash: sha256sum failed" >&2
    return 1
  fi
  printf '%s\n' "${digest:0:length}"
}

# _generate_filename - Internal: generate a filename candidate (no collision check)
#
# @arg $1 string slug    Base identifier for the filename
# @arg $2 string postfix File type/category suffix (e.g. "doc", "spec")
# @stdout Filename in format: <slug>-<token>-<timestamp>-<hash>-<postfix>
# @stderr When the timestamp date fails, one error line; date's own stderr is discarded
# @return 0 on success, 1 if hacker_random, the timestamp date or generate_hash fails
_generate_filename() {
  local slug="${1}"
  local postfix="${2}"

  local token
  token=$(hacker_random) || return 1

  local timestamp
  if ! timestamp=$(date +%y%m%d-%H%M%S 2> /dev/null); then
    echo "Error: _generate_filename: date failed" >&2
    return 1
  fi

  # Uniqueness comes from noclobber and the retry of generate_filename
  local hash
  hash=$(generate_hash) || return 1

  printf '%s' "${slug}-${token}-${timestamp}-${hash}-${postfix}"
}

# generate_filename - Generate a unique filename with collision check
#
# @arg $1 string slug    Base identifier for the filename
# @arg $2 string postfix File type/category suffix (e.g. "doc", "spec")
# @stdout Filename in format: <slug>-<token>-<timestamp>-<hash>-<postfix>
# @return 0 on success, 1 if max retries exceeded or _generate_filename fails
generate_filename() {
  local slug="${1}"
  local postfix="${2}"
  local max_retries="${NAMING_MAX_RETRIES}"

  local i=0
  local candidate
  while [[ $i -lt $max_retries ]]; do
    candidate=$(_generate_filename "$slug" "$postfix") || return 1

    if _try_create_cache_file "$candidate"; then
      break
    fi

    i=$((i + 1))
  done

  if [[ $i -ge $max_retries ]]; then
    printf 'Error: generate_filename: max retries (%d) exceeded for slug "%s"\n' \
      "$max_retries" "$slug" >&2
    return 1
  fi

  printf '%s' "$candidate"
}
