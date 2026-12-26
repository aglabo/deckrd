#!/usr/bin/env bash
# src: ./skills/deckrd/scripts/status.sh
# @(#) : deckrd status display script
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file status.sh
# @brief Display DECKRD session status
# @description
#   Displays the current status of the active module and workflow progress.
#   Reads from .local/deckrd/session.json
#   Takes no options and no positional arguments; any other argument is rejected
#   before the session is read. -h / --help are accepted and ignored.
#
# @example
#   status.sh
#
# @exitcode 0 Success
# @exitcode 1 Error (unknown option, unexpected argument, no session, no jq, etc.)
#
# @author atsushifx
# @version 0.1.1
# @license MIT

#shellcheck disable=SC1091

# No -u: an unbound variable would abort with bash's own message
# before the script prints an error the agent can act on
set -eo pipefail

# Load bootstrap (defines SYMBOL, PROJECT_ROOT, DECKRD_LOCAL_DATA, DECKRD_LIB_DIR, etc.)
_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "${_SCRIPT_DIR}/libs/bootstrap.lib.sh"
bootstrap || exit 1
unset _SCRIPT_DIR

. "${DECKRD_LIB_DIR}/utils.lib.sh"
. "${DECKRD_LIB_DIR}/args.lib.sh"
validate_env || exit 1

# ============================================================================
# Functions
# ============================================================================

# Initialize configuration variables (mock-friendly)
#   PROJECT_ROOT is required. It is checked first, before any variable is set.
# @stderr `Error: PROJECT_ROOT is required`, or the docs directory value rejected by resolve_deckrd_docs_dir
# @return 0 on success, 1 if PROJECT_ROOT is empty or the docs directory value is rejected
init_vars() {
  if [[ -z ${PROJECT_ROOT:-} ]]; then
    echo "Error: PROJECT_ROOT is required" >&2
    return 1
  fi

  SESSION_FILE="${SESSION_FILE:-${DECKRD_LOCAL_DATA}/session.json}"
  DECKRD_DOCS="$(resolve_deckrd_docs_dir)" || return 1
  WORKFLOW_STEPS=(module req spec impl tasks)
}

# Check if session file exists
check_session() {
  if [[ ! -f $SESSION_FILE ]]; then
    echo "Error: No session file found." >&2
    echo "  Expected: ${SESSION_FILE}" >&2
    echo "" >&2
    echo "Run 'deckrd init <project> <project-type>' and 'deckrd module <namespace>/<module>' to initialize." >&2
    return 1
  fi
}

# Display workflow progress
display_progress() {
  local completed="$1"
  local current_step="$2"
  local step

  echo "Workflow Progress:"
  for step in "${WORKFLOW_STEPS[@]}"; do
    if grep -qE "(^|, )${step}(,|$)" <<< "$completed"; then
      echo "  [✓] $step"
    elif [[ $step == "$current_step" ]]; then
      echo "  [•] $step"
    else
      echo "  [ ] $step"
    fi
  done
}

##
# @description Entry point: parse_args (no declared options) -> init_vars -> check_session -> report
#   Arguments are checked first, so a rejected argument never reads or changes the session.
# @arg $@ string No arguments are accepted ("--" alone and -h / --help are tolerated)
# @exitcode 0 Report printed
# @exitcode 1 Rejected argument, init_vars failure, no session, or no active module
# @stdout The status report
# @stderr `Error:` lines (parse_args message such as `Unknown option: <opt>`, or the init_vars error)
main() {
  args_init
  parse_args "$@" || {
    echo "Error: ${ARGS_ERROR}" >&2
    exit 1
  }

  init_vars || return 1
  check_session || exit 1

  local active prog lang ai_model created updated current_step completed

  active=$(jq_read -r '.active // empty' "$SESSION_FILE")
  if [[ -z $active ]]; then
    echo "Error: No active module set in session." >&2
    echo "" >&2
    echo "Run 'deckrd module <namespace>/<module>' to set active module." >&2
    exit 1
  fi

  prog=$(jq_read -r '.prog // "unknown"' "$SESSION_FILE")
  lang=$(jq_read -r '.lang // "system"' "$SESSION_FILE")
  ai_model=$(jq_read -r '.ai_model // "unknown"' "$SESSION_FILE")
  created=$(jq_read -r '.created_at // "unknown"' "$SESSION_FILE")
  updated=$(jq_read -r '.updated_at // "unknown"' "$SESSION_FILE")
  current_step=$(jq_read -r ".modules[\"$active\"].current_step // empty" "$SESSION_FILE")
  completed=$(jq_read -r ".modules[\"$active\"].completed | if . == null or length == 0 then \"none\" else join(\", \") end" "$SESSION_FILE")

  echo "DECKRD Status"
  echo "============="
  echo ""
  echo "Active Module: $active"
  echo "Current Step:  $current_step"
  echo "Completed:     $completed"
  echo ""
  echo "Module Path:   ${DECKRD_DOCS}/$active"
  echo ""
  echo "Configuration:"
  echo "  Program:     $prog"
  echo "  Language:    $lang"
  echo "  AI Model:    $ai_model"
  echo ""
  echo "Session Info:"
  echo "  Created:     $created"
  echo "  Updated:     $updated"
  echo ""

  display_progress "$completed" "$current_step"
}

# ============================================================================
# Entry Point
# ============================================================================

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
