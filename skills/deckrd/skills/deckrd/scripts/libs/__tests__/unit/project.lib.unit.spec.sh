#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/project.lib.unit.spec.sh
# @(#) : BDD unit tests for project.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/project.lib.sh"
. "$SCRIPT"

# --- Fixtures and expected texts ---

_STORED_AT='2026-01-01T00:00:00Z'
_OLD_PROJECT='{"project":"old"}'
_SIX_KEYS='ai_model,created_at,prog,project,project_type,updated_at'
_FALSE_STRING_CREATED_AT='{"created_at":"false"}'
# JSON members outside the six project keys
_OTHER_KEYS='"team":"core","language":"go","nested":{"a":[1]}'
_READ_FAILED='Error: write_project: failed to read: '
_WRITE_FAILED='Error: write_project: failed to write: '

# created_at boundary rows (ID suffix, .project.json, label) of T-LIB-PRWI-02 and T-LIB-PRWP-02
_NO_CREATED_AT=('01' "$_OLD_PROJECT" 'a missing')
_NULL_CREATED_AT=('02' '{"created_at":null}' 'a null')
_EMPTY_CREATED_AT=('03' '{"created_at":""}' 'an empty')
_FALSE_CREATED_AT=('04' '{"created_at":false}' 'a JSON false')

# --- Internal helpers ---

# Set up the fixture directory and the path of its .project.json
_setup_project_fixture() {
  setup_deckrd_tmpdir
  PROJECT_JSON="${DECKRD_LOCAL_DATA}/.project.json"
}

##
# @description Print the values of a loaded store, one `key=value` line per key
# @arg $1 string Store name
# @arg $@ string Keys to print (from $2)
_store_values() {
  local store="$1" key
  shift
  for key in "$@"; do
    printf '%s=%s\n' "$key" "$(session_get "$store" "$key")"
  done
}

##
# @description Load .project.json of the fixture with a loader and print the loaded values
# @arg $1 string Loader (project_load or project_load_init)
# @arg $@ string Keys to print (from $2)
# @return The loader status
_load_and_print() {
  local loader="$1"
  shift
  "$loader" "$PROJECT_JSON" _SPEC_PROJECT || return
  _store_values _SPEC_PROJECT "$@"
}

# Print .project.json of the fixture as compact JSON with sorted keys
_project_json_sorted() {
  project_query 'to_entries | sort_by(.key) | from_entries | tojson'
}

_project_ai_model() { project_query '.ai_model'; }

# Print the keys of .project.json of the fixture, sorted and comma separated
_project_keys() { project_query 'keys | join(",")'; }

