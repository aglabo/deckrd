#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/libs/config.lib.sh - Configuration management
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.3
# USAGE: source this file after bootstrap.lib.sh, do NOT execute directly.
#   bootstrap.lib.sh provides DECKRD_LIB_DIR and resolve_deckrd_docs_dir.
#   . "$(dirname "${BASH_SOURCE[0]}")/libs/config.lib.sh"

if [[ -n ${_CONFIG_LOADED:-} ]]; then
  return 0
fi
readonly _CONFIG_LOADED=1

# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/kv-store.lib.sh"

# Load utils for jq_read (session.json is read directly, not through kv-store)
# shellcheck source=skills/deckrd/skills/deckrd/scripts/libs/utils.lib.sh
# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/utils.lib.sh"

# Config schema
readonly _CONFIG_SCHEMA="
ai_model|sonnet
lang|system
doc_type|
prompt_mode|0
verbose|0
force|0
review_phase|
output_file|
deckrd_base|
context_input|
prompt_path|
template_path|
"

kv_init "config" "$_CONFIG_SCHEMA"

# CONFIG - compatibility shim: exposes _KV_config as CONFIG
# This allows existing code that accesses CONFIG[key] directly to work.
# shellcheck disable=SC2034
declare -n CONFIG="_KV_config"

# _config_copy_session_value - Copy one session.json field into CONFIG when present
#
# A missing key or JSON null ("// empty") keeps the schema default in CONFIG.
#
# @arg $1 string Session file path (must exist and hold a JSON object)
# @arg $2 string Key name, spelled identically in session.json and in the config schema
# @return 0 when the value was copied or there was nothing to copy, 1 when the read
#         failed or the key is not in the config schema
_config_copy_session_value() {
  local session_file="$1"
  local key="$2"

  # A read failure is propagated instead of being silently treated as "no value".
  local value
  value=$(jq_read -r ".${key} // empty" "$session_file") || return 1
  if [[ -n $value ]]; then
    kv_set "config" "$key" "$value"
  fi
}

# _config_check_session_file - Verify that an existing session file can be read as a JSON object
#
# The interpreter is checked first (command -v), so a missing tool is not blamed on
# the file. The type is compared as text, because jq's exit code for an empty file
# varies by version. Messages carry the config_init prefix (the public caller).
#
# @arg $1 string Session file path (must exist)
# @stderr Error message naming either the missing interpreter or the unreadable file
# @return 0 when the file holds a JSON object, 1 when the interpreter is missing or
#         no JSON object can be read
_config_check_session_file() {
  local session_file="$1"

  local jq_cmd="${jqexe:-jq}"
  if ! command -v "$jq_cmd" > /dev/null 2>&1; then
    echo "Error: config_init: '${jq_cmd}' is not installed, so '${session_file}' cannot be read. Call validate_env before config_init, or install jq or jaq." >&2
    return 1
  fi

  if [[ "$(jq_read -r 'type' "$session_file" 2> /dev/null)" != "object" ]]; then
    echo "Error: config_init: cannot read '${session_file}' as a JSON object" >&2
    return 1
  fi
}

