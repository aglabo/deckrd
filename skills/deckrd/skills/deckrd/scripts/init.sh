#!/usr/bin/env bash
# src: ./skills/deckrd/scripts/init.sh
# @(#) : deckrd project initialization script
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file init.sh
# @brief Bootstrap and initialize DECKRD project structure
# @description
#   1. Bootstrap: create .local/deckrd/temp/ and .local/deckrd/workspaces/, then copy
#      recursively: claude-rules to .claude/rules/claude-rules/, the rules index to
#      .claude/rules/deckrd-rules/, docs templates to the docs directory (DECKRD_DOCS /
#      DECKRD_DOCS_DIR, default docs/.deckrd/) except rules/, which always goes to
#      docs/.deckrd/rules/, and local-deckrd (incl. workspaces/README.md) to
#      .local/deckrd/. Only missing files are copied. With --force, every asset is
#      overwritten, .gitignore and user edits included (session.json is kept)
#   2. Create docs/.deckrd/ base directory structure
#   3. Write .local/deckrd/.project.json with project settings
#   4. Initialize .local/deckrd/session.json
#
# @usage
#   init.sh <project> <project-type> [OPTIONS]
#
# @example
#   init.sh myapp webapp
#   init.sh myapp webapp --prog go
#   init.sh myapp lib --prog go --lang ja
#   init.sh myapp lib --prog typescript --ai-model claude-sonnet-4-5
#   init.sh myapp webapp --force
#
# @exitcode 0 Success
# @exitcode 1 Error during execution
#
# @stdout Machine-readable output only (currently empty)
# @stderr User-visible logs, progress messages, usage, and error messages
#
# @author atsushifx
# @version 0.1.1
# @license MIT

# shellcheck disable=SC1091

# No -u: an unbound variable would abort with bash's own message
# before the script prints an error the agent can act on
set -o pipefail

# Load bootstrap (defines SYMBOL, PROJECT_ROOT, DECKRD_LOCAL_DATA, DECKRD_LIB_DIR, etc.)
_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "${_SCRIPT_DIR}/libs/bootstrap.lib.sh" || exit 1
bootstrap || exit 1
unset _SCRIPT_DIR

. "${DECKRD_LIB_DIR}/utils.lib.sh"
. "${DECKRD_LIB_DIR}/asset-diff.lib.sh"
. "${DECKRD_LIB_DIR}/asset-copy.lib.sh"
. "${DECKRD_LIB_DIR}/session.lib.sh"
. "${DECKRD_LIB_DIR}/args.lib.sh"
validate_env || exit 1

. "${DECKRD_LIB_DIR}/ai-runner.lib.sh"

# ============================================================================
# Functions
# ============================================================================

##
# @description Initialize script configuration variables
# @description Asset source/destination path variables and ASSET_TARGETS come from
#   init_asset_dirs (libs/asset-diff.lib.sh), the single asset target list shared with update
# @description Path variables use ${VAR:-default} to allow external override (mock)
# @description OPTIONS / OPTIONS_SET are not declared here: args_init (libs/args.lib.sh) owns them
# @description PROJECT_ROOT is required: it is checked before any path is built from it
# @exitcode 0 Variables are set
# @exitcode 1 PROJECT_ROOT is empty or unset (nothing is set)
# @stderr `Error: PROJECT_ROOT is required` on failure
init_vars() {
  if [[ -z ${PROJECT_ROOT:-} ]]; then
    echo "Error: PROJECT_ROOT is required" >&2
    return 1
  fi
  init_asset_dirs
  PROJECT_FILE="${PROJECT_FILE:-${DECKRD_LOCAL_DATA}/.project.json}"
  SESSION_FILE="${SESSION_FILE:-${DECKRD_LOCAL_DATA}/session.json}"
  BASE_SUBDIRS=("notes" "temp")
}

