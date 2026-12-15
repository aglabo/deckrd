#!/usr/bin/env bash
# project.spec.sh - ShellSpec tests for project.sh
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP" "--no-finalize"
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_SCRIPTS_DIR}/project.sh"

Describe "T-CLI-PRJ: project.sh"
  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  # Internal helpers: read fields of the generated .project.json
  _project_prog() {
    jq -r '.prog' "${DECKRD_LOCAL_DATA}/.project.json"
  }
  _project_has_language() {
    jq 'has("language")' "${DECKRD_LOCAL_DATA}/.project.json"
  }
  _project_created_at() {
    jq -r '.created_at' "${DECKRD_LOCAL_DATA}/.project.json"
  }
  _project_ai_model() {
    jq -r '.ai_model' "${DECKRD_LOCAL_DATA}/.project.json"
  }
  _project_updated_at() {
    jq -r '.updated_at' "${DECKRD_LOCAL_DATA}/.project.json"
  }
  # Fixture: an existing .project.json whose ai_model is "opus"
  _setup_existing_opus_project() {
    mkdir -p "$DECKRD_LOCAL_DATA"
    cat >"${DECKRD_LOCAL_DATA}/.project.json" <<'JSON'
{
  "project": "oldapp",
  "project_type": "",
  "prog": "typescript",
  "ai_model": "opus",
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-01T00:00:00Z"
}
JSON
  }

  Describe "no arguments"
    It "T-CLI-PRJ-01: prints an error message and exits 1"
      When run bash "$SCRIPT"
      The status should equal 1
      The stderr should include "required"
    End
  End

  Describe "--help option"
    It "T-CLI-PRJ-02: prints usage and exits 0"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should include "Usage:"
    End

    It "[Normal] T-CLI-PRJ-21: help includes .local/deckrd/.project.json"
      When run bash "$SCRIPT" --help
      The output should include ".local/deckrd/.project.json"
    End

    It "[Normal] T-CLI-PRJ-43: help lists --prog as the programming language option"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should include "--prog <lang>, --language"
      The output should include "Programming language (default: typescript)"
    End

    It "[Edge] T-CLI-PRJ-46: help keeps the supported language list and the bash alias note"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should include "Supported: typescript go python rust shell"
      The output should include "Alias: bash → shell"
    End

    It "[Normal] T-CLI-PRJ-44: help examples use --prog"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should include "project.sh --project myapp --prog go"
    End

    # Count help lines with a standalone --lang token (--language excluded)
    _help_lang_token_count() {
      bash "$SCRIPT" --help | grep -cE -- '--lang([^u]|$)' || true
    }

    It "[Error] T-CLI-PRJ-45: help does not list a standalone --lang token"
      When call _help_lang_token_count
      The output should equal "0"
    End
  End

  Describe "unknown option"
    It "T-CLI-PRJ-03: prints an error message and exits 1"
      When run bash "$SCRIPT" --project myapp --unknown
      The status should equal 1
      The output should include "Usage:"
      The stderr should include "Unknown option"
    End
  End

  Describe "unexpected positional argument"
    It "T-CLI-PRJ-04: prints an error message and exits 1"
      When run bash "$SCRIPT" --project myapp unexpected
      The status should equal 1
      The output should include "Usage:"
      The stderr should include "Unexpected argument"
    End
  End

  Describe "normal cases"
    It "T-CLI-PRJ-06: output includes project"
      When run bash "$SCRIPT" --project myapp --prog go
      The output should include "  project:      myapp"
    End

    It "[Normal] T-CLI-PRJ-22: project: line includes .local/deckrd/.project.json"
      When run bash "$SCRIPT" --project myapp --prog go
      The output should include "project:      .local/deckrd/.project.json"
    End
  End

  Describe "--prog option"
    It "[Normal] T-CLI-PRJ-24: --prog=rust (= syntax) is accepted and shown on the prog: line"
      When run bash "$SCRIPT" --project myapp --prog=rust
      The status should equal 0
      The output should include "  prog:         rust"
    End

    It "[Error] T-CLI-PRJ-29: --prog without a value exits 1"
      When run bash "$SCRIPT" --project myapp --prog
      The status should equal 1
      The output should include "Usage:"
      The stderr should include "--prog requires a value"
    End
  End

  Describe "--language alias"
    It "T-CLI-PRJ-09: typescript can be specified"
      When run bash "$SCRIPT" --project myapp --language typescript
      The status should equal 0
      The output should include "  prog:         typescript"
    End

    It "T-CLI-PRJ-10: python can be specified"
      When run bash "$SCRIPT" --project myapp --language python
      The status should equal 0
      The output should include "  prog:         python"
    End

    It "T-CLI-PRJ-11: rust can be specified"
      When run bash "$SCRIPT" --project myapp --language rust
      The status should equal 0
      The output should include "  prog:         rust"
    End

    It "T-CLI-PRJ-12: shell can be specified"
      When run bash "$SCRIPT" --project myapp --language shell
      The status should equal 0
      The output should include "  prog:         shell"
    End

    It "[Normal] T-CLI-PRJ-25: --language=typescript (= syntax) is accepted and shown on the prog: line"
      When run bash "$SCRIPT" --project myapp --language=typescript
      The status should equal 0
      The output should include "  prog:         typescript"
    End

    It "T-CLI-PRJ-15: an unsupported language exits 1"
      When run bash "$SCRIPT" --project myapp --language cobol
      The status should equal 1
      The stderr should include "Unsupported language"
    End
  End

  Describe "bash -> shell normalization"
    It "[Normal] T-CLI-PRJ-26: --prog bash is normalized to shell"
      When run bash "$SCRIPT" --project myapp --prog bash
      The status should equal 0
      The output should include "  prog:         shell"
    End

    It "[Normal] T-CLI-PRJ-27: --prog=bash (= syntax) is normalized to shell"
      When run bash "$SCRIPT" --project myapp --prog=bash
      The status should equal 0
      The output should include "  prog:         shell"
    End

    It "T-CLI-PRJ-13: --language bash is normalized to shell"
      When run bash "$SCRIPT" --project myapp --language bash
      The status should equal 0
      The output should include "  prog:         shell"
    End

    It "T-CLI-PRJ-14: --language=bash (= syntax) is normalized to shell and no language: line is shown"
      When run bash "$SCRIPT" --project myapp --language=bash
      The status should equal 0
      The output should include "  prog:         shell"
      The output should not include "language:"
    End
  End

  Describe "--lang is not accepted"
    It "[Error] T-CLI-PRJ-16: --lang exits 1 as Unknown option"
      When run bash "$SCRIPT" --project myapp --lang go
      The status should equal 1
      The stderr should include "Unknown option: --lang"
      The output should include "Usage:"
    End

    It "[Error] T-CLI-PRJ-28: --lang=go (= syntax) exits 1 as Unknown option for the option name --lang"
      When run bash "$SCRIPT" --project myapp --lang=go
      The status should equal 1
      The stderr should equal "Error: Unknown option: --lang"
      The output should include "Usage:"
    End

    It "[Error] T-CLI-PRJ-36: --lang go does not create .project.json"
      When run bash "$SCRIPT" --project myapp --lang go
      The status should equal 1
      The stderr should include "Unknown option: --lang"
      The output should include "Usage:"
      The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
    End
  End

  Describe "language option edge cases"
    It "[Edge] T-CLI-PRJ-31: --prog= (empty value) exits 1 as a missing value"
      When run bash "$SCRIPT" --project myapp --prog=
      The status should equal 1
      The output should include "Usage:"
      The stderr should include "--prog requires a value"
    End

    It "[Edge] T-CLI-PRJ-32: --language and --prog given together: the last one wins"
      When run bash "$SCRIPT" --project myapp --language go --prog rust
      The status should equal 0
      The output should include "  prog:         rust"
    End

    It "[Edge] T-CLI-PRJ-33: omitting the language option gives typescript"
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "  prog:         typescript"
    End
  End

  Describe ".project.json content"
    It "[Normal] T-CLI-PRJ-34: --prog go writes go to the prog key"
      When run bash "$SCRIPT" --project myapp --prog go
      The status should equal 0
      The output should include "myapp"
      The result of function _project_prog should equal "go"
    End

    It "[Normal] T-CLI-PRJ-35: --prog go does not write a language key"
      When run bash "$SCRIPT" --project myapp --prog go
      The status should equal 0
      The output should include "myapp"
      The result of function _project_has_language should equal "false"
    End

    It "[Edge] T-CLI-PRJ-37: --prog=bash writes the normalized shell to the prog key"
      When run bash "$SCRIPT" --project myapp --prog=bash
      The status should equal 0
      The output should include "myapp"
      The result of function _project_prog should equal "shell"
    End

    It "[Edge] T-CLI-PRJ-38: omitting the language option writes the default typescript to the prog key"
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "myapp"
      The result of function _project_prog should equal "typescript"
    End
  End

  Describe "result display"
    It "[Normal] T-CLI-PRJ-40: --prog go shows the prog: line and no language: line"
      When run bash "$SCRIPT" --project myapp --prog go
      The status should equal 0
      The output should include "  prog:         go"
      The output should not include "language:"
    End

    It "[Error] T-CLI-PRJ-41: --prog cobol fails validation and shows no result"
      When run bash "$SCRIPT" --project myapp --prog cobol
      The status should equal 1
      The stderr should include "Unsupported language: cobol"
      The output should not include "prog:"
      The output should not include "Deckrd project configured."
    End
  End

  Describe "name boundaries and whitespace"
    Parameters
      "01" " myapp"
      "02" "myapp "
      "03" " "
      "04" "MyApp"
      "05" "-app"
      "06" "app1"
    End

    It "[Error] T-CLI-PRJ-68-$1: --project '$2' exits 1 and writes no file"
      When run bash "$SCRIPT" --project "$2"
      The status should equal 1
      The stderr should include "contains invalid characters"
      The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
    End
  End

  Describe "shortest project name"
    It "[Edge] T-CLI-PRJ-69: --project a is accepted"
      When run bash "$SCRIPT" --project a
      The status should equal 0
      The output should include "  project:      a"
    End
  End

  Describe "empty and padded option values"
    It "[Error] T-CLI-PRJ-70: --project \"\" (empty separate value) exits 1 as a missing value"
      When run bash "$SCRIPT" --project ""
      The status should equal 1
      The output should include "Usage:"
      The stderr should include "--project requires a value"
    End

    It "[Error] T-CLI-PRJ-71: --project-type with a trailing space exits 1 and writes no file"
      When run bash "$SCRIPT" --project myapp --project-type "lib "
      The status should equal 1
      The stderr should include "project type 'lib ' contains invalid characters"
      The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
    End

    It "[Error] T-CLI-PRJ-72: --prog with a leading space is not trimmed"
      When run bash "$SCRIPT" --project myapp --prog " go"
      The status should equal 1
      The stderr should include "Unsupported language:  go."
    End
  End

  Describe "project_type carry-over from an existing .project.json"
    _project_type() {
      jq -r '.project_type' "${DECKRD_LOCAL_DATA}/.project.json"
    }
    _setup_existing_lib_project() {
      printf '%s' '{"project":"oldapp","project_type":"lib","created_at":"2025-01-01T00:00:00Z"}' \
        >"${DECKRD_LOCAL_DATA}/.project.json"
    }
    Before "_setup_existing_lib_project"

    It "[Normal] T-CLI-PRJ-73: omitting --project-type keeps the existing lib"
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "  project_type: lib"
      The result of function _project_type should equal "lib"
    End
  End

  Describe "--project-type option"
    It "T-CLI-PRJ-17: output includes project_type"
      When run bash "$SCRIPT" --project myapp --project-type webapp
      The output should include "webapp"
    End
  End

  Describe "--ai-model option"
    It "T-CLI-PRJ-18: output includes the specified model"
      When run bash "$SCRIPT" --project myapp --ai-model claude-sonnet-4-5
      The output should include "claude-sonnet-4-5"
    End
  End

  Describe "updating an existing .project.json"
    Before "setup_existing_project"
    setup_existing_project() {
      mkdir -p "$DECKRD_LOCAL"
      cat >"${DECKRD_LOCAL}/.project.json" <<'JSON'
{
  "project": "oldapp",
  "language": "go",
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-01T00:00:00Z"
}
JSON
    }

    It "[Normal] T-CLI-PRJ-39: replaces the legacy language key with prog and keeps created_at"
      When run bash "$SCRIPT" --project newapp --prog typescript
      The status should equal 0
      The output should include "newapp"
      The result of function _project_prog should equal "typescript"
      The result of function _project_has_language should equal "false"
      The result of function _project_created_at should equal "2025-01-01T00:00:00Z"
    End
  End

  # Column 1 is the test number, column 2 the category, column 3 what created_at is, column 4 the existing file.
  # Whatever created_at held, it is replaced by the timestamp of this run, which is also the written updated_at
  Describe "updating an existing .project.json whose created_at is missing, null or empty"
    Parameters
      '01' 'Normal' 'a missing' '{"project":"oldapp","updated_at":"2025-01-01T00:00:00Z"}'
      '02' 'Edge'   'a null'    '{"project":"oldapp","created_at":null,"updated_at":"2025-01-01T00:00:00Z"}'
      '03' 'Edge'   'an empty' '{"project":"oldapp","created_at":"","updated_at":"2025-01-01T00:00:00Z"}'
    End

    It "[$2] T-CLI-PRJ-74-${1}: $3 created_at is replaced by the timestamp of this run, equal to updated_at"
      mkdir -p "$DECKRD_LOCAL_DATA"
      printf '%s' "$4" >"${DECKRD_LOCAL_DATA}/.project.json"
      When run bash "$SCRIPT" --project newapp
      The status should equal 0
      The output should include "newapp"
      The result of function _project_created_at should not equal ""
      The result of function _project_created_at should not equal "null"
      The result of function _project_created_at should not equal "2025-01-01T00:00:00Z"
      The result of function _project_created_at should equal "$(_project_updated_at)"
    End
  End

  Describe "neither jq nor jaq is available"
    mock_validate_env_failure() {
      # shellcheck disable=SC2329
      validate_env() { echo "Error: jq or jaq is required but not installed." >&2; return 1; }
      export -f validate_env
    }
    unmock_validate_env_failure() {
      unset -f validate_env
    }
    Before "mock_validate_env_failure"
    After "unmock_validate_env_failure"

    It "T-CLI-PRJ-20: prints only the library message to stderr and exits 1"
      When run bash "$SCRIPT" --project myapp
      The status should equal 1
      The lines of entire stderr should eq 1
      The stderr should include "jq or jaq is required"
    End
  End

  Describe "args.lib.sh argument parsing"
    It "[Normal] T-CLI-PRJ-55: --project= / --project-type= / --ai-model= (= syntax) are accepted and shown in the output"
      When run bash "$SCRIPT" --project=myapp --project-type=webapp --ai-model=opus
      The status should equal 0
      The output should include "  project:      myapp"
      The output should include "  project_type: webapp"
      The output should include "  ai_model:     opus"
    End

    It "[Error] T-CLI-PRJ-56: --project= (empty value) exits 1 as a missing value"
      When run bash "$SCRIPT" --project=
      The status should equal 1
      The output should include "Usage:"
      The stderr should include "--project requires a value"
    End
  End

  Describe "ai_model carry-over from an existing .project.json"
    Before "_setup_existing_opus_project"

    It "[Normal] T-CLI-PRJ-57: explicit --ai-model sonnet overrides the existing opus and writes sonnet"
      When run bash "$SCRIPT" --project myapp --ai-model sonnet
      The status should equal 0
      The output should include "  ai_model:     sonnet"
      The result of function _project_ai_model should equal "sonnet"
    End

    It "[Normal] T-CLI-PRJ-58: omitting --ai-model keeps the existing opus"
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "  ai_model:     opus"
      The result of function _project_ai_model should equal "opus"
    End
  End

  Describe "prog carry-over from an existing .project.json"
    _setup_existing_go_project() {
      mkdir -p "$DECKRD_LOCAL_DATA"
      cat >"${DECKRD_LOCAL_DATA}/.project.json" <<'JSON'
{
  "project": "oldapp",
  "project_type": "",
  "prog": "go",
  "ai_model": "sonnet",
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-01T00:00:00Z"
}
JSON
    }
    Before "_setup_existing_go_project"

    It "[Normal] T-CLI-PRJ-63: omitting --prog keeps the existing go"
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "  prog:         go"
      The result of function _project_prog should equal "go"
    End

    It "[Normal] T-CLI-PRJ-64: explicit --prog rust overrides the existing go"
      When run bash "$SCRIPT" --project myapp --prog rust
      The status should equal 0
      The result of function _project_prog should equal "rust"
    End
  End

  Describe "prog sync to an existing session.json"
    _session_prog() {
      jq -r '.prog // "none"' "${DECKRD_LOCAL_DATA}/session.json"
    }
    _setup_session() {
      mkdir -p "$DECKRD_LOCAL_DATA"
      printf '%s' '{"active":null,"prog":"go","lang":"ja"}' >"${DECKRD_LOCAL_DATA}/session.json"
    }

    It "[Normal] T-CLI-PRJ-65: explicit --prog rust also sets prog in session.json, keeping other keys"
      _setup_session
      When run bash "$SCRIPT" --project myapp --prog rust
      The status should equal 0
      The result of function _session_prog should equal "rust"
      The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"lang": "ja"'
    End

    It "[Normal] T-CLI-PRJ-66: omitting --prog leaves session.json untouched"
      _setup_session
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The result of function _session_prog should equal "go"
    End

    It "[Normal] T-CLI-PRJ-67: explicit --prog does not create a missing session.json"
      When run bash "$SCRIPT" --project myapp --prog rust
      The status should equal 0
      The output should include "Deckrd project configured."
      The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
    End
  End

  # write_project writes through write_json_file; a failure is reported and stops main
  Describe "write_json_file failure"
    _EXISTING_PROJECT='{"project":"oldapp","created_at":"2025-01-01T00:00:00Z"}'

    # Run a snippet in a fresh bash that sources project.sh (main is guarded by
    # BASH_SOURCE) with write_json_file stubbed to fail. PROJECT_FILE is readonly
    # in project.sh, so this cannot be done in the spec shell.
    # @arg $1 string snippet to run after the stub is defined
    _run_with_failing_write() {
      SCRIPT="$SCRIPT" bash -c '
        . "$SCRIPT"
        validate_env() { return 0; }
        write_json_file() { return 1; }
        '"$1"'
      '
    }
    _write_project_with_failing_write() {
      _run_with_failing_write '
        args_init
        OPTIONS[project]=myapp OPTIONS[project_type]="" OPTIONS[prog]=typescript OPTIONS[ai_model]=sonnet
        write_project'
    }
    _main_with_failing_write() {
      _run_with_failing_write 'main --project myapp'
    }
    _list_project_tmp() {
      find "$DECKRD_LOCAL_DATA" -maxdepth 1 -name '.project.json.tmp*'
    }
    _write_existing_project() {
      mkdir -p "$DECKRD_LOCAL_DATA"
      printf '%s' "$_EXISTING_PROJECT" >"${DECKRD_LOCAL_DATA}/.project.json"
    }
    It "[Error] T-CLI-PRJ-60: .project.json is missing and write_json_file fails -> Error on stderr, status 1, no file created, no tmp"
      When call _write_project_with_failing_write
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${DECKRD_LOCAL_DATA}/.project.json"
      The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-PRJ-61: an existing .project.json exists and write_json_file fails -> status 1, content unchanged, no tmp"
      _write_existing_project
      When call _write_project_with_failing_write
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${DECKRD_LOCAL_DATA}/.project.json"
      The contents of file "${DECKRD_LOCAL_DATA}/.project.json" should equal "$_EXISTING_PROJECT"
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-PRJ-77: an existing .project.json without created_at and write_json_file fails -> status 1, content unchanged, no tmp"
      _EXISTING_PROJECT_WITHOUT_CREATED_AT='{"project":"oldapp"}'
      mkdir -p "$DECKRD_LOCAL_DATA"
      printf '%s' "$_EXISTING_PROJECT_WITHOUT_CREATED_AT" >"${DECKRD_LOCAL_DATA}/.project.json"
      When call _write_project_with_failing_write
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${DECKRD_LOCAL_DATA}/.project.json"
      The contents of file "${DECKRD_LOCAL_DATA}/.project.json" should equal "$_EXISTING_PROJECT_WITHOUT_CREATED_AT"
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-PRJ-62: write_project fails -> main exits 1 and prints no completion message"
      When call _main_with_failing_write
      The status should equal 1
      The stderr should include "Error: write_project: failed to write"
      The stdout should not include "Deckrd project configured."
    End
  End

End
