#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/__tests__/unit/init-write-project.unit.spec.sh
# @(#) : BDD unit tests for init.sh - write_project function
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

# ============================================================================
# Target
# ============================================================================

SCRIPT="${DECKRD_SCRIPTS_DIR}/init.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# --- Constants ---

# ISO 8601 UTC timestamp pattern written by write_project (created_at / updated_at)
_ISO_UTC_PATTERN='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$'

# The exact key set of .project.json, as printed by `jq -c keys` (sorted)
_PROJECT_KEYS='["ai_model","created_at","prog","project","project_type","updated_at"]'

# Existing new-format file: programming language in prog (WPJ-02)
_PROJECT_NEW_FORMAT='{"project":"old","project_type":"lib","prog":"rust","ai_model":"opus","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# Existing old-format file: programming language in language, no prog key (WPJ-03)
_PROJECT_OLD_LANGUAGE='{"project":"old","project_type":"lib","language":"go","ai_model":"sonnet","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# Existing valid JSON without created_at or updated_at (WPJ-05)
_PROJECT_NO_CREATED_AT='{"project":"old","project_type":"lib","prog":"rust","ai_model":"opus"}'

# Existing valid JSON whose created_at is an empty string (WPJ-11)
_PROJECT_EMPTY_CREATED_AT='{"project":"old","project_type":"lib","prog":"rust","ai_model":"opus","created_at":"","updated_at":"2026-01-01T00:00:00Z"}'

# Existing file that is not valid JSON (WPJ-06)
_PROJECT_INVALID_JSON='not json'

# --- Functions ---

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
# @description Create a per-example temp dir and point PROJECT_FILE into it.
#   Sets the default OPTIONS used by every case (project=myapp,
#   project_type=webapp, prog=go, ai_model=sonnet); examples override what they need.
# @set _PROJECT_TMPDIR, PROJECT_FILE, OPTIONS[project|project_type|prog|ai_model]
# @return 0
_setup_project() {
  _PROJECT_TMPDIR="$(make_spec_tmpdir)"
  PROJECT_FILE="${_PROJECT_TMPDIR}/.project.json"
  OPTIONS[project]="myapp"
  OPTIONS[project_type]="webapp"
  OPTIONS[prog]="go"
  OPTIONS[ai_model]="sonnet"
}

##
# @description Remove the per-example temp dir created by _setup_project.
# @return 0
_teardown_project() {
  [[ -n "${_PROJECT_TMPDIR:-}" && -d "$_PROJECT_TMPDIR" ]] && rm -rf "$_PROJECT_TMPDIR"
  unset _PROJECT_TMPDIR
  return 0
}

##
# @description Write a fixture to PROJECT_FILE verbatim (no trailing newline).
# @arg $1 string fixture contents (one of the _PROJECT_* constants)
# @return 0
_write_project_fixture() {
  printf '%s' "$1" >"$PROJECT_FILE"
}

##
# @description List temporary files (.project.json.tmp*) left in a directory
#   tree. Searches the directory of PROJECT_FILE by default; pass another
#   directory when that one may not exist (e.g. a missing parent directory).
#   Blank output means no leftover tmp file.
# @arg $1 string directory to search (optional, default: dirname of PROJECT_FILE)
# @stdout one path per leftover tmp file
# @return 0
_list_project_tmp() {
  find "${1:-${PROJECT_FILE%/*}}" -name '.project.json.tmp*' 2>/dev/null
}

