#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/helpers/init.helper.sh
# @(#) : shared helpers for the init.sh unit specs
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# Include it from a spec that sets SCRIPT (path of init.sh). Holds no assertion.

# OPTIONS (and OPTIONS_SET) are declared by args_init (args.lib.sh), which shellcheck cannot see
# shellcheck disable=SC1090,SC2034,SC2154

# ISO 8601 UTC timestamp pattern of created_at / updated_at
_ISO_UTC_PATTERN='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$'

##
# @description Source init.sh with environment validators stubbed out.
#   init.sh guards main() with BASH_SOURCE, so sourcing only defines functions.
# @return 0
_load_script_with_mocks() {
  # shellcheck disable=SC2329
  validate_env() { return 0; }
  export -f validate_env

  # shellcheck disable=SC2329
  validate_ai_model() { return 0; }
  export -f validate_ai_model

  . "$SCRIPT"
}

##
# @description Replace jq_read with a stub that fails only for one kind of call.
#   A call whose arguments contain the given token returns 1 without output;
#   every other call runs the real jq, so the reads before the write still work
#   and only the targeted write fails.
# @arg $1 string argument token that selects the failing call (e.g. "-nc", "lang")
# @return 0
_mock_jq_read_fail_on() {
  _JQ_READ_FAIL_TOKEN="$1"
  # shellcheck disable=SC2329
  jq_read() {
    local arg
    for arg in "$@"; do
      [[ $arg == "$_JQ_READ_FAIL_TOKEN" ]] && return 1
    done
    (
      set -o pipefail
      "${jqexe:-jq}" "$@" | tr -d '\r'
    )
  }
}

##
# @description Replace mv with a stub that always fails (a shell function
#   shadows the external command for the rest of the example).
# @return 0
_mock_mv_fail() {
  # shellcheck disable=SC2329
  mv() { return 1; }
}

##
# @description Replace write_json_file (utils.lib.sh) with a stub that always fails,
#   so that a passing example proves the write goes through kv_* / session_*.
# @return 0
_mock_write_json_file_fail() {
  # shellcheck disable=SC2329
  write_json_file() { return 1; }
}

##
# @description Set OPTIONS as if --prog was given on the command line.
# @arg $1 string programming language
# @return 0
_give_prog() {
  OPTIONS[prog]="$1"
  OPTIONS_SET[prog]=true
}

##
# @description Set OPTIONS as if --ai-model was given on the command line.
# @arg $1 string AI model identifier
# @return 0
_give_ai_model() {
  OPTIONS[ai_model]="$1"
  OPTIONS_SET[ai_model]=true
}