##
# @description Show usage information
# @stderr Usage text
show_usage() {
  cat >&2 << EOF
Usage: init.sh <project> <project-type> [OPTIONS]

Bootstrap and initialize a DECKRD project.

Arguments:
  <project>       Project name (e.g. myapp)
  <project-type>  Project type (e.g. webapp, lib, cli, api)

Options:
  --prog <lang>, --language   Programming language (default: typescript)
                              Supported: ${SUPPORTED_LANGUAGES[*]}
                              Alias: bash → shell
  --lang <lang>               Document language (default: system)
                              e.g. system, en, ja (saved to session.json only when given)
  --ai-model <model>          AI model (default: sonnet)
                              Supported: gpt-*, o1-*, claude-*, haiku, sonnet, opus
  --force                     Overwrite all assets, including .gitignore files and user-edited files
  -h, --help                  Show this help message

Project file:
  .local/deckrd/.project.json

Example:
  init.sh myapp webapp
  init.sh myapp lib --prog go
  init.sh myapp lib --prog go --lang ja
  init.sh demoapp webapp --prog typescript --ai-model claude-sonnet-4-5
  init.sh myapp webapp --force
EOF
}

##
# @description Validate required positional arguments
# @return 0 on success, 1 on error (no output; caller handles error message)
# @var VALIDATE_ARGS_ERROR set to error description on failure
validate_args() {
  VALIDATE_ARGS_ERROR=""

  if [[ -z ${OPTIONS[project]} ]]; then
    VALIDATE_ARGS_ERROR="<project> is required"
    return 1
  fi
  if [[ -z ${OPTIONS[project_type]} ]]; then
    VALIDATE_ARGS_ERROR="<project-type> is required"
    return 1
  fi
  if [[ ! ${OPTIONS[project]} =~ ^${SYMBOL}$ ]]; then
    VALIDATE_ARGS_ERROR="project name '${OPTIONS[project]}' contains invalid characters. Allowed: a-z, hyphen (-), underscore (_)"
    return 1
  fi
  if [[ ! ${OPTIONS[project_type]} =~ ^${SYMBOL}$ ]]; then
    VALIDATE_ARGS_ERROR="project type '${OPTIONS[project_type]}' contains invalid characters. Allowed: a-z, hyphen (-), underscore (_)"
    return 1
  fi
}

##
# @description Create directories (all missing levels) in order, without copying anything
# @description Stops at the first directory that cannot be created
# @arg $@ string Directories to create
# @exitcode 0 Every directory exists or was created
# @exitcode 1 A directory could not be created
# @stderr Error message naming the directory on failure
make_directories() {
  local dir
  for dir in "$@"; do
    mkdir -p "$dir" || {
      echo "Error: failed to create directory: ${dir}" >&2
      return 1
    }
  done
}

##
# @description Install one asset target with copy_assets and report each copied file
# @description Copies only the files missing from dest (--missing-only); existing files
#   are neither overwritten nor reported
# @description With OPTIONS[force] true, every file is overwritten and reported,
#   regardless of ASSET_KEEP_PATTERNS and the dest state
# @description A destination inside the source tree, or an existing directory, is
#   always skipped (see list_asset_files)
# @description A missing src is not an error: dest is created, the source is reported,
#   and no done line is printed
# @arg $1 string Label shown in the progress messages (e.g. `docs`)
# @arg $2 string Source dir
# @arg $3 string Destination dir
# @arg $4 string Glob of source relative paths to leave out (ASSET_EXCLUDE), optional
# @exitcode 0 Assets installed, or src does not exist
# @exitcode 1 dest could not be created or an asset could not be copied
# @stderr `  [init/<label>] copied: <rel>` per copied file (kept files are not reported), then
#   `  [init/<label>] done: N copied`
# @stderr Error message naming the directory or file that failed
install_assets() {
  local label="$1" src="$2" dest="$3" exclude="${4:-}"
  local out rel copied=0
  local -a mode_opt=(--missing-only)
  if [[ ! -d $src ]]; then
    make_directories "$dest" || return 1
    echo "  [init/${label}] source not found, skipping: ${src}" >&2
    return 0
  fi
  [[ ${OPTIONS[force]:-false} == true ]] && mode_opt=(--force)
  out=$(ASSET_EXCLUDE="$exclude" copy_assets "${mode_opt[@]}" "$src" "$dest" "${ASSET_KEEP_PATTERNS[@]}") || return 1
  while IFS= read -r rel; do
    [[ -n $rel ]] || continue
    echo "  [init/${label}] copied: ${rel}" >&2
    copied=$((copied + 1))
  done <<< "$out"
  printf '  [init/%s] done: %d copied\n' "$label" "$copied" >&2
}

