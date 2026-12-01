#!/usr/bin/env bash
# src: ./skills/deckrd/scripts/subcommands/module-docs.sh
# @(#) : deckrd script for printing the active module's documents
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

#
# @file module-docs.sh
# @brief Print the active module's docs directory or documents
# @description
#   Resolves the base directory of the active module the same way as
#   generate-doc.sh (same libraries, same order; config_init), then prints
#   either that directory or the selected documents.
#
#   Usage:
#     module-docs.sh --dir    Print the active module's docs directory
#     module-docs.sh <doc>    Print each selected file as a "FILE: <path>"
#                             header (relative to the module directory)
#                             followed by its content
#
#   <doc> selects:
#     requirements | specifications | implementation
#       Files under <base>/<doc>/ named by a non-empty documents.<doc>_files,
#       else documents.<doc>, else <doc>.md. No globs are used, so *.rev.md and
#       the split index are never picked up. A documents.<doc> split index
#       (*-index.md) without a non-empty documents.<doc>_files is an error.
#       Every selected file is required.
#     decision-records | universal-dictionary
#       The single optional file <base>/<doc>.md. Nothing is printed if absent.
#
# @example
#   module-docs.sh --dir
#   module-docs.sh requirements
#
# @exitcode 0 Success
# @exitcode 1 Unknown, missing, or extra argument, unreadable session, no active
#             module, split index without a file list, or missing or unreadable file
#
# @author atsushifx
# @version 0.1.0
# @license MIT

# shellcheck disable=SC1091

set -eo pipefail

_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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
# @description List the files of a split document of the active module
#   A non-empty documents.<doc>_files list wins over the single documents.<doc> name,
#   which wins over the default <doc>.md. Files live under <doc>/.
#   A single name ending in "-index.md" is a split index, which holds no document
#   body; without a non-empty list it is an error, not a selected file.
# @arg $1 string Document type
# @stdout Paths relative to the module directory, one per line, in session order
# @stderr Error message naming the split index and the documents.<doc>_files key to set
# @return 0 on success, non-zero when the session cannot be read or a split index has no file list
list_doc_files() {
  # shellcheck disable=SC2016 # $doc is a jq variable
  jq_read -r --arg doc "$1" \
    '.modules[.active].documents
    | (.[$doc + "_files"] // []) as $files
    | if ($files | length) > 0 then $files[]
      else .[$doc] // ($doc + ".md")
        | if endswith("-index.md") then
            "Error: \(.) is a split index; list the split files under documents.\($doc)_files\n"
            | halt_error(1)
          else . end
      end
    | $doc + "/" + .' "$SESSION_FILE"
}

##
# @description Print each file as a "FILE: <path>" header followed by its content
#   Every file is checked before anything is printed, so a missing or unreadable
#   one leaves stdout empty. The content always ends with a newline so the next header
#   starts its own line.
# @arg $1 string Module docs directory
# @arg $2 string Paths relative to the module directory, one per line
# @stdout Headers and file contents
# @stderr Error message naming the missing or unreadable file
# @return 0 on success, non-zero when a file is missing or cannot be read
print_docs() {
  local base="$1"
  local rel

  while IFS= read -r rel; do
    if [[ ! -f "${base}/${rel}" || ! -r "${base}/${rel}" ]]; then
      echo "Error: file not found or not readable: ${base}/${rel}" >&2
      return 1
    fi
  done <<< "$2"

  while IFS= read -r rel; do
    printf 'FILE: %s\n' "$rel"
    awk 1 "${base}/${rel}"
  done <<< "$2"
}

##
# @description Print the docs directory of the active module
# @stdout Module docs directory
# @stderr Error message when the session cannot be read or has no active module
# @return 0 on success, 1 on error
resolve_base() {
  config_init "$SESSION_FILE" || return 1

  local base
  base=$(config_get "deckrd_base")
  if [[ -z $base ]]; then
    echo "Error: no active module in '${SESSION_FILE}'" >&2
    return 1
  fi
  printf '%s\n' "$base"
}

##
# @description Print every file of a split document; all of them are required
# @arg $1 string Module docs directory
# @arg $2 string Document type
# @stdout Headers and file contents
# @stderr Error message
# @return 0 on success, non-zero when the session or a file cannot be read
print_split_doc() {
  local list
  list=$(list_doc_files "$2") || return 1
  print_docs "$1" "$list"
}

##
# @description Print the optional single file <doc>.md; print nothing when it is absent
# @arg $1 string Module docs directory
# @arg $2 string Document type
# @stdout Header and file content
# @stderr Error message
# @return 0 on success or absence, non-zero when the file cannot be read
print_optional_doc() {
  [[ ! -f "$1/$2.md" ]] || print_docs "$1" "$2.md"
}

##
# @description Print what the argument selects
# @arg $1 string Module docs directory
# @arg $2 string --dir or a document type
# @stdout Module docs directory, or headers and file contents
# @stderr Error message
# @return 0 on success, non-zero on an unknown argument or a print failure
print_selection() {
  case "$2" in
    --dir)
      printf '%s\n' "$1"
      ;;
    requirements | specifications | implementation)
      print_split_doc "$1" "$2"
      ;;
    decision-records | universal-dictionary)
      print_optional_doc "$1" "$2"
      ;;
    *)
      echo "Error: unknown or missing argument: '$2'" >&2
      return 1
      ;;
  esac
}

# ============================================================================
# Main Execution
# ============================================================================

##
# @description Resolve the active module and print what the argument selects
# @arg $1 string --dir or a document type
# @stdout Module docs directory, or headers and file contents
# @stderr Error message
# @return 0 on success, non-zero on error
main() {
  if (($# > 1)); then
    echo "Error: too many arguments: $*" >&2
    return 1
  fi

  local base
  base=$(resolve_base) || return 1
  print_selection "$base" "${1:-}"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
