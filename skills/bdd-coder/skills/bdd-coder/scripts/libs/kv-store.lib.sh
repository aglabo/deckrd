#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/libs/kv-store.lib.sh - Generic key-value store
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/kv-store.lib.sh"
# shellcheck disable=SC2178  # nameref false positive: local -n correctly references arrays
# shellcheck disable=SC2016  # jq filter strings intentionally use single quotes; $k/$v are jq variables, not shell

if [[ -n ${_KV_STORE_LOADED:-} ]]; then
  return 0
fi
readonly _KV_STORE_LOADED=1

# shellcheck source=skills/deckrd/skills/deckrd/scripts/libs/utils.lib.sh
# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/utils.lib.sh"

# Global associative array of registered stores: store_name → store_name (the schema itself is in "_KV_SCHEMA_<store>")
declare -Ag _KV_SCHEMA

# Name of the tool _kv_report_tool_failure reported last (empty: none)
declare -g _KV_FAILED_TOOL=''

# jq definition of at_path($p): the value at a path of object keys. A missing key reads as {}; a non-object value
# met on the way (null included) is returned as it is, so the caller only has to check the type of the result.
readonly JQ_FUNC_AT_PATH='def at_path($p): if ($p | length) == 0 or type != "object" then . elif has($p[0]) then .[$p[0]] | at_path($p[1:]) else {} end;'

# Name of the tool _kv_report_tool_failure reported last (empty: none)
declare -g _KV_FAILED_TOOL=''

# jq definition of at_path($p): the value at a path of object keys. A missing key reads as {}; a non-object value
# met on the way (null included) is returned as it is, so the caller only has to check the type of the result.
readonly JQ_FUNC_AT_PATH='def at_path($p): if ($p | length) == 0 or type != "object" then . elif has($p[0]) then .[$p[0]] | at_path($p[1:]) else {} end;'

# _kv_reset_defaults - Set every schema key of a store to its default value
#
# @arg $1 string Store name
_kv_reset_defaults() {
  local -n _kv_schema_ref="_KV_SCHEMA_$1"
  local -n _kv_buf="_KV_$1"
  local key
  for key in "${!_kv_schema_ref[@]}"; do
    _kv_buf["$key"]="${_kv_schema_ref[$key]}"
  done
}

# _kv_clear_unset - Remove every mark of kv_unset from a store
#
# @arg $1 string Store name
_kv_clear_unset() {
  declare -Ag "_KV_UNSET_$1"
  local -n _kv_unset_ref="_KV_UNSET_$1"
  _kv_unset_ref=()
}

# _kv_check_key - Reject a key that the schema of a registered store does not have
#
# An unregistered store accepts any key.
#
# @arg $1 string Caller name used in the error message
# @arg $2 string Store name
# @arg $3 string Normalized key
# @stderr Error message on rejection
# @return 0 if accepted, 1 if the key is not in the schema
_kv_check_key() {
  [[ -n ${_KV_SCHEMA[$2]+set} ]] || return 0
  local -n _kv_schema_ref="_KV_SCHEMA_$2"
  [[ -n ${_kv_schema_ref[$3]+set} ]] && return 0
  echo "Error: $1: key '$3' is not in schema for store '$2'" >&2
  return 1
}

