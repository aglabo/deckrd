#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/init-write-project.unit.spec.sh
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
Include "${SHELLSPEC_SPECFILE%/*}/../helpers/init.helper.sh"

# ============================================================================
# Target
# ============================================================================

SCRIPT="${DECKRD_SCRIPTS_DIR}/init.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# --- Constants ---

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

# --- Functions ---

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
# @description Replace kv_save (kv-store.lib.sh) with a stub that always fails.
#   Call it from the example body, after the Before hook has sourced init.sh.
# @return 0
_mock_kv_save_fail() {
  # shellcheck disable=SC2329
  kv_save() { return 1; }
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

# write_project writes six keys (project, project_type, prog, ai_model, created_at,
# updated_at) from OPTIONS into .project.json; created_at is kept from an existing
# file, and so are its other keys. Scenarios: new and existing files, unusual
# existing files and values, and write failures (jq / mv / missing directory)
# that must return 1 with an `Error:` line and leave no tmp file.
Describe "T-CLI-WPJ: init.sh: write_project"
  Before "_load_script_with_mocks" "init_vars" "args_init" "_setup_project"
  After "_teardown_project"

  # Successful creation and update of .project.json
  Describe "When: normal cases"
    It "[Normal] T-CLI-WPJ-01: new file -> exact keys, option values, created_at == updated_at (ISO), no tmp left"
      _mock_write_json_file_fail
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

    It "[Normal] T-CLI-WPJ-03: existing old-format file with language -> language kept, the six keys written, created_at kept"
      _write_project_fixture "$_PROJECT_OLD_LANGUAGE"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query '.language')" should equal '"go"'
      The value "$(_project_query 'del(.language) | keys')" should equal "$_PROJECT_KEYS"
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

    It "[Normal] T-CLI-WPJ-33: new file with --prog rust -> prog rust, the six keys"
      _give_prog "rust"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query '.prog')" should equal '"rust"'
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
    End

    It "[Normal] T-CLI-WPJ-34: new file without --prog -> the CLI default prog, the six keys"
      OPTIONS[prog]="typescript"
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query '.prog')" should equal '"typescript"'
      The value "$(_project_query 'keys')" should equal "$_PROJECT_KEYS"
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

    It "[Normal] T-CLI-WPJ-06: existing JSON false created_at -> counts as no value, set to updated_at"
      _write_project_fixture '{"created_at":false}'
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_created_at_fresh)" should equal "true"
    End

    It "[Edge] T-CLI-WPJ-15: existing string \"false\" created_at -> kept"
      _write_project_fixture '{"created_at":"false"}'
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query '.created_at')" should equal '"false"'
    End

    It "[Edge] T-CLI-WPJ-18: existing JSON true created_at -> kept as the string \"true\""
      _write_project_fixture '{"created_at":true}'
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query '.created_at')" should equal '"true"'
    End

    It "[Edge] T-CLI-WPJ-19: existing JSON null created_at -> set to updated_at"
      _write_project_fixture '{"created_at":null}'
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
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

  # Boundary values of existing files
  Describe "When: boundary cases"
    It "[Edge] T-CLI-WPJ-16: existing empty prog without --prog -> OPTIONS[prog] is written"
      _write_project_fixture '{"prog":""}'
      When call write_project
      The status should equal 0
      The stderr should include "Project written: ${PROJECT_FILE}"
      The value "$(_project_query '.prog')" should equal '"go"'
    End
  End

  # A `language` key is not read (OPTIONS[prog] starts at the CLI default)
  Describe "Given: an existing .project.json with a language key"
    Describe "When: write_project runs without --prog"
      Before "OPTIONS[prog]=typescript"

      Describe "Then: [T-01-01] - the language key is not read"
        It "[Normal] T-CLI-WPJ-17: language go -> default prog, language stays go"
          _write_project_fixture '{"project":"old","language":"go"}'
          When call write_project
          The status should equal 0
          The stderr should include "Project written: ${PROJECT_FILE}"
          The value "$(_project_query '[.prog, .language]')" should equal '["typescript","go"]'
        End
      End

      Describe "Then: [T-01-03] - a stored prog is kept"
        It "[Edge] T-CLI-WPJ-20: prog rust with language ja -> prog rust, language not evaluated"
          _write_project_fixture '{"project":"old","prog":"rust","language":"ja"}'
          When call write_project
          The status should equal 0
          The stderr should not include "Warning:"
          The value "$(_project_query '.prog')" should equal '"rust"'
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
      End
    End

    Describe "When: write_project runs with --ai-model"
      Describe "Then: [T-02-02] - the given ai_model replaces the stored one"
        It "[Normal] T-CLI-WPJ-24: stored opus, --ai-model haiku -> haiku"
          _write_project_fixture '{"ai_model":"opus"}'
          _give_ai_model haiku
          When call write_project
          The status should equal 0
          The stderr should include "  ai_model:     haiku"
          The value "$(_project_query '.ai_model')" should equal '"haiku"'
        End
      End
    End
  End

  # Merge into an existing file: keys that write_project does not write stay
  Describe "Given: an existing .project.json with other keys"
    Describe "When: write_project runs"
      Describe "Then: [T-01-01] - the other keys are kept"
        It "[Normal] T-CLI-WPJ-29: owner alice -> owner kept, the six keys written"
          _write_project_fixture '{"owner":"alice"}'
          When call write_project
          The status should equal 0
          The stderr should include "Project written: ${PROJECT_FILE}"
          The value "$(_project_query '.owner')" should equal '"alice"'
          The value "$(_project_query 'del(.owner) | keys')" should equal "$_PROJECT_KEYS"
        End
      End
    End
  End

  # Values of unrelated keys keep their JSON type
  Describe "Given: an existing .project.json with a nested value"
    Describe "When: write_project runs"
      Describe "Then: [T-01-03] - the nested value keeps its JSON type"
        It "[Edge] T-CLI-WPJ-31: meta object with an array and a number -> unchanged"
          _write_project_fixture '{"meta":{"tags":["a"],"n":1}}'
          When call write_project
          The status should equal 0
          The stderr should include "Project written: ${PROJECT_FILE}"
          The value "$(_project_query '.meta')" should equal '{"tags":["a"],"n":1}'
        End
      End
    End
  End

  # .project.json is accessed through the session / kv-store libraries only
  Describe "Given: the loaded write_project function"
    Describe "When: its body is inspected"
      Describe "Then: [T-01-01] - no own jq call or direct read"
        It "[Normal] T-CLI-WPJ-30: the body has no jq, jq_read or write_json_file"
          When call declare -f write_project
          The status should equal 0
          The stdout should not include "jq"
          The stdout should not include "write_json_file"
        End
      End
    End
  End

  # An existing file that session_load rejects is never recreated
  Describe "Given: a .project.json that cannot be loaded"
    Describe "When: write_project runs"
      Describe "Then: [T-01-01] - it is refused and left unchanged"
        Parameters
          "01" ''                                "an empty (0 byte) file"
          "02" 'not json'                        "invalid JSON"
          "03" '{"project":"a"} {"project":"b"}' "several JSON values"
          "04" '["a"]'                           "a JSON value that is not an object"
          "05" '{"prog":NaN}'                    "a NaN literal that jq accepts"
          "06" '{"created_at":{}}'               "an object created_at, rejected only by the load"
        End

        It "[Error] T-CLI-WPJ-32-$1: $3 -> 1, read Error: only, file unchanged"
          _write_project_fixture "$2"
          When call write_project
          The status should equal 1
          The entire stderr should equal "Error: write_project: failed to read: ${PROJECT_FILE}${SHELLSPEC_LF}"
          The contents of file "$PROJECT_FILE" should equal "$2"
        End
      End
    End
  End

  # Write failures (new and existing .project.json)
  Describe "When: error cases"
    It "[Error] T-CLI-WPJ-08: new file, jq fails on the write -> 1, Error:, no 'Project written', no file, no tmp left"
      _mock_jq_read_fail_on "-nc"
      When call write_project
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${PROJECT_FILE}"
      The stderr should not include "Project written"
      The path "$PROJECT_FILE" should not be exist
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-WPJ-09: existing file, mv fails -> 1, one Error: line only, file unchanged, no tmp left"
      _write_project_fixture "$_PROJECT_NEW_FORMAT"
      _mock_mv_fail
      When call write_project
      The status should equal 1
      The entire stderr should equal "Error: write_project: failed to write: ${PROJECT_FILE}${SHELLSPEC_LF}"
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

    It "[Error] T-CLI-WPJ-12: kv_save fails -> 1, Error:, no 'Project written'"
      _mock_kv_save_fail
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
      The stderr should include "Error: write_project: failed to read: ${PROJECT_FILE}"
      The stderr should not include "Project written"
      The path "$PROJECT_FILE" should be directory
      The value "$(ls -A "$PROJECT_FILE")" should be blank
      The value "$(_list_project_tmp "$_PROJECT_TMPDIR")" should be blank
    End
  End
End
