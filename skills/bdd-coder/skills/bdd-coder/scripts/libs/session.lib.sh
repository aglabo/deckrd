#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/libs/session.lib.sh - Session data management
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/libs/session.lib.sh"

if [[ -n ${_SESSION_LOADED:-} ]]; then
  return 0
fi
readonly _SESSION_LOADED=1

# Private kv store of the lang -> prog migration; the name must not match a caller's buffer
readonly _SESSION_MIGRATION_STORE="_session_migration"
# Private kv store of session_stored_prog
readonly _SESSION_PROG_STORE="_session_prog"
# Private kv store of session_set_prog
readonly _SESSION_SET_PROG_STORE="_session_set_prog"
# Private kv store of session_set_ai_model
readonly _SESSION_SET_AI_MODEL_STORE="_session_set_ai_model"

# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/kv-store.lib.sh"

# Load utils for SUPPORTED_LANGUAGES (what counts as a language)
# shellcheck source=skills/deckrd/skills/deckrd/scripts/libs/utils.lib.sh
# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/utils.lib.sh"

# session_init - Register schema for a buffer and initialize with defaults
#
# @arg $1 string Buffer name (store name)
# @arg $2 string Schema string
session_init() {
  local buffer="$1"
  local schema="$2"
  kv_init "$buffer" "$schema"
}

# session_load - Load session from a file into buffer
#
# kv_load reads the file at the given path as is: the extension is not replaced. session_save writes
# the path it is given, so pass the same path to load a saved session.
# A missing file, or a segment path that does not exist, loads all schema defaults and succeeds; the
# file is not created or changed. The file content is a JSON object. Keys outside the schema are
# ignored. Each segment is forwarded unaltered as one literal key name.
#
# @arg $1 string File path
# @arg $2 string Buffer name (store name)
# @arg $@ string (optional, from $3) Segments: key names walked from the top-level object to the object
#              to load. No segment: the top-level object is loaded
# @return 0 on success (including a missing file or segment path, which loads the defaults), 1 on any kv_load error (schema error, not a regular file, invalid JSON, no JSON content, non-object value on the segment path, or unsupported value). On failure neither the buffer nor the file changes
session_load() {
  local file="$1"
  local buffer="$2"

  if [[ -z ${_KV_SCHEMA[$buffer]+set} ]]; then
    echo "Error: session_load: schema not registered for buffer '${buffer}'" >&2
    return 1
  fi

  kv_load "$buffer" "$file" "${@:3}"
}

# session_save - Save buffer contents to a file
#
# kv_save writes the file at the given path as is: the extension is not replaced. A missing file, its
# parent directories and the objects on the segment path are created. Keys of an existing file outside
# the schema are preserved. Each segment is forwarded unaltered as one literal key name.
#
# @arg $1 string File path
# @arg $2 string Buffer name (store name)
# @arg $@ string (optional, from $3) Segments: key names walked from the top-level object to the object
#              to merge into. No segment: the top-level object
# @return 0 on success, 1 on any kv_save error (schema error, invalid JSON, non-object value at the top level or on the segment path, etc.). The file is then left unchanged
session_save() {
  local file="$1"
  local buffer="$2"
  kv_save "$buffer" "$file" "${@:3}"
}

# session_get - Get value from buffer
#
# @arg $1 string Buffer name (store name)
# @arg $2 string Key name
# @stdout Value (empty string if key not found)
session_get() {
  local buffer="$1"
  local key="$2"
  kv_get "$buffer" "$key"
}