# _kv_normalize_key - Normalize and validate a key name
#
# Trims leading/trailing whitespace, then validates against identifier naming rules.
#
# @arg $1 string Key name to normalize and validate
# @stdout Normalized key on success
# @stderr Error message on failure
# @return 0 if valid, 1 if invalid
_kv_normalize_key() {
  local key="$1"

  # Trim leading and trailing whitespace
  key="${key#"${key%%[![:space:]]*}"}"
  key="${key%"${key##*[![:space:]]}"}"

  if [[ -z $key ]]; then
    echo "Error: _kv_normalize_key: key must not be empty" >&2
    return 1
  fi

  if [[ ! $key =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
    echo "Error: _kv_normalize_key: invalid key: '${key}'" >&2
    return 1
  fi

  echo "$key"
}

# _kv_parse_schema_entry - Split one schema line, validate its key and append the result to three arrays
#
# @arg $1 string Schema line: "key|default" or "key:json|default" ("|default" may be omitted)
# @arg $2 string Name of the array for the normalized keys
# @arg $3 string Name of the array for the default values
# @arg $4 string Name of the array for the types ("json" or empty)
# @stderr Error message of _kv_normalize_key
# @return 0 on success, 1 on an invalid key (nothing is appended)
_kv_parse_schema_entry() {
  local -n _kv_entry_keys="$2" _kv_entry_defaults="$3" _kv_entry_types="$4"
  local key="${1%%|*}"
  local default="${1#*|}"
  [[ $key == "$1" ]] && default=""
  local type=""
  [[ $key =~ ^(.*[^[:space:]])?:[[:space:]]*json[[:space:]]*$ ]] && key="${BASH_REMATCH[1]}" type=json

  local normalized
  normalized="$(_kv_normalize_key "$key")" || return 1
  _kv_entry_keys+=("$normalized")
  _kv_entry_defaults+=("$default")
  _kv_entry_types+=("$type")
}

# _kv_parse_schema - Parse a schema string into three arrays, skipping empty lines
#
# It stops at the first invalid key; the arrays may then hold the entries before it.
#
# @arg $1 string Schema string (newline-separated entries)
# @arg $2 string Name of the array for the normalized keys
# @arg $3 string Name of the array for the default values
# @arg $4 string Name of the array for the types
# @stderr Error message of _kv_normalize_key
# @return 0 on success, 1 on an invalid key
_kv_parse_schema() {
  local line
  while IFS= read -r line; do
    [[ -z $line ]] && continue
    _kv_parse_schema_entry "$line" "$2" "$3" "$4" || return 1
  done <<< "$1"
}

# _kv_register_schema - Replace the schema and key types of a store and mark it as registered
#
# @arg $1 string Store name
# @arg $2 string Name of the array of keys
# @arg $3 string Name of the array of default values
# @arg $4 string Name of the array of types
_kv_register_schema() {
  local -n _kv_new_keys="$2" _kv_new_defaults="$3" _kv_new_types="$4"

  # Register schema array: _KV_SCHEMA_<store>[key]=default
  declare -Ag "_KV_SCHEMA_$1"
  local -n _kv_schema_ref="_KV_SCHEMA_$1"
  local key
  for key in "${!_kv_schema_ref[@]}"; do
    unset "_kv_schema_ref[$key]"
  done
  # Register key types: _KV_TYPE_<store>[key]="json" or empty
  declare -Ag "_KV_TYPE_$1"
  local -n _kv_type_ref="_KV_TYPE_$1"
  _kv_type_ref=()
  local i
  for i in "${!_kv_new_keys[@]}"; do
    _kv_schema_ref["${_kv_new_keys[$i]}"]="${_kv_new_defaults[$i]}"
    _kv_type_ref["${_kv_new_keys[$i]}"]="${_kv_new_types[$i]}"
  done

  # Register schema (mark store as initialized)
  _KV_SCHEMA["$1"]="$1"
}

# kv_init - Register schema for a store and initialize with default values
#
# The buffer is emptied, so keys of a previous schema or set before kv_init do not remain.
# It is emptied only after every key is validated: a rejected schema changes nothing.
# The marks of kv_unset are removed with it.
#
# A key may carry the type suffix ":json", the only supported type ("key:json|default").
# The key is declared under its bare name, and the type is recorded in "_KV_TYPE_<store>"; each
# kv_init replaces it. kv_load holds the file value of a ":json" key as compact JSON text.
# The default and values set by kv_set are stored as given and are not validated as JSON.
# Any other suffix makes the key invalid.
# No whitespace is allowed before the colon ("key :json" is invalid); whitespace after the
# colon is trimmed ("key: json" is accepted).
#
# @arg $1 string Store name
# @arg $2 string Schema string (newline-separated "key|default" or "key:json|default" entries)
# @stderr Error message on failure
# @return 0 on success, 1 on an empty schema or an invalid key
kv_init() {
  local store="$1"
  local schema="$2"

  if [[ -z $schema ]]; then
    echo "Error: kv_init: schema must not be empty" >&2
    return 1
  fi

  # Validate and normalize all keys first (fail fast before mutating state)
  # shellcheck disable=SC2034  # passed by name to the two helpers below
  local -a keys=() defaults=() types=()
  _kv_parse_schema "$schema" keys defaults types || return 1
  _kv_register_schema "$store" keys defaults types

  declare -Ag "_KV_${store}"
  local -n _kv_buf="_KV_${store}"
  _kv_buf=()
  _kv_reset_defaults "$store"
  _kv_clear_unset "$store"
}

# kv_get - Get value from store
#
# The buffer is declared as a global associative array, so reading an unregistered store
# prints an empty string and returns 0 even under set -u.
#
# @arg $1 string Store name
# @arg $2 string Key name
# @stdout Value (empty string if key not found)
# @stderr Error message on failure
# @return 0 on success, 1 on an invalid key or a key outside the schema
kv_get() {
  local store="$1"
  local key="$2"
  key="$(_kv_normalize_key "$key")" || return $?

  _kv_check_key kv_get "$store" "$key" || return 1

  declare -Ag "_KV_${store}"
  local -n _kv_buf="_KV_${store}"
  printf '%s' "${_kv_buf[$key]:-}"
}

# kv_set - Set value in store
#
# Omission of the value is decided by the argument count, so an explicit "" is stored.
# The buffer is declared as a global associative array, so an unregistered store keeps each key apart.
# It cancels a kv_unset mark of this key; the marks of other keys stay.
#
# @arg $1 string Store name
# @arg $2 string Key name
# @arg $3 string (optional) Value. Omitted: the key's schema default
#              (empty string for an unregistered store)
# @stderr Error message on failure
# @return 0 on success, 1 on an invalid key or a key outside the schema
kv_set() {
  local store="$1"
  local key="$2"
  local value="${3:-}"
  key="$(_kv_normalize_key "$key")" || return $?

  _kv_check_key kv_set "$store" "$key" || return 1

  if (($# < 3)) && [[ -n ${_KV_SCHEMA[$store]+set} ]]; then
    local -n _kv_schema_ref="_KV_SCHEMA_${store}"
    value="${_kv_schema_ref[$key]}"
  fi

  declare -Ag "_KV_${store}"
  local -n _kv_buf="_KV_${store}"
  _kv_buf["$key"]="$value"

  declare -Ag "_KV_UNSET_${store}"
  unset "_KV_UNSET_${store}[$key]"
}

# kv_unset - Mark a key so that the next kv_save removes it from the file
#
# The buffer is not changed, so kv_get still returns the value. The key is normalized and checked as by kv_set;
# an unregistered store accepts any key. The mark belongs to this store only. It is removed by a successful
# kv_save or kv_load (a missing file included), by kv_reset and kv_init, and by kv_set of the same key.
# A failed kv_save or kv_load keeps it.
# On an unregistered store the mark never takes effect: kv_save rejects the store, and the kv_init that
# registers it removes the mark.
#
# @arg $1 string Store name
# @arg $2 string Key name
# @stderr Error message on failure
# @return 0 on success, 1 on an invalid key or a key outside the schema
kv_unset() {
  local store="$1"
  local key="$2"
  key="$(_kv_normalize_key "$key")" || return $?

  _kv_check_key kv_unset "$store" "$key" || return 1

  declare -Ag "_KV_UNSET_${store}"
  local -n _kv_unset_ref="_KV_UNSET_${store}"
  _kv_unset_ref["$key"]=1
}

# kv_reset - Restore every schema key of a registered store to its default value
#
# The marks of kv_unset are removed.
#
# @arg $1 string Store name
# @stderr Error message on failure
# @return 0 on success, 1 on schema error
kv_reset() {
  local store="$1"

  if [[ -z ${_KV_SCHEMA[$store]+set} ]]; then
    echo "Error: kv_reset: schema not registered for store '${store}'" >&2
    return 1
  fi

  _kv_reset_defaults "$store"
  _kv_clear_unset "$store"
}

# _kv_schema_keys_json - Print the schema keys of a registered store as a JSON array
#
# @arg $1 string Store name
# @stdout Compact JSON array of the schema keys
# @stderr Messages of jq and tr; the caller reports the failure
# @return 0 on success, non-zero if jq or tr fails
_kv_schema_keys_json() {
  local -n _kv_schema_chk="_KV_SCHEMA_$1"
  # A here-string, not a pipe: jq can exit before printf finishes, and printf then reports "Broken pipe" on stderr
  jq_read -Rcs '[split("\n")[] | select(. != "")]' <<< "$(printf '%s\n' "${!_kv_schema_chk[@]}")"
}

# _kv_json_keys - Print the keys declared as ":json" in a registered store
#
# Key names are identifiers, so a space separates them.
#
# @arg $1 string Store name
# @stdout Key names, each followed by a space
_kv_json_keys() {
  local -n _kv_type_chk="_KV_TYPE_$1"
  local key
  for key in "${!_kv_type_chk[@]}"; do
    [[ -z ${_kv_type_chk[$key]} ]] || printf '%s ' "$key"
  done
}

# _kv_read_entries - Check a JSON object and append its keys and values to two arrays
#
# Its error messages name _kv_json_to_buff, the only caller; a jq failure is only returned, for the caller to
# report. On failure the arrays may hold part of the entries.
#
# @arg $1 string Name of the array for the keys
# @arg $2 string Name of the array for the values
# @arg $3 string Schema keys as a JSON array
# @arg $4 string JSON string (one valid JSON value)
# @arg $5 string jq path array of the object to read: object keys only. A missing key reads as {}
# @arg $6 string Keys declared as ":json", separated by spaces
# @stderr Error message on failure
# @return 0 on success, 1 on a non-object value at the path or at an intermediate key or an array/object value of a plain schema key, 2 on a jq failure (no end record included)
_kv_read_entries() {
  local -n _kv_keys_ref="$1"
  local -n _kv_values_ref="$2"
  # Validate keys and read values in a single jq invocation.
  # Each entry is three NUL-terminated fields: error message (empty if valid), key, value.
  # An error is emitted alone, so every check is done before the store changes.
  # jq ends its output with a lone "end" field; the shell adds "loaded" only when jq exits 0.
  # Both are needed: the last reads then leave error=end and k=loaded.
  local error k='' v
  while IFS= read -r -d '' error && IFS= read -r -d '' k && IFS= read -r -d '' v; do
    if [[ -n $error ]]; then
      echo "Error: _kv_json_to_buff: ${error}" >&2
      drain_input
      return 1
    fi
    _kv_keys_ref+=("$k")
    _kv_values_ref+=("$v")
  done < <(jq_read -j --argjson schema "$3" --argjson path "$5" --arg json "$6" --arg q "'" "$JQ_FUNC_AT_PATH"'
    def fail(msg): msg, "", "";
    ($json | split(" ")) as $json_keys
    | def held_as_json: .key as $k | $json_keys | index($k);
      at_path($path)
    | if type != "object" then
        fail(if ($path | length) == 0 then "top-level JSON \(type) is not supported" else "JSON \(type) on the path is not an object" end)
    else
      to_entries | map(select(.key as $k | $schema | index($k)))
      | (map(select((held_as_json | not) and (.value | type == "array" or type == "object"))) | first) as $bad
      | if $bad then fail("array or object value for key \($q)\($bad.key)\($q)")
        else .[] | "", .key, (if held_as_json then .value | tojson
          else .value | if type == "string" then split("\u0000") | join("") else [.] | @tsv end end)
        end
    end, "end" | . + "\u0000"
  ' <<< "$4" && printf 'loaded\0')

  if [[ "${error}:${k}" != "end:loaded" ]]; then
    return 2
  fi
}

# _kv_assign_entries - Set the read entries in the store
#
# @arg $1 string Store name
# @arg $2 string Name of the array of keys. Empty: every schema key is set to its default
# @arg $3 string Name of the array of values
# @return 0 on success, 1 on a kv_set or kv_reset failure
_kv_assign_entries() {
  local -n _kv_keys_ref="$2"
  local -n _kv_values_ref="$3"
  if ((${#_kv_keys_ref[@]} == 0)); then
    kv_reset "$1"
    return
  fi

  local i
  for i in "${!_kv_keys_ref[@]}"; do
    # An empty value is omitted from the arguments, so kv_set stores the schema default
    kv_set "$1" "${_kv_keys_ref[$i]}" ${_kv_values_ref[$i]:+"${_kv_values_ref[$i]}"}
  done
}

# _kv_report_step_failure - Report a failed jq_read step of _kv_json_to_buff
#
# With a file (kv_load), a broken tool is named instead of the step.
#
# @arg $1 string File path as passed to kv_load, or empty for a direct call
# @arg $2 string Description of the failed step
# @stderr One error line
_kv_report_step_failure() {
  [[ -n $1 ]] && _kv_report_broken_jq_read kv_load "$1" && return 0
  echo "Error: _kv_json_to_buff: $2" >&2
}

# _kv_json_to_buff - Load a JSON string into a KV buffer
#
# Checks the whole JSON first, then sets each key of the JSON with kv_set. The store is not reset first.
# Keys outside the schema are ignored, whatever their values.
# The object to load is found by walking the path. A missing key on the way loads as {}.
# On a value other than an object at the top level or anywhere on the path (null included), or an array or object value of a plain schema key (empty ones included), it fails without changing the store.
# It also fails without changing the store when the jq call that builds the schema key list, or the one that reads the keys and values, exits non-zero.
# The same applies when the reading call exits 0 without writing its end record.
# The value of a ":json" key, of any JSON type, is stored as compact JSON text (null as "null", an empty string as two quotes).
# For a plain key, a string is stored as decoded by jq, except that NUL (the field delimiter) and CR (stripped by jq_read)
# are removed, and empty-string and null values get the schema default.
# Keys missing from the JSON keep their current values.
# An object without any schema key ({} included) sets every schema key to its default ("clear all") and returns 0.
# Caller is responsible for ensuring the string is one valid JSON value.
#
# @arg $1 string Store name
# @arg $2 string JSON string (must be one valid JSON value; the caller rejects several values and empty or whitespace-only input)
# @arg $3 string (optional) jq path array (object keys) of the object to load. Omitted: the top-level value
# @arg $4 string (optional) File path as passed to kv_load. With it, a tool broken in a jq step is named with it
# @return 0 on success, 1 on schema error, non-object value on the path, array/object value of a plain schema key, or a failure of jq while building the schema key list or reading the keys and values (no end record included)
_kv_json_to_buff() {
  local store="$1"

  if [[ -z ${_KV_SCHEMA[$store]+set} ]]; then
    echo "Error: _kv_json_to_buff: schema not registered for store '${store}'" >&2
    return 1
  fi

  local schema_keys_json
  schema_keys_json="$(_kv_schema_keys_json "$store")" || {
    _kv_report_step_failure "${4:-}" "jq failed to build the schema key list"
    return 1
  }

  # shellcheck disable=SC2034  # passed by name to the two helpers below
  local -a keys=() values=()
  _kv_read_entries keys values "$schema_keys_json" "$2" "${3:-[]}" "$(_kv_json_keys "$store")" || {
    (($? != 2)) || _kv_report_step_failure "${4:-}" "jq failed to read the JSON"
    return 1
  }
  _kv_assign_entries "$store" keys values
}

# _kv_check_json_file - Check that a file holds exactly one JSON value
#
# The file reaches jq on stdin: as an argument, a name starting with "-" would be read as an option or as stdin.
# jq is called without jq_read, whose tr would turn a broken tr into "invalid JSON file"; the CR that a Windows
# jq writes after the count is removed here. _kv_check_file_text, called next, reports tr.
# When jq fails, it is probed first, so a broken jq is not reported as bad content.
#
# @arg $1 string File path (an existing regular file)
# @arg $2 string Caller name used in the error messages
# @stderr Error message on failure
# @return 0 if the file holds one JSON value, 1 on invalid JSON, more than one value, no JSON content or a broken jq
_kv_check_json_file() {
  local file="$1"
  local caller="$2"
  local count
  if ! count="$("${jqexe:-jq}" -s length 2> /dev/null < "$file")"; then
    _kv_report_broken_tool "$caller" "$file" "${jqexe:-jq}" && return 1
    echo "Error: ${caller}: invalid JSON file '${file}'" >&2
    return 1
  fi
  count="${count%$'\r'}"

  if ((count > 1)); then
    echo "Error: ${caller}: more than one JSON value in file '${file}'" >&2
    return 1
  fi

  # jq succeeds on a file without any JSON value, a truncated UTF-8 BOM included
  if ((count == 0)); then
    echo "Error: ${caller}: no JSON content in file '${file}'" >&2
    return 1
  fi
}

# _kv_report_tool_failure - Report a tool that failed while the content of a file or value was checked
#
# @arg $1 string Caller name used in the error message
# @arg $2 string Tool name
# @arg $3 string File path as passed to the caller
# @set _KV_FAILED_TOOL Tool name; callers therefore run it outside a subshell for kv_load
# @stderr Error message
_kv_report_tool_failure() {
  _KV_FAILED_TOOL="$2"
  echo "Error: $1: '$2' failed while checking file '$3'" >&2
}

# _kv_tool_works - Probe a tool on a known good input
#
# Used only after a failure, to tell a broken tool from bad content.
#
# @arg $1 string Tool name: tr, iconv, or a command that runs jq
# @return 0 if the tool works on the input, non-zero otherwise
_kv_tool_works() {
  case "$1" in
    tr) printf 'a' | tr -d '\r' ;;
    iconv) printf 'a' | iconv -f UTF-8 -t UTF-32LE ;;
    *) "$1" -n 1 ;;
  esac > /dev/null 2>&1
}

# _kv_report_broken_tool - Probe tools after a failure and report the first broken one
#
# @arg $1 string Caller name used in the error message
# @arg $2 string File path as passed to the caller
# @arg $@ string (from $3) Tool names to probe, in order
# @stderr Message of _kv_report_tool_failure for the broken tool
# @return 0 if a tool is broken and was reported, 1 if every tool works
_kv_report_broken_tool() {
  local tool
  for tool in "${@:3}"; do
    _kv_tool_works "$tool" && continue
    _kv_report_tool_failure "$1" "$tool" "$2"
    return 0
  done
  return 1
}

# _kv_report_broken_jq_read - Probe what jq_read runs after it failed and report the broken tool
#
# @arg $1 string Caller name used in the error message
# @arg $2 string File path as passed to the caller
# @stderr Message of _kv_report_tool_failure for the broken tool
# @return 0 if a tool is broken and was reported, 1 otherwise
_kv_report_broken_jq_read() {
  _kv_report_broken_tool "$1" "$2" "${jqexe:-jq}" tr
}

# _kv_report_read_failure - Report a jq that failed to read a file: the broken tool, or else jq and the file
#
# @arg $1 string Caller name used in the error message
# @arg $2 string File path as passed to the caller
# @stderr One error line
_kv_report_read_failure() {
  _kv_report_broken_jq_read "$1" "$2" || echo "Error: $1: jq failed to read the file '$2'" >&2
}

# _kv_report_write_failure - Report a failed jq-to-file write or mv: the broken tool, or else the file
#
# @arg $1 string Caller name used in the error message
# @arg $2 string File path as passed to the caller
# @stderr One error line (messages of jq and mv come before it)
_kv_report_write_failure() {
  _kv_report_broken_jq_read "$1" "$2" || echo "Error: $1: failed to write file '$2'" >&2
}

# _kv_has_strict_literals - Check the literals of a JSON text, which jq reads more loosely than JSON allows
#
# jq also accepts NaN, Infinity and numbers such as "+1", ".5", "1." or "01". String literals are removed first,
# so such text inside a string is allowed. Everything else between the structural characters and whitespace
# must be true, false, null or a JSON number. The structure itself is left to jq.
#
# @arg $1 string Text of a ":json" value or of a file kv_load or kv_has reads, kv_save merges into or kv_delete edits
# @stdout Name of the tool that failed, only on status 2
# @return 0 if every literal is a JSON literal, 1 otherwise, 2 if sed or tr fails, or grep exits with 2 or higher or
#         does not print the sentinel line
_kv_has_strict_literals() {
  local bare tokens
  bare="$(LC_ALL=C sed -E 's/"([^"\\]|\\.)*"/ /g' <<< "$1")" || {
    echo sed
    return 2
  }
  tokens="$(LC_ALL=C tr -s '][{},: \t\r' '[\n*]' <<< "$bare")" || {
    echo tr
    return 2
  }
  # grep selects the lines that are not allowed; "!" is one of them on purpose
  local found status=0
  found="$(LC_ALL=C grep -avxE -e '' -e 'true|false|null' -e '-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?' <<< "!"$'\n'"$tokens")" || status=$?
  if ((status >= 2)) || [[ $found != '!' && $found != '!'$'\n'* ]]; then
    echo grep
    return 2
  fi
  [[ $found == '!' ]]
}

# _kv_check_file_text - Reject a file holding corrupted data that jq would read all the same
#
# Used by kv_load, kv_save, kv_delete and kv_has. jq skips a leading BOM, but its bytes are left over as a literal here. A CR is
# whitespace outside strings; jq has already rejected a raw LF or CR inside one. NUL is turned into SOH first: jq cuts a literal at a NUL, and a command substitution would drop it.
#
# @arg $1 string File path (a regular file holding one value for jq)
# @arg $2 string Caller name used in the error messages
# @stderr Error message on rejection
# @return 0 if accepted, 1 on bytes that are not UTF-8 (jq would replace them with U+FFFD), a literal that is not
#         JSON, or a failure of iconv, tr, sed or grep. A failure is reported with the name of the tool, not as bad
#         content: grep fails with status 2 or higher or without printing the sentinel line of
#         _kv_has_strict_literals, sed and tr with any non-zero status, iconv with status 2 or higher, or with
#         status 1 when it also fails on a known good input
_kv_check_file_text() {
  # -t UTF-32LE, not UTF-8: glibc copies UTF-8 to UTF-8 without rejecting code points above U+10FFFF
  local status=0
  iconv -f UTF-8 -t UTF-32LE < "$1" > /dev/null 2>&1 || status=$?
  if ((status >= 2)); then
    _kv_report_tool_failure "$2" iconv "$1"
    return 1
  fi
  if ((status == 1)); then
    _kv_report_broken_tool "$2" "$1" iconv && return 1
    echo "Error: $2: invalid UTF-8 in file '$1'" >&2
    return 1
  fi

  local text
  if ! text="$(tr '\0' '\001' < "$1")"; then
    _kv_report_tool_failure "$2" tr "$1"
    return 1
  fi
  local tool
  tool="$(_kv_has_strict_literals "$text")" && return 0
  if [[ -n $tool ]]; then
    _kv_report_tool_failure "$2" "$tool" "$1"
  else
    echo "Error: $2: invalid JSON file '$1'" >&2
  fi
  return 1
}

# _kv_replace_from_json - Replace the store contents with a JSON object
#
# _kv_json_to_buff keeps the keys missing from the JSON, so the store is reset to the defaults first.
# On failure the previous values are restored.
#
# @arg $1 string Store name (registered)
# @arg $2 string JSON string (one valid JSON value)
# @arg $3 string jq path array of the object to load
# @arg $4 string (optional) File path, as for _kv_json_to_buff
# @stderr Error message of _kv_json_to_buff
# @return 0 on success, 1 if _kv_json_to_buff fails
_kv_replace_from_json() {
  local -n _kv_cur="_KV_$1"
  local -A _kv_prev=()
  local key
  for key in "${!_kv_cur[@]}"; do
    _kv_prev["$key"]="${_kv_cur[$key]}"
  done

  _kv_reset_defaults "$1"
  _kv_json_to_buff "$@" && return 0

  for key in "${!_kv_prev[@]}"; do
    _kv_cur["$key"]="${_kv_prev[$key]}"
  done
  return 1
}

# _kv_path_json - Build a jq path array from key names
#
# The names go to jq on stdin, NUL-terminated: they are data, never part of the jq program or its options.
#
# @arg $@ string Key names. None: an empty array, without a jq call
# @stdout Compact JSON array of the names
# @return 0 without names, otherwise jq exit code
_kv_path_json() {
  if (($# == 0)); then
    printf '[]'
    return 0
  fi
  printf '%s\0' "$@" | jq_read -Rsc 'split("\u0000") | .[:-1]'
}

# _kv_check_path - Reject a path that cannot name a file
#
# Without this check kv_load would take such a path for a missing file and load the defaults.
#
# @arg $1 string Caller name used in the error message
# @arg $2 string File path as passed to the caller
# @stderr Error message on rejection
# @return 0 if accepted, 1 if the path is empty or ends with "/" or "\"
_kv_check_path() {
  [[ -z $2 || $2 == */ || $2 == *\\ ]] || return 0
  echo "Error: $1: path is empty or ends with a separator: '$2'" >&2
  return 1
}

# _kv_path_exists - Check that a path names something: a file of any type, or a symlink even if it reaches nothing
#
# @arg $1 string Path
# @return 0 if the path exists, 1 otherwise
_kv_path_exists() {
  [[ -e $1 || -L $1 ]]
}

# _kv_check_file_content - Reject a file that does not hold one JSON value, or that _kv_check_file_text rejects
#
# @arg $1 string File path (an existing regular file)
# @arg $2 string Caller name used in the error messages
# @stderr Error message on rejection
# @return 0 if accepted, 1 if _kv_check_json_file or _kv_check_file_text rejects the file
_kv_check_file_content() {
  _kv_check_json_file "$1" "$2" || return 1
  _kv_check_file_text "$1" "$2"
}

# _kv_check_load_args - Reject an unregistered store, then a path that cannot name a file
#
# @arg $1 string Store name
# @arg $2 string File path as passed to kv_load
# @stderr Error message naming kv_load, the only caller
# @return 0 if accepted, 1 on schema error, an empty path or a trailing separator
_kv_check_load_args() {
  if [[ -z ${_KV_SCHEMA[$1]+set} ]]; then
    echo "Error: kv_load: schema not registered for store '$1'" >&2
    return 1
  fi
  _kv_check_path kv_load "$2"
}

# _kv_load_without_file - Load a path that has no regular file: the defaults if nothing is there
#
# @arg $1 string Store name (registered)
# @arg $2 string File path (not a regular file)
# @stderr Error message naming kv_load, the only caller, on rejection
# @return 0 after setting the defaults, 1 if the path exists (the store stays unchanged)
_kv_load_without_file() {
  if _kv_path_exists "$2"; then
    echo "Error: kv_load: not a regular file '$2'" >&2
    return 1
  fi
  _kv_reset_defaults "$1"
  _kv_clear_unset "$1"
  return 0
}

# _kv_load_file - Replace the store contents with an object of an existing file and remove the marks
#
# @arg $1 string Store name (registered)
# @arg $2 string File path (a regular file)
# @arg $@ string (optional, from $3) Segments of the object to load
# @stderr Error message on failure (kv_load is the only caller)
# @return 0 on success, 1 on a rejected file or a failure of jq (the store and its marks stay unchanged)
_kv_load_file() {
  local store="$1"
  local file="$2"
  _kv_check_file_content "$file" kv_load || return 1
  local path_json
  path_json="$(_kv_path_json "${@:3}")" || {
    _kv_report_broken_jq_read kv_load "$file"
    return 1
  }
  _kv_replace_from_json "$store" "$(< "$file")" "$path_json" "$file" || return 1
  _kv_clear_unset "$store"
}

# kv_load - Load store from file
#
# The file replaces the store contents: a key missing from the file gets its schema default.
# Keys of the file that are not in the schema are ignored. A ":json" key holds its value as compact JSON text.
# A missing file loads the defaults. An empty path, or a path ending with "/" or "\", is an error even
# when a file has that literal name. A path that exists but is not a regular file (e.g. a directory)
# is an error; a symlink to a regular file counts as a regular file. On any error no value changes.
# A successful load, of a missing file included, removes the marks of kv_unset; a failed one keeps them.
# An existing file must hold exactly one JSON value in valid UTF-8 without a BOM and with JSON literals only: NaN,
# Infinity and numbers such as "+1", ".5", "1." or "01", which jq would accept, are errors anywhere in the file,
# outside the schema and the path too. A NUL byte is an error. Line endings are read as JSON reads them: LF, CRLF and
# a lone CR outside strings are whitespace, and a raw LF or CR inside a string is invalid JSON; the escapes "\n" and
# "\r" are allowed. A file holding a BOM and no JSON value is reported as having no JSON content. The file is not
# changed. This is the rule kv_save applies to an existing file.
#
# @arg $1 string Store name
# @arg $2 string File path, read as is: no extension is added or replaced, the name is not checked and
#              backslashes are not converted
# @arg $@ string (optional, from $3) Segments: key names walked from the top-level object to the object to load.
#              Each one is a literal key name. No segment: the top-level object is loaded.
#              A segment that does not exist is not an error: every key gets its default.
#              A value on the path that exists but is not an object (null included) is an error.
# @stderr Error message on failure. A broken jq, iconv or tr is named in it instead of the content: after a failure
#         it is run on a known good input. sed and grep are named on their own failure.
# @set _KV_FAILED_TOOL Name of the tool that failed, empty when none did; cleared at the start of every call
# @return 0 on success (including a missing file, which loads the defaults), 1 on schema error, an empty path or a trailing separator, a path that exists but is not a regular file, invalid JSON, more than one JSON value, file without JSON content (0-byte, only a UTF-8 BOM and/or whitespace, or a truncated UTF-8 BOM), invalid UTF-8, a UTF-8 BOM before a value, a NUL byte or a literal that is not JSON, a failure of iconv, tr, sed or grep, non-object value on the path, array/object value of a plain schema key, or a failure of jq while building the schema key list or reading the keys and values (no end record included)
kv_load() {
  local store="$1"
  local file="$2"

  _KV_FAILED_TOOL=''
  _kv_check_load_args "$store" "$file" || return 1

  if [[ ! -f $file ]]; then
    _kv_load_without_file "$store" "$file"
    return
  fi

  _kv_load_file "$@"
}

# _kv_short_key - Print a key name for an error message: at most 20 characters, then "..." if it is longer
#
# Characters are counted in the locale of the caller. Under a UTF-8 locale a multibyte character is not cut. Under the
# C (POSIX) locale a character is a byte, so a multibyte name can be cut inside a character.
#
# @arg $1 string Key name
# @stdout The name, whole or cut, without a newline
_kv_short_key() {
  local key="$1"
  ((${#key} <= 20)) || key="${key:0:20}..."
  printf '%s' "$key"
}

# _kv_report_bad_value - Report a ":json" value that kv_save cannot write
#
# @arg $1 string Key name, cut in the message as _kv_short_key says
# @stderr Error message
_kv_report_bad_value() {
  echo "Error: kv_save: value of key '$(_kv_short_key "$1")' is not one JSON value" >&2
}

# _kv_escape_control - Replace every byte 0x01-0x1F of a JSON string body with its "\u00XX" escape
#
# @arg $1 string Name of the variable holding the text, with backslashes and double quotes already escaped
_kv_escape_control() {
  local -n _kv_text="$1"
  local n oct char escape
  for ((n = 1; n < 32; n++)); do
    printf -v oct '%03o' "$n"
    printf -v char '%b' "\\0${oct}"
    [[ $_kv_text == *"$char"* ]] || continue
    printf -v escape '\\u%04x' "$n"
    _kv_text=${_kv_text//"$char"/"$escape"}
  done
}

# _kv_print_json_string - Print a value as a JSON string literal
#
# The literal is read by the JSON parser of jq, not as raw input: a jq 1.7 reading raw input (-R) replaces a multibyte
# character split across its read buffer with U+FFFD. Every byte 0x01-0x1F is escaped, so no raw 0x1A (where a native
# Windows jq ends its input) or CR reaches jq. Other bytes are printed as they are.
# LC_ALL=C makes the substitutions work on bytes; no byte of a UTF-8 multibyte character is one that is escaped.
# The value is escaped in pieces of 4 KiB, cut from blocks of 64 KiB, because the pattern substitution of bash slows
# down badly on a long string with many matches.
#
# @arg $1 string Value
# @stdout The value between double quotes, with backslashes, double quotes and bytes 0x01-0x1F escaped, no newline
# @return 0 on success, non-zero if printf fails
_kv_print_json_string() {
  local LC_ALL=C
  # shellcheck disable=SC1003 # two backslashes, not an escaped quote
  local value="$1" backslashes='\\' quote='\"'
  local i j block piece
  printf '"' || return 1
  for ((i = 0; i < ${#value}; i += 65536)); do
    block="${value:i:65536}"
    for ((j = 0; j < ${#block}; j += 4096)); do
      piece="${block:j:4096}"
      piece=${piece//\\/"$backslashes"}
      piece=${piece//\"/"$quote"}
      [[ $piece != *[[:cntrl:]]* ]] || _kv_escape_control piece
      printf '%s' "$piece" || return 1
    done
  done
  printf '"'
}

# _kv_feed_entry - Print the two inputs of the jq call of _kv_add_entry, and tell a closed pipe from a failure
#
# A writer to a pipe that jq stopped reading ends by SIGPIPE (141). When the caller ignores SIGPIPE, the write fails
# with a status instead. So after a failure one more newline is written: if that fails too, jq has stopped reading.
# If jq still reads, the writing itself failed. It runs as the left side of a pipe, so in its own subshell.
#
# @arg $1 string JSON object built so far
# @arg $2 string Value
# @stdout The object, a newline and the value as a JSON string literal
# @return 0 on success, 1 on a failure of printf, 141 if the output is not read any more
_kv_feed_entry() {
  printf '%s\n' "$1" && _kv_print_json_string "$2" && return 0
  printf '\n' && return 1
  return 141
}

# _kv_add_entry - Print a JSON object with one string or ":json" key added, and report a failure
#
# The object and the value reach jq on standard input, one after the other: the object as it is, the value as a JSON
# string literal of _kv_print_json_string. No argument length limit applies to them, and nothing is read as raw input.
# A ":json" value is parsed from that string with `fromjson`. A `fromjson` error is caught and ends jq without output,
# because the error message of jq would quote the value. The stderr of this jq call is discarded, so that a failure
# gives the one line below, not also a parse error of an input that a failed feeder cut short.
# MSYS2_ARG_CONV_EXCL='*' is set for the jq call only, so Git Bash (MSYS) does not turn a key name starting with "/"
# into a Windows path. It is not exported to other calls.
# The command substitution exits with 125 when the feeder of jq, _kv_feed_entry, fails, whatever the options of the
# caller are. A feeder that jq stopped reading (141) is left to the status of jq. The stderr of the feeder is discarded,
# so that no "write error" line of bash precedes the one line below.
#
# @arg $1 string JSON object built so far
# @arg $2 string Key name
# @arg $3 string "json" for a ":json" key, otherwise empty
# @arg $4 string Value
# @arg $5 string Target file path as passed to kv_save, for error messages
# @stdout Compact JSON object with the key added
# @stderr One error line naming kv_save on failure: a broken jq or tr, a failed printf, a ":json" value that is not one
#         JSON value, or else the key that jq failed to add. The value is never shown, and a key name is cut as
#         _kv_short_key says
# @return 0 on success, 1 on failure
_kv_add_entry() {
  local json status=0
  json=$(
    _kv_feed_entry "$1" "$4" 2> /dev/null | MSYS2_ARG_CONV_EXCL='*' jq_read -nc --arg k "$2" --arg type "$3" \
      'input as $obj | input as $v
      | $obj + {($k): (if $type == "" then $v else try ($v | fromjson) catch ("" | halt_error(1)) end)}' 2> /dev/null
    statuses=("${PIPESTATUS[@]}")
    ((statuses[0] == 0 || statuses[0] == 141)) || exit 125
    exit "${statuses[1]}"
  ) || status=$?
  if ((status == 0)); then
    printf '%s' "$json"
    return 0
  fi

  _kv_report_broken_jq_read kv_save "$5" && return 1
  if ((status == 125)); then
    _kv_report_tool_failure kv_save printf "$5"
  elif [[ -n $3 ]]; then
    _kv_report_bad_value "$2"
  else
    echo "Error: kv_save: jq failed to add key '$(_kv_short_key "$2")' for file '$5'" >&2
  fi
  return 1
}

# _kv_buff_to_json - Serialize an associative array to compact JSON
#
# Each value is added by _kv_add_entry, on standard input of jq: no argument length limit applies to it, it is not read
# as raw input, and a CR in it is kept.
# The last jq call reads the object from a here-string, not a pipe: a jq that exits without reading it then leaves no
# "write error" line of a writer, even when the caller ignores SIGPIPE.
# The value of a ":json" key keeps its JSON type and must be exactly one JSON value (literals that only jq accepts are
# rejected, as _kv_has_strict_literals checks). A ":json" key with an empty value is left out of the object. Values of
# the other keys become strings.
#
# @arg $1 string Store name (nameref target "_KV_<store>", registered)
# @arg $2 string Target file path as passed to kv_save, named in the message of a tool failure
# @stdout Compact JSON object followed by a newline, with LF line endings
# @stderr Error message naming kv_save, the only caller, when a ":json" value is not one JSON value, or when
#         jq, sed, tr, grep or printf fails (the tool or the key and $2 are named, not the value)
# @return 0 on success, 1 on a literal that is not JSON, a failure of sed, tr or grep, or if any jq call or a command
#         that feeds a value to jq fails (the output is then incomplete)
_kv_buff_to_json() {
  local store="$1"
  local -n _kv_buf="_KV_${store}"

  local -n _kv_types="_KV_TYPE_${store}"

  local json='{}'
  local key type
  for key in "${!_kv_buf[@]}"; do
    type="${_kv_types[$key]:-}"
    if [[ -n $type ]]; then
      [[ -n ${_kv_buf[$key]} ]] || continue
      local tool
      tool="$(_kv_has_strict_literals "${_kv_buf[$key]}")" || {
        if [[ -n $tool ]]; then
          _kv_report_tool_failure kv_save "$tool" "$2"
        else
          _kv_report_bad_value "$key"
        fi
        return 1
      }
    fi
    json="$(_kv_add_entry "$json" "$key" "$type" "${_kv_buf[$key]}" "$2")" || return 1
  done
  jq_read -c . <<< "$json" || {
    _kv_report_broken_jq_read kv_save "$2"
    return 1
  }
}

# _kv_resolve_link - Follow a chain of symlinks to the path at its end
#
# Uses `readlink` without flags, which GNU and BSD/macOS share. A relative link target is resolved
# against the directory of its link. The path must not be part of a link loop.
#
# @arg $1 string Path, a symlink or not
# @stdout The first path of the chain that is not a symlink ($1 itself if it is not one)
# @return 0 on success, 1 if readlink fails
_kv_resolve_link() {
  local path="$1"
  local link
  while [[ -L $path ]]; do
    link="$(readlink "$path")" || return 1
    [[ $link == /* ]] || link="$(dirname "$path")/${link}"
    path="$link"
  done
  printf '%s' "$path"
}

# _kv_merge_through_temp - Merge a JSON object into a file, delete the marked keys and move the temp file over it
#
# jq reads the file content and the object from one here-string, not from a pipe: a jq that exits without reading them
# then leaves no "write error" line of a writer, even when the caller ignores SIGPIPE. The file is read first, so a
# failure of cat is reported by cat and nothing is merged.
#
# @arg $1 string Target file path (not a symlink). A missing file counts as {}
# @arg $2 string jq path array (object keys) of the object to merge into. A missing object is created
# @arg $3 string JSON array of the keys to delete from that object
# @arg $4 string JSON object to merge
# @arg $5 string Temp file beside the target
# @arg $6 string Target file path as passed to kv_save, for error messages
# @stderr One error line naming kv_save, the only caller, on failure (messages of cat, jq and mv come before it)
# @return 0 on success, 1 on a cat, jq or mv failure (the temp file is removed, the target stays unchanged)
_kv_merge_through_temp() {
  local old='{}'
  if ! {
    { [[ ! -f $1 ]] || old="$(cat < "$1")"; } \
      && MSYS2_ARG_CONV_EXCL='*' jq_read -nc --argjson path "$2" --argjson unset "$3" \
        'input as $old | input as $new | $old | getpath($path) += $new | delpaths([$unset[] | $path + [.]])' \
        <<< "$old"$'\n'"$4" > "$5" && mv -f "$5" "$1"
  }; then
    rm -f "$5"
    _kv_report_write_failure kv_save "$6"
    return 1
  fi
}

# _kv_write_merged - Merge the store into an object of a JSON file through a temp file
#
# The keys marked by kv_unset are deleted from the merged object by the same jq program. The file content and
# the store JSON both reach jq on stdin: neither is limited by the argument length limit, and no file name is
# passed to jq. MSYS2_ARG_CONV_EXCL keeps Git Bash from converting a path segment.
#
# @arg $1 string Store name
# @arg $2 string Target file path (not a symlink). A missing file counts as {}
# @arg $3 string jq path array (object keys) of the object to merge into. A missing object is created
# @arg $4 string Target file path as passed to kv_save, for error messages
# @stderr Error message on failure, naming kv_save, the only caller (messages of the failing tool come before it)
# @return 0 on success, 1 on a failure of _kv_buff_to_json, make_temp_beside, cat of the target, any jq call or mv (the target stays unchanged)
_kv_write_merged() {
  local json tmp unset_json
  declare -Ag "_KV_UNSET_$1"
  local -n _kv_unset_ref="_KV_UNSET_$1"
  unset_json="$(_kv_path_json "${!_kv_unset_ref[@]}")" || {
    _kv_report_broken_jq_read kv_save "$4"
    return 1
  }
  json="$(_kv_buff_to_json "$1" "$4")" || return 1
  if ! tmp="$(make_temp_beside "$2")"; then
    _kv_report_write_failure kv_save "$4"
    return 1
  fi
  _kv_merge_through_temp "$2" "$3" "$unset_json" "$json" "$tmp" "$4"
}

# _kv_check_object_path - Reject a file whose value at a path exists but is not an object
#
# A missing key on the way is accepted. The file reaches jq on stdin, so its name is never read as an option.
#
# @arg $1 string File path (a regular file holding one JSON value)
# @arg $2 string jq path array (object keys)
# @arg $3 string Caller name used in the error messages
# @stderr Error message on rejection
# @return 0 if accepted, 1 if a value on the path (the top level included) is not an object, or jq fails
_kv_check_object_path() {
  local type
  if ! type="$(MSYS2_ARG_CONV_EXCL='*' jq_read -r --argjson path "$2" "$JQ_FUNC_AT_PATH"' at_path($path) | type' < "$1")"; then
    _kv_report_read_failure "$3" "$1"
    return 1
  fi
  [[ $type == object ]] && return 0
  echo "Error: $3: JSON ${type} on the path is not an object in file '$1'" >&2
  return 1
}

# _kv_check_object_file - Reject a file whose object at a path kv_delete must not edit and kv_has must not read
#
# @arg $1 string File path (an existing path or a symlink; a link that does not reach a file is rejected)
# @arg $2 string jq path array (object keys) of the object
# @arg $3 string Caller name used in the error messages
# @stderr Error message on rejection
# @return 0 if accepted, 1 if the path is not a regular file, the file does not hold exactly one JSON
#         value, _kv_check_file_text rejects it, a value on the path (the top level included) exists but is not an object,
#         or jq fails
_kv_check_object_file() {
  if [[ ! -f $1 ]]; then
    echo "Error: $3: not a regular file '$1'" >&2
    return 1
  fi
  _kv_check_file_content "$1" "$3" || return 1
  _kv_check_object_path "$1" "$2" "$3"
}

# _kv_object_has - Print whether the object at a path of a JSON file has a key
#
# A missing segment reads as {}. The file reaches jq on stdin, so its name is never read as an option.
# MSYS2_ARG_CONV_EXCL keeps Git Bash from converting a key or a path segment.
#
# @arg $1 string File path (a regular file holding one JSON value)
# @arg $2 string jq path array (object keys) of the object to look in
# @arg $3 string Key name
# @arg $4 string (optional) Caller name used in the error message
# @stdout "true" or "false"
# @stderr One error line naming $4 on a jq failure
# @return 0 on success, 1 if jq fails (e.g. a value on the path that is not an object)
_kv_object_has() {
  MSYS2_ARG_CONV_EXCL='*' jq_read --argjson path "$2" --arg k "$3" \
    "$JQ_FUNC_AT_PATH"' at_path($path) | has($k)' < "$1" || {
      [[ -z ${4:-} ]] || _kv_report_read_failure "$4" "$1"
      return 1
    }
}

# _kv_check_save_target - Reject a file that kv_save must not write
#
# A missing file is accepted. The file reaches jq on stdin, so its name is never read as an option.
#
# @arg $1 string File path
# @arg $2 string jq path array (object keys) of the object to merge into
# @stderr Error message on rejection
# @return 0 if accepted, 1 if the path exists but is not a regular file, the file does not hold exactly one JSON
#         value, _kv_check_file_text rejects it, a value on the path (the top level included) exists but is not an object, or jq fails
_kv_check_save_target() {
  if [[ ! -f $1 ]]; then
    [[ -e $1 || -L $1 ]] || return 0
    echo "Error: kv_save: not a regular file '$1'" >&2
    return 1
  fi

  _kv_check_json_file "$1" kv_save || return 1
  _kv_check_file_text "$1" kv_save || return 1
  _kv_check_object_path "$1" "$2" kv_save
}

# _kv_check_save_args - Reject a path that cannot name a file, then an unregistered store
#
# @arg $1 string Store name
# @arg $2 string File path as passed to kv_save
# @stderr Error message naming kv_save, the only caller
# @return 0 if accepted, 1 on an empty path, a trailing separator or schema error
_kv_check_save_args() {
  _kv_check_path kv_save "$2" || return 1

  if [[ -z ${_KV_SCHEMA[$1]+set} ]]; then
    echo "Error: kv_save: schema not registered for store '$1'" >&2
    return 1
  fi
}

# _kv_save_merged - Create the parent directory, write the store through a symlink chain and remove the marks
#
# @arg $1 string Store name (registered)
# @arg $2 string File path (accepted by _kv_check_save_target)
# @arg $3 string jq path array (object keys) of the object to merge into
# @stderr Error message on failure (kv_save is the only caller)
# @return 0 on success, 1 if the symlink cannot be resolved or _kv_write_merged fails (the marks stay)
_kv_save_merged() {
  local store="$1"
  local file="$2"
  [[ $file != -* ]] || file="./$file" # so that no command reads the name as an option
  mkdir -p "$(dirname "$file")"
  local dest
  if ! dest="$(_kv_resolve_link "$file")"; then
    echo "Error: kv_save: cannot resolve symlink '${file}'" >&2
    return 1
  fi
  _kv_write_merged "$store" "$dest" "$3" "$2" || return 1
  _kv_clear_unset "$store"
}

# kv_save - Save store contents to file
#
# The store keys are merged into one object of the file: the top-level object, or the object that the
# segments name. Keys of that object that are not in the store, and every value outside it, are kept.
# Keys marked by kv_unset are removed from that object after the merge, in the same write, whatever value the
# store holds. A successful save removes the marks; a failed one keeps them.
# Only a missing file counts as {}; it and missing objects on the way are created. An existing file must hold
# exactly one JSON value in valid UTF-8 without a BOM, without a NUL byte and with JSON literals only, as for a
# ":json" value below, and every value on the path (the top level included) must be an object. LF, CRLF and a lone
# CR outside strings are whitespace; a raw LF or CR inside a string is invalid JSON.
# The file is written with LF line endings on every platform (jq_read removes the CR of jq output).
# A ":json" key is written with the JSON type of its value, which must be exactly one JSON value (NaN, Infinity
# and numbers such as "+1", ".5", "1." or "01", which jq would accept, are not JSON); with an empty value it is not
# written, so the file keeps its value. Other keys are written as strings.
#
# The JSON is built in a temp file from make_temp_beside (`<target>.tmp.XXXXXX`; the target is the link target
# for a symlink, otherwise the file itself) and moved over it with `mv -f` only when every jq call succeeded. On any failure an existing file stays unchanged and the temp file is removed.
# An empty path, or a path ending with "/" or "\", is an error.
# A path that exists but is not a regular file (e.g. a directory) is an error; a symlink to a regular file counts as a regular file.
# A symlink to a regular file is written through: every link of the chain is kept and the file at its end is replaced.
# A relative link target is resolved against the directory of its link.
# The file content is read by jq and written back, as compact JSON.
# The saved file gets the mode make_temp_beside (mktemp) gives the temp file, not the mode of the file it replaces.
#
# @arg $1 string Store name
# @arg $2 string File path, written as is: no extension is added or replaced, the name is not checked and
#              backslashes are not converted. A missing parent directory is created
# @arg $@ string (optional, from $3) Segments: key names walked from the top-level object to the object to
#              merge into. Each one is a literal key name. No segment: the top-level object
# @stderr Error message on failure (jq, mv and make_temp_beside (mktemp) messages included). A failed jq, iconv, tr,
#         sed, grep or printf (feeding a value to jq) is named in it
# @return 0 on success, 1 on an empty path or a trailing separator, schema error, a path that exists but is not a regular file, an existing file without exactly one JSON value or with invalid UTF-8, a UTF-8 BOM, a NUL byte or a literal that is not JSON, a non-object value on the path, a ":json" value that is not one JSON value, or a failure of tr, sed, grep, printf, iconv, readlink, make_temp_beside, cat of the file, any jq call or mv. A missing jq is such a failure, and so is "argument list too long" from very long key or
#         segment names, which jq takes as arguments (values reach it on stdin)
kv_save() {
  local store="$1"
  local file="$2"
  _kv_check_save_args "$store" "$file" || return 1

  local path_json='[]'
  if (($# > 2)); then
    path_json="$(_kv_path_json "${@:3}")" || {
      _kv_report_broken_jq_read kv_save "$file"
      return 1
    }
  fi
  _kv_check_save_target "$file" "$path_json" || return 1
  _kv_save_merged "$store" "$file" "$path_json"
}

# _kv_write_without_key - Delete a key from an object of a JSON file through a temp file
#
# A symlink is written through: the temp file is made beside the file at the end of the chain and moved onto it.
# MSYS2_ARG_CONV_EXCL keeps Git Bash from converting a key or a path segment.
#
# @arg $1 string File path (a regular file holding one JSON value, or a symlink to one; not starting with "-")
# @arg $2 string jq path array (object keys) of the object to delete from
# @arg $3 string Key name
# @arg $4 string File path as passed to kv_delete, for error messages
# @stderr One error line naming kv_delete, the only caller, on failure (messages of the failing tool come before it)
# @return 0 on success, 1 on a failure of readlink, make_temp_beside, jq or mv (the file stays unchanged)
_kv_write_without_key() {
  local dest tmp
  if ! dest="$(_kv_resolve_link "$1")"; then
    echo "Error: kv_delete: cannot resolve symlink '$4'" >&2
    return 1
  fi
  if ! tmp="$(make_temp_beside "$dest")"; then
    _kv_report_write_failure kv_delete "$4"
    return 1
  fi
  if ! {
    MSYS2_ARG_CONV_EXCL='*' jq_read -c --argjson path "$2" --arg k "$3" \
      'delpaths([$path + [$k]])' < "$1" > "$tmp" && mv -f "$tmp" "$dest"
  }; then
    rm -f "$tmp"
    _kv_report_write_failure kv_delete "$4"
    return 1
  fi
}

# _kv_delete_if_present - Delete a key from a checked file only if the object at the path has it
#
# Without the key nothing is written, so the file keeps its bytes.
#
# @arg $1 string File path (accepted by _kv_check_object_file)
# @arg $2 string jq path array (object keys) of the object to delete from
# @arg $3 string Key name
# @return 0 on success or without the key, 1 on a failure of jq or _kv_write_without_key
_kv_delete_if_present() {
  local file="$1"
  local found
  found="$(_kv_object_has "$file" "$2" "$3" kv_delete)" || return 1
  [[ $found == true ]] || return 0

  [[ $file != -* ]] || file="./$file" # so that no command reads the name as an option
  _kv_write_without_key "$file" "$2" "$3" "$1"
}

# _kv_check_key_args - Reject a missing file or key argument, then a path that cannot name a file
#
# @arg $1 string Caller name used in the error messages
# @arg $@ string (from $2) Arguments of the caller: file path, key, segments
# @stderr Error message on rejection
# @return 0 if accepted, 1 on fewer than 2 caller arguments, an empty path or a trailing separator
_kv_check_key_args() {
  if (($# < 3)); then
    echo "Error: $1: a file path and a key are required" >&2
    return 1
  fi
  _kv_check_path "$1" "$2"
}

# kv_delete - Delete one key from an object of a JSON file
#
# It works on the file only: no store or schema is used, and store buffers stay unchanged.
# One key is deleted per call: every argument after the key is a segment.
# The file path and the key are required. Their omission is decided by the argument count, so an explicit "" key
# is a literal key name.
# An empty path, or a path ending with "/" or "\", is an error.
# A missing file, a missing segment or a key that the object at the path does not have is not an error: nothing
# is written and no file or directory is created.
# An existing file must hold exactly one JSON value in valid UTF-8 without a BOM, without a NUL byte and with JSON
# literals only, as for kv_save, even when there is nothing to delete; every value on the path (the top level
# included) must be an object. LF, CRLF and a lone CR outside strings are whitespace; a raw LF or CR inside a string
# is invalid JSON. A file that is not rewritten keeps its line endings.
# The file is rewritten as compact JSON through a temp file from make_temp_beside (`<target>.tmp.XXXXXX`) and `mv -f`.
# On failure the file stays unchanged and the temp file is removed.
# A symlink to a regular file is written through: every link of the chain is kept and the file at its end is replaced.
# A relative link target is resolved against the directory of its link.
# The rewritten file gets the mode make_temp_beside (mktemp) gives the temp file, not the mode of the file it replaces.
#
# @arg $1 string File path, used as is: no extension is added or replaced, the name is not checked and
#              backslashes are not converted
# @arg $2 string Key name, a literal one
# @arg $@ string (optional, from $3) Segments: key names walked from the top-level object to the object to
#              delete from. Each one is a literal key name. No segment: the top-level object
# @stderr Error message on failure (jq, mv and make_temp_beside (mktemp) messages included). A failed jq, iconv, tr,
#         sed or grep is named in it
# @return 0 on success or when there is nothing to delete, 1 on fewer than 2 arguments, an empty path or a trailing separator, a path that exists but is not a regular file, a file without exactly one JSON value, invalid UTF-8, a UTF-8 BOM, a NUL byte or a literal that is not JSON, a value on the path (the top level included) that exists but is not an object, or a failure of iconv, tr, sed, grep, jq, readlink, make_temp_beside or mv
kv_delete() {
  _kv_check_key_args kv_delete "$@" || return 1

  local file="$1"
  _kv_path_exists "$file" || return 0
  local path_json
  path_json="$(_kv_path_json "${@:3}")" || {
    _kv_report_broken_jq_read kv_delete "$file"
    return 1
  }
  _kv_check_object_file "$file" "$path_json" kv_delete || return 1
  _kv_delete_if_present "$file" "$path_json" "$2"
}

# kv_has - Check that an object of a JSON file has a key
#
# It works on the file only: no store or schema is used, and store buffers stay unchanged. Nothing is written.
# The file path and the key are required, as for kv_delete; their omission is decided by the argument count.
# An empty path, or a path ending with "/" or "\", is an error.
# A missing file or segment is not an error: the key is absent, and no file or directory is created.
# A path that exists but is not a regular file (a directory or a symlink that reaches no file) is an error.
# An existing file must hold exactly one JSON value as for kv_delete, and every value on the path (the top level
# included) must be an object (null is not one).
#
# @arg $1 string File path, used as is
# @arg $2 string Key name, a literal one
# @arg $@ string (optional, from $3) Segments: key names walked from the top-level object to the object to
#              look in. Each one is a literal key name. No segment: the top-level object
# @stderr Error message on status 2 (jq messages included). A failed jq, iconv, tr, sed or grep is named in it
# @return 0 if the key exists (a null value included), 1 if the file, a segment or the key is absent, 2 on fewer than
#         2 arguments, an empty path or a trailing separator, a path that exists but is not a regular file, a file that
#         kv_delete would reject, a value on the path that is not an object, or a failure of iconv, tr, sed, grep or jq
kv_has() {
  _kv_check_key_args kv_has "$@" || return 2
  _kv_path_exists "$1" || return 1
  local path_json found
  path_json="$(_kv_path_json "${@:3}")" || {
    _kv_report_broken_jq_read kv_has "$1"
    return 2
  }
  _kv_check_object_file "$1" "$path_json" kv_has || return 2
  found="$(_kv_object_has "$1" "$path_json" "$2" kv_has)" || return 2
  [[ $found == true ]]
}

# kv_all - Output all store entries as "key=value" lines
#
# @arg $1 string Store name
# @stdout All entries in "key=value" format
kv_all() {
  local store="$1"

  local -n _kv_buf="_KV_${store}"
  local key
  for key in "${!_kv_buf[@]}"; do
    echo "${key}=${_kv_buf[$key]}"
  done
}