# Print "stamped" when created_at and updated_at are one ISO 8601 UTC time, else both values
_project_stamps() {
  project_query 'if .created_at == .updated_at
      and (.updated_at | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$"))
    then "stamped" else "\(.created_at)|\(.updated_at)" end'
}

# Print created_at of .project.json as JSON, so that its type shows
_project_created_at() { project_query '.created_at | tojson'; }

# Print the keys outside the six as compact JSON
_project_other_keys() { project_query '{team, language, nested} | tojson'; }

# List the temporary files left anywhere in the fixture
_list_project_tmp() { find "$DECKRD_TMPDIR" -name '.project.json.tmp*'; }

##
# @description Run write_project of a script in a fresh bash. PROJECT_ROOT and the cwd are
#   the fixture and every inherited DECKRD_* variable is dropped, so that nothing outside
#   the fixture can be written
# @arg $1 string Script name (init.sh or project.sh)
# @arg $2 string Snippet to run before write_project (optional; stubs or settings)
# @return The write_project status
_run_write_project() {
  local root="$DECKRD_TMPDIR" script="${DECKRD_SCRIPTS_DIR}/$1" before="${2:-}"
  (
    cd "$root" || exit
    unset "${!DECKRD_@}"
    PROJECT_ROOT="$root" PROJECT_FILE="${root}/.local/deckrd/.project.json" \
      SCRIPT="$script" BEFORE="$before" bash -c '
        . "$SCRIPT"
        [[ $SCRIPT != */init.sh ]] || init_vars || exit
        args_init
        OPTIONS[project]=myapp OPTIONS[project_type]=webapp OPTIONS[prog]=go OPTIONS[ai_model]=sonnet
        eval "$BEFORE"
        write_project || exit 1'
  )
}

Describe "T-LIB-PRLD: project_load"
  Before "_setup_project_fixture"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a .project.json"
    Describe "When: project_load runs"
      Describe "Then: [T-01-01] - loads created_at, project_type and ai_model"
        It "[Normal] T-LIB-PRLD-01: string values are loaded as stored"
          write_project_fixture '{"project_type":"lib","ai_model":"opus","created_at":"'"$_STORED_AT"'"}'
          When call _load_and_print project_load created_at project_type ai_model
          The status should equal 0
          The stderr should equal ""
          The line 1 of output should equal "created_at=${_STORED_AT}"
          The line 2 of output should equal "project_type=lib"
          The line 3 of output should equal "ai_model=opus"
        End

        It "[Normal] T-LIB-PRLD-02: JSON false project_type and ai_model load as empty"
          write_project_fixture '{"project_type":false,"ai_model":false,"created_at":"'"$_STORED_AT"'"}'
          When call _load_and_print project_load created_at project_type ai_model
          The status should equal 0
          The stderr should equal ""
          The line 1 of output should equal "created_at=${_STORED_AT}"
          The line 2 of output should equal "project_type="
          The line 3 of output should equal "ai_model="
        End
      End
    End
  End

  Describe "Given: no .project.json"
    Describe "When: project_load runs"
      Describe "Then: [T-01-01] - loads empty values"
        It "[Edge] T-LIB-PRLD-03: a missing file loads empty values and is not created"
          When call _load_and_print project_load created_at project_type ai_model
          The status should equal 0
          The stderr should equal ""
          The output should equal "created_at=${SHELLSPEC_LF}project_type=${SHELLSPEC_LF}ai_model="
          The path "$PROJECT_JSON" should not be exist
        End
      End
    End
  End
End

Describe "T-LIB-PRLI: project_load_init"
  Before "_setup_project_fixture"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a .project.json"
    Describe "When: project_load_init runs"
      Describe "Then: [T-02-01] - loads created_at and a stored ai_model"
        It "[Normal] T-LIB-PRLI-01: created_at and a non-empty string ai_model are loaded"
          write_project_fixture '{"ai_model":"opus","created_at":"'"$_STORED_AT"'"}'
          When call _load_and_print project_load_init created_at ai_model
          The status should equal 0
          The stderr should equal ""
          The line 1 of output should equal "created_at=${_STORED_AT}"
          The line 2 of output should equal "ai_model=opus"
        End

        It "[Normal] T-LIB-PRLI-02: a non-string ai_model loads as empty and project_type is not read"
          write_project_fixture '{"project_type":{"a":1},"ai_model":5,"created_at":"'"$_STORED_AT"'"}'
          When call _load_and_print project_load_init created_at ai_model
          The status should equal 0
          The stderr should equal ""
          The line 1 of output should equal "created_at=${_STORED_AT}"
          The line 2 of output should equal "ai_model="
        End
      End
    End
  End

  Describe "Given: no .project.json"
    Describe "When: project_load_init runs"
      Describe "Then: [T-01-01] - loads empty values"
        It "[Edge] T-LIB-PRLI-03: a missing file loads empty values and is not created"
          When call _load_and_print project_load_init created_at ai_model
          The status should equal 0
          The stderr should equal ""
          The output should equal "created_at=${SHELLSPEC_LF}ai_model="
          The path "$PROJECT_JSON" should not be exist
        End
      End
    End
  End
End

Describe "T-LIB-PRSV: project_save"
  Before "_setup_project_fixture"
  After "teardown_deckrd_tmpdir"

  Describe "Given: no .project.json"
    Describe "When: project_save runs"
      Describe "Then: [T-03-01] - writes the six project keys"
        It "[Normal] T-LIB-PRSV-01: a new file holds exactly the given values"
          When call project_save "$PROJECT_JSON" \
            myapp webapp go sonnet "$_STORED_AT" 2026-02-02T00:00:00Z
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The result of function _project_json_sorted should equal \
            '{"ai_model":"sonnet","created_at":"2026-01-01T00:00:00Z","prog":"go","project":"myapp","project_type":"webapp","updated_at":"2026-02-02T00:00:00Z"}'
        End
      End
    End
  End
End

Describe "T-LIB-PRWI: write_project of init.sh"
  Before "_setup_project_fixture"
  After "teardown_deckrd_tmpdir"

  Describe "Given: no .project.json"
    Describe "When: write_project of init.sh runs"
      Describe "Then: [T-02-01] - creates the file"
        It "[Edge] T-LIB-PRWI-01: a missing file is created with the six keys and one timestamp"
          When call _run_write_project init.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_keys should equal "$_SIX_KEYS"
          The result of function _project_stamps should equal "stamped"
        End
      End
    End
  End

  Describe "Given: an existing .project.json"
    Describe "When: write_project of init.sh runs"
      Describe "Then: [T-02-01] - keeps the boundaries of the existing file"
        Parameters
          "${_NO_CREATED_AT[@]}"
          "${_NULL_CREATED_AT[@]}"
          "${_EMPTY_CREATED_AT[@]}"
          "${_FALSE_CREATED_AT[@]}"
        End

        It "[Edge] T-LIB-PRWI-02-$1: $3 created_at becomes the timestamp of this run"
          write_project_fixture "$2"
          When call _run_write_project init.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_stamps should equal "stamped"
        End
      End

      Describe "Then: [T-02-01] - keeps the other stored values"
        It "[Edge] T-LIB-PRWI-03: a string \"false\" created_at is kept"
          write_project_fixture "$_FALSE_STRING_CREATED_AT"
          When call _run_write_project init.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_created_at should equal '"false"'
        End

        It "[Edge] T-LIB-PRWI-04: keys outside the six keep their value and type"
          write_project_fixture "{${_OTHER_KEYS},\"created_at\":\"${_STORED_AT}\"}"
          When call _run_write_project init.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_other_keys should equal "{${_OTHER_KEYS}}"
        End
      End
    End
  End
End

Describe "T-LIB-PRWP: write_project of project.sh"
  Before "_setup_project_fixture"
  After "teardown_deckrd_tmpdir"

  Describe "Given: no .project.json"
    Describe "When: write_project of project.sh runs"
      Describe "Then: [T-03-01] - creates the file"
        It "[Edge] T-LIB-PRWP-01: a missing file is created with the six keys and one timestamp"
          When call _run_write_project project.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_keys should equal "$_SIX_KEYS"
          The result of function _project_stamps should equal "stamped"
        End
      End
    End
  End

  Describe "Given: an existing .project.json"
    Describe "When: write_project of project.sh runs"
      Describe "Then: [T-03-01] - keeps the boundaries of the existing file"
        Parameters
          "${_NO_CREATED_AT[@]}"
          "${_NULL_CREATED_AT[@]}"
          "${_EMPTY_CREATED_AT[@]}"
          "${_FALSE_CREATED_AT[@]}"
        End

        It "[Edge] T-LIB-PRWP-02-$1: $3 created_at becomes the timestamp of this run"
          write_project_fixture "$2"
          When call _run_write_project project.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_stamps should equal "stamped"
        End
      End

      Describe "Then: [T-03-01] - keeps the other stored values"
        It "[Edge] T-LIB-PRWP-03: a string \"false\" created_at is kept"
          write_project_fixture "$_FALSE_STRING_CREATED_AT"
          When call _run_write_project project.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_created_at should equal '"false"'
        End

        It "[Edge] T-LIB-PRWP-04: keys outside the six keep their value and type"
          write_project_fixture "{${_OTHER_KEYS},\"created_at\":\"${_STORED_AT}\"}"
          When call _run_write_project project.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_other_keys should equal "{${_OTHER_KEYS}}"
        End
      End
    End
  End
End

Describe "T-LIB-PRFL: .project.json failures"
  Before "_setup_project_fixture"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a .project.json that session_load rejects"
    Describe "When: write_project of init.sh runs"
      Describe "Then: [T-01-01] - it is refused and left unchanged"
        Parameters
          '01' '' 'an empty (0 byte) file'
          '02' '{"project":' 'invalid JSON'
          '03' '{}{}' 'several JSON values'
          '04' '["a"]' 'a JSON value that is not an object'
          '05' '{"project":NaN}' 'a NaN literal'
          '07' '{"created_at":{}}' 'an object created_at'
        End

        It "[Error] T-LIB-PRFL-01-$1: $3 -> status 1, read Error: only, file unchanged"
          write_project_fixture "$2"
          When call _run_write_project init.sh
          The status should equal 1
          The entire stderr should equal "${_READ_FAILED}${PROJECT_JSON}${SHELLSPEC_LF}"
          The contents of file "$PROJECT_JSON" should equal "$2"
        End
      End
    End
  End

  Describe "Given: a directory at the .project.json path"
    Describe "When: write_project of init.sh runs"
      Describe "Then: [T-01-01] - it is refused and stays an empty directory"
        It "[Error] T-LIB-PRFL-02: a directory at the path -> status 1, read Error: only, directory left empty"
          mkdir -p "$PROJECT_JSON"
          When call _run_write_project init.sh
          The status should equal 1
          The entire stderr should equal "${_READ_FAILED}${PROJECT_JSON}${SHELLSPEC_LF}"
          The path "$PROJECT_JSON" should be directory
          The value "$(ls -A "$PROJECT_JSON")" should be blank
        End
      End
    End
  End

  Describe "Given: a .project.json with an object ai_model"
    Describe "When: write_project of init.sh runs without --ai-model"
      Describe "Then: [T-01-01] - ai_model is not a plain key, so the file is accepted"
        It "[Edge] T-LIB-PRFL-03: an object ai_model -> status 0, no Error: line, the option value is written"
          write_project_fixture '{"ai_model":{}}'
          When call _run_write_project init.sh
          The status should equal 0
          The stderr should not include "Error:"
          The result of function _project_ai_model should equal "sonnet"
        End
      End
    End
  End

  Describe "Given: a .project.json that session_load rejects"
    Describe "When: write_project of project.sh runs"
      Describe "Then: [T-01-02] - it is refused and left unchanged"
        Parameters
          '01' '' 'an empty (0 byte) file'
          '02' '{"project_type":["lib"]}' 'an array project_type'
          '03' '{"ai_model":{}}' 'an object ai_model'
        End

        It "[Error] T-LIB-PRFL-04-$1: $3 -> status 1, read Error: only, file unchanged"
          write_project_fixture "$2"
          When call _run_write_project project.sh
          The status should equal 1
          The entire stderr should equal "${_READ_FAILED}${PROJECT_JSON}${SHELLSPEC_LF}"
          The contents of file "$PROJECT_JSON" should equal "$2"
        End
      End
    End
  End

  Describe "Given: a write that fails"
    Describe "When: write_project runs"
      Describe "Then: [T-01-03] - it returns 1 and leaves no partial result"
        It "[Error] T-LIB-PRFL-05: init.sh, existing file and mv fails -> status 1, write Error:, file unchanged, no tmp"
          write_project_fixture "$_OLD_PROJECT"
          When call _run_write_project init.sh 'mv() { return 1; }'
          The status should equal 1
          The stderr should include "${_WRITE_FAILED}${PROJECT_JSON}"
          The stderr should not include "Project written"
          The contents of file "$PROJECT_JSON" should equal "$_OLD_PROJECT"
          The result of function _list_project_tmp should equal ""
        End

        It "[Error] T-LIB-PRFL-06: init.sh, missing parent directory -> status 1, write Error:, directory not created"
          When call _run_write_project init.sh 'PROJECT_FILE="${PROJECT_ROOT}/missing-dir/.project.json"'
          The status should equal 1
          The stderr should include "${_WRITE_FAILED}${DECKRD_TMPDIR}/missing-dir/.project.json"
          The stderr should not include "Project written"
          The path "${DECKRD_TMPDIR}/missing-dir" should not be exist
        End

        It "[Error] T-LIB-PRFL-07: project.sh, new file and save fails -> status 1, write Error:, no file, no tmp"
          When call _run_write_project project.sh 'session_save() { return 1; }'
          The status should equal 1
          The stderr should include "${_WRITE_FAILED}${PROJECT_JSON}"
          The path "$PROJECT_JSON" should not be exist
          The result of function _list_project_tmp should equal ""
        End

        It "[Error] T-LIB-PRFL-08: project.sh, existing file and save fails -> status 1, write Error:, file unchanged, no tmp"
          write_project_fixture "$_OLD_PROJECT"
          When call _run_write_project project.sh 'session_save() { return 1; }'
          The status should equal 1
          The stderr should include "${_WRITE_FAILED}${PROJECT_JSON}"
          The contents of file "$PROJECT_JSON" should equal "$_OLD_PROJECT"
          The result of function _list_project_tmp should equal ""
        End
      End
    End
  End
End
