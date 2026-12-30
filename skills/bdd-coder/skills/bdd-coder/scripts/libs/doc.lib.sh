#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/doc.lib.sh
# @(#) : Document helpers (frontmatter, module declarations, doc types)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/doc.lib.sh"

# shellcheck disable=SC2016  # awk programs are single-quoted on purpose

if [[ -n ${_DOC_LOADED:-} ]]; then
  return 0
fi
readonly _DOC_LOADED=1

# ============================================================================
# Markdown YAML frontmatter reader
# ============================================================================

# Reader results are memoized per field and file, because a caller reads the same few
# files many times and on Windows every re-read costs a fork plus an awk exec. The
# caches live in this process only. A caller drops them by assigning an empty array.
# The cache key joins field and file with a unit separator: neither can carry it, so the
# key cannot collide the way a `:` or `/` joined one could.

# Reader caches
declare -gA _FM_SCALAR_CACHE=()
declare -gA _FM_LIST_CACHE=()

# Result of fm_load_list
declare -ga _FM_LIST=()

# _fm_is_unclosed - Test whether a file opens a frontmatter and never closes it
#
# Done with the `read` builtin: it costs no fork, and awk cannot tell whether its last
# record ended with a newline. `read` fails on such a record, so the loop never sees a
# final `---` without LF, while the opening line is tested even without one.
#
# @arg $1 string Path to a readable file
# @return 0 when line 1 is `---` and no later line is `---` + LF or CRLF, 1 otherwise
_fm_is_unclosed() {
  local line=''
  {
    IFS= read -r line || true
    [[ ${line%$'\r'} == '---' ]] || return 1
    while IFS= read -r line; do
      [[ ${line%$'\r'} == '---' ]] && return 1
    done
  } < "$1"
  return 0
}

# Field parser of fm_read_scalar, run with `-v key=<field>`
readonly _FM_SCALAR_AWK='
    { sub(/\r$/, "") }
    NR == 1 && $0 == "---" { in_fm = 1; next }
    in_fm && $0 == "---" { exit }
    in_fm && index($0, key ":") == 1 {
      value = substr($0, length(key) + 2)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
      if (length(value) >= 2 && substr(value, 1, 1) == substr(value, length(value), 1) && (substr(value, 1, 1) == "\"" || substr(value, 1, 1) == "\047")) {
        unwrapped = substr(value, 2, length(value) - 2)
        # empty quotes are kept
        if (unwrapped != "") { value = unwrapped }
      }
      print value
      exit
    }
  '

# Field parser of fm_read_list, run with `-v key=<field>`
readonly _FM_LIST_AWK='
    { sub(/\r$/, "") }
    NR == 1 && $0 == "---" { in_fm = 1; next }
    in_fm && $0 == "---" { exit }
    in_fm && index($0, key ":") == 1 && substr($0, length(key) + 2) ~ /^[[:space:]]*$/ { in_list = 1; next }
    in_list && /^[[:space:]]*-[[:space:]]+/ {
      value = $0
      sub(/^[[:space:]]*-[[:space:]]+/, "", value)
      gsub(/^[ \t]+|[ \t]+$/, "", value)
      gsub(/^[\047"]|[\047"]$/, "", value)
      print value
      next
    }
    in_list { in_list = 0 }
  '

# _fm_read_cached - Read a frontmatter field with the given parser, memoized in the given cache
#
# awk output is followed by a sentinel `x`, which survives the newline stripping of
# `$(...)`, so the cache replays exactly what awk wrote, trailing newline included. The
# sentinel is chained with `&&` so that printf does not replace the status of a failed
# awk, and a failed read returns before it can reach the cache.
#
# @arg $1 string Name of the cache array
# @arg $2 string Path to the Markdown file
# @arg $3 string Field name
# @arg $4 string awk program that prints the field; receives the name as `key`
# @stdout The awk output; empty when the file is absent, the frontmatter is unclosed, or
#   the read fails
# @stderr `Error: unclosed frontmatter in <path>`
# @return 0 on success or when the file is absent, 1 when the frontmatter is unclosed or
#   awk fails; a failed read is not cached
_fm_read_cached() {
  local -n _fm_cache="$1"
  local file="$2" field="$3" program="$4"
  local key="${field}"$'\037'"${file}"
  if [[ -n ${_fm_cache[$key]+x} ]]; then
    printf '%s' "${_fm_cache[$key]}"
    return 0
  fi
  local value=''
  if [[ -f $file ]]; then
    # `x` keeps the trailing newline
    value="$("${AWK:-awk}" -v key="$field" "$program" "$file" && printf 'x')" || return 1
    value="${value%x}"
    if _fm_is_unclosed "$file"; then
      echo "Error: unclosed frontmatter in ${file}" >&2
      return 1
    fi
  fi
  # shellcheck disable=SC2004  # the cache is associative: `$` is required
  _fm_cache[$key]="$value"
  printf '%s' "$value"
}

