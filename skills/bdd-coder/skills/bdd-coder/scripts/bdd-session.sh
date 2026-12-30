#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/bdd-session.sh
# @(#) : bdd-coder session commands
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file bdd-session.sh
# @brief Read and write the deckrd session values bdd-coder needs
# @description
#   Reads session.json and .project.json in DECKRD_LOCAL_DATA (as bootstrap resolves it),
#   and replaces the bdd_coder entry of session.json, only through libs/session.lib.sh.
#   prog, active and get write nothing. set keeps every other key and creates no file.
#
# @example
#   bdd-session.sh prog     # programming language
#   bdd-session.sh active   # active module
#   bdd-session.sh get      # bdd_coder entry as one line of JSON
#   # replace the bdd_coder entry; an omitted or empty option is stored as null
#   bdd-session.sh set --tasklist t.tasklist.md --item L-02 --checklist c.md \
#     --status in-progress --queue '["L-02","L-03"]' --index 0
#
# @exitcode 0 Success, or set without session.json (a warning on stderr)
# @exitcode 1 A wrong command line or option value, a file that cannot be loaded or
#             written, or no jq

#shellcheck disable=SC1091

# No -u: an unbound variable would abort with bash's own message
# before the script prints an error the agent can act on
set -eo pipefail

_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "${_SCRIPT_DIR}/libs/bootstrap.lib.sh"
bootstrap || exit 1
unset _SCRIPT_DIR

. "${DECKRD_LIB_DIR}/utils.lib.sh"
. "${DECKRD_LIB_DIR}/session.lib.sh"
validate_env || exit 1

##
# @description Print the programming language stored in one settings file
#   session_stored_prog counts an unreadable file as holding none, so the file is loaded
#   with session_load first: a bad file is an error. A ":json" key accepts any value type.
# @arg $1 string JSON file path; a missing file holds none
# @stdout The programming language, or nothing
# @stderr The kv_load message for a file that cannot be loaded
# @return 0 on success, 1 if the file cannot be loaded
print_file_prog() {
  session_init bdd_session_prog prog:json
  session_load "$1" bdd_session_prog || return 1
  session_stored_prog "$1"
}

##
# @description `prog`: print the programming language of session.json, else of .project.json
# @stdout The programming language; nothing when neither file holds one
# @return 0 on success, 1 if a file cannot be loaded
cmd_prog() {
  local prog
  prog="$(print_file_prog "${DECKRD_LOCAL_DATA}/session.json")" || return 1
  [[ -n $prog ]] || prog="$(print_file_prog "${DECKRD_LOCAL_DATA}/.project.json")" || return 1
  [[ -z $prog ]] || printf '%s\n' "$prog"
}

##
# @description Print one top-level value of session.json, followed by a newline
#   A missing file or key, an empty string and null print nothing, not even the newline.
# @arg $1 string Schema entry: "key", or "key:json" for the value as compact JSON
# @stdout The value, or nothing
# @return 0 on success, 1 if session.json cannot be loaded
print_session_value() {
  session_init bdd_session_value "$1"
  session_load "${DECKRD_LOCAL_DATA}/session.json" bdd_session_value || return 1
  local value
  value="$(session_get bdd_session_value "${1%:json}")"
  # A ":json" entry holds a stored null as the text "null"; a plain one already holds ""
  [[ $1 == *:json && $value == null ]] && value=''
  [[ -z $value ]] || printf '%s\n' "$value"
}