##
# @description Initialize all project directories and install assets
# @description Order: DECKRD_LOCAL_TEMP and DECKRD_LOCAL_WORKSPACES (directories only), then each
#   ASSET_TARGETS entry (`<label>|<src>|<dest>[|<exclude>]`, set by init_asset_dirs) via
#   install_assets, then the BASE_SUBDIRS under DECKRD_DOCS_DIR
# @description Re-run copies only missing files (refresh outdated ones with `update --update`);
#   OPTIONS[force] overwrites every asset (see install_assets)
# @description workspaces/README.md goes to DECKRD_LOCAL_WORKSPACES through the local-deckrd copy;
#   that directory is always ${DECKRD_LOCAL_DATA}/workspaces
# @description Stops at the first failure without printing "Init complete."
# @exitcode 0 All directories initialized
# @exitcode 1 A directory could not be created or an asset could not be copied
# @stderr Progress messages
# @stderr Error message naming the directory or file that failed
init_directories() {
  local entry label src dest exclude
  echo "Init: creating directories and installing assets..." >&2
  make_directories "$DECKRD_LOCAL_TEMP" "$DECKRD_LOCAL_WORKSPACES" || return 1
  for entry in "${ASSET_TARGETS[@]}"; do
    IFS='|' read -r label src dest exclude <<< "$entry"
    install_assets "$label" "$src" "$dest" "$exclude" || return 1
  done
  make_directories "${BASE_SUBDIRS[@]/#/${DECKRD_DOCS_DIR}/}" || return 1
  echo "Init complete." >&2
  echo "" >&2
}

##
# @description Put the values stored in .project.json into OPTIONS where no option
#   was given: a non-empty string `prog` without --prog (see session_stored_prog),
#   and a non-empty string `ai_model` without --ai-model. A missing file changes nothing.
# @arg $1 string JSON text of the stored `ai_model` (empty when there is none)
# @return 0 always
_keep_stored_project_options() {
  if [[ ${OPTIONS_SET[prog]:-false} != true ]]; then
    local prog
    prog=$(session_stored_prog "$PROJECT_FILE")
    [[ -n $prog ]] && OPTIONS[prog]="$prog"
  fi

  # A plain key decodes the JSON string
  if [[ ${OPTIONS_SET[ai_model]:-false} != true && $1 == '"'?*'"' ]]; then
    local ai_model
    session_init _project_ai_model ai_model
    session_load "$PROJECT_FILE" _project_ai_model 2> /dev/null
    ai_model=$(session_get _project_ai_model ai_model)
    [[ -n $ai_model ]] && OPTIONS[ai_model]="$ai_model"
  fi
  return 0
}

##
# @description Put the values stored in .project.json into OPTIONS where no option
#   was given: a non-empty string `prog` without --prog (see session_stored_prog),
#   and a non-empty string `ai_model` without --ai-model. A missing file changes nothing.
# @arg $1 string JSON text of the stored `ai_model` (empty when there is none)
# @return 0 always
_keep_stored_project_options() {
  if [[ ${OPTIONS_SET[prog]:-false} != true ]]; then
    local prog
    prog=$(session_stored_prog "$PROJECT_FILE")
    [[ -n $prog ]] && OPTIONS[prog]="$prog"
  fi

  # A plain key decodes the JSON string
  if [[ ${OPTIONS_SET[ai_model]:-false} != true && $1 == '"'?*'"' ]]; then
    local ai_model
    session_init _project_ai_model ai_model
    session_load "$PROJECT_FILE" _project_ai_model 2> /dev/null
    ai_model=$(session_get _project_ai_model ai_model)
    [[ -n $ai_model ]] && OPTIONS[ai_model]="$ai_model"
  fi
  return 0
}

