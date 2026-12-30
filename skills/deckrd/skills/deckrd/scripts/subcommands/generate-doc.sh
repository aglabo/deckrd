#!/usr/bin/env bash
# src: ./skills/deckrd/scripts/subcommands/generate-doc.sh
# @(#) : deckrd script for executing AI prompts with configurable models
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

#
# @file generate-doc.sh
# @brief Execute AI prompt with configurable model and language
# @description
#   Runs an AI prompt with auto-loaded prompt and template files.
#   Supports multiple AI providers (OpenAI, Anthropic, OpenCode).
#
#   Arguments are parsed by libs/args.lib.sh. Several contexts are joined in order
#   into one input; with two or more, each @file part gets a FILE label.
#   A context argument "-" takes the text from stdin at that position (once only).
#   Pass free text this way, with a quoted heredoc (<<'EOF'), so the shell never
#   expands backticks, $(...) or $VAR in it.
#
#   A relative --output is based on DECKRD_BASE and resolved by normalize_path (libs/path.lib.sh).
#   A path outside DECKRD_BASE, PROJECT_ROOT, TEMP, TMP, XDG_CONFIG_HOME and HOME/.config,
#   DECKRD_BASE itself or an existing directory is an error before the AI runs.
#   With --output, a DECKRD_BASE with a character outside the allow-list of path.lib.sh is also an error.
#
#   An existing --output file is overwritten, except for tasks, which needs --force, and rev.
#   rev only creates a missing document: it fails before the AI runs when the --output path
#   exists, or when the TARGET document (<name>/<name>*.md, .rev.md drafts aside) exists.
#   --force does not override this.
#   After tasks is written with --force and --output, the bdd-coder progress of the active module
#   (T- task lists, T- checklists, and the bdd_coder session entry pointing at them) is deleted.
#
#   Execution flow:
#     cat <prompt> <template> <lang> <context> | <ai command>
#
# @example
#   # Generate requirements in Japanese
#   generate-doc.sh @requirements "user input" --lang ja
#
#   # Generate spec with context from file
#   generate-doc.sh @specifications @docs/input.md --ai-model claude-sonnet-4-5 --lang en
#
# @exitcode 0 Success
# @exitcode 1 Error during execution, including a rejected --output path; for rev, also when the --output path or the TARGET document
#   already exists (even with --force). For tasks, also when the --output file exists without --force
#   (checked before the AI runs) or the AI result is empty or whitespace only (even with --force),
#   or the old bdd-coder progress cannot be cleared (tasks.md is already written)
# @exitcode 2 AI CLI not found
# @exitcode 3 The prompt on stdin of the AI runner is empty or cannot be read
# @exitcode 4 The AI CLI exited 0 with an empty response
# @exitcode 124 AI timeout
#   2, 3, 4 and 124 are run_ai's statuses (libs/ai-runner.lib.sh); a failing AI CLI's own
#   status is passed through as well
#
# @author atsushifx
# @version 0.1.3
# @license MIT

# shellcheck disable=SC1091

# No -u: an unbound variable would abort with bash's own message
# before the script prints an error the agent can act on
set -eo pipefail

# Load bootstrap (defines SYMBOL, PROJECT_ROOT, DECKRD_LOCAL_DATA, DECKRD_LIB_DIR, etc.)
_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "${_SCRIPT_DIR}/../libs/bootstrap.lib.sh"
bootstrap || exit 1
unset _SCRIPT_DIR

# ============================================================================
# Library Dependencies
# ============================================================================

. "${DECKRD_LIB_DIR}/utils.lib.sh"
validate_env || exit 1

. "${DECKRD_LIB_DIR}/session.lib.sh"
. "${DECKRD_LIB_DIR}/config.lib.sh"
. "${DECKRD_LIB_DIR}/ai-runner.lib.sh"
. "${DECKRD_LIB_DIR}/doc.lib.sh"
. "${DECKRD_LIB_DIR}/args.lib.sh"
. "${DECKRD_LIB_DIR}/path.lib.sh"

# ============================================================================
# deckrd Path Initialization
# ============================================================================

##
# @description Session file path
SESSION_FILE="${SESSION_FILE:-${DECKRD_LOCAL_DATA}/session.json}"

##
# @description Long doc-type name shared by the phases; set by resolve_asset_paths, empty without @
ASSET_TYPE=""

##
# @description Private kv store for reading session.json
_GENDOC_SESSION_STORE="_generate_doc_session"

# ============================================================================
# Functions
# ============================================================================

##
# @description Resolve the deckrd docs base directory (DECKRD_BASE)
#   Delegates to resolve_deckrd_docs_dir (bootstrap.lib.sh), which defines the order.
# @stdout Resolved deckrd docs base directory path (no trailing newline)
# @stderr The docs directory value rejected by resolve_deckrd_docs_dir
# @return 0 on success, 1 if the docs directory value is rejected
resolve_deckrd_base() {
  resolve_deckrd_docs_dir
}

