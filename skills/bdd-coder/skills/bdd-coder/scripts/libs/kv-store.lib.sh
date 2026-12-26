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

# kv_init - Register schema for a store and initialize with default values
#
# The buffer is emptied, so keys of a previous schema or set before kv_init do not remain.
# It is emptied only after every key is validated: a rejected schema changes nothing.
#
# @arg $1 string Store name
# @arg $2 string Schema string (newline-separated "key|default" entries)
kv_init() {
  local store="$1"
  local schema="$2"

  if [[ -z $schema ]]; then
    echo "Error: kv_init: schema must not be empty" >&2
    return 1
  fi

  # Validate and normalize all keys first (fail fast before mutating state)
  local _kv_init_line _kv_init_key _kv_init_default _key _rc
  local -a _validated_keys=()
  local -a _validated_defaults=()
  while IFS= read -r _kv_init_line; do
    [[ -z $_kv_init_line ]] && continue
    _kv_init_key="${_kv_init_line%%|*}"
    _kv_init_default="${_kv_init_line#*|}"
    [[ $_kv_init_key == "$_kv_init_line" ]] && _kv_init_default=""

    local _normalized_key
    _normalized_key="$(_kv_normalize_key "$_kv_init_key")" || return 1
    _validated_keys+=("$_normalized_key")
    _validated_defaults+=("$_kv_init_default")
  done <<< "$schema"

  # Register schema array: _KV_SCHEMA_<store>[key]=default
  declare -Ag "_KV_SCHEMA_${store}"
  local -n _kv_schema_ref="_KV_SCHEMA_${store}"
  for _key in "${!_kv_schema_ref[@]}"; do
    unset "_kv_schema_ref[$_key]"
  done
  local i
  for i in "${!_validated_keys[@]}"; do
    _kv_schema_ref["${_validated_keys[$i]}"]="${_validated_defaults[$i]}"
  done

  # Register schema (mark store as initialized)
  _KV_SCHEMA["$store"]="$store"

  declare -Ag "_KV_${store}"
  local -n _kv_buf="_KV_${store}"
  _kv_buf=()
  _kv_reset_defaults "$store"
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
}

# kv_reset - Restore every schema key of a registered store to its default value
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
}

# _kv_normalize_filename - Derive stem from a basename for .kv file naming
#
# @arg $1 string Basename of a file (no directory component)
#               e.g. "kv.json"       → "kv"
#                    "session"       → "session"
#                    ".project"      → ".project"
#                    ".project.json" → ".project"
# @stdout Stem (basename without extension, dot-files preserve leading dot)
_kv_normalize_filename() {
  local base="$1"
  local stem

  if [[ -z $base ]]; then
    printf 'Error: _kv_normalize_filename: basename must not be empty\n' >&2
    return 1
  fi

  # Normalize consecutive dots to a single dot (e.g. "a..b..c" → "a.b.c")
  # shellcheck disable=SC2001
  base="$(sed 's/\.\.*/./g' <<< "$base")"

  if [[ ! $base =~ ^[._-]*[A-Za-z][A-Za-z0-9_.-]*$ ]]; then
    printf "Error: _kv_normalize_filename: invalid basename: '%s'\n" "$base" >&2
    return 1
  fi

  if [[ $base == .* ]]; then
    stem="${base%.*}"
    [[ -z $stem ]] && stem="$base" # no extension (e.g. ".project"): keep as-is
  else
    stem="${base%.*}"
  fi
  printf '%s' "$stem"
}

# _kv_file_path - Derive .kv file path from a given path
# @arg $1 string Path (directory/basename; basename's extension is replaced with .kv)
#               e.g. "/foo/bar/kv.json"   → "/foo/bar/kv.kv"
#                    "/foo/bar/session"   → "/foo/bar/session.kv"
#                    "/foo/bar/.project" → "/foo/bar/.project.kv"
# @arg $2 string (optional) Caller name used in the trailing-"/" error message
# @stdout Resolved path with .kv extension
_kv_file_path() {
  local path="$1"
  local dir base stem

  # Normalize Windows backslashes to forward slashes
  path="${path//\\/\/}"

  # Reject paths ending with "/" (no filename component)
  if [[ $path == */ ]]; then
    echo "Error: ${2:-_kv_file_path}: path must not end with '/': '${path}'" >&2
    return 1
  fi

  # Extract basename and derive stem (validate once here)
  base="${path##*/}"
  stem="$(_kv_normalize_filename "$base")" || return 1

  if [[ $path == */* ]]; then
    dir="${path%/*}"
    printf '%s/%s.kv' "$dir" "$stem"
  else
    printf '%s.kv' "$stem"
  fi
}

# kv_store_path - Resolve .kv file path (public API)
#
# If path contains a directory component, replaces the basename's extension with .kv (same rule as _kv_file_path).
# If path is a filename only (no "/"), prepends DECKRD_LOCAL_DATA as the directory.
#
# @arg $1 string Path or filename
# @stdout Resolved .kv file path
# @return 0 on success, 1 on error
kv_store_path() {
  local file
  file="$(_kv_file_path "$1" kv_store_path)" || return 1

  if [[ $file != */* ]]; then
    if [[ -z ${DECKRD_LOCAL_DATA:-} ]]; then
      echo "Error: kv_store_path: DECKRD_LOCAL_DATA is not set" >&2
      return 1
    fi
    file="${DECKRD_LOCAL_DATA}/${file}"
  fi
  printf '%s' "$file"
}