# is_safe_module - Tell whether a module name is <namespace>/<module>
#
# Such a name keeps a directory built from it on one module below the parent.
# Either / or \ separates the two segments.
#
# Two checks apply. The path shape is fixed, so MODULE_SYMBOL cannot widen what stays
# below the parent. Both segments must also match MODULE_SYMBOL, the module name pattern
# module.sh creates with, which bootstrap.lib.sh sets; there is no default here, so an
# unset or empty MODULE_SYMBOL rejects every name. The match is judged under a
# function-local LC_ALL=C, so no locale widens the ranges to non-ASCII letters.
#
# @arg $1 string Module name (session .active)
# @return 0 if safe; 1 if not exactly two non-empty segments, absolute, holding a `.` or `..`
#         segment, or holding a segment that does not match MODULE_SYMBOL, or MODULE_SYMBOL unset or empty
is_safe_module() {
  case "$1" in
    '' | /* | \\* | [A-Za-z]:*) return 1 ;;
  esac
  local path="/${1//\\//}/"
  [[ $path == /?*/?*/ && $path != /*/*/*/ && $path != */./* && $path != */../* ]] || return 1

  [[ -v MODULE_SYMBOL && -n $MODULE_SYMBOL ]] || return 1
  local LC_ALL=C
  local pattern="^(${MODULE_SYMBOL})[/\\](${MODULE_SYMBOL})\$"
  [[ $1 =~ $pattern ]]
}

# _config_set_deckrd_base - Set deckrd_base to the active module's directory under the docs directory
#
# Assigned on its own line so that a rejection is not lost inside an argument.
#
# @arg $1 string Active module path (accepted by is_safe_module)
# @stderr The docs directory value rejected by resolve_deckrd_docs_dir
# @return 0 on success, 1 when the docs directory is rejected
_config_set_deckrd_base() {
  local docs_dir
  docs_dir=$(resolve_deckrd_docs_dir) || return 1
  kv_set "config" "deckrd_base" "${docs_dir}/$1"
}

# _config_apply_session_values - Reflect the session values onto CONFIG
#
# ai_model and lang are copied as is; active is mapped to deckrd_base.
# A non-empty active that is_safe_module rejects is an error and leaves deckrd_base unset.
# "// empty" leaves deckrd_base at its default without an active module.
#
# @arg $1 string Session file path (must hold a JSON object)
# @stderr The rejected active value, or the docs directory value rejected by
#         resolve_deckrd_docs_dir
# @return 0 on success, 1 when a value cannot be read or copied, or active or the docs
#         directory is rejected
_config_apply_session_values() {
  local session_file="$1"

  _config_copy_session_value "$session_file" "ai_model" || return 1
  _config_copy_session_value "$session_file" "lang" || return 1

  local active
  active=$(jq_read -r '.active // empty' "$session_file") || return 1
  if [[ -z $active ]]; then
    return 0
  fi
  if ! is_safe_module "$active"; then
    echo "Error: config_init: active module in '${session_file}' is not <namespace>/<module>: ${active}" >&2
    return 1
  fi
  _config_set_deckrd_base "$active"
}

# config_init - Initialize CONFIG with defaults and optionally load from session file
#
# Reads the file with jq: session.json is not a kv-store file (extra keys, nested
# modules object).
#
# Input states:
#   - path omitted or file missing: keep defaults, no stderr, return 0
#   - neither jq nor jaq callable: report the looked-up name, return 1
#   - no JSON object (empty, truncated, array, scalar):
#     report "cannot read ... as a JSON object", return 1
#   - JSON object: reflect ai_model / lang / active onto CONFIG, return 0
#   - non-empty active that is not <namespace>/<module>: report the value, return 1
#
# @arg $1 string Session file path (optional; a missing file is not an error)
# @stderr Error message naming the missing interpreter, the unreadable file, the
#         rejected active value or the rejected docs directory value
# @return 0 on defaults-only or successful load, 1 when the interpreter is missing,
#         no JSON object can be read, or active or the docs directory is rejected
config_init() {
  local session_file="${1:-}"

  kv_init "config" "$_CONFIG_SCHEMA"

  if [[ -z $session_file || ! -f $session_file ]]; then
    return 0
  fi

  _config_check_session_file "$session_file" || return 1
  _config_apply_session_values "$session_file"
}

# config_get - Get value from CONFIG
#
# @arg $1 string Key name
# @stdout Value (empty if key not found)
config_get() {
  local key="$1"
  kv_get "config" "$key"
}

# config_set - Set value in CONFIG
#
# An omitted value (decided by argument count) stores the key's schema default.
# An explicit "" stores the empty string.
#
# @arg $1 string Key name
# @arg $2 string Value (optional)
# @note config_set updates the in-memory CONFIG store only.
#       Changes are NOT automatically written back to session.json.
config_set() {
  local key="$1"
  if (($# < 2)); then
    kv_set "config" "$key"
  else
    kv_set "config" "$key" "$2"
  fi
}

# config_all - Output all CONFIG entries as key=value lines
#
# @stdout All entries in "key=value" format
config_all() {
  kv_all "config"
}