# fm_read_scalar - Read a scalar field from a YAML frontmatter block
#
# jq cannot read frontmatter, so the block is parsed with awk (`$AWK` when set).
# Only a matching pair of surrounding quotes is removed; an unbalanced quote stays in
# the value. Empty quotes are a declared-but-invalid value, not an undeclared field, so
# they are kept for the caller's format check to reject.
#
# @arg $1 string Path to the Markdown file
# @arg $2 string Field name
# @stdout Field value with surrounding quotes stripped; empty when undeclared, the file
#   is absent, the frontmatter is unclosed, or the read fails
# @stderr `Error: unclosed frontmatter in <path>` when the file opens with `---` and no
#   later line is exactly `---` followed by LF or CRLF, even if the field was found
# @return 0 on success or when the file is absent, 1 when the frontmatter is unclosed or
#   awk fails (not found, or unable to open or read the file); a failed read is not cached
fm_read_scalar() {
  _fm_read_cached _FM_SCALAR_CACHE "$1" "$2" "$_FM_SCALAR_AWK"
}

# fm_read_list - Read a block-style list field from a YAML frontmatter block
#
# A trailing CR is removed from every line, so LF and CRLF files read the same.
#
# @arg $1 string Path to the Markdown file
# @arg $2 string Field name
# @stdout One item per line, in declaration order; empty when undeclared, the file is
#   absent, the frontmatter is unclosed, or the read fails
# @stderr `Error: unclosed frontmatter in <path>` when the file opens with `---` and no
#   later line is exactly `---` followed by LF or CRLF, even if items were found
# @return 0 on success or when the file is absent, 1 when the frontmatter is unclosed or
#   awk fails (not found, or unable to open or read the file); a failed read is not cached
fm_read_list() {
  _fm_read_cached _FM_LIST_CACHE "$1" "$2" "$_FM_LIST_AWK"
}

# fm_load_list - Load a frontmatter list field into _FM_LIST
#
# Equivalent to reading fm_read_list through `< <(...)`, minus the subshell:
# hot loops call this once per file, and a fork there dominates the run.
# The array is emptied first, so that a failed read never leaves the previous answer
# behind. fm_read_list only fills the cache; the value is read from the cache. The
# here-string appends a newline of its own, so the recorded one is dropped first.
# The caller copies _FM_LIST into a local before calling anything that could fill it
# again.
#
# @arg $1 string Path to the Markdown file
# @arg $2 string Field name
# @set _FM_LIST Items in declaration order; replaced on every call, empty on failure
# @stderr `Error: unclosed frontmatter in <path>` from fm_read_list when the frontmatter
#   is unclosed
# @return 0 on success or when the file is absent, 1 when the frontmatter is unclosed or
#   awk fails
fm_load_list() {
  local file="$1" field="$2"
  local cache_key="${field}"$'\037'"${file}"
  _FM_LIST=()
  # fills the cache
  fm_read_list "$file" "$field" > /dev/null || return 1
  local value="${_FM_LIST_CACHE[$cache_key]}"
  [[ -n $value ]] || return 0
  mapfile -t _FM_LIST <<< "${value%$'\n'}"
  return 0
}

# ============================================================================
# Module declaration paths and references
# ============================================================================

# MODULE_FILE_SUFFIX is where a module declaration sits inside its `<ns>/<mod>`
# directory. It is the one spelling shared by module_decl_list, module_decl_ref_of and
# module_decl_file_of, which must agree on it for a reference derived from a listed file
# to resolve back to that same file. A `module.md` anywhere else, the legacy
# `<ns>/<mod>/module.md` included, is not a declaration.
#
# module_decl_ref_of and module_decl_file_of answer in global scalars rather than on
# stdout, so that no caller pays for a subshell: copy the answer into a local before
# calling anything that could fill the same variable again.