# _kv_json_to_buff - Load a JSON string into a KV buffer
#
# Checks the whole JSON first, then sets each key of the JSON with kv_set. The store is not reset first.
# On a top-level value other than an object, an array or object value (empty ones included), or an unknown key, it fails without changing the store.
# It also fails without changing the store when the jq call that builds the schema key list, or the one that reads the keys and values, exits non-zero.
# The same applies when the reading call exits 0 without writing its end record.
# String values are stored as decoded by jq, except that NUL (the field delimiter) and CR (stripped by jq_read) are removed.
# Keys missing from the JSON keep their current values. Empty-string and null values get the schema default.
# An empty object ({}) sets every schema key to its default ("clear all") and returns 0.
# Caller is responsible for ensuring the string is one valid JSON value.
#
# @arg $1 string Store name
# @arg $2 string JSON string (must be one valid JSON value; the caller rejects several values and empty or whitespace-only input)
# @return 0 on success, 1 on schema error, unknown key, top-level non-object value, array/object value, or a failure of jq while building the schema key list or reading the keys and values (no end record included)
_kv_json_to_buff() {
  local store="$1"
  local json="$2"

  if [[ -z ${_KV_SCHEMA[$store]+set} ]]; then
    echo "Error: _kv_json_to_buff: schema not registered for store '${store}'" >&2
    return 1
  fi

  local -n _kv_schema_chk="_KV_SCHEMA_${store}"

  # Build schema key list as JSON array for unknown-key detection
  local schema_keys_json
  # A here-string, not a pipe: jq can exit before printf finishes, and printf then reports "Broken pipe" on stderr
  if ! schema_keys_json=$(jq_read -Rcs '[split("\n")[] | select(. != "")]' <<< "$(printf '%s\n' "${!_kv_schema_chk[@]}")"); then
    echo "Error: _kv_json_to_buff: jq failed to build the schema key list" >&2
    return 1
  fi

  # Validate keys and read values in a single jq invocation.
  # Each entry is three NUL-terminated fields: error message (empty if valid), key, value.
  # An error is emitted alone, so every check is done before the store changes.
  # jq ends its output with a lone "end" field; the shell adds "loaded" only when jq exits 0.
  # Both are needed: the last reads then leave error=end and k=loaded.
  local error k='' v
  local -a keys=() values=()
  while IFS= read -r -d '' error && IFS= read -r -d '' k && IFS= read -r -d '' v; do
    if [[ -n $error ]]; then
      echo "Error: _kv_json_to_buff: ${error}" >&2
      drain_input
      return 1
    fi
    keys+=("$k")
    values+=("$v")
  done < <(jq_read -j --argjson schema "$schema_keys_json" --arg q "'" '
    def fail(msg): msg, "", "";
    if type != "object" then fail("top-level JSON \(type) is not supported")
    else
      to_entries
      | (map(select(.value | type == "array" or type == "object")) | first) as $bad
      | (map(select(.key as $k | $schema | index($k) | not)) | first) as $unknown
      | if $bad then fail("array or object value for key \($q)\($bad.key)\($q)")
        elif $unknown then fail("unknown key \($q)\($unknown.key)\($q)")
        else .[] | "", .key, (.value | if type == "string" then split("\u0000") | join("") else [.] | @tsv end)
        end
    end, "end" | . + "\u0000"
  ' <<< "$json" && printf 'loaded\0')

  if [[ "${error}:${k}" != "end:loaded" ]]; then
    echo "Error: _kv_json_to_buff: jq failed to read the JSON" >&2
    return 1
  fi

  if ((${#keys[@]} == 0)); then
    kv_reset "$store"
    return
  fi

  local i
  for i in "${!keys[@]}"; do
    # An empty value is omitted from the arguments, so kv_set stores the schema default
    kv_set "$store" "${keys[$i]}" ${values[$i]:+"${values[$i]}"}
  done
}

# kv_load - Load store from file
#
# The file replaces the store contents: a key missing from the file gets its schema default.
# A missing file loads the defaults. A path that exists but is not a regular file (e.g. a directory)
# is an error; a symlink to a regular file counts as a regular file. On any error no value changes.
#
# @arg $1 string Store name
# @arg $2 string Path (directory + basename; .kv extension applied automatically)
# @stderr Error message on failure
# @return 0 on success (including a missing file, which loads the defaults), 1 on unresolvable path, schema error, a path that exists but is not a regular file, invalid JSON, more than one JSON value, file without JSON content (0-byte, only a UTF-8 BOM and/or whitespace, or a truncated UTF-8 BOM), unknown key, top-level non-object value, array/object value, or a failure of jq while building the schema key list or reading the keys and values (no end record included)
kv_load() {
  local store="$1"
  local path="$2"
  local file
  file="$(_kv_file_path "$path")" || return 1

  if [[ -z ${_KV_SCHEMA[$store]+set} ]]; then
    echo "Error: kv_load: schema not registered for store '${store}'" >&2
    return 1
  fi

  if [[ ! -f $file ]]; then
    if [[ -e $file || -L $file ]]; then
      echo "Error: kv_load: not a regular file '${file}'" >&2
      return 1
    fi
    _kv_reset_defaults "$store"
    return 0
  fi

  local count
  if ! count="$(jq_read -s length "$file" 2> /dev/null)"; then
    echo "Error: kv_load: invalid JSON file '${file}'" >&2
    return 1
  fi

  if ((count > 1)); then
    echo "Error: kv_load: more than one JSON value in file '${file}'" >&2
    return 1
  fi

  # jq succeeds on a file without any JSON value, a truncated UTF-8 BOM included
  if ((count == 0)); then
    echo "Error: kv_load: no JSON content in file '${file}'" >&2
    return 1
  fi

  # _kv_json_to_buff keeps the keys missing from the file, so reset first and restore the old values on failure
  local -n _kv_cur="_KV_${store}"
  local -A _kv_prev=()
  local key
  for key in "${!_kv_cur[@]}"; do
    _kv_prev["$key"]="${_kv_cur[$key]}"
  done

  _kv_reset_defaults "$store"
  if ! _kv_json_to_buff "$store" "$(< "$file")"; then
    for key in "${!_kv_prev[@]}"; do
      _kv_cur["$key"]="${_kv_prev[$key]}"
    done
    return 1
  fi
}

# _kv_buff_to_json - Serialize an associative array to compact JSON
#
# Values are passed with `jq --arg`. MSYS2_ARG_CONV_EXCL='*' is set for the jq call only, so Git Bash
# (MSYS) does not turn a value starting with "/" into a Windows path. It is not exported to other calls.
#
# @arg $1 string Store name (nameref target "_KV_<store>")
# @stdout Compact JSON object followed by a newline, with LF line endings
# @return 0 on success, 1 if any jq call fails (the output is then incomplete)
_kv_buff_to_json() {
  local store="$1"
  local -n _kv_buf="_KV_${store}"

  local json='{}'
  local key
  for key in "${!_kv_buf[@]}"; do
    json=$(printf '%s' "$json" | MSYS2_ARG_CONV_EXCL='*' jq_read --arg k "$key" --arg v "${_kv_buf[$key]}" '. + {($k): $v}') || return 1
  done
  printf '%s' "$json" | jq_read -c .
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

# kv_save - Save store contents to file
#
# The JSON is built in a temp file from make_temp_beside (`<target>.tmp.XXXXXX`; the target is the link target
# for a symlink, otherwise the file itself) and moved over it with `mv -f` only when every jq call succeeded. On any failure an existing file stays unchanged and the temp file is removed.
# A path that exists but is not a regular file (e.g. a directory) is an error; a symlink to a regular file counts as a regular file.
# A symlink to a regular file is written through: every link of the chain is kept and the file at its end is replaced.
# A relative link target is resolved against the directory of its link.
# The saved file gets the mode make_temp_beside (mktemp) gives the temp file, not the mode of the file it replaces.
#
# @arg $1 string Store name
# @arg $2 string Path (directory + basename; .kv extension applied automatically)
# @stderr Error message on failure (jq and make_temp_beside (mktemp) messages included)
# @return 0 on success, 1 on unresolvable path, schema error, a path that exists but is not a regular file, or a failure of readlink, make_temp_beside, any jq call (missing jq and argument list too long included) or mv
kv_save() {
  local store="$1"
  local path="$2"
  local file
  file="$(_kv_file_path "$path")" || return 1

  if [[ -z ${_KV_SCHEMA[$store]+set} ]]; then
    echo "Error: kv_save: schema not registered for store '${store}'" >&2
    return 1
  fi

  if [[ ! -f $file && (-e $file || -L $file) ]]; then
    echo "Error: kv_save: not a regular file '${file}'" >&2
    return 1
  fi

  mkdir -p "$(dirname "$file")"
  local dest tmp
  if ! dest="$(_kv_resolve_link "$file")"; then
    echo "Error: kv_save: cannot resolve symlink '${file}'" >&2
    return 1
  fi
  tmp="$(make_temp_beside "$dest")" || return 1
  if ! {
    _kv_buff_to_json "$store" > "$tmp" && mv -f "$tmp" "$dest"
  }; then
    rm -f "$tmp"
    return 1
  fi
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