##
# @description Write .project.json with project settings.
#   Keys: project, project_type, prog (programming language), ai_model,
#   created_at (kept from an existing file, or the current time when missing),
#   updated_at.
#   A missing, null, empty or JSON false `created_at` counts as no value; the string
#   "false" is kept. Only a ":json" key tells the two apart, and it would accept an
#   object, so the file is loaded twice.
#   These keys are merged into an existing file (session_save); other keys are kept.
#   A missing file is created. An existing file that session_load rejects (empty, not
#   one JSON object, a literal such as NaN, not a regular file, or an object or array
#   `created_at`) is an error and is left unchanged.
#   Without --prog, a non-empty string `prog` is kept from the existing file
#   (OPTIONS[prog] is set to it; see session_stored_prog).
#   Without --ai-model, a non-empty string `ai_model` is kept from the existing file
#   (OPTIONS[ai_model] is set to it, so init_session writes it to a new session.json);
#   otherwise the default is written. With --ai-model, the given value replaces it.
#   The write goes through a temporary file and mv (kv_save), so a failure leaves
#   neither a partial file nor a temporary file. A missing parent directory is a
#   failure and is not created.
# @stderr Progress messages, or an `Error:` line when the read or the write fails
#         ("Project written" is not printed then)
# @return 0 on success, 1 if the existing file cannot be loaded, the parent directory
#         is missing or the write fails
write_project() {
  local timestamp
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  # A missing file loads the defaults
  local read_store=_project_read json_store=_project_read_json created_at stored_ai_model
  session_init "$read_store" $'created_at\nai_model:json'
  session_init "$json_store" created_at:json
  if ! session_load "$PROJECT_FILE" "$read_store" 2> /dev/null \
    || ! session_load "$PROJECT_FILE" "$json_store" 2> /dev/null; then
    echo "Error: write_project: failed to read: ${PROJECT_FILE}" >&2
    return 1
  fi
  created_at=$(session_get "$read_store" created_at)
  [[ $(session_get "$json_store" created_at) != false ]] || created_at=""
  created_at="${created_at:-$timestamp}"
  stored_ai_model=$(session_get "$read_store" ai_model)

  _keep_stored_project_options "$stored_ai_model"

  local store=_project_write key
  session_init "$store" $'project\nproject_type\nprog\nai_model\ncreated_at\nupdated_at'
  for key in project project_type prog ai_model; do
    session_set "$store" "$key" "${OPTIONS[$key]}"
  done
  session_set "$store" created_at "$created_at"
  session_set "$store" updated_at "$timestamp"

  # session_save would create a missing parent directory
  if [[ ! -d $(dirname "$PROJECT_FILE") ]] || ! session_save "$PROJECT_FILE" "$store" 2> /dev/null; then
    echo "Error: write_project: failed to write: ${PROJECT_FILE}" >&2
    return 1
  fi

  echo "" >&2
  echo "Project written: ${PROJECT_FILE}" >&2
  echo "  project:      ${OPTIONS[project]}" >&2
  echo "  project_type: ${OPTIONS[project_type]}" >&2
  echo "  prog:         ${OPTIONS[prog]}" >&2
  echo "  ai_model:     ${OPTIONS[ai_model]}" >&2
}

##
# @description Keep an existing session.json (the existing-file path of init_session).
#   Moves an older programming-language `lang` to `prog`
#   (session_migrate_lang_to_prog), then sets `prog` when --prog was given,
#   sets `ai_model` when --ai-model was given
#   (session_set_ai_model; without it the stored `ai_model` is kept), and sets
#   `lang` when --lang was given. Each write is a session_save of the written keys.
# @arg $1 string `true` when --lang was given (init_session reads OPTIONS_SET[lang])
# @stderr Migration notice, "Session preserved", or an `Error:` line on failure
# @return 0 on success, 1 if the migration or the ai_model or lang write fails
_init_session_preserve() {
  local lang_given="$1"
  session_migrate_lang_to_prog "$SESSION_FILE" || return 1
  if [[ ${OPTIONS_SET[prog]:-false} == true ]]; then
    session_set_prog "$SESSION_FILE" "${OPTIONS[prog]}" || return 1
  fi
  if [[ ${OPTIONS_SET[ai_model]:-false} == true ]]; then
    session_set_ai_model "$SESSION_FILE" "${OPTIONS[ai_model]}" || return 1
  fi
  if [[ $lang_given == true ]]; then
    local store=_session_lang
    session_init "$store" lang
    session_set "$store" lang "${OPTIONS[lang]}"
    if ! session_save "$SESSION_FILE" "$store" 2> /dev/null; then
      echo "Error: init_session: failed to write lang: ${SESSION_FILE}" >&2
      return 1
    fi
  fi
  echo "" >&2
  echo "Session preserved: ${SESSION_FILE}" >&2
}

