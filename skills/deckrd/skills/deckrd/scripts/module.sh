#!/usr/bin/env bash
# src: ./skills/deckrd/scripts/module.sh
# @(#) : deckrd module directory initialization script
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file module.sh
# @brief Initialize DECKRD module directory structure and session
# @description
#   Creates the standard DECKRD directory structure for a module
#   under docs/.deckrd/<namespace>/<module>/ and updates session.json.
#
#   namespace and module names:
#     - Allowed characters: lowercase letters (a-z), digits (0-9), hyphen (-), underscore (_)
#     - The first character must be a lowercase letter
#     - Case-sensitive: uppercase letters are not allowed
#
#   A module registered in session.json but without a directory under the docs
#   directory is not re-created unless --force is given.
#
# @usage
#   module.sh <namespace>/<module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
#   module.sh <module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
#   module.sh create <namespace>/<module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
#   module.sh create <module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
#   (--test-scope also accepts the inline form --test-scope=<SCOPE>)
#
# @example
#   module.sh agt-kind/is-collection
#   module.sh my-ns/my-mod --force
#   module.sh my-ns/my-mod --test-scope=MYM
#   module.sh create my-ns/my-mod
#   module.sh create my-feature
#
# @exitcode 0 Success
# @exitcode 1 Error during execution
#
# @author atsushifx
# @version 0.1.1
# @license MIT

# shellcheck disable=SC1091

# No -u: an unbound variable would abort with bash's own message
# before the script prints an error the agent can act on
set -eo pipefail

# Load bootstrap (defines SYMBOL, PROJECT_ROOT, DECKRD_LOCAL_DATA, DECKRD_LIB_DIR, etc.)
_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "${_SCRIPT_DIR}/libs/bootstrap.lib.sh"
bootstrap || exit 1
unset _SCRIPT_DIR

# validate_env runs in main, not at source time (requires jq or jaq)
. "${DECKRD_LIB_DIR}/utils.lib.sh"
. "${DECKRD_LIB_DIR}/args.lib.sh"
. "${DECKRD_LIB_DIR}/doc.lib.sh"
. "${DECKRD_LIB_DIR}/session.lib.sh"

# ============================================================================
# Script Configuration
# ============================================================================
# Variables provided by bootstrap.lib.sh:
#   PROJECT_ROOT      - repository root
#   DECKRD_DOCS_DIR   - docs/.deckrd base directory
#   DECKRD_LOCAL_DATA - .local/deckrd directory

# ============================================================================
# Functions
# ============================================================================

##
# @description Initialize script configuration variables
# @description SESSION_FILE uses ${VAR:-default} to allow external override (mock)
# @description OPTIONS / OPTIONS_SET are not declared here: args_init (libs/args.lib.sh) owns them
# @description SUBCOMMAND is reset on every call
# @description AWK is unset: doc.lib.sh runs "${AWK:-awk}" as one command name,
#   so an inherited value such as "gawk --posix" would fail every read; this script always uses awk
# @description An empty PROJECT_ROOT is rejected before any variable is set
# @stderr `Error: PROJECT_ROOT is required` when PROJECT_ROOT is empty or unset
# @return 0 on success, 1 if PROJECT_ROOT is empty or unset
init_vars() {
  if [[ -z ${PROJECT_ROOT:-} ]]; then
    echo "Error: PROJECT_ROOT is required" >&2
    return 1
  fi
  unset AWK
  SESSION_FILE="${SESSION_FILE:-${DECKRD_LOCAL_DATA}/session.json}"
  SUBDIRS=("requirements" "specifications" "implementation" "tasks" "workspaces")
  MODULE_META_SUBPATH="$MODULE_FILE_SUFFIX"
  SUBCOMMAND=""
}

