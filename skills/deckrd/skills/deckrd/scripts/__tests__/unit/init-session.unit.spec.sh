#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/init-session.unit.spec.sh
# @(#) : BDD unit tests for init.sh - init_session function
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# OPTIONS (and OPTIONS_SET) are associative arrays declared by args_init (args.lib.sh); shellcheck
# cannot see that declaration, so it misreads the keys and the assignments.
# shellcheck disable=SC1090,SC2034,SC2154

# ============================================================================
# Test infrastructure
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"
Include "${SHELLSPEC_SPECFILE%/*}/../helpers/init.helper.sh"

# ============================================================================
# Target
# ============================================================================

SCRIPT="${DECKRD_SCRIPTS_DIR}/init.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# --- Constants ---

# New-format session: programming language in prog, document language in lang (INS-12/13)
_SESSION_PROG_LANG_EN='{"active":"core/auth","prog":"go","lang":"en","ai_model":"sonnet","modules":{"core/auth":{}},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# _SESSION_PROG_LANG_EN with a non-default stored model (INS-23/24/25)
_SESSION_PROG_LANG_EN_OPUS="${_SESSION_PROG_LANG_EN/sonnet/opus}"

# Old-format session: programming language stored in lang, no prog key (INS-04/07/14)
_SESSION_OLD_LANG_TS='{"active":"core/auth","lang":"typescript","ai_model":"sonnet","modules":{"core/auth":{}},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# Session with a nested module value and a key init_session does not write (INS-03/06/21/22 and later)
_SESSION_FULL='{"active":"core/auth","prog":"go","lang":"en","ai_model":"opus","modules":{"core/auth":{"completed":["req"]}},"extra":[1,true,null],"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# New-format session without a lang key (INS-05)
_SESSION_PROG_NO_LANG='{"active":null,"prog":"go","ai_model":"sonnet","modules":{},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# Session whose lang is a document language and has no prog key: not migrated (INS-10)
_SESSION_DOC_LANG_ONLY='{"active":null,"lang":"ja","ai_model":"sonnet","modules":{},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# --- Functions ---

##
# @description Create a per-example temp dir and point SESSION_FILE into it.
#   Sets the default OPTIONS used by every case (prog=typescript, ai_model=sonnet,
#   lang=system); OPTIONS_SET[lang] stays unset (args_init), i.e. --lang not given.
#   Examples override what they need.
# @set _SESSION_TMPDIR, SESSION_FILE, OPTIONS[prog|lang|ai_model]
# @return 0
_setup_session() {
  _SESSION_TMPDIR="$(make_spec_tmpdir)"
  SESSION_FILE="${_SESSION_TMPDIR}/session.json"
  OPTIONS[prog]="typescript"
  OPTIONS[lang]="system"
  OPTIONS[ai_model]="sonnet"
}

##
# @description Remove the per-example temp dir created by _setup_session.
# @return 0
_teardown_session() {
  [[ -n "${_SESSION_TMPDIR:-}" && -d "$_SESSION_TMPDIR" ]] && rm -rf "$_SESSION_TMPDIR"
  unset _SESSION_TMPDIR
  return 0
}

##
# @description Set OPTIONS as if --lang was given on the command line.
# @arg $1 string document language (may be empty)
# @return 0
_give_lang() {
  OPTIONS[lang]="$1"
  OPTIONS_SET[lang]=true
}

##
# @description Write a fixture to SESSION_FILE verbatim (no trailing newline).
# @arg $1 string fixture contents (one of the _SESSION_* constants, or "" for an empty file)
# @return 0
_write_session_fixture() {
  printf '%s' "$1" >"$SESSION_FILE"
}

##
# @description List temporary files (session.json.tmp*) left in a directory
#   tree. Searches the directory of SESSION_FILE by default; pass another
#   directory when that one may not exist (e.g. a missing parent directory).
#   Blank output means no leftover tmp file.
# @arg $1 string directory to search (optional, default: dirname of SESSION_FILE)
# @stdout one path per leftover tmp file
# @return 0
_list_session_tmp() {
  find "${1:-${SESSION_FILE%/*}}" -name 'session.json.tmp*' 2>/dev/null
}

##
# @description Print a fixture as compact JSON without the given paths, to compare
#   with `_session_query 'del(...)'`.
# @arg $1 string fixture JSON
# @arg $2 string jq paths to delete (e.g. ".lang, .prog")
# @stdout compact JSON
# @return jq exit code
_fixture_without() {
  printf '%s' "$1" | jq_read -c "del($2)"
}

##
# @description Query SESSION_FILE with jq (compact output, CR stripped).
# @arg ... jq options and filter (the filter last)
# @stdout jq result
# @return jq exit code
_session_query() {
  jq_read -c "$@" "$SESSION_FILE"
}