##
# @description Initialize session.json through kv_* / session_* only.
#   A new file records `active` (null), the programming language in `prog`, `lang`
#   (document language) only when --lang was given, `ai_model`, `modules` ({}),
#   `created_at` and `updated_at`.
#   An existing file is kept (see _init_session_preserve): an older `lang` holding a
#   programming language is moved to `prog`, and --prog, --ai-model and --lang set
#   `prog`, `ai_model` and `lang`. Each save declares only the keys it writes, so
#   other keys keep their values. Without them the file is otherwise untouched.
#   Every write goes through a temporary file and mv (kv_save), so a failure leaves
#   neither a partial file nor a temporary file. A missing parent directory is a
#   failure and is not created.
# @stderr Progress messages; an `Error:` line when creating the new file, the
#         migration, or the ai_model or lang write fails ("Session created" /
#         "Session preserved" is not printed then)
# @return 0 on success, 1 if session.json cannot be created, the existing file cannot
#         be migrated, or `prog`, `ai_model` or `lang` cannot be written to it
init_session() {
  local lang_given="${OPTIONS_SET[lang]:-false}"
  if [[ -f $SESSION_FILE ]]; then
    _init_session_preserve "$lang_given"
    return
  fi

  local timestamp
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  local store=_session_new
  local schema=$'active:json\nprog\nai_model\nmodules:json\ncreated_at\nupdated_at'
  [[ $lang_given != true ]] || schema+=$'\nlang'

  session_init "$store" "$schema"
  session_set "$store" active null
  session_set "$store" prog "${OPTIONS[prog]}"
  [[ $lang_given != true ]] || session_set "$store" lang "${OPTIONS[lang]}"
  session_set "$store" ai_model "${OPTIONS[ai_model]}"
  session_set "$store" modules '{}'
  session_set "$store" created_at "$timestamp"
  session_set "$store" updated_at "$timestamp"

  # session_save would create a missing parent directory
  if [[ ! -d $(dirname "$SESSION_FILE") ]] || ! session_save "$SESSION_FILE" "$store" 2> /dev/null; then
    echo "Error: init_session: failed to write: ${SESSION_FILE}" >&2
    return 1
  fi

  echo "" >&2
  echo "Session created: ${SESSION_FILE}" >&2
}

##
# @description Run the init steps in order: init_directories, write_project,
#   init_session. Stops at the first step that fails, so a later step never
#   runs after an earlier failure (e.g. no session.json when .project.json
#   cannot be written).
# @stderr Progress messages and the `Error:` line of the failing step
# @return 0 when every step succeeds, 1 when any step fails
_run_init_steps() {
  init_directories && write_project && init_session
}

# ============================================================================
# Main Execution
# ============================================================================

##
# @description Entry point: init_vars -> option declarations (args_init, args_*) -> parse_args
#   -> help -> normalize (`--prog bash` becomes `shell`) -> validate -> _run_init_steps
# @arg $@ string Command-line arguments (see show_usage)
# @var OPTIONS     Parse result (libs/args.lib.sh): project, project_type, prog, lang,
#                  ai_model, force, SHOW_HELP
# @var OPTIONS_SET `true` for each option given on the command line (prog, lang,
#                  ai_model, force)
# @exitcode 0 Success, or help shown
# @exitcode 1 Empty PROJECT_ROOT (see init_vars), parse error, validation error, or a
#   failing init step
# @stderr Usage and `Error:` lines, plus the progress messages of the init steps
main() {
  init_vars || return 1

  args_init
  args_positional project project_type
  args_value prog typescript --prog --language
  args_value lang system --lang
  args_value ai_model sonnet --ai-model
  args_flag force --force

  parse_args "$@" || {
    echo "Error: ${ARGS_ERROR}" >&2
    [[ $ARGS_ERROR == "Unknown option:"* ]] && show_usage
    exit 1
  }

  if [[ ${OPTIONS[SHOW_HELP]} == true ]]; then
    show_usage
    exit 0
  fi

  OPTIONS[prog]="$(normalize_language "${OPTIONS[prog]}")"

  validate_args || {
    echo "Error: ${VALIDATE_ARGS_ERROR}" >&2
    if [[ $VALIDATE_ARGS_ERROR == *"is required" ]]; then
      show_usage
    fi
    exit 1
  }

  require_language "${OPTIONS[prog]}" || exit 1

  validate_ai_model "${OPTIONS[ai_model]}" > /dev/null || exit 1

  _run_init_steps || exit 1
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