##
# @description Show usage information
# @stdout Usage text (stdout, also when reporting argument errors)
show_usage() {
  cat << EOF
Usage: module.sh <namespace>/<module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
       module.sh <module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
       module.sh create <namespace>/<module> [--force] [--test-scope <SCOPE>] [--prog <lang>]
       module.sh create <module> [--force] [--test-scope <SCOPE>] [--prog <lang>]

Initialize DECKRD module directory structure and update session.
If the module directory already exists, switch the active module instead
(--test-scope and --prog cannot be combined with switching; use --force to re-initialize).
A module registered in the session but without a directory is an error without --force.

Subcommands:
  create    Create module dirs and update session (alias for default behavior)

Arguments:
  <namespace>/<module>  Module path (e.g. agt-kind/is-collection)
  <module>              Module name only; namespace auto-resolved from project name
                        Allowed: a-z, 0-9, hyphen, underscore (lowercase only, starting a-z)

Options:
  --force               Re-initialize an existing or registered module (resets its progress);
                        without it, an existing module is switched to (progress is kept)
  --test-scope <SCOPE>  Test ID scope (2-4 uppercase alphanumerics); derived from the module name if omitted
                        Also accepts the inline form --test-scope=<SCOPE>
  --prog <lang>         Programming language written to session.json (default: prog of .project.json);
                        cannot be combined with switching
  -h, --help            Show this help message

Created directories:
  docs/.deckrd/<namespace>/<module>/
    ├── requirements/
    ├── specifications/
    ├── implementation/
    ├── tasks/
    └── workspaces/
        └── module/
            └── module.md

Session file:
  .local/deckrd/session.json
EOF
}

