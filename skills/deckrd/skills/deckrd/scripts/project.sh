#!/usr/bin/env bash
# src: ./skills/deckrd/scripts/project.sh
# @(#) : deckrd project configuration script
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file project.sh
# @brief Configure project settings (project name and programming language)
# @description
#   Creates or updates .local/deckrd/.project.json with project settings.
#   This enables bdd-coder to load programming-language-specific rules.
#
# @example
#   # Configure project with Go language
#   project.sh --project myapp --prog go
#
#   # Configure project with TypeScript
#   project.sh --project myapp --prog typescript
#
# @exitcode 0 Success
# @exitcode 1 Error during execution
#
# @author atsushifx
# @version 0.1.0
# @license MIT

#shellcheck disable=SC1091

# No -u: an unbound variable would abort with bash's own message
# before the script prints an error the agent can act on
set -eo pipefail

# ============================================================================
# Script Configuration
# ============================================================================

# Load bootstrap (defines SYMBOL, PROJECT_ROOT, DECKRD_LOCAL_DATA, DECKRD_LIB_DIR, etc.)
##
# @description Script directory path
_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "${_SCRIPT_DIR}/libs/bootstrap.lib.sh"
bootstrap || exit 1
unset _SCRIPT_DIR

# validate_env runs in main, not at source time (requires jq or jaq)
# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/utils.lib.sh"
. "${DECKRD_LIB_DIR}/args.lib.sh"
. "${DECKRD_LIB_DIR}/session.lib.sh"
. "${DECKRD_LIB_DIR}/ai-runner.lib.sh"

##
# @description Project file path
PROJECT_FILE="${DECKRD_LOCAL_DATA}/.project.json"
readonly PROJECT_FILE

# OPTIONS / OPTIONS_SET are not declared here: args_init (libs/args.lib.sh) owns them

# ============================================================================
# Functions
# ============================================================================

##
# @description Show usage information
show_usage() {
  cat << EOF
Usage: project.sh --project <name> [OPTIONS]

Configure project settings for deckrd.

Options:
  --project <name>              Project name (required)
  --project-type <type>         Project type (e.g. lib, cli, api)
  --prog <lang>, --language     Programming language (default: typescript)
                                Supported: ${SUPPORTED_LANGUAGES[*]}
                                Alias: bash → shell
  --ai-model <model>            AI model (default: sonnet)
  -h, --help                    Show this help message

Project file:
  .local/deckrd/.project.json

Example:
  project.sh --project myapp --prog go
  project.sh --project demoapp --project-type webapp --prog typescript --ai-model sonnet
EOF
}

##
# @description Validate required parameters are set
# @var OPTIONS project, project_type
# @return 0 if valid, 1 if missing or invalid (prints error to stderr)
validate_required_params() {
  local project="${OPTIONS[project]}" project_type="${OPTIONS[project_type]}"
  if [[ -z $project ]]; then
    echo "Error: --project is required" >&2
    return 1
  fi
  if [[ ! $project =~ ^${SYMBOL}$ ]]; then
    echo "Error: project name '${project}' contains invalid characters" >&2
    echo "  Allowed: a-z, hyphen (-), underscore (_)" >&2
    return 1
  fi
  if [[ -n $project_type && ! $project_type =~ ^${SYMBOL}$ ]]; then
    echo "Error: project type '${project_type}' contains invalid characters" >&2
    echo "  Allowed: a-z, hyphen (-), underscore (_)" >&2
    return 1
  fi
}

##
# @description Ensure the DECKRD_LOCAL_DATA directory (.local/deckrd) exists
ensure_deckrd_dir() {
  mkdir -p "${DECKRD_LOCAL_DATA}"
}

##
# @description Load created_at, project_type and ai_model of .project.json into a store.
#   A missing file loads empty values. A JSON false is loaded as empty (absent), while the
#   string "false" is kept. Only a ":json" key tells them apart, so the file is loaded twice.
# @arg $1 string Store name to load into
# @return 0 on success, 1 if session_load rejects the file
_project_load() {
  local store="$1" json_store=_project_read_json key
  session_init "$store" $'created_at\nproject_type\nai_model'
  session_init "$json_store" $'created_at:json\nproject_type:json\nai_model:json'
  session_load "$PROJECT_FILE" "$store" 2> /dev/null || return 1
  session_load "$PROJECT_FILE" "$json_store" 2> /dev/null || return 1

  for key in created_at project_type ai_model; do
    [[ $(session_get "$json_store" "$key") != false ]] || session_set "$store" "$key" ""
  done
}

