#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/config.lib.sh
# @(#) : Configuration management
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

# Private kv store of the session file and its schema
readonly _CONFIG_SESSION_STORE="_config_session"
readonly _CONFIG_SESSION_SCHEMA=$'ai_model\nlang\nactive:json'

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

# _config_report_unreadable - Report a session file that cannot be loaded
#
# After a tool failure the content was not judged, so the line does not mention a JSON object.
#
# @arg $1 string Session file path
# @stderr Error message naming the file, with the config_init prefix (the public caller)
_config_report_unreadable() {
  local detail=' as a JSON object'
  [[ -z ${_KV_FAILED_TOOL:-} ]] || detail=''
  echo "Error: config_init: cannot read '$1'${detail}" >&2
}

# _config_load_session - Load the session file into the private session store
#
# The kv_load message on stderr gives the reason; the line of _config_report_unreadable
# follows it and names the public caller.
#
# @arg $1 string Session file path (must exist)
# @arg $2 string Schema of the store
# @stderr The kv_load reason, then the config_init line, on failure
# @return 0 on success, 1 if kv_load fails
_config_load_session() {
  kv_init "$_CONFIG_SESSION_STORE" "$2"
  if ! kv_load "$_CONFIG_SESSION_STORE" "$1"; then
    _config_report_unreadable "$1"
    return 1
  fi
}

# _config_check_interpreter - Verify that the JSON interpreter kv_load needs is callable
#
# Checked before the load, so a missing tool is not blamed on the file.
#
# @arg $1 string Session file path (named in the message)
# @stderr Error message naming the missing interpreter
# @return 0 when the interpreter is callable, 1 otherwise
_config_check_interpreter() {
  local jq_cmd="${jqexe:-jq}"
  if ! command -v "$jq_cmd" > /dev/null 2>&1; then
    echo "Error: config_init: '${jq_cmd}' is not installed, so '$1' cannot be read. Call validate_env before config_init, or install jq or jaq." >&2
    return 1
  fi
}

# _config_check_tools - Verify that the text tools kv_load runs are callable
#
# Checked before the load, so a missing tool is not blamed on the file.
#
# @arg $1 string Session file path (named in the message)
# @stderr Error message naming the missing tool
# @return 0 when the tools are callable, 1 otherwise
_config_check_tools() {
  local tool
  for tool in iconv tr sed grep; do
    if ! command -v "$tool" > /dev/null 2>&1; then
      echo "Error: config_init: '${tool}' is not installed, so '$1' cannot be read. Install ${tool}." >&2
      return 1
    fi
  done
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

# _config_copy_session_values - Copy ai_model and lang of the loaded session into CONFIG
#
# A missing key, JSON null or "" loads as an empty value and keeps the schema default.
#
# @return 0 always
_config_copy_session_values() {
  local key value
  for key in ai_model lang; do
    value="$(kv_get "$_CONFIG_SESSION_STORE" "$key")"
    [[ -z $value ]] || kv_set "config" "$key" "$value"
  done
}

# _config_apply_active - Map the active module of the loaded session to deckrd_base
#
# The loaded value is compact JSON text. Missing, "", null and false mean no active module.
# A string is decoded by loading the file again with active as a plain key.
# A string that decodes to empty also means no active module: `$(...)` strips trailing
# newlines, and kv_load removes NUL and CR.
# Any other value is rejected, as is a string that is_safe_module rejects.
#
# @arg $1 string Session file path (already loaded once)
# @stderr The rejected active value, the unreadable file, or the docs directory value
#         rejected by resolve_deckrd_docs_dir
# @return 0 on success, 1 when the second load fails or active or the docs directory is rejected
_config_apply_active() {
  local session_file="$1"

  local active
  active="$(kv_get "$_CONFIG_SESSION_STORE" active)"
  case "$active" in
    '' | '""' | null | false) return 0 ;;
    '"'*)
      _config_load_session "$session_file" active || return 1
      active="$(kv_get "$_CONFIG_SESSION_STORE" active)"
      [[ -n $active ]] || return 0
      if is_safe_module "$active"; then
        _config_set_deckrd_base "$active"
        return
      fi
      ;;
  esac
  echo "Error: config_init: active module in '${session_file}' is not <namespace>/<module>: ${active}" >&2
  return 1
}

# config_init - Initialize CONFIG with defaults and optionally load from session file
#
# Reads the file with kv_load, through a private store whose schema holds only ai_model,
# lang and active. Other keys of the file are ignored. The file is never written.
# ai_model and lang are copied into CONFIG before active is checked; active is mapped
# to deckrd_base.
#
# Input states:
#   - path omitted or file missing: keep defaults, no stderr, return 0
#   - neither jq nor jaq callable: report the looked-up name, return 1
#   - iconv, tr, sed or grep not callable: report the tool name, return 1
#   - file kv_load rejects (empty, truncated, array, scalar, several values, BOM, invalid
#     UTF-8, a literal such as NaN, array or object ai_model / lang):
#     the kv_load reason line, then "cannot read ... as a JSON object", return 1
#   - jq, iconv, tr, sed or grep fails while the file is checked: the kv_load line naming the
#     tool, then "cannot read ..." without "as a JSON object", return 1
#   - JSON object: reflect ai_model / lang / active onto CONFIG, return 0
#   - active missing, "", null or false, or a string of only newlines, NUL or CR:
#     no active module, deckrd_base keeps its default
#   - any other active that is not a <namespace>/<module> string: report the value, return 1
#
# @arg $1 string Session file path (optional; a missing file is not an error)
# @stderr Error message naming the missing interpreter or tool, the unreadable file
#         (after the kv_load reason), the rejected active value or the rejected docs
#         directory value
# @return 0 on defaults-only or successful load, 1 when the interpreter or a tool is
#         missing, the file cannot be loaded, or active or the docs directory is rejected
config_init() {
  local session_file="${1:-}"

  kv_init "config" "$_CONFIG_SCHEMA"

  if [[ -z $session_file || ! -f $session_file ]]; then
    return 0
  fi

  _config_check_interpreter "$session_file" || return 1
  _config_check_tools "$session_file" || return 1
  _config_load_session "$session_file" "$_CONFIG_SESSION_SCHEMA" || return 1
  _config_copy_session_values
  _config_apply_active "$session_file"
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