##
# @description Read the options of set into the caller's associative array "opt"
#   The key is the option name without "--". A later occurrence wins.
#   A word starting with "--" is never taken as a value: the value of the option is missing.
#   A value starting with a single "-" is taken.
# @arg $@ string Options, each followed by its value
# @stderr The unknown argument, or the option without a value
# @return 0 on success, 1 on a wrong command line
parse_set_options() {
  while (($#)); do
    case "$1" in
      --tasklist | --item | --checklist | --status | --queue | --index) ;;
      *)
        echo "Error: set: unknown argument: $1" >&2
        return 1
        ;;
    esac
    if (($# < 2)) || [[ $2 == --* ]]; then
      echo "Error: set: missing value of $1" >&2
      return 1
    fi
    opt["${1#--}"]="$2"
    shift 2
  done
}

##
# @description Print the bdd_coder entry built from the caller's associative array "opt"
#   An empty or missing value is null. updated_at is added (UTC, YYYY-MM-DDTHH:MM:SSZ).
#   --index is checked here as text: jq would accept values such as -1 or 1.5.
#   The literals of --queue are checked first with _kv_has_strict_literals of
#   libs/kv-store.lib.sh: jq would read NaN, Infinity, +1 or 01 and store another value.
# @stdout The entry as one line of JSON
# @stderr The option with a bad value, or the tool that failed while checking --queue
# @return 0 on success, non-zero on a --queue that is not one JSON array, an --index that is
#         not a non-negative integer without a leading 0, or a failure of jq or of a tool
#         of the literal check
print_set_entry() {
  if [[ ! ${opt[index]} =~ ^(0|[1-9][0-9]*)?$ ]]; then
    echo "Error: set: --index is not a non-negative integer" >&2
    return 1
  fi

  local tool
  tool="$(_kv_has_strict_literals "${opt[queue]}")" || {
    if [[ -n $tool ]]; then
      echo "Error: set: '${tool}' failed while checking --queue" >&2
    else
      echo "Error: set: --queue is not a JSON array" >&2
    fi
    return 1
  }

  # shellcheck disable=SC2016 # the names in the filter are jq variables
  MSYS2_ARG_CONV_EXCL='*' jq_read -nc \
    --arg tasklist "${opt[tasklist]}" --arg item "${opt[item]}" \
    --arg checklist "${opt[checklist]}" --arg status "${opt[status]}" \
    --arg queue "${opt[queue]}" --argjson index "${opt[index]:-null}" \
    'def nz: if . == "" then null else . end;
    def array: (try fromjson catch null)
      | if type == "array" then . else "Error: set: --queue is not a JSON array\n" | halt_error(1) end;
    {tasklist: ($tasklist | nz), item: ($item | nz), checklist: ($checklist | nz),
      queue: ($queue | nz | if . == null then . else array end), index: $index,
      status: ($status | nz), updated_at: (now | todateiso8601)}'
}

##
# @description `set`: replace the bdd_coder entry of session.json
#   The arguments are checked first, then the file: session_save would create a missing one.
# @arg $@ string Options: --tasklist, --item, --checklist, --status, --queue (JSON array),
#   --index (integer), each followed by its value
# @stderr A warning when session.json does not exist; nothing is created then
# @return 0 on success or without session.json, 1 on a wrong option or value, or a
#         session.json that cannot be written
cmd_set() {
  local -A opt=()
  parse_set_options "$@" || return 1
  local entry
  entry="$(print_set_entry)" || return 1

  local file="${DECKRD_LOCAL_DATA}/session.json"
  # A directory or a broken symlink is not "missing": session_save rejects it
  if [[ ! -e $file && ! -L $file ]]; then
    echo "Warning: set: no session.json, nothing is stored: ${file}" >&2
    return 0
  fi

  session_init bdd_session_set bdd_coder:json
  session_set bdd_session_set bdd_coder "$entry"
  session_save "$file" bdd_session_set
}

##
# @description Entry point
# @arg $1 string Command: prog, active, get or set
# @arg $@ string Options of set; the other commands take none
# @stderr The usage for no command, an unknown command or an extra argument
# @return The status of the command; 1 on a wrong command line
main() {
  case "${1:-}:$#" in
    prog:1) cmd_prog ;;
    active:1) print_session_value active ;;
    get:1) print_session_value bdd_coder:json ;;
    set:*) cmd_set "${@:2}" ;;
    *)
      echo "Error: usage: bdd-session.sh prog | active | get | set [options]" >&2
      return 1
      ;;
  esac
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