##
# @description Show usage information
show_usage() {
  cat << EOF
Usage: generate-doc.sh @<type> [context...] [OPTIONS]

Execute AI prompt with auto-loaded prompt and template files.

Arguments:
  @<type>           Document type (required): ${LONG_TYPES[*]}
  [context...]      Context/input text or @filepath for file content
                    If starts with @, reads content from the specified file
                    Several may be given; they are joined in order, one per line.
                    With two or more, each @file content follows the line
                    ----- FILE: <path> -----
                    The path may be a glob (*, ?, [...]); each matched file
                    follows its own FILE line, and no match is an error.
                    Matches ending in .rev.md (rev drafts) are skipped.
                    Example: "@specifications/specifications*.md"
                    A single - takes the text from stdin at that position (once only).
                    Give free text this way with a quoted heredoc, never inside
                    a double-quoted argument: the shell would run command substitutions in it.

Document Types (long names are canonical; short names are aliases):
  requirements     Generate requirements document (alias: req)
  specifications   Generate specification document (alias: spec)
  tasks            Generate task breakdown (alias: task)
  implementation   Generate implementation guide (alias: impl)
  rev              Reverse-engineer code into a deckrd document
                   (the context needs a line 'TARGET: <tasks|impl|spec|req>')
                   Only creates a missing document: fails if the TARGET document
                   (<name>/<name>*.md except .rev.md) or the --output path exists
  decision-record  Generate decision record
  universal-dictionary  Generate universal dictionary (alias: dict)
  review-explore   Review: explore phase (alias: explore)
  review-harden    Review: harden phase (alias: harden)
  review-fix       Review: fix phase (alias: fix)

Options:
  --ai-model <model>  AI model name (default: loaded from session, or sonnet)
                      Claude: claude-*, default, sonnet, opus, haiku, sonnet-1m, opusplan
                      OpenAI: gpt-*, o1-*, o3-*    Gemini: gemini-*
                      Prefixes: anthropic/ openai/ google/ googleai/ (before the names above),
                      github/ github-copilot/ copilot/ opencode/
  --lang <lang>       Document language (default: loaded from session, or system)
                      Values: system, en, ja, or any language name
  --output <file>     Output file path, relative to DECKRD_BASE or absolute (default: stdout)
                      The resolved path must be in DECKRD_BASE, PROJECT_ROOT, TEMP, TMP,
                      XDG_CONFIG_HOME or HOME/.config, and not a directory
                      Example: --output requirements/requirements.md
                      → writes to \${DECKRD_BASE}/requirements/requirements.md
  --force             Overwrite an existing --output file (needed for tasks only)
                      No effect for rev, which never overwrites
                      For tasks with --output, also deletes the active module's T- bdd-coder
                      task lists, checklists and session entry, so bdd-coder starts over
  --verbose           Dump the resolved configuration to stderr
  -h, --help          Show this help message

Session Configuration:
  Default values for --ai-model and --lang are loaded from:
    .local/deckrd/session.json

File Resolution:
  requirements  →  prompts/requirements.prompt.md
                   templates/requirements.template.md

Execution Flow:
  cat <prompt.md> <template.md> | prepend LANG: <lang> | append <context> | <ai>

Examples:
  # Generate requirements in Japanese
  generate-doc.sh @requirements "user input" --lang ja

  # Generate spec with context from file
  generate-doc.sh @specifications @docs/input.md --ai-model claude-sonnet-4-5 --lang en

  # Read context from stdin
  echo "My requirements" | generate-doc.sh @requirements --lang ja

  # Files plus free text, expanded by no shell (quoted heredoc)
  generate-doc.sh @tasks "@specifications/specifications*.md" - --lang ja <<'DECKRD_CONTEXT'
  CODEBASE CONTEXT: any text, kept as is
  DECKRD_CONTEXT
EOF
}

##
# @description Write one config key only when its option was given, so session defaults survive
# @arg $1 string Option key in OPTIONS_SET
# @arg $2 string Config key
# @arg $3 string Value to store
# @return 0 always
set_config_if_given() {
  [[ -n ${OPTIONS_SET[$1]:-} ]] || return 0
  config_set "$2" "$3"
}

##
# @description Store the doc type and the prompt mode
#   With a leading @ the doc type is stored without it and prompt_mode=1,
#   otherwise as is with prompt_mode=0.
# @arg $1 string Doc type argument
set_doc_type() {
  if [[ $1 == @* ]]; then
    config_set "doc_type" "${1:1}"
    config_set "prompt_mode" "1"
  else
    config_set "doc_type" "$1"
    config_set "prompt_mode" "0"
  fi
}

