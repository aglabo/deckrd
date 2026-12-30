#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/scan-root.lib.sh
# @(#) : Scan root of the checkers
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/scan-root.lib.sh"

if [[ -n ${_LIB_SCAN_ROOT_LOADED:-} ]]; then
  return 0
fi
readonly _LIB_SCAN_ROOT_LOADED=1

#
# @description Print the root to scan: TEST_ID_CHECK_ROOT when set and not empty
#   (git is not called), otherwise the git toplevel, or the cwd outside git or
#   without git. Any other git failure is an error. LC_ALL=C keeps "outside git"
#   recognizable. The caller must propagate the failure, as set -e does not stop in
#   every context
# @stdout The scan root
# @stderr The first line of the message of the failing git
# @exitcode 0 The scan root is printed
# @exitcode 1 git fails inside what may be a repository
#
scan_root() {
  if [[ -n ${TEST_ID_CHECK_ROOT:-} ]]; then
    echo "$TEST_ID_CHECK_ROOT"
    return 0
  fi
  if ! command -v git > /dev/null; then
    echo .
    return 0
  fi
  local root message
  if root="$(LC_ALL=C git rev-parse --show-toplevel 2> /dev/null)"; then
    echo "$root"
    return 0
  fi
  # A second run keeps the warnings of a successful git out of the root
  message="$(LC_ALL=C git rev-parse --show-toplevel 2>&1 > /dev/null)" || true
  if [[ $message == *'not a git repository (or any'* ]]; then
    echo .
    return 0
  fi
  echo "Error: cannot find the git toplevel: ${message%%$'\n'*}" >&2
  return 1
}