# session_set - Set value in buffer
#
# An omitted value (decided by argument count) stores the key's schema default.
# An explicit "" stores the empty string.
#
# @arg $1 string Buffer name (store name)
# @arg $2 string Key name
# @arg $3 string Value (optional)
session_set() {
  local buffer="$1"
  local key="$2"
  if (($# < 3)); then
    kv_set "$buffer" "$key"
  else
    kv_set "$buffer" "$key" "$3"
  fi
}

# _session_is_present_string - Tell whether a JSON text is a non-empty string
#
# @arg $1 string JSON text a ":json" key of a store holds (empty when the key is missing)
# @return 0 if it is a non-empty string, 1 otherwise
_session_is_present_string() {
  [[ $1 == '"'?*'"' ]]
}

# _session_is_legacy_lang - Tell whether a `lang` value is a legacy programming language
#
# The value is the compact JSON text a ":json" key of a store holds, so only a string that
# exactly equals a name matches: an array, an object or a string with a CR does not.
# The names are the supported languages plus `bash` (an alias of shell): the single allow
# list of the lang -> prog migration.
#
# @arg $1 string JSON text of `lang` (empty when the key is missing)
# @return 0 if it is a legacy programming language, 1 otherwise
_session_is_legacy_lang() {
  local lang
  for lang in "${SUPPORTED_LANGUAGES[@]}" bash; do
    [[ $1 == "\"${lang}\"" ]] && return 0
  done
  return 1
}

# session_lang_migration_needed - Tell whether session.json needs the lang -> prog migration
#
# Migration is needed when the file is a JSON object whose `prog` is absent (missing,
# null, "" or not a string) and its `lang` is exactly one of typescript / go / python /
# rust / shell / bash.
# The file is loaded once into the private store _SESSION_MIGRATION_STORE, whose schema
# holds only `prog` and `lang`, both ":json" (a plain key fails the load on an array or
# object value and strips CR). After a return value of 0 or 1 the store holds them.
# The load follows kv_load, so a BOM, invalid UTF-8 or a literal such as NaN is rejected.
# The kv_load message is replaced by the line of this function.
# Read-only: the file is never modified and nothing is printed on stdout.
#
# @arg $1 string session.json file path
# @stderr One `Error:` line when the return value is 2
# @return 0 if migration is needed, 1 if the file is a JSON object that needs no
#         migration, 2 if the file is missing or cannot be loaded as a JSON object
#         (including an empty file)
session_lang_migration_needed() {
  local file="$1"

  if [[ ! -f $file ]]; then
    echo "Error: session_lang_migration_needed: file not found: ${file}" >&2
    return 2
  fi

  session_init "$_SESSION_MIGRATION_STORE" $'prog:json\nlang:json'
  if ! session_load "$file" "$_SESSION_MIGRATION_STORE" 2> /dev/null; then
    echo "Error: session_lang_migration_needed: not a JSON object: ${file}" >&2
    return 2
  fi

  _session_is_present_string "$(session_get "$_SESSION_MIGRATION_STORE" prog)" && return 1
  _session_is_legacy_lang "$(session_get "$_SESSION_MIGRATION_STORE" lang)"
}

# session_migrate_lang_to_prog - Move a programming language from `lang` to `prog`
#
# When session_lang_migration_needed says so, takes the store it loaded, copies `lang` to
# `prog`, marks `lang` with kv_unset and saves once with session_save, keeping other keys.
# Otherwise the file is untouched.
# The write follows kv_save: the file is compact JSON and a symlink is written through.
# The kv_save message is replaced by the line of this function.
#
# @arg $1 string session.json file path
# @stderr One notice line when the file is migrated; an `Error:` line on failure
# @return 0 on migration or no-op, 1 if the file is missing, is not a JSON object
#         (including an empty file), or cannot be written
session_migrate_lang_to_prog() {
  local file="$1"
  local rc=0

  # The predicate prints the `Error:` line itself when it returns 2
  session_lang_migration_needed "$file" || rc=$?
  case "$rc" in
    0) ;;
    1) return 0 ;;
    *) return 1 ;;
  esac

  local store="$_SESSION_MIGRATION_STORE"
  session_set "$store" prog "$(session_get "$store" lang)"
  kv_unset "$store" lang
  if ! session_save "$file" "$store" 2> /dev/null; then
    echo "Error: session_migrate_lang_to_prog: failed to write: ${file}" >&2
    return 1
  fi
  echo "session: migrated programming language from 'lang' to 'prog' in ${file}" >&2
}

