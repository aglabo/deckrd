#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/lock.lib.sh
# @(#) : Lock file paths
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   Sourcing calls bootstrap, which locks the runtime variables: set them before.
#   . "$(dirname "${BASH_SOURCE[0]}")/libs/lock.lib.sh"

if [[ -n ${_LOCK_LIB_LOADED:-} ]]; then
  return 0
fi

# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/bootstrap.lib.sh"
bootstrap || return 1

readonly _LOCK_LIB_LOADED=1

# _lock_get_path - Print the path of a lock file
#
# The path is ${DECKRD_LOCAL_TEMP}/deckrd/<ns>/<module>/<kind>.lock.
# The directory form is used because <ns>-<module>-<kind>.lock is ambiguous
# when the names contain hyphens.
# It only prints the path: it creates no file or directory.
# Each argument must match the whole of MODULE_SYMBOL of bootstrap.lib.sh (a whitelist, [a-z][a-z0-9_-]*),
# matched under LC_ALL=C: in other locales [a-z] can match non-ASCII letters.
# So the lock path stays under ${DECKRD_LOCAL_TEMP}/deckrd/. Nothing is printed on failure.
# Symlinks that already exist under ${DECKRD_LOCAL_TEMP}/deckrd/ are not resolved or
# checked here: the caller that creates the lock must handle them.
#
# @arg $1 string <namespace> Namespace
# @arg $2 string <module> Module name
# @arg $3 string <lock-type> Lock kind (tasks, ...)
# @stdout The lock file path
# @env MODULE_SYMBOL  Set by bootstrap
# @stderr `invalid namespace`, `invalid module` or `invalid lock-type`, then `: ` and the
#   rejected value quoted with printf %q, when that argument is missing, empty or unsafe
# @return 0 on success, 1 when an argument is rejected
_lock_get_path() {
  local LC_ALL=C
  is_name_format "${1:-}" "$MODULE_SYMBOL" || { printf 'invalid namespace: %q\n' "${1:-}" >&2; return 1; }
  is_name_format "${2:-}" "$MODULE_SYMBOL" || { printf 'invalid module: %q\n' "${2:-}" >&2; return 1; }
  is_name_format "${3:-}" "$MODULE_SYMBOL" || { printf 'invalid lock-type: %q\n' "${3:-}" >&2; return 1; }
  echo "${DECKRD_LOCAL_TEMP}/deckrd/$1/$2/$3.lock"
}
