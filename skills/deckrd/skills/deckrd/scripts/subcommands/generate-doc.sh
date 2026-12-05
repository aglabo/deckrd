#!/usr/bin/env bash
# src: ./skills/deckrd/scripts/generate-doc.sh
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
#
#   An existing --output file is overwritten, except for tasks, which needs --force.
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
# @exitcode 1 Error during execution; for tasks, also when the --output file exists without --force
#   (checked before the AI runs) or the AI result is empty or whitespace only (even with --force),
#   or the old bdd-coder progress cannot be cleared (tasks.md is already written)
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
unset _SCRIPT_DIR

# ============================================================================
# Library Dependencies
# ============================================================================

. "${DECKRD_LIB_DIR}/validate-env.lib.sh"
. "${DECKRD_LIB_DIR}/utils.lib.sh"
validate_env || exit 1

. "${DECKRD_LIB_DIR}/session.lib.sh"
. "${DECKRD_LIB_DIR}/config.lib.sh"
. "${DECKRD_LIB_DIR}/ai-runner.lib.sh"
. "${DECKRD_LIB_DIR}/normalize-doc-type.lib.sh"
. "${DECKRD_LIB_DIR}/args.lib.sh"

# ============================================================================
# deckrd Path Initialization
# ============================================================================

##
# @description Session file path
SESSION_FILE="${SESSION_FILE:-${DECKRD_LOCAL_DATA}/session.json}"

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

Document Types (long names are canonical; short names are aliases):
  requirements     Generate requirements document (alias: req)
  specifications   Generate specification document (alias: spec)
  tasks            Generate task breakdown (alias: task)
  implementation   Generate implementation guide (alias: impl)
  rev              Reverse-engineer code into a deckrd document
  decision-record  Generate decision record
  universal-dictionary  Generate universal dictionary (alias: dict)
  review-explore   Review: explore phase (alias: explore)
  review-harden    Review: harden phase (alias: harden)
  review-fix       Review: fix phase (alias: fix)