##
# @description Write .project.json with project settings.
#   Keys: project, project_type, prog, ai_model, created_at, updated_at.
#   The file is read by _project_load and merged with session_save: these keys are
#   replaced and all other keys are kept.
#   A missing file is created. An existing file that session_load rejects (empty, not one
#   JSON object, a literal such as NaN, an object or array value of created_at /
#   project_type / ai_model, or not a regular file) is an error and is left unchanged.
#   created_at is kept from the file (a missing, null, empty or false one becomes the
#   timestamp of this run). project_type / prog / ai_model are taken from the file when they
#   were not given on the command line (see session_stored_prog for the stored prog).
#   A JSON false in created_at / project_type / ai_model counts as absent (see _project_load).
#   The write goes through a temporary file and mv (kv_save), so a failure leaves the
#   existing file as it was and no temporary file behind.
# @var OPTIONS     project, project_type, prog, ai_model (project_type / prog / ai_model may be updated)
# @var OPTIONS_SET ai_model / prog are `true` when --ai-model / --prog was given
# @stderr An `Error:` line when the read or the write fails
# @return 0 on success, 1 if the existing file cannot be loaded or the write fails
write_project() {
  local timestamp
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  local read_store=_project_read created_at existing_type existing_model
  if ! _project_load "$read_store"; then
    echo "Error: write_project: failed to read: ${PROJECT_FILE}" >&2
    return 1
  fi
  created_at=$(session_get "$read_store" created_at)
  created_at="${created_at:-$timestamp}"
  existing_type=$(session_get "$read_store" project_type)
  existing_model=$(session_get "$read_store" ai_model)

  [[ -z ${OPTIONS[project_type]} ]] && OPTIONS[project_type]="$existing_type"
  [[ ${OPTIONS_SET[ai_model]:-false} != true ]] && [[ -n $existing_model ]] && OPTIONS[ai_model]="$existing_model"
  if [[ ${OPTIONS_SET[prog]:-false} != true ]]; then
    local existing_prog
    existing_prog=$(session_stored_prog "$PROJECT_FILE")
    [[ -n $existing_prog ]] && OPTIONS[prog]="$existing_prog"
  fi

  local store=_project_write key
  session_init "$store" $'project\nproject_type\nprog\nai_model\ncreated_at\nupdated_at'
  for key in project project_type prog ai_model; do
    session_set "$store" "$key" "${OPTIONS[$key]}"
  done
  session_set "$store" created_at "$created_at"
  session_set "$store" updated_at "$timestamp"

  if ! session_save "$PROJECT_FILE" "$store" 2> /dev/null; then
    echo "Error: write_project: failed to write: ${PROJECT_FILE}" >&2
    return 1
  fi
}

##
# @description Copy an explicit --prog to an existing session.json
#   (bdd-coder reads `prog` from session.json first). session_set_prog also drops a legacy
#   programming-language `lang` when `prog` is absent. Without --prog, or when
#   session.json does not exist, nothing happens.
# @var OPTIONS     prog
# @var OPTIONS_SET `true` when --prog was given
# @stderr An `Error:` line when the write fails
# @return 0 on success or no-op, 1 if the write fails
sync_session_prog() {
  [[ ${OPTIONS_SET[prog]:-false} == true ]] || return 0
  session_set_prog "${DECKRD_LOCAL_DATA}/session.json" "${OPTIONS[prog]}"
}

##
# @description Copy an explicit --ai-model to an existing session.json
#   (generate-doc.sh reads `ai_model` from session.json). Without --ai-model,
#   session.json keeps its own value: neither the default nor the .project.json
#   value is copied. Nothing happens when session.json does not exist.
# @var OPTIONS     ai_model
# @var OPTIONS_SET `true` when --ai-model was given
# @stderr An `Error:` line when the write fails
# @return 0 on success or no-op, 1 if session.json is not a JSON object or the write fails
sync_session_ai_model() {
  [[ ${OPTIONS_SET[ai_model]:-false} == true ]] || return 0
  session_set_ai_model "${DECKRD_LOCAL_DATA}/session.json" "${OPTIONS[ai_model]}"
}

##
# @description Display result message
# @var OPTIONS project, project_type, prog, ai_model
display_result() {
  echo "Deckrd project configured."
  echo ""
  echo "  project:      ${OPTIONS[project]}"
  echo "  project_type: ${OPTIONS[project_type]}"
  echo "  prog:         ${OPTIONS[prog]}"
  echo "  ai_model:     ${OPTIONS[ai_model]}"
  echo "  project:      .local/deckrd/.project.json"
}

##
# @description Entry point: validate_env -> option declarations (args_init, args_value) -> parse_args
#   -> help -> normalize (`--prog bash` becomes `shell`) -> validate (parameters, language,
#   AI model) -> write the project file -> sync prog and ai_model to session.json
# @description Every exit of the script happens here; the other functions only return.
#   Validation finishes before the first write, so a rejected argument leaves
#   .project.json and session.json untouched
# @arg $@ string Command-line arguments (see show_usage)
# @var OPTIONS     Parse result (libs/args.lib.sh): project, project_type, prog, ai_model, SHOW_HELP
# @var OPTIONS_SET `true` for each option given on the command line (ai_model is used by write_project and sync_session_ai_model)
# @stdout Usage (on --help or argument errors) and the configured settings
# @stderr `Error:` lines on failure (`Error: unknown AI model: <value>` comes from validate_ai_model)
# @exitcode 0 Success, or usage shown by --help
# @exitcode 1 Missing jq/jaq, parse error, invalid arguments, unsupported language,
#   unknown AI model, a project file that cannot be read,
#   or a failure to write the project file or session.json
main() {
  validate_env || exit 1

  args_init
  args_value project "" --project
  args_value project_type "" --project-type
  args_value prog typescript --prog --language
  args_value ai_model sonnet --ai-model

  parse_args "$@" || {
    echo "Error: ${ARGS_ERROR}" >&2
    show_usage
    exit 1
  }

  if [[ ${OPTIONS[SHOW_HELP]} == true ]]; then
    show_usage
    exit 0
  fi

  OPTIONS[prog]="$(normalize_language "${OPTIONS[prog]}")"

  validate_required_params || exit 1
  require_language "${OPTIONS[prog]}" || exit 1
  validate_ai_model "${OPTIONS[ai_model]}" > /dev/null || exit 1

  # set -e does not apply inside a function called with ||, so each one returns its failures
  ensure_deckrd_dir
  write_project || exit 1
  sync_session_prog || exit 1
  sync_session_ai_model || exit 1
  display_result
}

# ============================================================================
# Main Execution
# ============================================================================

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
