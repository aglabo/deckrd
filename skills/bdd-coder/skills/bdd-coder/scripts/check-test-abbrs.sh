#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-test-abbrs.sh
# @(#) : test target abbreviation checker
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

set -euo pipefail

# The directory of this script, which holds the libraries. It is made absolute, as
# main changes the current directory before the last library is sourced
_SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[[ $_SCRIPT_DIR != "${BASH_SOURCE[0]}" ]] || _SCRIPT_DIR='.'
_SCRIPT_DIR="$(CDPATH='' cd -- "$_SCRIPT_DIR" && pwd)"

# shellcheck source=libs/doc.lib.sh disable=SC1091
. "${_SCRIPT_DIR}/libs/doc.lib.sh"
# shellcheck source=check-ids/libs/scan-root.lib.sh disable=SC1091
. "${_SCRIPT_DIR}/check-ids/libs/scan-root.lib.sh"
# shellcheck source=check-ids/libs/wsl-rerun.lib.sh disable=SC1091
. "${_SCRIPT_DIR}/check-ids/libs/wsl-rerun.lib.sh"
# shellcheck source=check-ids/libs/progress.lib.sh disable=SC1091
. "${_SCRIPT_DIR}/check-ids/libs/progress.lib.sh"

# The UTF-8 byte order mark, written by printf so that the locale does not matter
_BOM="$(printf '\357\273\277')"
# A heading line of any level
_HEADING_LINE='^#+[[:blank:]]'
# Indentation, then an optional list marker (-, *, +, or digits plus . or ) ) and its blanks.
# Holds two capture groups
_LINE_HEAD='^[[:blank:]]*(([-*+]|[0-9]+[.)])[[:blank:]]+)?'
# A line that starts with a fence mark, a run of three or more backquotes or tildes,
# captured whole as the third group
# shellcheck disable=SC2016
_FENCE_LINE="${_LINE_HEAD}"'(`{3,}|~{3,})'
# A line that closes a block: indentation, then a fence run, with no list marker
# shellcheck disable=SC2016
_CLOSE_LINE='^[[:blank:]]*(`{3,}|~{3,})'
# A line of inline code, which opens no block: another backquote follows the
# leading run of three or more
# shellcheck disable=SC2016
_INLINE_CODE_LINE="${_LINE_HEAD}"'```+[^`]+`'
# The heading of the abbreviation table: English, or the legacy Japanese one
_ABBR_HEADING='^## (Test target abbreviations|テスト対象の略語)$'
# A table row whose first column is an abbreviation in backquotes. Blanks before the
# row and inside the backquotes are not part of the abbreviation; a name of blanks only
# is not one
# shellcheck disable=SC2016
_ABBR_ROW='^[[:blank:]]*\|[[:blank:]]*`[[:blank:]]*([^`]*[^`[:blank:]])[[:blank:]]*`'

#
# @description Print the command usage
# @stdout Usage text
# @exitcode 0 always
#
usage() {
  echo 'Usage: check-test-abbrs.sh [-h|--help]'
}