##
# @description Replace jq_read with a stub that fails only for one kind of call.
#   A call whose arguments contain the given token returns 1 without output;
#   every other call runs the real jq, so reading created_at still works and
#   only the targeted write fails.
# @arg $1 string argument token that selects the failing call (e.g. "-n")
# @return 0
_mock_jq_read_fail_on() {
  _JQ_READ_FAIL_TOKEN="$1"
  # shellcheck disable=SC2329
  jq_read() {
    local arg
    for arg in "$@"; do
      [[ "$arg" == "$_JQ_READ_FAIL_TOKEN" ]] && return 1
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
# @description Replace write_json_file (utils.lib.sh) with a stub that always
#   fails. Call it from the example body: the Before hook sources init.sh,
#   which would redefine the real function over an earlier stub.
# @return 0
_mock_write_json_file_fail() {
  # shellcheck disable=SC2329
  write_json_file() { return 1; }
}

##
# @description Query PROJECT_FILE with jq (compact output, CR stripped).
# @arg ... jq options and filter (the filter last)
# @stdout jq result
# @return jq exit code
_project_query() {
  jq_read -c "$@" "$PROJECT_FILE"
}

##
# @description Check that created_at was freshly set: it equals updated_at and
#   is an ISO 8601 UTC timestamp (a new file, or an existing one with no usable
#   created_at).
# @stdout "true" or "false"
# @return jq exit code
_project_created_at_fresh() {
  # shellcheck disable=SC2016
  _project_query --arg re "$_ISO_UTC_PATTERN" '.created_at == .updated_at and (.created_at | test($re))'
}

# ============================================================================
# Tests
# ============================================================================

# write_project regenerates .project.json from OPTIONS with exactly six keys
# (project, project_type, prog, ai_model, created_at, updated_at); created_at
# is kept from an existing file. Scenarios: new and existing files, unusual
# existing files and values, and write failures (jq / mv / missing directory)
# that must return 1 with an `Error:` line and leave no tmp file.
Describe "T-CLI-WPJ: init.sh: write_project"
  Before "_load_script_with_mocks" "init_vars" "args_init" "_setup_project"
  After "_teardown_project"

  # Successful creation and regeneration of .project.json
  Describe "When: normal cases"
    It "[Normal] T-CLI-WPJ-01: new file -> exact keys, option values, created_at == updated_at (ISO), no tmp left"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
      The value "$(_project_query '[.project, .project_type, .prog, .ai_model]')" should equal '["myapp","webapp","go","sonnet"]'
      The value "$(_project_created_at_fresh)" should equal "true"
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Normal] T-CLI-WPJ-02: existing new-format file with explicit --prog and --ai-model -> created_at kept, other values replaced from OPTIONS"
      _write_project_fixture "$_PROJECT_NEW_FORMAT"
      OPTIONS_SET[prog]=true
      OPTIONS_SET[ai_model]=true
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
      The value "$(_project_query '[.project, .project_type, .prog, .ai_model, .created_at]')" should equal '["myapp","webapp","go","sonnet","2026-01-01T00:00:00Z"]'
      # shellcheck disable=SC2016
      The value "$(_project_query --arg re "$_ISO_UTC_PATTERN" '.updated_at | test($re) and . != "2026-01-01T00:00:00Z"')" should equal "true"
    End

    It "[Normal] T-CLI-WPJ-03: existing old-format file with language -> language dropped, exact keys, created_at kept"
      _write_project_fixture "$_PROJECT_OLD_LANGUAGE"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query 'has("language")')" should equal "false"
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
      The value "$(_project_query '[.prog, .created_at]')" should equal '["go","2026-01-01T00:00:00Z"]'
    End

    It "[Normal] T-CLI-WPJ-14: existing new-format file without --prog -> prog carried over (rust), not reset to OPTIONS"
      _write_project_fixture "$_PROJECT_NEW_FORMAT"
      When call write_project
      The status should equal 0
      The stderr should include "  prog:         rust"
      The value "$(_project_query '.prog')" should equal '"rust"'
    End

    It "[Normal] T-CLI-WPJ-04: new file -> stderr summary lists path and every value, stdout blank"
      When call write_project
      The status should equal 0
      The stdout should be blank
      The stderr should include "Project written: ${PROJECT_FILE}"
      The stderr should include "  project:      myapp"
      The stderr should include "  project_type: webapp"
      The stderr should include "  prog:         go"
      The stderr should include "  ai_model:     sonnet"
    End
  End

  # Unusual existing files and values
  Describe "When: edge cases"
    It "[Edge] T-CLI-WPJ-05: existing JSON without created_at -> created_at set to updated_at (not empty)"
      _write_project_fixture "$_PROJECT_NO_CREATED_AT"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
      The value "$(_project_created_at_fresh)" should equal "true"
    End

    It "[Edge] T-CLI-WPJ-06: existing file not valid JSON -> regenerated, exact keys, created_at == updated_at (ISO)"
      _write_project_fixture "$_PROJECT_INVALID_JSON"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
      The value "$(_project_created_at_fresh)" should equal "true"
    End

    It "[Edge] T-CLI-WPJ-07: project value with a space and double quotes -> stored verbatim as valid JSON"
      OPTIONS[project]='my "app" x'
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(jq_read -r '.project' "$PROJECT_FILE")" should equal 'my "app" x'
    End

    It "[Edge] T-CLI-WPJ-11: existing JSON with an empty created_at -> created_at set to updated_at (not empty)"
      _write_project_fixture "$_PROJECT_EMPTY_CREATED_AT"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
      The value "$(_project_created_at_fresh)" should equal "true"
    End
  End

  # Empty existing values
  Describe "When: boundary cases"
    It "[Edge] T-CLI-WPJ-15: existing empty (0 byte) file -> regenerated, created_at == updated_at (ISO)"
      _write_project_fixture ""
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
      The value "$(_project_created_at_fresh)" should equal "true"
    End

    It "[Edge] T-CLI-WPJ-16: existing empty prog without --prog -> OPTIONS[prog] is written"
      _write_project_fixture '{"prog":""}'
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query '.prog')" should equal '"go"'
    End
  End

  # Carrying a legacy `language` key over to prog (OPTIONS[prog] starts at the CLI default)
  Describe "Given: an existing .project.json with a legacy language key"
    Describe "When: write_project runs without --prog"
      Before "OPTIONS[prog]=typescript"

      Describe "Then: [T-01-01] - a supported language is adopted as prog"
        It "[Normal] T-CLI-WPJ-17: language go -> prog go, no language key"
          _write_project_fixture '{"project":"old","language":"go"}'
          When call write_project
          The status should equal 0
          The stderr should include "Project written: ${PROJECT_FILE}"
          The value "$(_project_query '[.prog, has("language")]')" should equal '["go",false]'
        End

        It "[Normal] T-CLI-WPJ-18: language bash (alias) -> prog shell, no language key"
          _write_project_fixture '{"project":"old","language":"bash"}'
          When call write_project
          The status should equal 0
          The stderr should include "Project written: ${PROJECT_FILE}"
          The value "$(_project_query '[.prog, has("language")]')" should equal '["shell",false]'
        End
      End

      Describe "Then: [T-01-02] - an unsupported language is not adopted"
        It "[Error] T-CLI-WPJ-19: language ja -> default prog kept, Warning names the value"
          _write_project_fixture '{"project":"old","language":"ja"}'
          When call write_project
          The status should equal 0
          The stderr should match pattern "*Warning:*'ja'*"
          The value "$(_project_query '.prog')" should equal '"typescript"'
        End
      End

      Describe "Then: [T-01-03] - prog wins and a non-string language is ignored"
        It "[Edge] T-CLI-WPJ-20: prog rust with language ja -> prog rust, language not evaluated"
          _write_project_fixture '{"project":"old","prog":"rust","language":"ja"}'
          When call write_project
          The status should equal 0
          The stderr should not include "Warning:"
          The value "$(_project_query '.prog')" should equal '"rust"'
        End

        It "[Edge] T-CLI-WPJ-21: non-string language -> default prog kept"
          _write_project_fixture '{"project":"old","language":5}'
          When call write_project
          The status should equal 0
          The stderr should not include "Warning:"
          The value "$(_project_query '.prog')" should equal '"typescript"'
        End
      End
    End
  End

  # Carrying the stored ai_model over (OPTIONS[ai_model] starts at the CLI default)
  Describe "Given: an existing .project.json and an ai_model option"
    Describe "When: write_project runs without --ai-model"
      Describe "Then: [T-02-01] - the stored ai_model is kept"
        It "[Normal] T-CLI-WPJ-22: stored opus -> opus written and reported, not reset to the default"
          _write_project_fixture '{"prog":"rust","ai_model":"opus"}'
          When call write_project
          The status should equal 0
          The stderr should include "  ai_model:     opus"
          The value "$(_project_query '.ai_model')" should equal '"opus"'
          The variable 'OPTIONS[ai_model]' should equal "opus"
        End
      End
    End

    Describe "When: write_project then init_session run without --ai-model and no session.json"
      Describe "Then: [T-02-03] - the new session.json gets the stored ai_model"
        It "[Normal] T-CLI-WPJ-23: stored opus -> new session.json ai_model opus"
          _write_project_fixture '{"ai_model":"opus"}'
          SESSION_FILE="${_PROJECT_TMPDIR}/session.json"
          When call eval 'write_project && init_session'
          The status should equal 0
          The stderr should include "Session created: ${SESSION_FILE}"
          The value "$(jq_read -r '.ai_model' "$SESSION_FILE")" should equal "opus"
        End
      End
    End

    Describe "When: write_project runs without --ai-model and no usable stored ai_model"
      Describe "Then: [T-02-04] - the default ai_model is written"
        Describe "Given: a stored ai_model that is missing or unusable"
          Parameters
            "01" '{"ai_model":5}' "a non-string ai_model"
            "02" '{"ai_model":""}' "an empty-string ai_model"
            "03" '{"project":"old","project_type":"lib","prog":"rust"}' "no ai_model key"
          End

          It "[Edge] T-CLI-WPJ-25-$1: $3 -> sonnet"
            _write_project_fixture "$2"
            When call write_project
            The status should equal 0
            The stderr should include "  ai_model:     sonnet"
            The value "$(_project_query '.ai_model')" should equal '"sonnet"'
          End
        End

        It "[Error] T-CLI-WPJ-28: .project.json not valid JSON -> sonnet, no jq error on stderr"
          _write_project_fixture "$_PROJECT_INVALID_JSON"
          When call write_project
          The status should equal 0
          The stderr should include "Project written: ${PROJECT_FILE}"
          The stderr should not include "jq:"
          The stderr should not include "parse error"
          The value "$(_project_query '.ai_model')" should equal '"sonnet"'
        End
      End
    End

    Describe "When: write_project runs with --ai-model"
      Describe "Then: [T-02-02] - the given ai_model replaces the stored one"
        It "[Normal] T-CLI-WPJ-24: stored opus, --ai-model haiku -> haiku"
          _write_project_fixture '{"ai_model":"opus"}'
          OPTIONS[ai_model]=haiku
          OPTIONS_SET[ai_model]=true
          When call write_project
          The status should equal 0
          The stderr should include "  ai_model:     haiku"
          The value "$(_project_query '.ai_model')" should equal '"haiku"'
        End
      End
    End
  End

  # Write failures (new and existing .project.json)
  Describe "When: error cases"
    It "[Error] T-CLI-WPJ-08: new file, jq fails on the write -> 1, Error:, no 'Project written', no file, no tmp left"
      _mock_jq_read_fail_on "-n"
      When call write_project
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${PROJECT_FILE}"
      The stderr should not include "Project written"
      The path "$PROJECT_FILE" should not be exist
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-WPJ-09: existing file, mv fails -> 1, Error:, no 'Project written', file unchanged, no tmp left"
      _write_project_fixture "$_PROJECT_NEW_FORMAT"
      _mock_mv_fail
      When call write_project
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${PROJECT_FILE}"
      The stderr should not include "Project written"
      The contents of file "$PROJECT_FILE" should equal "$_PROJECT_NEW_FORMAT"
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-WPJ-10: parent directory missing -> 1, Error:, no 'Project written', directory not created, no tmp left"
      PROJECT_FILE="${_PROJECT_TMPDIR}/missing-dir/.project.json"
      When call write_project
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${PROJECT_FILE}"
      The stderr should not include "Project written"
      The path "${_PROJECT_TMPDIR}/missing-dir" should not be exist
      The value "$(_list_project_tmp "$_PROJECT_TMPDIR")" should be blank
    End

    It "[Error] T-CLI-WPJ-12: write_json_file fails -> 1, Error:, no 'Project written'"
      _mock_write_json_file_fail
      When call write_project
      The status should equal 1
      The stdout should be blank
      The stderr should include "Error: write_project: failed to write: ${PROJECT_FILE}"
      The stderr should not include "Project written"
    End

    It "[Error] T-CLI-WPJ-13: PROJECT_FILE is a directory -> 1, Error:, no 'Project written', directory unchanged, no tmp left"
      mkdir "$PROJECT_FILE"
      When call write_project
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${PROJECT_FILE}"
      The stderr should not include "Project written"
      The path "$PROJECT_FILE" should be directory
      The value "$(ls -A "$PROJECT_FILE")" should be blank
      The value "$(_list_project_tmp "$_PROJECT_TMPDIR")" should be blank
    End
  End
End