# session_stored_prog - Print the programming language stored in a JSON settings file
#
# A non-empty string `prog` is printed as is; a `prog` that decodes to empty (only newlines,
# CR or NUL) prints nothing. Read-only.
# The file is read with session_load into the private store _SESSION_PROG_STORE: once as
# ":json" to tell whether `prog` holds a string, and once to decode it. The load follows
# kv_load, so a file with a BOM, invalid UTF-8 or a literal such as NaN holds none. The
# kv_load message is not shown.
#
# @arg $1 string JSON file path (.project.json)
# @stdout The programming language, or nothing when the file holds none
# @return 0 always (an unreadable file counts as holding none)
session_stored_prog() {
  session_init "$_SESSION_PROG_STORE" prog:json
  session_load "$1" "$_SESSION_PROG_STORE" 2> /dev/null || return 0
  _session_is_present_string "$(session_get "$_SESSION_PROG_STORE" prog)" || return 0

  # A plain key decodes the string
  session_init "$_SESSION_PROG_STORE" prog
  session_load "$1" "$_SESSION_PROG_STORE" 2> /dev/null || return 0
  local prog
  prog="$(session_get "$_SESSION_PROG_STORE" prog)"
  [[ -z $prog ]] || printf '%s\n' "$prog"
}

# _session_save_prog - Write `prog` of session.json and delete the legacy `lang` it replaces
#
# @arg $1 string session.json file path
# @arg $2 string Value to set as `prog` (stored as given)
# @arg $3 int Return value of session_lang_migration_needed (0: `lang` is deleted too)
# @return 0 on success, 1 if the write fails
_session_save_prog() {
  local store="$_SESSION_SET_PROG_STORE"

  # kv_save writes every declared key, so `lang` is declared only to delete it
  local schema='prog'
  (($3 != 0)) || schema+=$'\nlang:json'
  session_init "$store" "$schema"
  session_set "$store" prog "$2"
  (($3 != 0)) || kv_unset "$store" lang

  session_save "$1" "$store" 2> /dev/null
}

# session_set_prog - Set `prog` in an existing session.json, keeping other keys
#
# A legacy programming-language `lang` (see session_lang_migration_needed) is deleted in
# the same write, so it is not read as a document language; the given value, not the old
# `lang`, becomes `prog`. A `lang` such as `ja`, or any `lang` next to an existing `prog`,
# is kept.
# Does nothing when the file does not exist.
# The file is read by session_lang_migration_needed and written once with session_save
# through the private store _SESSION_SET_PROG_STORE.
# The load follows kv_load, so a BOM, invalid UTF-8 or a literal such as NaN is rejected.
# The write follows kv_save: the file is compact JSON and a symlink is written through.
# The kv_load and kv_save messages are replaced by the line of this function.
#
# @arg $1 string session.json file path
# @arg $2 string programming language
# @stderr An `Error:` line when the file is not a JSON object, is empty, or the write fails
# @return 0 on success or when the file is missing, 1 if the file is not a JSON object,
#         is empty, or the write fails
session_set_prog() {
  local file="$1"
  local prog="$2"
  [[ -f $file ]] || return 0

  local rc=0
  session_lang_migration_needed "$file" 2> /dev/null || rc=$?
  if ((rc == 2)) || ! _session_save_prog "$file" "$prog" "$rc"; then
    echo "Error: session_set_prog: failed to write: ${file}" >&2
    return 1
  fi
}

# session_set_ai_model - Set `ai_model` in a session.json, keeping other keys
#
# Does nothing when the file does not exist. The file is written once with session_save
# through the private store _SESSION_SET_AI_MODEL_STORE, whose schema holds only `ai_model`.
# The write follows kv_save: a file that is not a JSON object (`null` and an empty file
# included) or that has a BOM, invalid UTF-8 or a literal such as NaN is rejected, the
# result is compact JSON and a symlink is written through. The kv_save message is replaced
# by the line of this function.
#
# @arg $1 string session.json file path
# @arg $2 string AI model identifier (stored as given)
# @stderr An `Error:` line when the file is not a JSON object or the write fails
# @return 0 on success or when the file is missing, 1 if the file is not a JSON object
#         or the write fails
session_set_ai_model() {
  local file="$1"
  local model="$2"
  [[ -f $file ]] || return 0

  session_init "$_SESSION_SET_AI_MODEL_STORE" ai_model
  session_set "$_SESSION_SET_AI_MODEL_STORE" ai_model "$model"
  if ! session_save "$file" "$_SESSION_SET_AI_MODEL_STORE" 2> /dev/null; then
    echo "Error: session_set_ai_model: failed to write: ${file}" >&2
    return 1
  fi
}