#
# @description Follow fenced code blocks line by line. A block opens with a run of
#   three or more backquotes or tildes (indented or not, and after a list marker such as
#   `-`, `*`, `+`, `1.` or `1)` when it is a list item). It closes with a run of the
#   same character that is at least as long as the opener's, with no list marker. Text
#   after the closing run is ignored on purpose (CommonMark allows only blanks): a known
#   leniency. A shorter run, the other character, or a line with a list marker is
#   content. Outside a block, a backquote run followed by another backquote is inline
#   code and opens no block; inside one it is content or a closer by the same rules
# @arg $1 string The next line
# @set fence The run that opened the block (its character and length), empty outside a
#   block (caller's)
# @exitcode 0 The line is a fence or inside a block
# @exitcode 1 The line is outside a block
#
in_fence() {
  if [[ -n $fence ]]; then
    if [[ $1 =~ $_CLOSE_LINE ]]; then
      local close="${BASH_REMATCH[1]}"
      if [[ ${close:0:1} == "${fence:0:1}" ]] && ((${#close} >= ${#fence})); then
        fence=''
      fi
    fi
    return 0
  fi
  [[ ! $1 =~ $_INLINE_CODE_LINE ]] || return 1
  [[ $1 =~ $_FENCE_LINE ]] || return 1
  fence="${BASH_REMATCH[3]}"
}

#
# @description Record the abbreviations in the table of a declaration, from its
#   heading (_ABBR_HEADING, legacy one included) to the next heading (`#`s plus space
#   or tab; trailing blanks ignored). Fenced code blocks are skipped (see in_fence);
#   an unclosed one is an error. Lines may end in CRLF
# @arg $1 string The declaration
# @arg $@ string The lines of the declaration, from the second argument on, without
#   a leading byte order mark (see read_decls)
# @set holders    The declarations of each abbreviation, each of them once (caller's)
# @set duplicated The abbreviations that appear twice (caller's)
# @set failed     1 when the declaration ends inside a fenced code block (caller's)
# @stderr That the declaration ends inside a fenced code block, and the progress
#   lines "[progress] abbrs:lines n/m" (n lines done, m lines of the declaration)
# @exitcode 0 always
#
record_table() {
  local line abbr heading='' fence='' done_lines=0
  for line in "${@:2}"; do
    progress_tick abbrs:lines "$done_lines" "$(($# - 1))"
    done_lines=$((done_lines + 1))
    line="${line%$'\r'}"
    ! in_fence "$line" || continue
    [[ ! $line =~ $_HEADING_LINE ]] || heading="${line%"${line##*[![:blank:]]}"}"
    [[ $heading =~ $_ABBR_HEADING && $line =~ $_ABBR_ROW ]] || continue
    abbr="${BASH_REMATCH[1]}"
    if [[ -z ${holders[$abbr]:-} ]]; then
      holders[$abbr]="$1"
      continue
    fi
    duplicated[$abbr]=1
    # The declarations are read one by one, so one already named is the last one
    [[ ", ${holders[$abbr]}" == *", $1" ]] || holders[$abbr]+=", $1"
  done
  [[ -z $fence ]] || {
    echo "Error: $1: unclosed code fence" >&2
    failed=1
  }
}

#
# @description Print the docs directory named by DECKRD_DOCS or DECKRD_DOCS_DIR, by
#   resolve_deckrd_docs_dir (bootstrap.lib.sh, which defines the order and the
#   default). A relative value stays relative to the current directory, which is the
#   scan root. The body is a subshell, so the variables that the library sets and
#   locks do not reach the caller
# @stdout The docs directory
# @stderr The value that the library rejects
# @exitcode 0 The directory is printed
# @exitcode 1 The value is rejected
#
deckrd_docs_dir() (
  # The library resolves or rejects the variables when sourced, so it is sourced
  # with them empty
  docs="${DECKRD_DOCS-}" docs_dir="${DECKRD_DOCS_DIR-}"
  DECKRD_DOCS='' DECKRD_DOCS_DIR=''
  # The root for relative values. It also keeps the library from calling git
  # shellcheck disable=SC2034
  PROJECT_ROOT=.
  # shellcheck source=libs/bootstrap.lib.sh disable=SC1091
  . "${_SCRIPT_DIR}/libs/bootstrap.lib.sh" --no-finalize
  DECKRD_DOCS="$docs" DECKRD_DOCS_DIR="$docs_dir"
  # The library made PROJECT_ROOT absolute; the printed paths stay relative
  # shellcheck disable=SC2034
  PROJECT_ROOT=.
  docs="$(resolve_deckrd_docs_dir)" || exit 1
  printf '%s\n' "${docs#./}"
)

#
# @description Record the abbreviation tables of the listed declarations. A
#   declaration that cannot be read does not stop the others. A UTF-8 byte order mark
#   (_BOM) at the start of the first line is removed before record_table sees the
#   lines: it can only be there, so a mark on a later line stays content, and a
#   declaration without lines is left alone
# @arg $1 string The declarations, one per line
# @set decls      The number of declarations (caller's)
# @set holders    See record_table (caller's)
# @set duplicated See record_table (caller's)
# @set failed     1 when a declaration cannot be read, or see record_table (caller's)
# @stderr The unreadable declarations, the errors of record_table, and the progress
#   lines "[progress] abbrs:decls n/m" (n declarations done, m listed)
# @exitcode 0 always
#
read_decls() {
  local file total=0 newlines
  local -a lines
  if [[ -n $1 ]]; then
    newlines="${1//[!$'\n']/}"
    total=$((${#newlines} + 1))
  fi
  while IFS= read -r file; do
    # An empty listing is one empty line in a here-string
    [[ -n $file ]] || continue
    progress_tick abbrs:decls "$decls" "$total"
    decls=$((decls + 1))
    if ! mapfile -t lines < "$file"; then
      echo "Error: ${file}: cannot read" >&2
      failed=1
      continue
    fi
    ((${#lines[@]} == 0)) || lines[0]="${lines[0]#"$_BOM"}"
    record_table "$file" ${lines[@]+"${lines[@]}"}
  done <<< "$1"
}

#
# @description Report the result of the records that read_decls made.
#   Arrays that may be empty are not expanded bare, which bash 4.3 rejects under set -u
# @stdout The counts of abbreviations and declarations, when there is no error
# @stderr One line per duplicate abbreviation, which names each of its declarations
#   once. Otherwise that no abbreviation is found
# @exitcode 0 No error
# @exitcode 1 An abbreviation appears twice, a declaration failed, or no abbreviation
#   is found
#
report_abbrs() {
  local abbr
  if ((${#duplicated[@]} > 0)); then
    for abbr in "${!duplicated[@]}"; do
      echo "Error: duplicate abbreviation ${abbr}: ${holders[$abbr]}" >&2
    done
    return 1
  fi
  [[ -z $failed ]] || return 1
  if [[ ${#holders[@]} -eq 0 ]]; then
    echo 'Error: no abbreviation found' >&2
    return 1
  fi
  echo "OK: ${#holders[@]} abbreviations, ${decls} declarations"
}

#
# @description Check that each abbreviation appears only once in the module
#   declaration tables under MODULE_DOCS_SUBDIR, else deckrd_docs_dir
#   (DECKRD_DOCS, DECKRD_DOCS_DIR, docs/.deckrd), relative to the cwd. Empty counts
#   as unset. A bad declaration does not stop the check of the others
# @stdout The counts of abbreviations and declarations, when there is no error
# @stderr The rejected docs directory value, that the declarations cannot be listed,
#   or the errors of read_decls and report_abbrs
# @exitcode 0 No error
# @exitcode 1 The docs directory value is rejected, the listing or a read failed, a
#   declaration ends inside a fenced code block, an abbreviation appears twice, or no
#   abbreviation is found
#
check_abbrs() {
  local docs="${MODULE_DOCS_SUBDIR:-}"
  local list failed='' decls=0
  local -A holders=() duplicated=()
  [[ -n $docs ]] || docs="$(deckrd_docs_dir)" || return 1
  if ! list="$(module_decl_list "$docs")"; then
    echo "Error: cannot list the module declarations under ${docs}" >&2
    return 1
  fi
  read_decls "$list"
  report_abbrs
}

#
# @description Main entry point
# @arg $@ string The command line arguments
# @stdout The usage when -h or --help is given, otherwise the output of check_abbrs
# @stderr The rejected argument, or the errors of the check
# @exitcode 0 The check passed, or help was requested
# @exitcode 1 An argument is rejected, or the check has an error
#
main() {
  if [[ ${1-} == -h || ${1-} == --help ]]; then
    usage
    return 0
  fi
  if (($# > 0)); then
    echo "Error: Unexpected argument: $1" >&2
    return 1
  fi
  local root
  root="$(scan_root)" || return 1
  cd "$root"
  check_abbrs
}

# The commands that this script needs in WSL
# shellcheck disable=SC2034 # read by wsl_rerun
WSL_REQUIRED_COMMANDS=(bash git find sort awk)

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  # shellcheck disable=SC2154 # WSL_RERUN_STATUS is set by wsl_rerun
  if wsl_rerun "${BASH_SOURCE[0]}" "$@"; then exit "$WSL_RERUN_STATUS"; fi
  main "$@"
fi
