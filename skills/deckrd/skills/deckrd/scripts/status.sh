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
#   Reads .local/deckrd/session.json only through session_load (libs/session.lib.sh)
#   and never writes it. A file that cannot be loaded (invalid JSON, no JSON content,
#   a non-object value on a path or an array/object value of a plain key), or whose active
#   module has a `completed` of false or a non-empty string, stops the run with no report.
#   Takes no options and no positional arguments; any other argument is rejected
#   before the session is read. -h / --help are accepted and ignored.
#
# @example
#   status.sh
#
# @exitcode 0 Success
# @exitcode 1 Error (unknown option, unexpected argument, no or unreadable session, no jq, etc.)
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
. "${DECKRD_LIB_DIR}/session.lib.sh"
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

# Report a session.json that could not be loaded (kv_load has printed the reason) and exit 1
exit_unreadable_session() {
  echo "Error: cannot read session: ${SESSION_FILE}" >&2
  exit 1
}

# Load the top-level values of session.json into the store "status_session"
load_session() {
  session_init status_session $'active\nprog|unknown\nlang|system\nai_model|unknown\ncreated_at|unknown\nupdated_at|unknown'
  session_load "$SESSION_FILE" status_session
}

##
# @description Load modules.<module> of session.json into the store "status_module"
# @arg $1 string Module name, used as one literal key
load_module() {
  session_init status_module $'current_step\ncompleted:json'
  session_load "$SESSION_FILE" status_module modules "$1"
}

##
# @description Join the completed steps for the report
# @arg $1 string `completed` as the JSON text the store holds (empty when the key is missing)
# @stdout The steps joined by ", ", or `none` for an empty text, null or []
# @return 0 on success; 1 if `completed` is false or a non-empty string (jq is not called);
#   non-zero if jq cannot join it
format_completed() {
  if [[ -z $1 ]]; then
    echo "none"
    return
  fi
  [[ $1 != false && $1 != \"?*\" ]] || return 1
  jq_read -r 'if . == null or length == 0 then "none" else join(", ") end' <<< "$1"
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
# @exitcode 1 Rejected argument, init_vars failure, no session, unreadable session, or no active module
# @stdout The status report
# @stderr `Error:` lines (parse_args message such as `Unknown option: <opt>`, the init_vars error,
#   or `Error: cannot read session: <file>`, after the kv_load reason when the file was not loaded)
main() {
  args_init
  parse_args "$@" || {
    echo "Error: ${ARGS_ERROR}" >&2
    exit 1
  }

  init_vars || return 1
  check_session || exit 1

  local active prog lang ai_model created updated current_step completed

  load_session || exit_unreadable_session
  active=$(session_get status_session active)
  if [[ -z $active ]]; then
    echo "Error: No active module set in session." >&2
    echo "" >&2
    echo "Run 'deckrd module <namespace>/<module>' to set active module." >&2
    exit 1
  fi

  load_module "$active" || exit_unreadable_session

  prog=$(session_get status_session prog)
  lang=$(session_get status_session lang)
  ai_model=$(session_get status_session ai_model)
  created=$(session_get status_session created_at)
  updated=$(session_get status_session updated_at)
  current_step=$(session_get status_module current_step)
  completed=$(format_completed "$(session_get status_module completed)") || exit_unreadable_session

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