##
# @description Map the parse_args result onto the config store
# @var OPTIONS     Parsed values
# @var OPTIONS_SET `true` for each option given on the command line
# @var ARGS_REST   Contexts; the first one is stored as context_input (load_context_input joins them all)
# @stderr `Error:` line for an unknown AI model
# @exitcode 1 Unknown AI model (exits the shell)
# @return 0 on success
apply_parsed_options() {
  if [[ -n ${OPTIONS_SET[ai_model]:-} ]]; then
    validate_ai_model "${OPTIONS[ai_model]}" > /dev/null || exit 1
    config_set "ai_model" "${OPTIONS[ai_model]}"
  fi

  set_config_if_given lang lang "${OPTIONS[lang]}"
  set_config_if_given output output_file "${OPTIONS[output]}"
  set_config_if_given force force 1
  set_config_if_given verbose verbose 1

  if [[ -n ${OPTIONS_SET[doc_type]:-} ]]; then
    set_doc_type "${OPTIONS[doc_type]}"
  fi

  if ((${#ARGS_REST[@]} > 0)); then
    config_set "context_input" "${ARGS_REST[0]}"
  fi
}

##
# @description Parse command-line options into the config store (libs/args.lib.sh)
#   The first positional is the doc type (see set_doc_type); further positionals
#   are contexts. An empty option value (e.g. --lang=) is an error.
# @arg $@ string Command-line arguments (see show_usage)
# @set ARGS_REST Context arguments, in order
# @stdout Usage (on -h / --help or parse errors)
# @stderr `Error:` lines for parse errors and unknown AI models
# @exitcode 0 Usage shown by -h / --help (exits the shell)
# @exitcode 1 Parse error or unknown AI model (exits the shell)
# @return 0 on success
parse_options() {
  args_init
  args_flag force --force
  args_flag verbose --verbose
  args_value ai_model "" --ai-model
  args_value lang "" --lang
  args_value output "" --output
  args_positional doc_type
  args_rest

  parse_args "$@" || {
    echo "Error: ${ARGS_ERROR}" >&2
    show_usage
    exit 1
  }

  if [[ ${OPTIONS[SHOW_HELP]} == true ]]; then
    show_usage
    exit 0
  fi

  apply_parsed_options
}

##
# @description Check whether a context argument is an @ glob
#   Only the part after @ is examined for *, ? and [.
# @arg $1 string Context input
# @return 0 glob, 1 otherwise
is_glob_context() {
  [[ $1 == @*[*?[]* ]]
}

##
# @description Report a context path that matches no file
# @arg $1 string Full path or pattern
# @stderr `Error:` line and the DECKRD_BASE line
# @return 0 always
report_context_not_found() {
  echo "Error: Context file not found: $1" >&2
  echo "  (DECKRD_BASE: ${DECKRD_BASE})" >&2
}

##
# @description Tell whether a glob match is a merged document: a regular file that is not a .rev.md draft
#   An unmatched pattern stays as is, so it is rejected too.
# @arg $1 string Path
# @return 0 merged document, 1 otherwise
is_merged_document() {
  [[ -f $1 && $1 != *.rev.md ]]
}

##
# @description Print every file matching a glob under DECKRD_BASE, each after its FILE label
#   Matches ending in .rev.md (unmerged drafts written by rev) are skipped and do not
#   count as a match.
# @arg $1 string Glob relative to DECKRD_BASE
# @stdout "----- FILE: <relative path> -----" and the content, per match in glob order
# @stderr `Error:` line when no file is left to print; cat's message when a read fails
# @return 0 success, 1 when no file is left to print or reading a match fails
#   (stops at that match; stdout already holds its label and the earlier matches)
resolve_context_glob() {
  # Empty IFS: expand the pattern without word splitting; the quoted base stays literal
  local IFS=
  local match content found=0
  for match in "${DECKRD_BASE}/"$1; do
    is_merged_document "$match" || continue
    found=1
    printf -- '----- FILE: %s -----\n' "${match#"${DECKRD_BASE}/"}"
    content=$(cat "$match") || return 1
    printf '%s\n' "$content"
  done

  if ((! found)); then
    report_context_not_found "${DECKRD_BASE}/$1"
    return 1
  fi
}

##
# @description Resolve context input (handle @filepath syntax)
# @arg $1 string Context input
# @stdout Resolved context content
# @note @filepath is resolved relative to DECKRD_BASE; a glob goes to resolve_context_glob
# @note "-" is stdin; a terminal is an error, not a wait
# @stdin Context text, when the input is "-"
resolve_context() {
  local input="$1"

  if [[ -z $input ]]; then
    echo ""
    return 0
  fi

  if [[ $input == - ]]; then
    if [[ -t 0 ]]; then
      echo "Error: '-' needs context on stdin, but stdin is a terminal" >&2
      return 1
    fi
    cat
  elif is_glob_context "$input"; then
    resolve_context_glob "${input:1}"
  elif [[ $input == @* ]]; then
    local relative_path="${input:1}"
    local filepath="${DECKRD_BASE}/${relative_path}"

    if [[ ! -f $filepath ]]; then
      report_context_not_found "$filepath"
      return 1
    fi

    cat "$filepath"
  else
    echo "$input"
  fi
}

##
# @description Resolve every context argument and join them in order
#   Each argument goes through resolve_context. With two or more arguments, an @file part
#   is preceded by the line "----- FILE: <path after @> -----"; free text gets no label.
#   An @ glob part gets no extra label (resolve_context_glob labels each file).
#   Stops at the first argument that fails to resolve.
# @arg $@ string Context inputs
# @stdout Resolved parts, joined by newlines
# @stderr `Error:` lines of resolve_context; "'-' (stdin) given twice"
# @return 0 success, 1 when a context cannot be resolved or "-" is given twice
resolve_contexts() {
  local arg part
  local parts=()
  local stdin_args=0

  for arg in "$@"; do
    [[ $arg == - ]] && stdin_args=$((stdin_args + 1))
  done
  if ((stdin_args > 1)); then
    echo "Error: '-' (stdin) given twice" >&2
    return 1
  fi

  for arg in "$@"; do
    part=$(resolve_context "$arg") || return 1
    # A glob part already carries its own labels
    if (($# > 1)) && [[ $arg == @* ]] && ! is_glob_context "$arg"; then
      parts+=("----- FILE: ${arg:1} -----")
    fi
    parts+=("$part")
  done

  printf '%s\n' "${parts[@]}"
}

##
# @description Resolve doc type from @<keyword> argument
# @arg $1 string Argument starting with @ (e.g. @requirements)
# @stdout Normalized doc type string (e.g. requirements)
# @stderr Error message on invalid argument
# @return 0  success
# @return 1  invalid argument (missing @, or unsupported doctype)
get_prompt_file() {
  local arg="$1"

  if [[ $arg != @* ]]; then
    echo "Error: argument must start with @" >&2
    return 1
  fi

  local doc_type="${arg:1}"
  local normalized
  normalized=$(normalize_doc_type "$doc_type") || return 1

  echo "$normalized"
}

##
# @description Resolve prompt and template paths for document type
# @arg $1 string Document type (asset base name, e.g. requirements)
# @stdout Two lines: prompt path, template path
resolve_doc_paths() {
  local doc_type="$1"

  # rev has no template of its own: the template follows the TARGET line of the
  # context, which apply_rev_template resolves later. implementation is only a placeholder.
  local template_type="$doc_type"
  [[ $doc_type == rev ]] && template_type="implementation"

  local prompt_path="${DECKRD_ASSETS_DIR}/prompts/${doc_type}.prompt.md"
  local template_path="${DECKRD_ASSETS_DIR}/templates/${template_type}.template.md"

  if [[ ! -f $prompt_path ]]; then
    echo "Error: Prompt file not found: $prompt_path" >&2
    return 1
  fi

  if [[ ! -f $template_path ]]; then
    echo "Error: Template file not found: $template_path" >&2
    return 1
  fi

  echo "$prompt_path"
  echo "$template_path"
}

##
# @description Resolve the standard template for a rev context's TARGET line
#   TARGET is required: tasks|impl|spec|req, or the long names.
#   There is no default target. Only the first TARGET line counts.
# @arg $1 string Context text
# @stdout Template path
# @stderr `Error:` line when TARGET is missing, empty or not a rev target
# @return 0 success, 1 missing, empty or unknown target
resolve_rev_template() {
  local context="$1"

  local target
  target=$(printf '%s\n' "$context" | sed -n 's/^TARGET:[[:space:]]*//p' | head -1 | tr -d '[:space:]')
  if [[ -z $target ]]; then
    echo "Error: rev target is required: add a 'TARGET: <tasks|impl|spec|req>' line to the context" >&2
    return 1
  fi

  local normalized
  normalized=$(normalize_doc_type "$target" 2> /dev/null) || normalized=""

  case "$normalized" in
    requirements | specifications | implementation | tasks)
      echo "${DECKRD_ASSETS_DIR}/templates/${normalized}.template.md"
      ;;
    *)
      echo "Error: unknown rev target: ${target}" >&2
      return 1
      ;;
  esac
}

##
# @description Print the active module (.active) of the session file
#   The file is read with session_load into the private store _GENDOC_SESSION_STORE.
#   An empty file is not loaded: kv_load rejects it, and it has no active module.
# @var SESSION_FILE Session file; a missing or empty file has no active module
# @stdout Active module; empty without one
# @stderr Error message of session_load
# @return 0 on success, 1 if the session cannot be loaded
read_active_module() {
  [[ ! -f $SESSION_FILE || -s $SESSION_FILE ]] || return 0
  session_init "$_GENDOC_SESSION_STORE" active
  session_load "$SESSION_FILE" "$_GENDOC_SESSION_STORE" || return 1
  session_get "$_GENDOC_SESSION_STORE" active
}

##
# @description Build combined input for AI
# @arg $1 string Prompt file path
# @arg $2 string Template file path
# @arg $3 string Language setting
# @arg $4 string Context input
# @var SESSION_FILE Session file read for the active module (.active); may be missing
#   A session that cannot be loaded gives no MODULE line and no message.
# @stdout Combined content; PARAMETERS has a MODULE line after LANG only with an active module
build_ai_input() {
  local prompt_path="$1"
  local template_path="$2"
  local lang="$3"
  local context="$4"
  local module

  echo "===== PROMPT ====="
  cat "$prompt_path"
  echo ""

  echo "===== TEMPLATE ====="
  cat "$template_path"
  echo ""

  echo "===== PARAMETERS ====="
  echo "LANG: ${lang}"
  module=$(read_active_module 2> /dev/null) || module=""
  if [[ -n $module ]]; then
    echo "MODULE: ${module}"
  fi
  echo ""

  if [[ -n $context ]]; then
    echo "===== USER INPUT ====="
    echo "$context"
    echo "===== END INPUT ====="
  fi
}

##
# @description Execute prompt with AI model
# @stdout AI response
# @see run_ai
execute_prompt() {
  local prompt_path="$1"
  local template_path="$2"
  local lang="$3"
  local context="$4"

  local ai_model
  ai_model=$(config_get "ai_model")

  build_ai_input "$prompt_path" "$template_path" "$lang" "$context" | run_ai "$ai_model"
}

##
# @description Delete the T- progress files of one kind directly in a directory
# @arg $1 string Directory (a missing directory has nothing to delete)
# @arg $2 string Kind: tasklist or checklist
# @stderr One "Removed:" line per deleted file
remove_progress_files() {
  local file
  for file in "$1"/T-*."$2".md; do
    [[ -f $file ]] || continue
    if ! rm -f -- "$file"; then
      echo "Error: failed to delete: $file" >&2
      return 1
    fi
    echo "Removed: $file" >&2
  done
}

##
# @description Anchor a relative path at PROJECT_ROOT
# @arg $1 string Path
# @stdout Absolute path
anchor_at_project_root() {
  case "$1" in
    /* | \\* | [A-Za-z]:/* | [A-Za-z]:\\*) printf "%s\n" "$1" ;;
    *) printf "%s/%s\n" "$PROJECT_ROOT" "$1" ;;
  esac
}

##
# @description Tell whether a recorded path is a T- progress file of one kind directly in a directory
# @arg $1 string Recorded path (may be empty)
# @arg $2 string Directory
# @arg $3 string Kind: tasklist or checklist
# @return 0 if it is, 1 otherwise
is_progress_path() {
  local path
  path=$(anchor_at_project_root "$(normalize_dir_path "$1")")
  # -ef matches other spellings of one directory (/c/... and C:/... on Windows)
  [[ ${path##*/} == T-*."$3".md ]] \
    && [[ ${path%/*} == "$(normalize_dir_path "$2")" || ${path%/*} -ef $2 ]]
}

##
# @description Print one path recorded in the bdd_coder session entry
#   The key is loaded as ":json" first: kv_load rejects an array or object value of a plain key.
#   Only a string (JSON text starting with a double quote) is loaded again to decode it.
# @arg $1 string Key of bdd_coder: tasklist or checklist
# @stdout The path, or nothing when the value is not a string
# @stderr Error message of session_load
# @return 0 on success, 1 if the session cannot be read
read_bdd_session_path() {
  session_init "$_GENDOC_SESSION_STORE" "$1:json"
  session_load "$SESSION_FILE" "$_GENDOC_SESSION_STORE" bdd_coder || return 1
  [[ $(session_get "$_GENDOC_SESSION_STORE" "$1") == '"'* ]] || return 0

  session_init "$_GENDOC_SESSION_STORE" "$1"
  session_load "$SESSION_FILE" "$_GENDOC_SESSION_STORE" bdd_coder || return 1
  session_get "$_GENDOC_SESSION_STORE" "$1"
}

##
# @description Remove the bdd_coder session entry when it records progress of the module
#   Other session keys are kept. The session is not rewritten when the entry is not removed.
#   The entry is loaded first as a whole: kv_load rejects a null value on a segment path, and
#   an absent or null entry has nothing to remove. A tasklist or checklist that is not a string
#   records no progress; the other key is still checked.
# @arg $1 string Temporary directory (absolute)
# @arg $2 string Module name
# @stderr Error message when the session cannot be updated
# @return 0 on success, 1 if the session cannot be read or written
clear_bdd_session() {
  local entry
  session_init "$_GENDOC_SESSION_STORE" bdd_coder:json
  session_load "$SESSION_FILE" "$_GENDOC_SESSION_STORE" || return 1
  entry=$(session_get "$_GENDOC_SESSION_STORE" bdd_coder)
  [[ ${entry:-null} != null ]] || return 0

  local tasklist checklist
  tasklist=$(read_bdd_session_path tasklist) || return 1
  checklist=$(read_bdd_session_path checklist) || return 1

  is_progress_path "$tasklist" "$1/tasklist/$2" tasklist \
    || is_progress_path "$checklist" "$1/checklist/$2" checklist \
    || return 0

  if ! kv_delete "$SESSION_FILE" bdd_coder; then
    echo "Error: failed to update the session: $SESSION_FILE" >&2
    return 1
  fi
}

##
# @description Discard the bdd-coder progress of the active module
#   Deletes the T- task lists and checklists of the module under DECKRD_LOCAL_TEMP
#   (a relative value starts at PROJECT_ROOT, as in bdd-coder), then clears the session entry.
#   N- files, other modules and subdirectories are kept.
# @var SESSION_FILE Session file; the module is its .active (read_active_module)
# @stderr Deleted files, the warning for a missing session or unusable module, or error messages
# @return 0 on success, or when the session file is missing or the module is unusable;
#   1 if a read, deletion or update fails
reset_tasks_progress() {
  if [[ ! -e $SESSION_FILE ]]; then
    echo "Warning: bdd-coder progress not cleared: no session file: $SESSION_FILE" >&2
    return 0
  fi

  local module temp_dir
  module=$(read_active_module) || return 1
  if ! is_safe_module "$module"; then
    echo "Warning: bdd-coder progress not cleared: no usable active module: ${module}" >&2
    return 0
  fi

  temp_dir=$(anchor_at_project_root "$DECKRD_LOCAL_TEMP")
  remove_progress_files "${temp_dir}/tasklist/${module}" tasklist || return 1
  remove_progress_files "${temp_dir}/checklist/${module}" checklist || return 1
  clear_bdd_session "$temp_dir" "$module"
}

##
# @description Output result to stdout or file
# @arg $1 string Result
# @arg $2 string Output file path, resolved (may be empty)
output_result() {
  local result="$1"
  local output_file="$2"

  if [[ -z $output_file ]]; then
    echo "$result"
  else
    mkdir -p "$(dirname "$output_file")"
    echo "$result" > "$output_file"
    echo "Output written to: $output_file" >&2
  fi
}

# ============================================================================
# Main Execution
# ============================================================================

##
# @description Store the config's deckrd_base (resolved when empty) and export it as DECKRD_BASE
# @set DECKRD_BASE deckrd docs base directory (exported)
# @stderr Error of resolve_deckrd_base
# @return 0 on success; a rejected docs directory value stops the script by errexit
ensure_deckrd_base() {
  local deckrd_base
  deckrd_base=$(config_get "deckrd_base")
  if [[ -z $deckrd_base ]]; then
    deckrd_base="$(resolve_deckrd_base)"
    config_set "deckrd_base" "$deckrd_base"
  fi
  export DECKRD_BASE="$deckrd_base"
}

##
# @description Stop when no doc type was given
# @stdout Usage, when the doc type is missing
# @stderr `Error:` line, when the doc type is missing
# @exitcode 1 No doc type (exits the shell)
# @return 0 when a doc type is stored
require_doc_type() {
  local doc_type
  doc_type=$(config_get "doc_type")
  [[ -z $doc_type ]] || return 0

  echo "Error: prompt or @keyword is required" >&2
  show_usage
  exit 1
}

##
# @description Phase 1: load the config (defaults + session) and the command-line options
#   Call it as a plain statement: errexit must stay active, and the config store
#   must not be written in a subshell.
# @arg $@ string Command-line arguments (see show_usage)
# @set ARGS_REST Context arguments, in order
# @set DECKRD_BASE deckrd docs base directory (exported)
# @exitcode 0 Usage shown by -h / --help (exits the shell)
# @exitcode 1 Unreadable session (config_init prints the reason), bad option, or no doc type
# @return 0 on success
load_options() {
  config_init "$SESSION_FILE" || exit 1
  parse_options "$@"
  ensure_deckrd_base
  require_doc_type
}

##
# @description In @<keyword> mode, store the prompt and template paths of the doc type
# @set ASSET_TYPE Long doc-type name (e.g. impl -> implementation); empty without @
# @stderr `Error:` lines of get_prompt_file and resolve_doc_paths
# @exitcode 1 Unknown doc type or missing asset file (exits the shell)
# @return 0 on success
resolve_asset_paths() {
  ASSET_TYPE=""

  local prompt_mode
  prompt_mode=$(config_get "prompt_mode")
  [[ $prompt_mode -eq 1 ]] || return 0

  local doc_type paths
  doc_type=$(config_get "doc_type")
  ASSET_TYPE=$(get_prompt_file "@${doc_type}") || exit 1
  paths=$(resolve_doc_paths "$ASSET_TYPE") || exit 1
  config_set "prompt_path" "${paths%%$'\n'*}"
  config_set "template_path" "${paths##*$'\n'}"
}

##
# @description Store the context input from the context arguments, or else from stdin
#   stdin is read when ARGS_REST[*] is empty (no context, or a single empty one)
#   and stdin is not a terminal.
# @var ARGS_REST Context arguments, in order
# @stdin Context text
# @stderr `Error:` lines of resolve_contexts
# @exitcode 1 A context cannot be resolved (exits the shell)
# @return 0 on success
load_context_input() {
  local context_input
  if [[ -n ${ARGS_REST[*]} ]]; then
    context_input=$(resolve_contexts "${ARGS_REST[@]}") || exit 1
    config_set "context_input" "$context_input"
  elif [[ ! -t 0 ]]; then
    config_set "context_input" "$(cat)"
  fi
}

##
# @description For rev, replace the default template with the standard one for TARGET
# @var ASSET_TYPE Long doc-type name set by resolve_asset_paths
# @stderr `Error:` line of resolve_rev_template
# @exitcode 1 Missing, empty or unknown rev target (exits the shell)
# @return 0 on success, including other doc types
apply_rev_template() {
  [[ $ASSET_TYPE == rev ]] || return 0

  local rev_template
  rev_template=$(resolve_rev_template "$(config_get "context_input")") || exit 1
  config_set "template_path" "$rev_template"
}

##
# @description Dump the resolved configuration when --verbose is on
# @stderr config_all output and an empty line
# @return 0 on success
dump_config_if_verbose() {
  if [[ "$(config_get "verbose")" == "1" ]]; then
    config_all >&2
    echo "" >&2
  fi
}

##
# @description Stop when no prompt file was resolved (doc type given without @)
# @stderr `Error:` line
# @exitcode 1 No prompt path (exits the shell)
# @return 0 when a prompt path is stored
require_prompt_path() {
  local prompt_path
  prompt_path=$(config_get "prompt_path")
  [[ -z $prompt_path ]] || return 0

  echo "Error: No prompt file resolved. Use @<type> to specify document type." >&2
  exit 1
}

##
# @description Phase 2: resolve the asset paths and the context input
#   Call it as a plain statement, after load_options, so errexit stays active.
# @set ASSET_TYPE Long doc-type name; empty without @
# @stdin Context text (see load_context_input)
# @stderr `Error:` lines, and the configuration dump with --verbose
# @exitcode 1 An input cannot be resolved (exits the shell)
# @return 0 on success
resolve_inputs() {
  resolve_asset_paths
  load_context_input
  apply_rev_template
  dump_config_if_verbose
  require_prompt_path
}

##
# @description Tell whether the doc type is tasks
# @var ASSET_TYPE Long doc-type name set by resolve_asset_paths
# @return 0 tasks, 1 otherwise
is_tasks_doc() {
  [[ $ASSET_TYPE == tasks ]]
}

##
# @description Tell whether --force is on
# @return 0 forced, 1 otherwise
is_forced() {
  [[ "$(config_get "force")" == "1" ]]
}

##
# @description Stop before the AI runs when tasks would overwrite a file without --force
# @arg $1 string Output file path, resolved (may be empty)
# @stderr `Error:` line naming the existing file
# @exitcode 1 The output file exists (exits the shell)
# @return 0 when the run may go on
guard_tasks_overwrite() {
  is_tasks_doc || return 0
  ! is_forced || return 0
  [[ -n $1 && -e $1 ]] || return 0

  echo "Error: output file already exists: $1 (use --force to overwrite)" >&2
  exit 1
}

##
# @description Report an existing file that rev would not create anew, and stop
# @arg $1 string Path of the existing file
# @stderr `Error:` line naming the file
# @exitcode 1 Always (exits the shell)
reject_existing_document() {
  echo "Error: document already exists: $1 (rev only creates missing documents)" >&2
  exit 1
}

##
# @description Stop before the AI runs unless rev would create a new document; --force has no effect
#   Rejects an existing --output path, then any file <name>/<name>*.md under DECKRD_BASE
#   except .rev.md drafts. <name> is the TARGET's long name, taken from the rev template.
#   Does nothing for other doc types.
# @arg $1 string Output file path, resolved (may be empty)
# @var ASSET_TYPE Long doc-type name set by resolve_asset_paths
# @stderr `Error:` line naming the existing file
# @exitcode 1 The output path or the TARGET document exists (exits the shell)
# @return 0 when the run may go on
guard_rev_existing() {
  [[ $ASSET_TYPE == rev ]] || return 0

  [[ -z $1 || ! -e $1 ]] || reject_existing_document "$1"

  local name match
  name=$(config_get "template_path")
  name=${name##*/}
  name=${name%.template.md}

  for match in "${DECKRD_BASE}/${name}/${name}"*.md; do
    is_merged_document "$match" || continue
    reject_existing_document "$match"
  done
}

##
# @description Reject an empty or whitespace-only tasks result
# @arg $1 string AI result
# @stderr `Error:` line
# @exitcode 1 Empty tasks result (exits the shell)
# @return 0 when the result may be written
check_tasks_result() {
  is_tasks_doc || return 0
  [[ ! $1 =~ [^[:space:]] ]] || return 0

  echo "Error: AI returned an empty result; nothing was written" >&2
  exit 1
}

##
# @description After a forced tasks write to a file, discard the old bdd-coder progress
# @arg $1 string Output file path, resolved (may be empty)
# @stderr Messages of reset_tasks_progress, and an `Error:` line when it fails
# @exitcode 1 The progress was not fully cleared (exits the shell)
# @return 0 on success or when there is nothing to reset
reset_progress_if_forced() {
  is_tasks_doc || return 0
  is_forced || return 0
  [[ -n $1 ]] || return 0

  if ! reset_tasks_progress; then
    echo "Error: tasks.md was written, but the old bdd-coder progress was not fully cleared" >&2
    exit 1
  fi
}

##
# @description Resolve an --output value into the path to write
#   A relative value is based on DECKRD_BASE. normalize_path (libs/path.lib.sh) accepts the
#   default directories and DECKRD_BASE. DECKRD_BASE itself, existing or not, and an existing
#   directory are rejected.
# @arg $1 string Value of --output (not empty)
# @var DECKRD_BASE deckrd docs base directory
# @stdout Resolved path
# @stderr `Error:` line; a directory is named by the value as given. A DECKRD_BASE that
#   to_unix_path cannot convert is reported as `Error: invalid path: <DECKRD_BASE>`, whatever the value
# @return 0 on success, 1 if the value or DECKRD_BASE is rejected
resolve_output_path() {
  local path="$1" base_dir resolved
  init_path_environ || return 1
  if ! base_dir=$(to_unix_path "$DECKRD_BASE"); then
    echo "Error: invalid path: ${DECKRD_BASE}" >&2
    return 1
  fi
  is_abs_path "$path" || path="${DECKRD_BASE}/${path}"
  resolved=$(normalize_path "$path" --allow "$base_dir") || return 1

  if [[ $resolved == "$base_dir" || -d $resolved ]]; then
    echo "Error: path not accessible: $1" >&2
    return 1
  fi
  printf '%s\n' "$resolved"
}

##
# @description Phase 3: run the AI and write the result, with the tasks safeguards
#   Call it as a plain statement, after resolve_inputs, so errexit stays active.
# @var ASSET_TYPE Long doc-type name set by resolve_asset_paths
# @stdout AI result, without --output
# @stderr `Error:` lines and the messages of writing and resetting
# @exitcode 1 Rejected --output path, existing tasks output, existing rev output or TARGET document, empty tasks result, or progress not cleared (exits the shell)
# @return 0 on success
execute_generation() {
  local prompt_path template_path lang context
  prompt_path=$(config_get "prompt_path")
  template_path=$(config_get "template_path")
  lang=$(config_get "lang")
  context=$(config_get "context_input")

  local output_file
  output_file=$(config_get "output_file")
  if [[ -n $output_file ]]; then
    output_file=$(resolve_output_path "$output_file") || exit 1
  fi
  guard_tasks_overwrite "$output_file"
  guard_rev_existing "$output_file"

  local result
  result=$(execute_prompt "$prompt_path" "$template_path" "$lang" "$context")

  check_tasks_result "$result"
  output_result "$result" "$output_file"
  reset_progress_if_forced "$output_file"
}

##
# @description Run the three phases in order
# @arg $@ string Command-line arguments (see show_usage)
# @exitcode 0 Success
# @exitcode 1 Error in any phase
main() {
  load_options "$@"
  resolve_inputs
  execute_generation
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