# Declaration path inside `<ns>/<mod>`
readonly MODULE_FILE_SUFFIX='workspaces/module/module.md'

# Output variables
_MODULE_REF=''
_MODULE_FILE=''

# module_decl_list - List the module declaration files under a docs root
#
# @arg $1 string Directory holding the module declarations (docs root)
# @stdout One declaration path (`<ns>/<mod>/` + MODULE_FILE_SUFFIX) per line, sorted;
#   empty when the docs root is absent
# @return 0 on success or when the docs root is absent
module_decl_list() {
  [[ -d $1 ]] || return 0
  find "$1" -type f -path "*/${MODULE_FILE_SUFFIX}" | sort
}

# module_decl_ref_of - Derive the `<ns>/<mod>` reference of a module declaration file
#
# Assigns instead of printing, for the fork cost spelled out on module_decl_file_of;
# the two are each other's inverse and stay symmetrical.
# The docs root comes off the front and MODULE_FILE_SUFFIX off the back, in that order:
# a namespace may carry slashes of its own, so only the two ends are known. No trailing
# newline is appended, for the reason given on module_decl_file_of.
# A docs root may end with a slash; it is dropped first, or the doubled slash would keep
# the root from matching.
#
# @arg $1 string Docs root
# @arg $2 string Path to module.md as produced by module_decl_list
# @set _MODULE_REF string The reference, replaced on every call
# @return 0 always
module_decl_ref_of() {
  local ref="${2#"${1%/}/"}"
  _MODULE_REF="${ref%/"${MODULE_FILE_SUFFIX}"}"
  return 0
}

# module_decl_file_of - Resolve a module reference to its declaration file path
#
# The inverse of module_decl_ref_of; the file is not required to exist. Assigns instead
# of printing because the accessors only expand parameters, and wrapping them in `$( )`
# costs a subshell per module: 0.22-0.33s each on the Windows hosts the callers run on.
# No trailing newline is appended: a path carrying one would split a report quoting it
# over two lines. The variable is assigned unconditionally, so a reference resolved
# earlier is never reported in place of this one.
#
# @arg $1 string Docs root
# @arg $2 string Module reference (<ns>/<mod>)
# @set _MODULE_FILE string The declaration path, replaced on every call
# @return 0 always
module_decl_file_of() {
  _MODULE_FILE="$1/$2/${MODULE_FILE_SUFFIX}"
  return 0
}

# ============================================================================
# Document type normalization
# ============================================================================

# Short form aliases
# shellcheck disable=SC2034
readonly -a SHORT_TYPES=(
  "req"
  "spec"
  "impl"
  "task"
  "dict"
  "explore"
  "harden"
  "fix"
)

# Canonical long forms
# shellcheck disable=SC2034
readonly -a LONG_TYPES=(
  "decision-record"
  "implementation"
  "requirements"
  "rev"
  "review-explore"
  "review-fix"
  "review-harden"
  "specifications"
  "tasks"
  "universal-dictionary"
)

# normalize_doc_type - Normalize short doc-type aliases to canonical long form
#
# Accepted review types are review-explore, review-harden and review-fix;
# the short forms explore, harden and fix map to them. Any other review-*
# value is an unknown doc-type.
#
# @arg $1 string Doc-type (short or long form)
# @stdout Canonical doc-type string
# @return 0 on success, 1 on unknown doc-type
normalize_doc_type() {
  local doc_type="${1:-}"

  if [[ -z ${doc_type} ]]; then
    echo "Error: doc-type is required" >&2
    return 1
  fi

  if [[ ! ${doc_type} =~ ^[a-z]([a-z-]*[a-z])?$ ]]; then
    echo "Error: doc-type must match [a-z][a-z-]* ${doc_type}" >&2
    return 1
  fi

  case "${doc_type}" in
    req)
      echo "requirements"
      ;;
    spec)
      echo "specifications"
      ;;
    impl)
      echo "implementation"
      ;;
    task)
      echo "tasks"
      ;;
    dict)
      echo "universal-dictionary"
      ;;
    requirements | specifications | implementation | tasks | rev | decision-record | universal-dictionary | review-explore | review-harden | review-fix)
      echo "${doc_type}"
      ;;
    explore | harden | fix)
      echo "review-${doc_type}"
      ;;
    *)
      echo "Error: unknown doc-type: ${doc_type}" >&2
      return 1
      ;;
  esac
}
