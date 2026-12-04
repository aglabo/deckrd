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
# A missing key and a JSON null both yield an empty string ("// empty"), in which
# case the schema default already held by CONFIG is left untouched.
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
# A missing interpreter and an unreadable file are reported separately: they look
# alike on stdout but call for different fixes.
#
# The interpreter is checked first. A missing one also produces no object line on
# stdout, so without this order a perfectly good session file would be blamed for
# an absent tool. Absence is read from command -v, not from jq's exit code, which
# varies by version.
#
# A file that does not hold a JSON object is rejected instead of falling back to
# defaults. The reported type is compared as text because jq's exit code for an
# empty file depends on its version (1.6 reports success, 1.8 reports failure),
# while "no object line on stdout" is uniform across versions and also covers a
# parse error.
#
# The messages carry the config_init prefix because that is the public caller.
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

# _config_set_deckrd_base - Set deckrd_base to the active module's directory under the docs directory
#
# The directory is assigned on its own line so that a rejected value is not lost
# inside an argument.
#
# @arg $1 string Active module path (non-empty)
# @stderr The docs directory value rejected by resolve_deckrd_docs_dir
# @return 0 on success, 1 when the docs directory is rejected
_config_set_deckrd_base() {
  local docs_dir
  docs_dir=$(resolve_deckrd_docs_dir) || return 1
  kv_set "config" "deckrd_base" "${docs_dir}/$1"
}

# _config_apply_session_values - Reflect the session values onto CONFIG
#
# Keys whose name matches the config schema (ai_model, lang) are copied as-is;
# active is mapped to the derived deckrd_base.
#
# "// empty" maps a JSON null (and a missing key) to an empty string, so a session
# without an active module leaves deckrd_base at its default.
#
# @arg $1 string Session file path (must hold a JSON object)
# @stderr The docs directory value rejected by resolve_deckrd_docs_dir
# @return 0 on success, 1 when a value cannot be read or copied, or the docs directory
#         is rejected
_config_apply_session_values() {
  local session_file="$1"

  _config_copy_session_value "$session_file" "ai_model" || return 1
  _config_copy_session_value "$session_file" "lang" || return 1

  local active
  active=$(jq_read -r '.active // empty' "$session_file") || return 1
  if [[ -n $active ]]; then
    _config_set_deckrd_base "$active"
  fi
}

# config_init - Initialize CONFIG with defaults and optionally load from session file
#
# Reads the session file directly with jq. It is NOT a kv-store file: a real
# session.json carries keys outside the config schema (modules, created_at,
# updated_at) and a nested modules object, neither of which kv-store can load.
#
# Four input states are distinguished:
#   - path omitted, or the file does not exist yet (first run):
#       keep the schema defaults, write nothing to stderr, return 0
#   - the file exists but neither jq nor jaq is callable:
#       report the missing interpreter by the name that was looked up, leaving the
#       session file untouched, and return 1
#   - the file exists but no JSON object can be read out of it (empty file,
#     truncated JSON, a top-level array or scalar):
#       report "cannot read ... as a JSON object" on stderr and return 1
#   - the file holds a JSON object:
#       reflect ai_model / lang / active onto CONFIG and return 0
#
# @arg $1 string Session file path (optional; a missing file is not an error)
# @stderr Error message naming the missing interpreter, the unreadable file or the
#         rejected docs directory value
# @return 0 on defaults-only or successful load, 1 when the interpreter is missing,
#         no JSON object can be read, or the docs directory is rejected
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
# @arg $1 string Key name
# @arg $2 string Value
# @note config_set updates the in-memory CONFIG store only.
#       Changes are NOT automatically written back to session.json.
config_set() {
  local key="$1"
  local value="${2:-}"
  kv_set "config" "$key" "$value"
}

# config_all - Output all CONFIG entries as key=value lines
#
# @stdout All entries in "key=value" format
config_all() {
  kv_all "config"
}
