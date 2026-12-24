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

# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/kv-store.lib.sh"

# Load utils for jq_read / write_json_file (the lang -> prog migration functions read
# and rewrite session.json directly) and SUPPORTED_LANGUAGES (what counts as a language)
# shellcheck source=skills/deckrd/skills/deckrd/scripts/libs/utils.lib.sh
# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/utils.lib.sh"

# SESSION_SCHEMA - compatibility shim: exposes _KV_SCHEMA as SESSION_SCHEMA
# This allows existing code that checks SESSION_SCHEMA[$buffer] to work.
# shellcheck disable=SC2034
declare -n SESSION_SCHEMA="_KV_SCHEMA"

# session_init - Register schema for a buffer and initialize with defaults
#
# @arg $1 string Buffer name (store name)
# @arg $2 string Schema string
session_init() {
  local buffer="$1"
  local schema="$2"
  kv_init "$buffer" "$schema"
}

# session_load - Load session from the .kv store derived from a path into buffer
#
# The store file is not the given path itself: kv_load replaces the extension of the path's
# basename with `.kv` (`<dir>/session.json` -> `<dir>/session.kv`), or appends `.kv` when the
# basename has no extension (`<dir>/session` -> `<dir>/session.kv`). A JSON file at the given
# path is never read. A missing `.kv` store leaves the schema defaults and succeeds. The
# `.kv` store content is a JSON object.
#
# @arg $1 string Path whose basename (extension replaced with `.kv`) names the store file
# @arg $2 string Buffer name (store name)
# @return 0 on success (including a missing .kv store, which loads the defaults), 1 on any kv_load error (schema error, invalid JSON in the .kv store, no JSON content, unknown key, or unsupported value)
session_load() {
  local file="$1"
  local buffer="$2"

  if [[ -z ${_KV_SCHEMA[$buffer]+set} ]]; then
    echo "Error: session_load: schema not registered for buffer '${buffer}'" >&2
    return 1
  fi

  kv_load "$buffer" "$file"
}

# session_save - Save buffer contents to the .kv store derived from a path
#
# The store file is not the given path itself: kv_save replaces the extension of the path's
# basename with `.kv` (`<dir>/session.json` -> `<dir>/session.kv`), or appends `.kv` when the
# basename has no extension (`<dir>/session` -> `<dir>/session.kv`). No file is created at the
# given path. Missing parent directories are created.
#
# @arg $1 string Path whose basename (extension replaced with `.kv`) names the store file
# @arg $2 string Buffer name (store name)
# @return 0 on success
session_save() {
  local file="$1"
  local buffer="$2"
  kv_save "$buffer" "$file"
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

# _session_legacy_langs_json - Print the programming languages a legacy `lang` may hold
#
# The supported languages plus `bash` (an alias of shell), as a JSON array. The single
# allow list of the lang -> prog migration, shared by every function that applies it.
#
# @stdout JSON array of strings
_session_legacy_langs_json() {
  local langs
  langs="$(printf '"%s",' "${SUPPORTED_LANGUAGES[@]}" bash)"
  printf '[%s]\n' "${langs%,}"
}

# _session_legacy_lang_jq - Print the jq condition "`lang` is a legacy programming language"
#
# True when `prog` is absent and `lang` is on the allow list. `prog` is absent when it is
# missing, null, "" or any non-string value. The single definition shared by
# session_lang_migration_needed, session_set_prog and module.sh update_session; the
# caller must pass `--argjson langs "$(_session_legacy_langs_json)"` to jq.
#
# @stdout jq boolean expression evaluated against the session object
_session_legacy_lang_jq() {
  # shellcheck disable=SC2016
  printf '%s\n' '((.prog | type == "string" and . != "") | not) and (.lang | IN($langs[]))'
}

# session_lang_migration_needed - Tell whether session.json needs the lang -> prog migration
#
# Migration is needed when the file is a JSON object whose `prog` is absent (missing,
# null, "" or not a string; see _session_legacy_lang_jq) and its `lang` is exactly one
# of typescript / go / python / rust / shell / bash.
# Read-only: the file is never modified and nothing is printed on stdout.
#
# @arg $1 string session.json file path
# @stderr One `Error:` line when the return value is 2
# @return 0 if migration is needed, 1 if the file is a JSON object that needs no
#         migration, 2 if the file is missing or is not a JSON object (including
#         an empty file)
session_lang_migration_needed() {
  local file="$1"

  if [[ ! -f $file ]]; then
    echo "Error: session_lang_migration_needed: file not found: ${file}" >&2
    return 2
  fi

  local verdict langs check
  langs="$(_session_legacy_langs_json)"
  check="if type != \"object\" then error(\"not an object\")
    elif $(_session_legacy_lang_jq) then \"migrate\"
    else \"skip\" end"

  # An empty file makes jq print nothing and succeed, so it falls into `*` too
  verdict="$(jq_read -r --argjson langs "$langs" "$check" "$file" 2> /dev/null)"
  case "$verdict" in
    migrate) return 0 ;;
    skip) return 1 ;;
    *)
      echo "Error: session_lang_migration_needed: not a JSON object: ${file}" >&2
      return 2
      ;;
  esac
}