Options:
  --ai-model <model>  AI model name (default: loaded from session, or sonnet)
                      Supported: gpt-*, o1-*, claude-*, haiku, sonnet, opus
                      Formats: 'model-name' or 'org/model-name'
  --lang <lang>       Document language (default: loaded from session, or system)
                      Values: system, en, ja, or any language name
  --output <file>     Output file path relative to DECKRD_BASE (default: stdout)
                      Example: --output requirements/requirements.md
                      → writes to \${DECKRD_BASE}/requirements/requirements.md
  --force             Overwrite an existing --output file (needed for tasks only)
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
# @var ARGS_REST   Contexts; the first one is stored as context_input (main joins them all)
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
    # An unmatched pattern stays as is, so it is skipped here too
    [[ -f $match && $match != *.rev.md ]] || continue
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
resolve_context() {
  local input="$1"

  if [[ -z $input ]]; then
    echo ""
    return 0
  fi

  if is_glob_context "$input"; then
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
# @stderr `Error:` lines of resolve_context
# @return 0 success, 1 when a context cannot be resolved
resolve_contexts() {
  local arg part
  local parts=()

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
# @description Get the prompt text from the argument, or detect prompt-file mode
# @arg $1 string Raw first argument (doc-type name or @<keyword>)
# @stdout Prompt content string
# @return 0  prompt-text mode: the argument itself written to stdout
# @return 1  prompt-file mode: caller should use cat on PROMPT_PATH
get_prompt() {
  local arg="$1"

  if [[ $arg == @* ]]; then
    return 1
  fi

  echo "$arg"
  return 0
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
  # context, which main resolves later. implementation is the default target.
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
#   TARGET takes the same names as `rev --to` (req|spec|impl, or the long names).
#   A context without a TARGET line means the default target, implementation
#   (the first step of the code-to-document chain).
# @arg $1 string Context text
# @stdout Template path
# @stderr Error message when TARGET is not a rev target
# @return 0 success, 1 unknown target
resolve_rev_template() {
  local context="$1"

  local target
  target=$(printf '%s\n' "$context" | sed -n 's/^TARGET:[[:space:]]*//p' | head -1 | tr -d '[:space:]')
  [[ -z $target ]] && target="impl"

  local normalized
  normalized=$(normalize_doc_type "$target" 2> /dev/null) || normalized=""

  case "$normalized" in
    requirements | specifications | implementation)
      echo "${DECKRD_ASSETS_DIR}/templates/${normalized}.template.md"
      ;;
    *)
      echo "Error: unknown rev target: ${target}" >&2
      return 1
      ;;
  esac
}

##
# @description Build combined input for AI
# @arg $1 string Prompt file path
# @arg $2 string Template file path
# @arg $3 string Language setting
# @arg $4 string Context input
# @var SESSION_FILE Session file read for the active module (.active); may be missing
# @stdout Combined content; PARAMETERS has a MODULE line after LANG only with an active module
build_ai_input() {
  local prompt_path="$1"
  local template_path="$2"
  local lang="$3"
  local context="$4"
  local module=""

  echo "===== PROMPT ====="
  cat "$prompt_path"
  echo ""

  echo "===== TEMPLATE ====="
  cat "$template_path"
  echo ""

  echo "===== PARAMETERS ====="
  echo "LANG: ${lang}"
  if [[ -f $SESSION_FILE ]]; then
    module=$(jq_read -r '.active // empty' "$SESSION_FILE")
  fi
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
# @description Tell whether a module name stays inside the progress directories
# @arg $1 string Module name (session .active)
# @return 0 if safe; 1 if empty, absolute, or holding a `..` segment
is_safe_module() {
  case "$1" in
    '' | /* | \\* | [A-Za-z]:*) return 1 ;;
  esac
  [[ "/${1//\\//}/" != */../* ]]
}

##
# @description Remove the bdd_coder session entry when it records progress of the module
#   Other session keys are kept. The session is not rewritten when the entry is not removed.
# @arg $1 string Temporary directory (absolute)
# @arg $2 string Module name
# @stderr Error message when the session cannot be updated
# @return 0 on success, 1 if the session cannot be read or written
clear_bdd_session() {
  local tasklist checklist
  tasklist=$(jq_read -r '.bdd_coder.tasklist // empty' "$SESSION_FILE") || return 1
  checklist=$(jq_read -r '.bdd_coder.checklist // empty' "$SESSION_FILE") || return 1

  is_progress_path "$tasklist" "$1/tasklist/$2" tasklist \
    || is_progress_path "$checklist" "$1/checklist/$2" checklist \
    || return 0

  if ! write_json_file "$SESSION_FILE" 'del(.bdd_coder)' "$SESSION_FILE"; then
    echo "Error: failed to update the session: $SESSION_FILE" >&2
    return 1
  fi
}

##
# @description Discard the bdd-coder progress of the active module
#   Deletes the T- task lists and checklists of the module under DECKRD_LOCAL_TEMP
#   (a relative value starts at PROJECT_ROOT, as in bdd-coder), then clears the session entry.
#   N- files, other modules and subdirectories are kept.
# @stderr Deleted files, the warning for an unusable module, or error messages
# @return 0 on success or when the module is unusable, 1 if a read, deletion or update fails
reset_tasks_progress() {
  local module temp_dir
  module=$(jq_read -r '.active // empty' "$SESSION_FILE") || return 1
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
# @arg $2 string Output file (relative to DECKRD_BASE)
output_result() {
  local result="$1"
  local output_file="$2"

  if [[ -z $output_file ]]; then
    echo "$result"
  else
    local full_path="${DECKRD_BASE}/${output_file}"
    mkdir -p "$(dirname "$full_path")"
    echo "$result" > "$full_path"
    echo "Output written to: $full_path" >&2
  fi
}

# ============================================================================
# Main Execution
# ============================================================================

main() {
  local session_file="${SESSION_FILE}"

  # Initialize config (defaults + session).
  # An unreadable session.json aborts; config_init prints the reason
  config_init "$session_file" || exit 1

  parse_options "$@"

  local deckrd_base
  deckrd_base=$(config_get "deckrd_base")
  if [[ -z $deckrd_base ]]; then
    deckrd_base="$(resolve_deckrd_base)"
    config_set "deckrd_base" "$deckrd_base"
  fi
  export DECKRD_BASE="$deckrd_base"

  local doc_type prompt_mode
  doc_type=$(config_get "doc_type")
  prompt_mode=$(config_get "prompt_mode")

  if [[ -z $doc_type ]]; then
    echo "Error: prompt or @keyword is required" >&2
    show_usage
    exit 1
  fi

  # @keyword mode: resolve the prompt/template paths
  if [[ $prompt_mode -eq 1 ]]; then
    # Normalize aliases (e.g. impl) to the long name before resolving assets
    local asset_type paths
    asset_type=$(get_prompt_file "@${doc_type}") || exit 1
    paths=$(resolve_doc_paths "$asset_type") || exit 1
    config_set "prompt_path" "$(echo "$paths" | head -1)"
    config_set "template_path" "$(echo "$paths" | tail -1)"
  fi

  # ARGS_REST[*] is empty with no context or a single empty one: read stdin then
  local context_input
  if [[ -n ${ARGS_REST[*]} ]]; then
    context_input=$(resolve_contexts "${ARGS_REST[@]}") || exit 1
    config_set "context_input" "$context_input"
  elif [[ ! -t 0 ]]; then
    config_set "context_input" "$(cat)"
  fi

  # rev: the standard template for TARGET replaces the default one resolved above
  if [[ $prompt_mode -eq 1 && ${asset_type:-} == rev ]]; then
    local rev_template
    rev_template=$(resolve_rev_template "$(config_get "context_input")") || exit 1
    config_set "template_path" "$rev_template"
  fi

  if [[ "$(config_get "verbose")" == "1" ]]; then
    config_all >&2
    echo "" >&2
  fi

  local prompt_path
  prompt_path=$(config_get "prompt_path")
  if [[ -z $prompt_path ]]; then
    echo "Error: No prompt file resolved. Use @<type> to specify document type." >&2
    exit 1
  fi

  local template_path lang context
  template_path=$(config_get "template_path")
  lang=$(config_get "lang")
  context=$(config_get "context_input")

  local output_file
  output_file=$(config_get "output_file")
  if [[ ${asset_type:-} == tasks && "$(config_get "force")" != "1" && -n $output_file && -e ${DECKRD_BASE}/${output_file} ]]; then
    echo "Error: output file already exists: ${DECKRD_BASE}/${output_file} (use --force to overwrite)" >&2
    exit 1
  fi

  local result
  result=$(execute_prompt "$prompt_path" "$template_path" "$lang" "$context")

  if [[ ${asset_type:-} == tasks && ! $result =~ [^[:space:]] ]]; then
    echo "Error: AI returned an empty result; nothing was written" >&2
    exit 1
  fi

  output_result "$result" "$output_file"

  if [[ ${asset_type:-} == tasks && "$(config_get "force")" == "1" && -n $output_file ]]; then
    if ! reset_tasks_progress; then
      echo "Error: tasks.md was written, but the old bdd-coder progress was not fully cleared" >&2
      exit 1
    fi
  fi
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