# ============================================================================
# Tests
# ============================================================================

# init_session creates session.json (prog, optional lang, ai_model, timestamps)
# or keeps an existing one: an old `lang` holding a programming language is
# moved to `prog`, and --lang (OPTIONS_SET[lang]) overwrites `lang`.
# Scenarios: new file, existing file with/without --lang, edge values, and
# write failures (jq / mv / missing directory) that must return 1 with an
# `Error:` line and leave neither a partial session.json nor a tmp file.
Describe "T-CLI-INS: init.sh: init_session"
  Before "_load_script_with_mocks" "init_vars" "args_init" "_setup_session"
  After "_teardown_session"

  # Successful creation and update of session.json
  Describe "When: normal cases"
    It "[Normal] T-CLI-INS-01: new file with --lang -> all keys incl. lang, 'Session created', 0"
      _give_lang "ja"
      _mock_write_json_file_fail
      When call init_session
      The status should equal 0
      The stderr should include "Session created"
      The value "$(_session_query 'keys')" should equal '["active","ai_model","created_at","lang","modules","prog","updated_at"]'
      The value "$(_session_query '[.active, .prog, .lang, .ai_model, .modules]')" should equal '[null,"typescript","ja","sonnet",{}]'
      The value "$(_session_query '[.active, .modules] | map(type)')" should equal '["null","object"]'
      The value "$(_session_query '.created_at == .updated_at')" should equal "true"
      # shellcheck disable=SC2016
      The value "$(_session_query --arg re "$_ISO_UTC_PATTERN" '.created_at | test($re)')" should equal "true"
    End

    It "[Normal] T-CLI-INS-02: new file without --lang -> no lang key, prog from OPTIONS"
      OPTIONS[prog]="go"
      _mock_write_json_file_fail
      When call init_session
      The status should equal 0
      The stderr should include "Session created"
      The value "$(_session_query 'has("lang")')" should equal "false"
      The value "$(_session_query '[.active, .prog, .ai_model, .modules, .created_at, .updated_at] | map(type)')" should equal '["null","string","string","object","string","string"]'
      The value "$(_session_query '.prog')" should equal '"go"'
    End

    It "[Normal] T-CLI-INS-03: existing new-format file with --lang -> lang overwritten, other keys kept, no tmp left"
      _write_session_fixture "$_SESSION_FULL"
      _give_lang "ja"
      _mock_write_json_file_fail
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(_session_query '.lang')" should equal '"ja"'
      The value "$(_session_query 'del(.lang)')" should equal "$(_fixture_without "$_SESSION_FULL" .lang)"
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Normal] T-CLI-INS-04: existing old-format file with --lang -> lang moved to prog, then lang set"
      _write_session_fixture "$_SESSION_OLD_LANG_TS"
      _give_lang "ja"
      When call init_session
      The status should equal 0
      The stderr should include "migrated programming language from 'lang' to 'prog'"
      The stderr should include "Session preserved"
      The value "$(_session_query '[.prog, .lang, .active, .created_at]')" should equal '["typescript","ja","core/auth","2026-01-01T00:00:00Z"]'
    End

    It "[Normal] T-CLI-INS-05: existing file without lang key, with --lang -> lang added"
      _write_session_fixture "$_SESSION_PROG_NO_LANG"
      _give_lang "en"
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(_session_query '[.lang, .prog, .ai_model, .created_at]')" should equal '["en","go","sonnet","2026-01-01T00:00:00Z"]'
    End

    It "[Normal] T-CLI-INS-06: existing new-format file without --lang (OPTIONS_SET[lang] unset) -> file byte-identical, 'Session preserved'"
      _write_session_fixture "$_SESSION_FULL"
      OPTIONS[prog]="rust"
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_FULL"
    End

    It "[Normal] T-CLI-INS-07: existing old-format file without --lang -> lang moved to prog only"
      _write_session_fixture "$_SESSION_OLD_LANG_TS"
      When call init_session
      The status should equal 0
      The stderr should include "migrated programming language from 'lang' to 'prog'"
      The stderr should include "Session preserved"
      The value "$(_session_query '[.prog, has("lang")]')" should equal '["typescript",false]'
      The value "$(_session_query 'del(.prog)')" should equal "$(_fixture_without "$_SESSION_OLD_LANG_TS" .lang)"
    End

    It "[Normal] T-CLI-INS-22: existing file with --ai-model -> ai_model updated, other keys kept"
      _write_session_fixture "$_SESSION_FULL"
      _give_ai_model sonnet
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(_session_query '.ai_model')" should equal '"sonnet"'
      The value "$(_session_query 'del(.ai_model)')" should equal "$(_fixture_without "$_SESSION_FULL" .ai_model)"
    End

    It "[Normal] T-CLI-INS-27: old-format file with --prog, --ai-model and --lang -> migrated, the three updated, other keys kept"
      _write_session_fixture "$_SESSION_OLD_LANG_TS"
      _give_prog "go"
      _give_ai_model opus
      _give_lang "ja"
      _mock_write_json_file_fail
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(_session_query '[.prog, .ai_model, .lang]')" should equal '["go","opus","ja"]'
      The value "$(_session_query 'del(.prog, .ai_model, .lang)')" should equal "$(_fixture_without "$_SESSION_OLD_LANG_TS" '.ai_model, .lang')"
    End
  End

  # Boundary and special values
  Describe "When: edge cases"
    It "[Edge] T-CLI-INS-08: new file with explicit --lang system (the default value) -> lang \"system\" written"
      _give_lang "system"
      When call init_session
      The status should equal 0
      The stderr should include "Session created"
      The value "$(_session_query '.lang')" should equal '"system"'
    End

    It "[Edge] T-CLI-INS-26: new file with an empty --lang value -> lang key holding the string \"\""
      _give_lang ""
      When call init_session
      The status should equal 0
      The stderr should include "Session created"
      The value "$(_session_query '[has("lang"), .lang]')" should equal '[true,""]'
    End

    It "[Edge] T-CLI-INS-09: new file with --lang bash -> lang kept as \"bash\" (not normalized), prog unchanged"
      _give_lang "bash"
      When call init_session
      The status should equal 0
      The stderr should include "Session created"
      The value "$(_session_query '[.lang, .prog]')" should equal '["bash","typescript"]'
    End

    It "[Edge] T-CLI-INS-28: existing file with an empty --lang value -> lang \"\", other keys kept"
      _write_session_fixture "$_SESSION_FULL"
      _give_lang ""
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(_session_query '.lang')" should equal '""'
      The value "$(_session_query 'del(.lang)')" should equal "$(_fixture_without "$_SESSION_FULL" .lang)"
    End

    It "[Edge] T-CLI-INS-10: existing file whose lang is a document language, without --lang -> not migrated, unchanged"
      _write_session_fixture "$_SESSION_DOC_LANG_ONLY"
      When call init_session
      The status should equal 0
      The stderr should not include "migrated"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_DOC_LANG_ONLY"
    End

    It "[Edge] T-CLI-INS-24: existing file without --ai-model (stored model differs from the default) -> file byte-identical"
      _write_session_fixture "$_SESSION_PROG_LANG_EN_OPUS"
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_PROG_LANG_EN_OPUS"
    End

    It "[Edge] T-CLI-INS-25: existing file with explicit --ai-model sonnet (the default value) -> stored model replaced"
      _write_session_fixture "$_SESSION_PROG_LANG_EN_OPUS"
      _give_ai_model sonnet
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(_session_query '.ai_model')" should equal '"sonnet"'
    End

    It "[Normal] T-CLI-INS-21: existing file with explicit --prog -> prog updated, other keys kept"
      _write_session_fixture "$_SESSION_FULL"
      _give_prog "rust"
      When call init_session
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(_session_query '.prog')" should equal '"rust"'
      The value "$(_session_query 'del(.prog)')" should equal "$(_fixture_without "$_SESSION_FULL" .prog)"
    End
  End

  # Write failures (existing and new session.json)
  Describe "When: error cases"
    It "[Error] T-CLI-INS-11: existing empty file with --lang -> migration fails, 1, lang not written"
      _write_session_fixture ""
      _give_lang "ja"
      When call init_session
      The status should equal 1
      The stderr should include "Error: session_lang_migration_needed: not a JSON object"
      The stderr should not include "Session preserved"
      The contents of file "$SESSION_FILE" should equal ""
      The value "$(_list_session_tmp)" should be blank
      The stderr should not include "Session created"
    End

    Describe "Given: an existing session.json that is not a JSON object"
      Parameters
        "01" '{"prog":' _give_lang     "ja"   "invalid JSON with --lang"
        "02" '[]'       _give_ai_model "opus" "an array with --ai-model"
      End

      It "[Error] T-CLI-INS-29-$1: $5 -> 1, Error:, file unchanged, no tmp left"
        _write_session_fixture "$2"
        "$3" "$4"
        When call init_session
        The status should equal 1
        The stderr should include "Error: session_lang_migration_needed: not a JSON object:"
        The stderr should not include "Session created"
        The stderr should not include "Session preserved"
        The contents of file "$SESSION_FILE" should equal "$2"
        The value "$(_list_session_tmp)" should be blank
      End
    End

    It "[Error] T-CLI-INS-12: existing file, jq fails on the lang write -> 1, Error:, file unchanged, no tmp left"
      _write_session_fixture "$_SESSION_PROG_LANG_EN"
      _give_lang "ja"
      _mock_jq_read_fail_on "lang"
      When call init_session
      The status should equal 1
      The stderr should include "Error: init_session:"
      The stderr should not include "Session preserved"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_PROG_LANG_EN"
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Error] T-CLI-INS-13: existing file, mv fails on the lang write -> 1, Error:, file unchanged, no tmp left"
      _write_session_fixture "$_SESSION_PROG_LANG_EN"
      _give_lang "ja"
      _mock_mv_fail
      When call init_session
      The status should equal 1
      The stderr should include "Error: init_session: failed to write lang: ${SESSION_FILE}"
      The stderr should not include "Session preserved"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_PROG_LANG_EN"
      The value "$(_list_session_tmp)" should be blank
      The stderr should not include "Session created"
    End

    It "[Error] T-CLI-INS-23: existing file, mv fails on the ai_model write -> 1, Error:, file unchanged, no tmp left"
      _write_session_fixture "$_SESSION_PROG_LANG_EN"
      _give_ai_model opus
      _mock_mv_fail
      When call init_session
      The status should equal 1
      The stderr should include "Error: session_set_ai_model: failed to write:"
      The stderr should not include "Session preserved"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_PROG_LANG_EN"
      The value "$(_list_session_tmp)" should be blank
      The stderr should not include "Session created"
    End

    It "[Error] T-CLI-INS-14: existing old-format file, mv fails on the migration -> 1, Error:, neither prog nor lang written, no tmp left"
      _write_session_fixture "$_SESSION_OLD_LANG_TS"
      _give_lang "ja"
      _mock_mv_fail
      When call init_session
      The status should equal 1
      The stderr should include "Error: session_migrate_lang_to_prog: failed to write:"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_OLD_LANG_TS"
      The value "$(_list_session_tmp)" should be blank
      The stderr should not include "Session created"
      The stderr should not include "Session preserved"
    End

    It "[Error] T-CLI-INS-15: new file, jq fails on the create -> 1, Error:, no 'Session created', no file, no tmp left"
      _give_lang "ja"
      _mock_jq_read_fail_on "-nc"
      When call init_session
      The status should equal 1
      The stderr should include "Error: init_session: failed to write: ${SESSION_FILE}"
      The stderr should not include "Session created"
      The path "$SESSION_FILE" should not be exist
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Error] T-CLI-INS-16: new file, mv fails -> 1, Error:, no 'Session created', no file, no tmp left"
      _give_lang "ja"
      _mock_mv_fail
      When call init_session
      The status should equal 1
      The stderr should include "Error: init_session: failed to write: ${SESSION_FILE}"
      The stderr should not include "Session created"
      The path "$SESSION_FILE" should not be exist
      The value "$(_list_session_tmp)" should be blank
      The stderr should not include "Session preserved"
    End

    It "[Error] T-CLI-INS-17: new file, parent directory missing -> 1, Error:, no 'Session created', no tmp left"
      SESSION_FILE="${_SESSION_TMPDIR}/missing-dir/session.json"
      When call init_session
      The status should equal 1
      The stderr should include "Error: init_session: failed to write: ${SESSION_FILE}"
      The stderr should not include "Session created"
      The path "${_SESSION_TMPDIR}/missing-dir" should not be exist
      The value "$(_list_session_tmp "$_SESSION_TMPDIR")" should be blank
    End

    It "[Error] T-CLI-INS-31: new file, parent is a regular file -> 1, Error:, parent unchanged, no tmp left"
      printf '%s' "keep" >"${_SESSION_TMPDIR}/blocker"
      SESSION_FILE="${_SESSION_TMPDIR}/blocker/session.json"
      When call init_session
      The status should equal 1
      The stderr should include "Error: init_session: failed to write: ${SESSION_FILE}"
      The stderr should not include "Session created"
      The stderr should not include "Session preserved"
      The contents of file "${_SESSION_TMPDIR}/blocker" should equal "keep"
      The value "$(_list_session_tmp "$_SESSION_TMPDIR")" should be blank
    End

    It "[Error] T-CLI-INS-18: SESSION_FILE is a directory -> 1, Error:, no 'Session created', directory unchanged, no tmp left"
      mkdir "$SESSION_FILE"
      _give_lang "ja"
      When call init_session
      The status should equal 1
      The stderr should include "Error: init_session: failed to write: ${SESSION_FILE}"
      The stderr should not include "Session created"
      The path "$SESSION_FILE" should be directory
      The value "$(ls -A "$SESSION_FILE")" should be blank
      The value "$(_list_session_tmp "$_SESSION_TMPDIR")" should be blank
      The value "$(_list_session_tmp "$SESSION_FILE")" should be blank
      The stderr should not include "Session preserved"
    End
  End
End