# session_migrate_lang_to_prog - Move a programming language from `lang` to `prog`
#
# When session_lang_migration_needed says so, moves `lang` to `prog` through
# write_json_file, keeping other keys. Otherwise the file is untouched.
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

  if ! write_json_file "$file" '(. + {prog: .lang}) | del(.lang)' "$file"; then
    echo "Error: session_migrate_lang_to_prog: failed to write: ${file}" >&2
    return 1
  fi
  echo "session: migrated programming language from 'lang' to 'prog' in ${file}" >&2
}

# session_migrate_language_to_prog - Carry an old `language` key to `prog`
#
# Older session.json files store the programming language in `language`. For a JSON
# object holding that key:
#
#   - A non-empty string `prog` wins (null or "" counts as absent): `language` is deleted.
#   - Without `prog`, a supported `language` (see session_stored_prog; bash -> shell)
#     becomes `prog` and `language` is deleted.
#   - Without `prog`, an unsupported non-empty string `language` is not carried over:
#     nothing is written, so the value stays for the user to fix.
#   - A `language` that is not a non-empty string is deleted without creating `prog`.
#
# Other keys are kept. The write goes through write_json_file. Without a `language`
# key, or when the file is missing, nothing is written.
#
# @arg $1 string session.json file path
# @stderr A `Warning:` line naming the value when `language` is not supported; an
#         `Error:` line when the file is not a JSON object or cannot be written
# @return 0 on migration or no-op (including an unsupported `language`), 1 if the file
#         is not a JSON object or the write fails
session_migrate_language_to_prog() {
  local file="$1"
  [[ -f $file ]] || return 0

  local verdict prog filter='del(.language)'
  verdict="$(jq_read -r 'if type != "object" then error("not an object")
    elif has("language") | not then "none"
    elif (.prog | type == "string" and . != "") then "drop"
    elif (.language | type == "string" and . != "") then "carry"
    else "drop" end' "$file" 2> /dev/null)" || verdict=""
  case "$verdict" in
    none) return 0 ;;
    drop) ;;
    carry)
      # Nothing printed means unsupported; session_stored_prog has already warned
      prog="$(session_stored_prog "$file")"
      [[ -n $prog ]] || return 0
      # shellcheck disable=SC2016
      filter='.prog = $prog | del(.language)'
      ;;
    *)
      echo "Error: session_migrate_language_to_prog: not a JSON object: ${file}" >&2
      return 1
      ;;
  esac

  write_json_file "$file" --arg prog "${prog:-}" "$filter" "$file" || {
    echo "Error: session_migrate_language_to_prog: failed to write: ${file}" >&2
    return 1
  }
}

# session_stored_prog - Print the programming language stored in a JSON settings file
#
# A non-empty string `prog` is printed as is. Otherwise an old non-empty string
# `language` is normalized with normalize_language and printed only when the result
# is in SUPPORTED_LANGUAGES. Read-only.
#
# @arg $1 string JSON file path (.project.json)
# @stdout The programming language, or nothing when the file holds none
# @stderr A `Warning:` line naming the value when `language` is not supported
# @return 0 always (an unreadable file counts as holding none)
session_stored_prog() {
  local file="$1" prog language
  prog="$(jq_read -r '.prog | select(type == "string" and . != "")' "$file" 2> /dev/null)" || prog=""
  if [[ -n $prog ]]; then
    printf '%s\n' "$prog"
    return 0
  fi
  language="$(jq_read -r '.language | select(type == "string" and . != "")' "$file" 2> /dev/null)" || language=""
  [[ -n $language ]] || return 0
  prog="$(normalize_language "$language")"
  if validate_language "$prog"; then
    printf '%s\n' "$prog"
  else
    echo "Warning: unsupported language '${language}' in ${file} is not carried over to prog" >&2
  fi
}

# session_set_prog - Set `prog` in an existing session.json, keeping other keys
#
# An old `language` key is deleted (the given value wins). A legacy programming-language
# `lang` (see session_lang_migration_needed) is deleted in the same write, so it is not
# read as a document language; the given value, not the old `lang`, becomes `prog`.
# A `lang` such as `ja`, or any `lang` next to an existing `prog`, is kept.
# Does nothing when the file does not exist. The write goes through write_json_file.
#
# @note A 0-byte or whitespace-only file gives no jq output, so write_json_file fails and
#       the file is left as it was.
# @arg $1 string session.json file path
# @arg $2 string programming language
# @stderr An `Error:` line when the file is not a JSON object, is empty, or the write fails
# @return 0 on success or when the file is missing, 1 if the file is not a JSON object,
#         is empty, or the write fails
session_set_prog() {
  local file="$1"
  local prog="$2"
  [[ -f $file ]] || return 0
  local langs filter
  langs="$(_session_legacy_langs_json)"
  filter="(if $(_session_legacy_lang_jq) then del(.lang) else . end)
    | .prog = \$prog | del(.language)"
  write_json_file "$file" --arg prog "$prog" --argjson langs "$langs" "$filter" "$file" || {
    echo "Error: session_set_prog: failed to write: ${file}" >&2
    return 1
  }
}

# session_set_ai_model - Set `ai_model` in a session.json, keeping other keys
#
# The write goes through write_json_file. The content must be a JSON object: jq would
# turn `null` into an object on assignment, so the type is checked first.
# Does nothing when the file does not exist.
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
  # shellcheck disable=SC2016
  local filter='if type == "object" then .ai_model = $model else error("not a JSON object") end'
  write_json_file "$file" --arg model "$model" "$filter" "$file" || {
    echo "Error: session_set_ai_model: failed to write: ${file}" >&2
    return 1
  }
}