##
# @description Validate and normalize module path
# @description Both parts must match MODULE_SYMBOL, judged under LC_ALL=C:
#   in a UTF-8 locale [a-z] can also match non-ASCII letters
# @arg $1 string Raw module path (namespace/module)
# @stdout Normalized path (lowercase)
# @return 0 on success, 1 on error (message on stderr)
validate_and_normalize() {
  local raw="$1"
  local LC_ALL=C

  if [[ $raw != */* ]]; then
    echo "Error: Path must be in format <namespace>/<module>" >&2
    echo "  Example: agt-kind/is-collection" >&2
    return 1
  fi

  local namespace="${raw%%/*}"
  local module="${raw#*/}"

  if [[ -z $namespace || -z $module ]]; then
    echo "Error: namespace and module must not be empty" >&2
    return 1
  fi

  if [[ ! $namespace =~ ^${MODULE_SYMBOL}$ ]]; then
    echo "Error: namespace '${namespace}' contains invalid characters" >&2
    echo "  Allowed: a-z, 0-9, hyphen (-), underscore (_), starting with a-z" >&2
    return 1
  fi
  if [[ ! $module =~ ^${MODULE_SYMBOL}$ ]]; then
    echo "Error: module '${module}' contains invalid characters" >&2
    echo "  Allowed: a-z, 0-9, hyphen (-), underscore (_), starting with a-z" >&2
    return 1
  fi

  echo "${namespace}/${module}"
}

# Private kv store of _get_default_ns
readonly _MODULE_PROJECT_STORE="_module_project"

##
# @description Resolve default namespace for module path fallback
# @description Priority: .project.json project field > git repository root directory name
# @description .project.json is only read, through session_load; a missing or unloadable file and a
#   missing or empty `project` fall back to git without an error from the read.
#   The schema declares only `project`, so another key's value cannot fail the load
# @stdout Namespace string (lowercase)
# @stderr Error message if neither source is available
# @return 0 on success, 1 on error
_get_default_ns() {
  session_init "$_MODULE_PROJECT_STORE" project
  if session_load "${DECKRD_LOCAL_DATA}/.project.json" "$_MODULE_PROJECT_STORE" 2> /dev/null; then
    local project_name
    project_name="$(session_get "$_MODULE_PROJECT_STORE" project)"
    if [[ -n $project_name ]]; then
      echo "$project_name"
      return 0
    fi
  fi

  local repo_root
  repo_root=$(git rev-parse --show-toplevel 2> /dev/null) || {
    echo "Error: Cannot resolve default namespace: no .project.json and not in a git repository" >&2
    return 1
  }
  local repo_name
  repo_name="${repo_root##*/}"
  repo_name="${repo_name,,}"
  if [[ -z $repo_name ]]; then
    echo "Error: Cannot extract repository name from git root directory" >&2
    return 1
  fi
  echo "$repo_name"
}

##
# @description Validate and normalize module path with namespace fallback
# @arg $1 string Raw module path (<namespace>/<module> or <module>)
# @stdout Normalized path (lowercase)
# @stderr Error message if the default namespace cannot be resolved or the path is invalid
# @return 0 on success, 1 on error (namespace resolution or validation failure)
validate_and_normalize_with_fallback() {
  local raw="$1"
  if [[ $raw == */* ]]; then
    validate_and_normalize "$raw"
  else
    local namespace
    namespace=$(_get_default_ns) || return 1
    validate_and_normalize "${namespace}/${raw}"
  fi
}

##
# @description Derive a test ID scope abbreviation from a module name
# @description Multi-word names use each word initial (max 4); single words use the first 3 characters
# @arg $1 string Module name (the <module> part of <namespace>/<module>)
# @stdout Scope abbreviation (uppercase, 2-4 characters)
# @stderr Error message if the derived scope is shorter than 2 characters
# @exitcode 0 Success
# @exitcode 1 Derived scope is shorter than 2 characters
derive_test_scope() {
  local scope="" word
  local -a words

  if [[ $1 != *[-_]* ]]; then
    scope="${1:0:3}"
  else
    IFS='-_' read -r -a words <<< "$1"
    # empty words (leading or repeated separators) contribute nothing
    for word in "${words[@]}"; do
      scope+="${word:0:1}"
    done
    scope="${scope:0:4}"
  fi

  scope="${scope^^}"
  if [[ ${#scope} -lt 2 ]]; then
    echo "Error: cannot derive a test scope from module name '$1'" >&2
    echo "  A test scope needs at least 2 characters; derived '${scope}'." >&2
    return 1
  fi

  echo "$scope"
}

##
# @description List the test scopes already declared by existing modules
# @description Reads test_scope from the frontmatter of ${DECKRD_DOCS_DIR}/*/*/${MODULE_META_SUBPATH}
# @stdout One line per declared scope: <test_scope><TAB><path relative to DECKRD_DOCS_DIR>
# @stderr Error message when a module.md cannot be read
# @exitcode 0 Success (no module.md means no output)
# @exitcode 1 A module.md cannot be read
collect_declared_scopes() {
  local module_file scope

  for module_file in "${DECKRD_DOCS_DIR}"/*/*/"${MODULE_META_SUBPATH}"; do
    # nullglob is not set: an unmatched glob stays as a literal path
    [[ -f $module_file ]] || continue
    # A failed read must not pass as "no test_scope declared": that would let a
    # duplicate scope through
    scope=$(fm_read_scalar "$module_file" test_scope) || {
      echo "Error: cannot read module declaration: ${module_file}" >&2
      return 1
    }
    [[ -n $scope ]] || continue
    printf '%s\t%s\n' "$scope" "${module_file#"${DECKRD_DOCS_DIR}"/}"
  done

  return 0
}

##
# @description Read the test scope a module already declares in its own module.md
# @arg $1 string Normalized module path (namespace/module)
# @stdout The declared test scope, or nothing when module.md or its test_scope is absent
# @stderr Error message when module.md exists but cannot be read
# @exitcode 0 Success (an absent declaration is not an error)
# @exitcode 1 module.md cannot be read
read_declared_scope() {
  module_decl_file_of "$DECKRD_DOCS_DIR" "$1"
  local module_file="$_MODULE_FILE"

  [[ -f $module_file ]] || return 0
  fm_read_scalar "$module_file" test_scope || {
    echo "Error: cannot read module declaration: ${module_file}" >&2
    return 1
  }
}

##
# @description Check that a test scope is 2-4 uppercase letters or digits
# @arg $1 string Test scope to check
# @arg $2 string Path of the module.md the scope was read from (optional, omitted for an explicit scope)
# @stderr Error message if the scope is malformed, naming $2 when given
# @exitcode 0 Well-formed
# @exitcode 1 Malformed
_check_scope_format() {
  [[ $1 =~ ^[A-Z0-9]{2,4}$ ]] && return 0
  echo "Error: invalid test scope '$1'${2:+ declared in $2}" >&2
  echo "  A test scope must be 2-4 uppercase letters or digits (e.g. NOR)." >&2
  return 1
}

##
# @description Validate an explicitly given test scope for a module
# @description Rejects a malformed scope, a malformed declaration, and a scope differing from the one the module already declares
# @arg $1 string Normalized module path (namespace/module)
# @arg $2 string Explicit test scope (non-empty)
# @stderr Error message if the explicit or declared scope is malformed, the two differ,
#         or the module's own module.md cannot be read
# @exitcode 0 The explicit scope is acceptable (conflicts with other modules are not checked here)
# @exitcode 1 Malformed explicit or declared scope, different declared scope, or an unreadable module.md
_validate_explicit_scope() {
  local path="$1"
  local explicit="$2"
  local own_scope

  _check_scope_format "$explicit" || return 1
  # Rewriting a declared scope would invalidate every test ID already using it
  own_scope=$(_read_valid_declared_scope "$path") || return 1
  if [[ -n $own_scope && $own_scope != "$explicit" ]]; then
    echo "Error: module '${path}' already declares test scope '${own_scope}'" >&2
    echo "  given explicit scope: '${explicit}'" >&2
    echo "  Edit module.md directly to change it; every existing test ID becomes invalid." >&2
    return 1
  fi
}

##
# @description Read the test scope a module declares in its own module.md, rejecting a malformed one
# @arg $1 string Normalized module path (namespace/module)
# @stdout The declared test scope, or nothing when module.md or its test_scope is absent
# @stderr Error message if the declared scope is malformed or module.md cannot be read
# @exitcode 0 Well-formed declaration, or none
# @exitcode 1 Malformed declaration, or an unreadable module.md
_read_valid_declared_scope() {
  local declared_scope
  declared_scope=$(read_declared_scope "$1") || return 1
  [[ -n $declared_scope ]] || return 0

  module_decl_file_of "$DECKRD_DOCS_DIR" "$1"
  _check_scope_format "$declared_scope" "$_MODULE_FILE" || return 1
  echo "$declared_scope"
}

##
# @description Resolve the test scope a module should declare
# @description An explicit or already declared scope is validated as is; when the module declares none,
#   one is derived from the module name
# @description The module's own module.md is excluded from conflict detection (--force re-initialization)
# @arg $1 string Normalized module path (namespace/module)
# @arg $2 string Explicit test scope (optional, may be empty)
# @stdout The resolved scope (uppercase alphanumeric, 2-4 characters)
# @stderr Error message if the explicit or declared scope is malformed, the scope is already taken,
#         no scope can be derived, or a module.md cannot be read
# @exitcode 0 Success
# @exitcode 1 Malformed explicit or declared scope, failure to derive a scope, conflict with an existing module,
#           or an unreadable module.md
resolve_test_scope() {
  local path="$1"
  local explicit="${2:-}"
  local candidate declared scope owner

  if [[ -n $explicit ]]; then
    _validate_explicit_scope "$path" "$explicit" || return 1
    candidate="$explicit"
  else
    # The module's own module.md is the source of truth when no scope is given explicitly
    candidate=$(_read_valid_declared_scope "$path") || return 1
    [[ -n $candidate ]] || candidate=$(derive_test_scope "${path#*/}") || return 1
  fi

  declared=$(collect_declared_scopes) || return 1
  while IFS=$'\t' read -r scope owner; do
    # The module's own declaration is not a conflict (--force re-initialization)
    [[ $owner != "${path}/${MODULE_META_SUBPATH}" ]] || continue
    [[ $scope == "$candidate" ]] || continue
    echo "Error: test scope '${candidate}' conflicts with an existing module" >&2
    echo "  already declared in: ${owner}" >&2
    echo "  Use --test-scope <another scope> to choose a different one." >&2
    return 1
  done <<< "$declared"

  echo "$candidate"
}

##
# @description Refuse to create a module that session.json already registers
# @description Called when no switch happens, so that creating cannot reset the entry's progress
# @description The entry is looked up with kv_has under `modules`. An empty (0-byte) file registers nothing
#   and is not passed to kv_has, which would reject it
# @arg $1 string Normalized module path (namespace/module)
# @arg $2 string "true" skips the check (--force re-initialization)
# @stderr Error message when the module is registered or session.json cannot be read
# @return 0 if the module may be created (force, no or empty session.json, or no entry), 1 otherwise
require_unregistered() {
  local path="$1"
  local force="$2"

  [[ $force != true && -f $SESSION_FILE && -s $SESSION_FILE ]] || return 0
  local status=0
  kv_has "$SESSION_FILE" "$path" modules || status=$?
  case $status in
    0)
      printf 'Error: module %s is registered in %s but has no directory: %s\n' \
        "$path" "$SESSION_FILE" "${DECKRD_DOCS_DIR}/${path}" >&2
      printf '  Check DECKRD_DOCS, or use --force to re-initialize (resets its progress).\n' >&2
      ;;
    1) return 0 ;;
    *) echo "Error: cannot read session: ${SESSION_FILE}" >&2 ;;
  esac
  return 1
}

##
# @description Create module directory structure
# @arg $1 string Normalized module path (namespace/module)
# @arg $2 string "true" to re-initialize an existing module directory (default: "false")
# @stdout Progress messages and the module path
# @stderr Error message when the directory exists and force is "false",
#         or when a subdirectory cannot be created
# @return 0 on success, 1 if the module directory already exists and force is "false",
#         or if a subdirectory cannot be created
create_module_dirs() {
  local path="$1"
  local force="${2:-false}"
  local namespace="${path%%/*}"
  local module="${path#*/}"
  local base="${DECKRD_DOCS_DIR}/${namespace}/${module}"
  local subdir

  if [[ -d $base && $force == false ]]; then
    echo "Error: Module directory already exists: ${base}" >&2
    echo "  Use --force to re-initialize." >&2
    return 1
  fi

  echo "Initializing module: ${namespace}/${module}"
  for subdir in "${SUBDIRS[@]}"; do
    mkdir -p "${base}/${subdir}" || {
      echo "Error: failed to create directory: ${base}/${subdir}" >&2
      return 1
    }
    echo "  created: ${subdir}/"
  done
  echo ""
  echo "Module path: ${base}"
}

##
# @description Check that a module.md starts with a frontmatter opening --- (LF or CRLF)
# @arg $1 string Path of module.md
# @stderr `Error: no frontmatter in <path>` when the first line is not ---
# @exitcode 0 The first line is ---
# @exitcode 1 The first line is not ---, or the file is empty
_require_frontmatter() {
  local first=""
  IFS= read -r first < "$1" || true
  [[ ${first%$'\r'} == --- ]] && return 0
  echo "Error: no frontmatter in $1" >&2
  return 1
}

##
# @description Write an explicit test scope into an existing module.md
# @description An empty test_scope line is filled; with no test_scope line, one is added after the opening ---
# @description Only the frontmatter is searched and changed; test_scope lines in the body are left as they are
# @description A module.md whose first line is not --- (including an empty file), or with no closing ---, is rejected
# @description The closing --- is a later line that is exactly --- followed by LF or CRLF:
#   `--- ` and a final --- without a newline do not close the frontmatter
# @description The written line takes the line ending (LF or CRLF) of the opening ---
# @description Written through a temporary file, so a failure leaves module.md unchanged
# @arg $1 string Path of module.md
# @arg $2 string Test scope to write
# @stderr `Error: no frontmatter in <path>` when the first line is not ---
# @stderr `Error: unclosed frontmatter in <path>` when no closing --- follows
# @exitcode 0 Success
# @exitcode 1 module.md has no closed frontmatter or could not be rewritten
set_meta_scope() {
  local file="$1"
  local scope="$2"
  local tmp="${file}.tmp.$$"
  local program='NR == 1 { print; print "test_scope: " ENVIRON["SCOPE"] ENVIRON["EOL"]; next } { print }'

  _require_frontmatter "$file" || return 1
  local first="" eol=""
  IFS= read -r first < "$file" || true
  [[ $first == *$'\r' ]] && eol=$'\r'
  if _fm_is_unclosed "$file"; then
    echo "Error: unclosed frontmatter in ${file}" >&2
    return 1
  fi

  if awk 'NR == 1 { next } /^---\r?$/ { exit } /^test_scope:/ { found = 1; exit } END { exit !found }' "$file"; then
    program='NR > 1 && /^---\r?$/ { body = 1 }
      !body && /^test_scope:[[:space:]]*$/ { print "test_scope: " ENVIRON["SCOPE"] ENVIRON["EOL"]; next }
      { print }'
  fi

  if SCOPE="$scope" EOL="$eol" awk "$program" "$file" > "$tmp"; then
    mv "$tmp" "$file"
  else
    rm -f "$tmp"
    return 1
  fi
}

##
# @description Check that an explicit test scope can be written into the module's existing module.md
# @description Passes when no scope is given or the module has no module.md yet
# @arg $1 string Normalized module path (namespace/module)
# @arg $2 string Explicit --test-scope value (may be empty)
# @stderr `Error: no frontmatter in <path>` when the first line of module.md is not ---
# @exitcode 0 Nothing to write, or module.md starts with ---
# @exitcode 1 A scope is given and the existing module.md has no frontmatter
check_meta_writable() {
  [[ -n $2 ]] || return 0
  module_decl_file_of "$DECKRD_DOCS_DIR" "$1"
  [[ -f $_MODULE_FILE ]] || return 0
  _require_frontmatter "$_MODULE_FILE"
}

##
# @description Create the module metadata file (<module>/workspaces/module/module.md)
# @description An existing module.md is kept so that --force re-initialization keeps its content and declared test_scope
# @description Only an explicitly given scope is written into it: set on a missing or empty test_scope line, never duplicated
# @description A derived scope is not written into an existing module.md
# @arg $1 string Normalized module path (namespace/module)
# @arg $2 string Resolved test scope (used when module.md is created)
# @arg $3 string Explicit --test-scope value (optional, may be empty)
# @stdout Path of the module metadata file
# @exitcode 0 Success
create_module_meta() {
  local path="$1"
  local scope="$2"
  local explicit="${3:-}"
  local module="${path#*/}"
  module_decl_file_of "$DECKRD_DOCS_DIR" "$path"
  local meta_file="$_MODULE_FILE"

  if [[ -f $meta_file ]]; then
    if [[ -n $explicit ]]; then
      set_meta_scope "$meta_file" "$explicit" || return 1
    fi
    echo "Module meta: ${meta_file} (kept existing test_scope)"
    return 0
  fi

  mkdir -p "${meta_file%/*}"
  cat > "$meta_file" << EOF
---
title: ${module}
test_scope: ${scope}
owns:
  - # TODO: list the source/test roots this module owns (globs and multiple entries allowed)
---

## ${module}

(Describe the module here.)

## Test target abbreviations

| Abbreviation | Target |
| ------------ | ------ |
|              |        |
EOF

  echo "Module meta: ${meta_file}"
}

##
# @description Resolve the `prog` to write to session.json
# @description An explicit --prog (bash is stored as shell) wins; otherwise the `prog` of .project.json.
#   Prints nothing when neither exists, so that session.json keeps what it has.
# @description .project.json is only read, through session_stored_prog: a missing or unloadable file
#   and a missing, empty or non-string `prog` count as none, without an error from the read
# @var OPTIONS prog (the explicit --prog, or empty)
# @stdout The language, or nothing
# @stderr Error message when --prog is not a supported language
# @return 0 on success, 1 if --prog is unsupported
resolve_prog() {
  local prog="${OPTIONS[prog]:-}"
  if [[ -n $prog ]]; then
    prog="$(normalize_language "$prog")"
    require_language "$prog" || return 1
    echo "$prog"
    return 0
  fi
  session_stored_prog "${DECKRD_LOCAL_DATA}/.project.json"
}

# Private kv store of update_session
readonly _MODULE_UPDATE_STORE="_module_update"

##
# @description Print the `modules` object of session.json with a fresh entry for one module
# @description A missing file and a missing or null `modules` count as {}; any other non-object value fails
# @arg $1 string Normalized module path
# @arg $2 string Resolved test scope
# @stdout Compact JSON object
# @stderr Messages of the library and jq on failure
# @return 0 on success, 1 if session.json cannot be loaded or `modules` is not an object
_modules_with_entry() {
  local modules

  session_init "$_MODULE_UPDATE_STORE" modules:json
  session_load "$SESSION_FILE" "$_MODULE_UPDATE_STORE" || return 1
  modules="$(session_get "$_MODULE_UPDATE_STORE" modules)"
  # shellcheck disable=SC2016
  jq_read -c --arg path "$1" --arg scope "$2" \
    '.[$path] = {current_step: "module", completed: ["module"], documents: {}, test_scope: $scope}' \
    <<< "${modules:-null}"
}

##
# @description Write the active module and its entry to session.json in one session_save
# @description The whole `modules` object is loaded and saved again, because kv_save merges top-level keys only.
#   The save schema declares only the keys written, so every other key of the file is kept.
#   `created_at` is declared, with its value as the default, only for a new file.
#   A legacy programming-language `lang` (see session_lang_migration_needed) is deleted when a prog is given
# @arg $1 string Normalized module path
# @arg $2 string Resolved test scope
# @arg $3 string Programming language to set as `prog` (empty keeps the existing value)
# @arg $4 string Timestamp of `updated_at`, and of `created_at` when the file is new
# @stderr Messages of the library and jq on failure
# @return 0 on success, 1 if session.json cannot be read or written
_save_module_session() {
  local path="$1"
  local scope="$2"
  local prog="$3"
  local timestamp="$4"
  local store="$_MODULE_UPDATE_STORE"
  local modules
  modules="$(_modules_with_entry "$path" "$scope")" || return 1

  local schema=$'active\nupdated_at\nmodules:json'
  [[ -f $SESSION_FILE ]] || schema+=$'\ncreated_at|'"$timestamp"
  local drop_lang=false
  if [[ -n $prog ]]; then
    schema+=$'\nprog'
    if session_lang_migration_needed "$SESSION_FILE" 2> /dev/null; then
      drop_lang=true
      schema+=$'\nlang:json'
    fi
  fi

  session_init "$store" "$schema"
  session_set "$store" active "$path"
  session_set "$store" updated_at "$timestamp"
  session_set "$store" modules "$modules"
  [[ -z $prog ]] || session_set "$store" prog "$prog"
  [[ $drop_lang == false ]] || kv_unset "$store" lang

  session_save "$SESSION_FILE" "$store"
}

##
# @description Update session.json with active module
# @description Records the module test scope alongside the workflow state
# @description Writes once through the session library (see _save_module_session),
#   so a failed write leaves no partial change or temp file
# @description When a prog is set, a legacy programming-language `lang` is dropped in the same write
#   (only when `prog` is absent, i.e. missing, null, "" or not a string).
#   A document language such as `ja` is kept. Without a prog, `lang` is not touched
# @arg $1 string Normalized module path
# @arg $2 string Resolved test scope
# @arg $3 string Programming language to set as `prog` (optional; empty keeps the existing value)
# @stdout "Session updated" summary (only when the write succeeds)
# @stderr Error message when session.json cannot be written ("Session updated" is not printed)
# @return 0 on success, 1 if the session.json write fails
update_session() {
  local path="$1"
  local scope="$2"
  local prog="${3:-}"
  local timestamp
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  _save_module_session "$path" "$scope" "$prog" "$timestamp" || {
    echo "Error: update_session: failed to write: ${SESSION_FILE}" >&2
    return 1
  }

  echo ""
  echo "Session updated: ${SESSION_FILE}"
  echo "  active module: ${path}"
}

# Private kv store of switch_session
readonly _MODULE_SWITCH_STORE="_module_switch"

##
# @description Switch the active module of an existing session.json
# @description Sets only .active and .updated_at through session_save; every other key and module entry is kept
# @arg $1 string Normalized module path
# @stdout "Switched active module" message (only when the write succeeds)
# @stderr Error message when the session or the module entry is missing, or the write fails
# @return 0 on success, 1 otherwise
switch_session() {
  local path="$1"
  local timestamp
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  if [[ ! -f $SESSION_FILE ]]; then
    echo "Error: switch_session: session not found: ${SESSION_FILE} (use --force to create the module)" >&2
    return 1
  fi

  if ! kv_has "$SESSION_FILE" "$path" modules; then
    echo "Error: switch_session: no module entry for ${path} in ${SESSION_FILE} (use --force to create the module)" >&2
    return 1
  fi

  local store="$_MODULE_SWITCH_STORE"
  session_init "$store" $'active\nupdated_at'
  session_set "$store" active "$path"
  session_set "$store" updated_at "$timestamp"
  session_save "$SESSION_FILE" "$store" || {
    echo "Error: switch_session: failed to write: ${SESSION_FILE}" >&2
    return 1
  }

  echo "Switched active module: ${path}"
}

##
# @description Main entry point: parse arguments, then create the module or switch to an existing one
# @description An existing module directory without --force switches the active module (progress is kept)
# @description A missing directory, or --force, runs the create flow (re-initialization)
# @description A missing directory without --force is an error when session.json already registers the module
# @description The test scope is resolved before anything is created, so a rejected scope leaves no directory,
#   module.md or session.json change (also under --force)
# @description --test-scope on an existing module.md without frontmatter is also rejected before anything is created
# @description Every exit of the script happens here (a failed init_vars returns instead); the other functions only return
# @arg $@ Command-line arguments
# @stdout Usage (on --help or argument errors), progress messages, and the session or switch summary
# @stderr Error message on failure
# @exitcode 0 Success, or usage shown by --help
# @exitcode 1 Empty PROJECT_ROOT, missing jq/jaq, invalid arguments, a module creation/scope resolution failure, a session.json write failure,
#           switch mode with --test-scope, no session.json, or no module entry,
#           or, without --force, a registered module with no directory or an unreadable session.json
main() {
  local normalized scope prog

  validate_env || exit 1
  init_vars || return 1

  # Only the first argument can be the "create" subcommand; it is shifted off
  # before parsing, so a later "create" is an unexpected positional argument
  # shellcheck disable=SC2034 # SUBCOMMAND is informational; "create" is an alias for the default action
  if [[ ${1:-} == "create" ]]; then
    SUBCOMMAND="create"
    shift
  else
    SUBCOMMAND=""
  fi

  # Options are declared on every call: args_init resets OPTIONS / OPTIONS_SET
  args_init
  args_positional module_path
  args_flag force --force
  args_value test_scope "" --test-scope
  args_value prog "" --prog

  parse_args "$@" || {
    echo "Error: ${ARGS_ERROR}" >&2
    show_usage
    exit 1
  }

  if [[ ${OPTIONS[SHOW_HELP]} == true ]]; then
    show_usage
    exit 0
  fi

  if [[ -z ${OPTIONS[module_path]} ]]; then
    echo "Error: <namespace>/<module> is required" >&2
    show_usage
    exit 1
  fi

  normalized=$(validate_and_normalize_with_fallback "${OPTIONS[module_path]}") || exit 1
  prog=$(resolve_prog) || exit 1

  # An existing module directory without --force means "switch to it", not "create it"
  if [[ -d "${DECKRD_DOCS_DIR}/${normalized}" && ${OPTIONS[force]} != true ]]; then
    if [[ -n ${OPTIONS[test_scope]} ]]; then
      echo "Error: --test-scope cannot be changed by switching to an existing module: ${normalized}" >&2
      echo "  Edit module.md directly, or use --force to re-initialize." >&2
      exit 1
    fi
    if [[ -n ${OPTIONS[prog]} ]]; then
      echo "Error: --prog cannot be changed by switching to an existing module: ${normalized}" >&2
      echo "  Use /deckrd project --prog, or --force to re-initialize." >&2
      exit 1
    fi
    switch_session "$normalized" || exit 1
    return 0
  fi

  require_unregistered "$normalized" "${OPTIONS[force]}" || exit 1

  # Resolve before creating anything: a rejected scope must leave no trace
  scope=$(resolve_test_scope "$normalized" "${OPTIONS[test_scope]}") || exit 1

  check_meta_writable "$normalized" "${OPTIONS[test_scope]}" || exit 1

  create_module_dirs "$normalized" "${OPTIONS[force]}" || exit 1
  create_module_meta "$normalized" "$scope" "${OPTIONS[test_scope]}"
  update_session "$normalized" "$scope" "$prog" || exit 1
}

# ============================================================================
# Main Execution
# ============================================================================

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
