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
# @description Write .project.json with project settings.
#   Keys: project, project_type, prog (programming language), ai_model,
#   created_at (kept from an existing file, or the current time when missing),
#   updated_at.
#   The whole object is regenerated, so an older `language` key is dropped.
#   Without --prog, `prog` is kept from the existing file, falling back to a supported
#   older `language`, normalized (OPTIONS[prog] is set to it; see session_stored_prog).
#   Without --ai-model, a non-empty string `ai_model` is kept from the existing file
#   (OPTIONS[ai_model] is set to it, so init_session writes it to a new session.json);
#   otherwise the default is written. With --ai-model, the given value replaces it.
#   The write goes through a temporary file and mv (write_json_file), so a
#   failure leaves neither a partial file nor a temporary file.
# @stderr Progress messages, or an `Error:` line when the write fails
#         ("Project written" is not printed then)
# @return 0 on success, 1 if jq or mv fails
write_project() {
  local timestamp
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  # Keep created_at from an existing file; fall back to the current time when
  # the file is missing, is not valid JSON, or has no created_at.
  local created_at=""
  if [[ -f $PROJECT_FILE ]]; then
    created_at=$(jq_read -r '.created_at // empty' "$PROJECT_FILE" 2> /dev/null)
  fi
  created_at="${created_at:-$timestamp}"

  # Without --prog, keep the stored language instead of resetting it to the default
  if [[ ${OPTIONS_SET[prog]:-false} != true && -f $PROJECT_FILE ]]; then
    local existing_prog
    existing_prog=$(session_stored_prog "$PROJECT_FILE")
    [[ -n $existing_prog ]] && OPTIONS[prog]="$existing_prog"
  fi

  # Without --ai-model, keep the stored model
  if [[ ${OPTIONS_SET[ai_model]:-false} != true && -f $PROJECT_FILE ]]; then
    local existing_ai_model
    existing_ai_model=$(jq_read -r '.ai_model | strings' "$PROJECT_FILE" 2> /dev/null)
    [[ -n $existing_ai_model ]] && OPTIONS[ai_model]="$existing_ai_model"
  fi

  # shellcheck disable=SC2016
  write_json_file "$PROJECT_FILE" -n \
    --arg project "${OPTIONS[project]}" \
    --arg project_type "${OPTIONS[project_type]}" \
    --arg prog "${OPTIONS[prog]}" \
    --arg ai_model "${OPTIONS[ai_model]}" \
    --arg created_at "$created_at" \
    --arg updated_at "$timestamp" \
    '{
      project:      $project,
      project_type: $project_type,
      prog:         $prog,
      ai_model:     $ai_model,
      created_at:   $created_at,
      updated_at:   $updated_at
    }' || {
      echo "Error: write_project: failed to write: ${PROJECT_FILE}" >&2
      return 1
    }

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
#   (session_migrate_lang_to_prog), then sets `prog` (and drops `language`) when
#   --prog was given, or carries an older `language` to `prog` when it was not
#   (session_migrate_language_to_prog), sets `ai_model` when --ai-model was given
#   (session_set_ai_model; without it the stored `ai_model` is kept), and sets
#   `lang` when --lang was given.
# @arg $1 string `true` when --lang was given (init_session reads OPTIONS_SET[lang])
# @stderr Migration notice, "Session preserved", or an `Error:` line on failure
# @return 0 on success, 1 if the migration or the ai_model or lang write fails
_init_session_preserve() {
  local lang_given="$1"
  session_migrate_lang_to_prog "$SESSION_FILE" || return 1
  if [[ ${OPTIONS_SET[prog]:-false} == true ]]; then
    session_set_prog "$SESSION_FILE" "${OPTIONS[prog]}" || return 1
  else
    session_migrate_language_to_prog "$SESSION_FILE" || return 1
  fi
  if [[ ${OPTIONS_SET[ai_model]:-false} == true ]]; then
    session_set_ai_model "$SESSION_FILE" "${OPTIONS[ai_model]}" || return 1
  fi
  if [[ $lang_given == true ]]; then
    # shellcheck disable=SC2016
    write_json_file "$SESSION_FILE" --arg lang "${OPTIONS[lang]}" '.lang = $lang' "$SESSION_FILE" || {
      echo "Error: init_session: failed to write lang: ${SESSION_FILE}" >&2
      return 1
    }
  fi
  echo "" >&2
  echo "Session preserved: ${SESSION_FILE}" >&2
}

##
# @description Initialize session.json.
#   A new file records the programming language in `prog`, and `lang` (document
#   language) only when --lang was given.
#   An existing file is kept; an older `lang` holding a programming language is
#   moved to `prog` (session_migrate_lang_to_prog). --prog, --ai-model and --lang
#   then set `prog`, `ai_model` and `lang` (other keys kept). Without them the file
#   is otherwise untouched.
#   Writes go through write_json_file, so a failure leaves no partial or temp file.
# @stderr Progress messages; an `Error:` line when creating the new file, the
#         migration, or the ai_model or lang write fails ("Session created" is not printed
#         when the new file cannot be written)
# @return 0 on success, 1 if session.json cannot be created (write or mv
#         fails), the existing file cannot be migrated, or `ai_model` or `lang`
#         cannot be written to it
init_session() {
  local lang_given="${OPTIONS_SET[lang]:-false}"
  if [[ -f $SESSION_FILE ]]; then
    _init_session_preserve "$lang_given"
    return
  fi

  local timestamp
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  # shellcheck disable=SC2016
  write_json_file "$SESSION_FILE" -n \
    --arg prog "${OPTIONS[prog]}" \
    --arg lang "${OPTIONS[lang]}" \
    --arg lang_given "$lang_given" \
    --arg ai_model "${OPTIONS[ai_model]}" \
    --arg timestamp "$timestamp" \
    '{active: null, prog: $prog}
      + (if $lang_given == "true" then {lang: $lang} else {} end)
      + {
        ai_model:   $ai_model,
        modules:    {},
        created_at: $timestamp,
        updated_at: $timestamp
      }' || {
      echo "Error: init_session: failed to write: ${SESSION_FILE}" >&2
      return 1
    }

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
  local ai_model_errmsg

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

  ai_model_errmsg=$(validate_ai_model "${OPTIONS[ai_model]}") || {
    echo "$ai_model_errmsg" >&2
    exit 1
  }

  _run_init_steps || exit 1
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
