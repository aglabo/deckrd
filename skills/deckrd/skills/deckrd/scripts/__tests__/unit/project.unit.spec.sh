#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/project.unit.spec.sh
# @(#) : ShellSpec tests for project.sh
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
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
  _project_language() {
    jq -r '.language' "${DECKRD_LOCAL_DATA}/.project.json"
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
  _project_type_json() {
    jq -c '.project_type' "${DECKRD_LOCAL_DATA}/.project.json"
  }
  # Fixture: an existing .project.json with every key
  # @arg $1 string prog
  # @arg $2 string ai_model
  _write_full_project() {
    write_project_fixture "{\"project\":\"oldapp\",\"project_type\":\"\",\"prog\":\"$1\",\"ai_model\":\"$2\",\"created_at\":\"2025-01-01T00:00:00Z\",\"updated_at\":\"2025-01-01T00:00:00Z\"}"
  }
  _list_session_tmp() { find "$DECKRD_LOCAL_DATA" -maxdepth 1 -name 'session.json.tmp*'; }

  # Snapshot the local data directory, then report whether it still matches byte for byte
  # (a file created, changed or removed since the snapshot makes diff fail)
  _snapshot_local_files() {
    mkdir -p "$DECKRD_LOCAL_DATA" "${DECKRD_TMPDIR}/snap"
    cp -a "${DECKRD_LOCAL_DATA}/." "${DECKRD_TMPDIR}/snap/"
  }
  _local_files_unchanged() {
    diff -r "${DECKRD_LOCAL_DATA}" "${DECKRD_TMPDIR}/snap" && echo unchanged
  }

  Describe "Given: a preset SESSION_FILE"
    _run_project_with_session_file() {
      env -u DECKRD_DOCS -u DECKRD_DOCS_DIR PROJECT_ROOT="$DECKRD_TMPDIR" \
        SESSION_FILE="${DECKRD_TMPDIR}/custom.json" \
        bash -c 'cd "$PROJECT_ROOT" && bash "$@"' _ "$SCRIPT" "$@"
    }
    _custom_session() { cat "${DECKRD_TMPDIR}/custom.json"; }

    It "[Normal] T-CLI-PRJ-48: --prog writes session.json under DECKRD_LOCAL_DATA and leaves SESSION_FILE alone"
      write_session_fixture '{"prog":"bash"}'
      printf '%s' '{"prog":"bash"}' >"${DECKRD_TMPDIR}/custom.json"
      When run _run_project_with_session_file --project myapp --prog python
      The status should equal 0
      The output should be present
      The stderr should equal ""
      The result of function session_prog_and_lang should equal "python,none"
      The result of function _custom_session should equal '{"prog":"bash"}'
    End
  End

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
      write_project_fixture '{"project":"oldapp","project_type":"lib","created_at":"2025-01-01T00:00:00Z"}'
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
      write_project_fixture '{"project":"oldapp","language":"go","created_at":"2025-01-01T00:00:00Z","updated_at":"2025-01-01T00:00:00Z"}'
    }

    It "[Normal] T-CLI-PRJ-39: the updated file has prog, keeps language go and the same created_at"
      When run bash "$SCRIPT" --project newapp --prog typescript
      The status should equal 0
      The output should include "newapp"
      The result of function _project_prog should equal "typescript"
      The result of function _project_language should equal "go"
      The result of function _project_created_at should equal "2025-01-01T00:00:00Z"
    End
  End

  Describe "updating an existing .project.json with an unrelated key"
    _project_values() {
      jq -r '[.project, .project_type, .prog, .ai_model, .team, .created_at] | join(",")' \
        "${DECKRD_LOCAL_DATA}/.project.json"
    }

    It "[Normal] T-CLI-PRJ-42: given options replace the stored values, and team and created_at are kept"
      write_project_fixture '{"project":"oldapp","project_type":"lib","prog":"python","ai_model":"opus","team":"core","created_at":"2025-01-01T00:00:00Z"}'
      When run bash "$SCRIPT" --project newapp --project-type cli --prog go --ai-model sonnet
      The status should equal 0
      The output should include "newapp"
      The result of function _project_values should equal "newapp,cli,go,sonnet,core,2025-01-01T00:00:00Z"
      The result of function _project_updated_at should not equal ""
      The result of function _project_updated_at should not equal "null"
    End
  End

  Describe "values at the boundaries of the merge"
    _project_meta() {
      jq -c '.meta' "${DECKRD_LOCAL_DATA}/.project.json"
    }

    It "[Edge] T-CLI-PRJ-52: an unrelated nested value is kept unchanged"
      write_project_fixture '{"project":"oldapp","meta":{"tags":["a","b"],"n":1,"x":null}}'
      When run bash "$SCRIPT" --project newapp
      The status should equal 0
      The output should include "newapp"
      The result of function _project_meta should equal '{"tags":["a","b"],"n":1,"x":null}'
    End

    _project_keys_and_type() {
      jq -c '[keys, .project_type]' "${DECKRD_LOCAL_DATA}/.project.json"
    }

    It "[Edge] T-CLI-PRJ-53: a missing file gets exactly the six keys, with an empty project_type"
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "myapp"
      The result of function _project_keys_and_type should equal '[["ai_model","created_at","prog","project","project_type","updated_at"],""]'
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
      write_project_fixture "$4"
      When run bash "$SCRIPT" --project newapp
      The status should equal 0
      The output should include "newapp"
      The result of function _project_created_at should not equal ""
      The result of function _project_created_at should not equal "null"
      The result of function _project_created_at should not equal "2025-01-01T00:00:00Z"
      The result of function _project_created_at should equal "$(_project_updated_at)"
    End
  End

  Describe "a stored JSON false counts as absent"
    It "[Normal] T-CLI-PRJ-05: a false created_at is replaced by the timestamp of this run, equal to updated_at"
      write_project_fixture '{"project":"oldapp","created_at":false,"updated_at":"2025-01-01T00:00:00Z"}'
      When run bash "$SCRIPT" --project newapp
      The status should equal 0
      The output should include "newapp"
      The result of function _project_created_at should not equal "false"
      The result of function _project_created_at should equal "$(_project_updated_at)"
    End

    It "[Normal] T-CLI-PRJ-07: a false project_type is written as an empty string, as a missing one"
      write_project_fixture '{"project":"oldapp","project_type":false}'
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "myapp"
      The result of function _project_type_json should equal '""'
    End

    It "[Normal] T-CLI-PRJ-08: a false ai_model is replaced by the default sonnet, as a missing one"
      write_project_fixture '{"project":"oldapp","ai_model":false}'
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "  ai_model:     sonnet"
      The result of function _project_ai_model should equal "sonnet"
    End

    It "[Normal] T-CLI-PRJ-19: --project-type and --ai-model win over a stored false"
      write_project_fixture '{"project":"oldapp","project_type":false,"ai_model":false}'
      When run bash "$SCRIPT" --project myapp --project-type cli --ai-model opus
      The status should equal 0
      The output should include "myapp"
      The result of function _project_type_json should equal '"cli"'
      The result of function _project_ai_model should equal "opus"
    End
  End

  Describe "stored values other than JSON false are unchanged"
    It "[Edge] T-CLI-PRJ-23: a stored string \"false\" is kept in all three keys"
      write_project_fixture '{"project":"oldapp","project_type":"false","ai_model":"false","created_at":"false"}'
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "myapp"
      The result of function _project_type_json should equal '"false"'
      The result of function _project_ai_model should equal "false"
      The result of function _project_created_at should equal "false"
    End

    It "[Edge] T-CLI-PRJ-30: a stored true is kept as the text true in all three keys"
      write_project_fixture '{"project":"oldapp","project_type":true,"ai_model":true,"created_at":true}'
      When run bash "$SCRIPT" --project myapp
      The status should equal 0
      The output should include "myapp"
      The result of function _project_type_json should equal '"true"'
      The result of function _project_ai_model should equal "true"
      The result of function _project_created_at should equal "true"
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
    Before "_write_full_project typescript opus"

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

  Describe "--ai-model validation"
    It "[Normal] T-CLI-PRJ-93: a provider-prefixed model is accepted and saved, with no stderr"
      When run bash "$SCRIPT" --project myapp --ai-model openai/gpt-4o
      The status should equal 0
      The output should include "  ai_model:     openai/gpt-4o"
      The stderr should be blank
      The result of function _project_ai_model should equal "openai/gpt-4o"
    End

    It "[Error] T-CLI-PRJ-94: an unknown model exits 1 with the error and writes no file"
      _snapshot_local_files
      When run bash "$SCRIPT" --project myapp --ai-model unknown-model
      The status should equal 1
      The stderr should equal "Error: unknown AI model: unknown-model"
      The output should be blank
      The result of function _local_files_unchanged should equal "unchanged"
    End

    It "[Error] T-CLI-PRJ-95: an unknown model leaves an existing .project.json and session.json byte-identical"
      _write_full_project typescript opus
      write_session_fixture '{"active":null,"prog":"go","lang":"ja"}'
      _snapshot_local_files
      When run bash "$SCRIPT" --project myapp --ai-model bogus
      The status should equal 1
      The stderr should equal "Error: unknown AI model: bogus"
      The output should be blank
      The result of function _local_files_unchanged should equal "unchanged"
    End

    It "[Error] T-CLI-PRJ-96: an unknown model with --prog go leaves session.json identical and creates no .project.json"
      write_session_fixture '{"active":null,"prog":"typescript"}'
      _snapshot_local_files
      When run bash "$SCRIPT" --project myapp --prog go --ai-model bogus
      The status should equal 1
      The stderr should equal "Error: unknown AI model: bogus"
      The output should be blank
      The result of function _local_files_unchanged should equal "unchanged"
    End

    It "[Edge] T-CLI-PRJ-97: an empty --ai-model exits 1 as a missing value and writes no file"
      _snapshot_local_files
      When run bash "$SCRIPT" --project myapp --ai-model ""
      The status should equal 1
      The output should include "Usage:"
      The stderr should include "--ai-model requires a value"
      The result of function _local_files_unchanged should equal "unchanged"
    End

    It "[Edge] T-CLI-PRJ-98: a model in a different case (Sonnet) is rejected and writes no file"
      _snapshot_local_files
      When run bash "$SCRIPT" --project myapp --ai-model Sonnet
      The status should equal 1
      The stderr should equal "Error: unknown AI model: Sonnet"
      The output should be blank
      The result of function _local_files_unchanged should equal "unchanged"
    End

    It "[Edge] T-CLI-PRJ-99: a provider prefix with an empty model (anthropic/) is rejected and writes no file"
      _snapshot_local_files
      When run bash "$SCRIPT" --project myapp --ai-model anthropic/
      The status should equal 1
      The stderr should equal "Error: unknown AI model: anthropic/"
      The output should be blank
      The result of function _local_files_unchanged should equal "unchanged"
    End
  End

  Describe "prog carry-over from an existing .project.json"
    Before "_write_full_project go sonnet"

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
    _session_lang() {
      jq -r '.lang // "none"' "${DECKRD_LOCAL_DATA}/session.json"
    }
    _setup_session() {
      write_session_fixture '{"active":null,"prog":"go","lang":"ja"}'
    }

    It "[Normal] T-CLI-PRJ-65: explicit --prog rust also sets prog in session.json, keeping other keys"
      _setup_session
      When run bash "$SCRIPT" --project myapp --prog rust
      The status should equal 0
      The result of function _session_prog should equal "rust"
      The result of function _session_lang should equal "ja"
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

  Describe "--prog and a legacy programming-language lang"
    It "[Normal] T-CLI-PRJ-85: lang python with --prog go becomes prog go and lang is removed"
      write_session_fixture '{"active":null,"lang":"python"}'
      When run bash "$SCRIPT" --project app --prog go
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(session_prog_and_lang)" should equal "go,none"
      The value "$(session_query '.active')" should equal "null"
    End

    It "[Normal] T-CLI-PRJ-86: lang bash (old alias of shell) with --prog rust becomes prog rust, not bash or shell, and lang is removed"
      write_session_fixture '{"active":null,"lang":"bash"}'
      When run bash "$SCRIPT" --project app --prog rust
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(session_prog_and_lang)" should equal "rust,none"
    End

    It "[Edge] T-CLI-PRJ-87: lang ja (document language) with --prog go keeps lang ja and sets prog go"
      write_session_fixture '{"active":null,"lang":"ja"}'
      When run bash "$SCRIPT" --project app --prog go
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(session_prog_and_lang)" should equal "go,ja"
    End

    It "[Edge] T-CLI-PRJ-88: an existing prog is replaced by --prog rust and lang python is kept"
      write_session_fixture '{"prog":"go","lang":"python"}'
      When run bash "$SCRIPT" --project app --prog rust
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(session_prog_and_lang)" should equal "rust,python"
    End

    It "[Edge] T-CLI-PRJ-91: null prog with lang python and --prog go -> prog go, lang removed"
      write_session_fixture '{"prog":null,"lang":"python"}'
      When run bash "$SCRIPT" --project app --prog go
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(session_prog_and_lang)" should equal "go,none"
    End

    It "[Edge] T-CLI-PRJ-92: empty prog with lang python and --prog go -> prog go, lang removed"
      write_session_fixture '{"prog":"","lang":"python"}'
      When run bash "$SCRIPT" --project app --prog go
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(session_prog_and_lang)" should equal "go,none"
    End

    It "[Error] T-CLI-PRJ-89: a non-object session.json with --prog go -> status 1, Error on stderr, .project.json written, session.json unchanged, no tmp"
      write_session_fixture '[]'
      When run bash "$SCRIPT" --project app --prog go
      The status should equal 1
      The stderr should include "Error:"
      The result of function _project_prog should equal "go"
      The contents of file "${DECKRD_LOCAL_DATA}/session.json" should equal '[]'
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Error] T-CLI-PRJ-75: a 0-byte session.json with --prog go -> status 1, session_set_prog Error on stderr, file still 0 bytes, no tmp"
      write_session_fixture '{}'
      : > "${DECKRD_LOCAL_DATA}/session.json"
      When run bash "$SCRIPT" --project app --prog go
      The status should equal 1
      The stderr should include "Error: session_set_prog: failed to write"
      The path "${DECKRD_LOCAL_DATA}/session.json" should be empty file
      The value "$(_list_session_tmp)" should be blank
    End

    It "[State] T-CLI-PRJ-90: without --prog a legacy lang python is left alone and no prog is added"
      write_project_fixture '{"project":"oldapp","prog":"go"}'
      write_session_fixture '{"active":null,"lang":"python"}'
      When run bash "$SCRIPT" --project app
      The status should equal 0
      The output should include "  prog:         go"
      The value "$(session_prog_and_lang)" should equal ",python"
    End
  End

  Describe "a language key is not migrated"
    _LEGACY_PROJECT='{"project":"oldapp","language":"go","created_at":"2025-01-01T00:00:00Z"}'

    It "[Normal] T-CLI-PRJ-78: .project.json with only language go gets the default prog, language and created_at kept"
      write_project_fixture "$_LEGACY_PROJECT"
      When run bash "$SCRIPT" --project oldapp
      The status should equal 0
      The output should include "  prog:         typescript"
      The result of function _project_prog should equal "typescript"
      The result of function _project_language should equal "go"
      The result of function _project_created_at should equal "2025-01-01T00:00:00Z"
    End

    # session_query / write_session_fixture come from spec_helper.sh
    _prog_and_language() { session_query '[.prog, has("language")] | join(",")'; }

    It "[Normal] T-CLI-PRJ-79: without --prog, a session.json with only language go is unchanged"
      write_session_fixture '{"active":null,"language":"go"}'
      When run bash "$SCRIPT" --project oldapp
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(_prog_and_language)" should equal ",true"
    End

    It "[Normal] T-CLI-PRJ-80: --prog rust sets prog and keeps the session language key"
      write_session_fixture '{"active":null,"language":"go"}'
      When run bash "$SCRIPT" --project oldapp --prog rust
      The status should equal 0
      The output should include "Deckrd project configured."
      The value "$(_prog_and_language)" should equal "rust,true"
    End

    It "[Edge] T-CLI-PRJ-82: a missing session.json is not created"
      write_project_fixture "$_LEGACY_PROJECT"
      When run bash "$SCRIPT" --project oldapp
      The status should equal 0
      The output should include "Deckrd project configured."
      The result of function _project_prog should equal "typescript"
      The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
    End

    It "[Edge] T-CLI-PRJ-83: without --prog a non-object session.json is not read: exit 0, no warning, unchanged"
      write_project_fixture "$_LEGACY_PROJECT"
      write_session_fixture '[]'
      When run bash "$SCRIPT" --project oldapp
      The status should equal 0
      The output should include "Deckrd project configured."
      The stderr should equal ""
      The contents of file "${DECKRD_LOCAL_DATA}/session.json" should equal '[]'
    End
  End

  Describe "Given: an existing .project.json with a language key"
    _prog_and_language_key() {
      jq -c '[.prog, .language]' "${DECKRD_LOCAL_DATA}/.project.json"
    }

    Describe "When: project.sh updates the file (without --prog unless stated)"
      Describe "Then: [T-02-01] - the language key is not read"
        It "[Normal] T-CLI-PRJ-47: language go -> default prog, language go kept"
          write_project_fixture '{"project":"old","language":"go"}'
          When run bash "$SCRIPT" --project myapp
          The status should equal 0
          The output should include "  prog:         typescript"
          The result of function _prog_and_language_key should equal '["typescript","go"]'
        End
      End

      Describe "Then: [T-02-03] - a stored or given prog is used"
        It "[Edge] T-CLI-PRJ-50: prog rust with language ja -> prog rust, language not evaluated"
          write_project_fixture '{"project":"old","prog":"rust","language":"ja"}'
          When run bash "$SCRIPT" --project myapp
          The status should equal 0
          The output should include "  prog:         rust"
          The stderr should not include "Warning:"
          The result of function _project_prog should equal "rust"
        End

        It "[Edge] T-CLI-PRJ-51: explicit --prog go with language ja -> prog go, language not evaluated"
          write_project_fixture '{"project":"old","language":"ja"}'
          When run bash "$SCRIPT" --project myapp --prog go
          The status should equal 0
          The output should include "  prog:         go"
          The stderr should not include "Warning:"
          The result of function _project_prog should equal "go"
        End
      End
    End
  End

  # write_project writes through session_save; a failure is reported and stops main
  Describe "session_save failure"
    _EXISTING_PROJECT='{"project":"oldapp","created_at":"2025-01-01T00:00:00Z"}'

    # Run a snippet in a fresh bash that sources project.sh (main is guarded by
    # BASH_SOURCE) with session_save stubbed to fail. PROJECT_FILE is readonly
    # in project.sh, so this cannot be done in the spec shell.
    # @arg $1 string snippet to run after the stub is defined
    _run_with_failing_write() {
      SCRIPT="$SCRIPT" bash -c '
        . "$SCRIPT"
        validate_env() { return 0; }
        session_save() { return 1; }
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
    It "[Error] T-CLI-PRJ-60: .project.json is missing and session_save fails -> Error on stderr, status 1, no file created, no tmp"
      When call _write_project_with_failing_write
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${DECKRD_LOCAL_DATA}/.project.json"
      The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-PRJ-61: an existing .project.json exists and session_save fails -> status 1, content unchanged, no tmp"
      write_project_fixture "$_EXISTING_PROJECT"
      When call _write_project_with_failing_write
      The status should equal 1
      The stderr should include "Error: write_project: failed to write: ${DECKRD_LOCAL_DATA}/.project.json"
      The contents of file "${DECKRD_LOCAL_DATA}/.project.json" should equal "$_EXISTING_PROJECT"
      The value "$(_list_project_tmp)" should be blank
    End

    It "[Error] T-CLI-PRJ-77: an existing .project.json without created_at and session_save fails -> status 1, content unchanged, no tmp"
      _EXISTING_PROJECT_WITHOUT_CREATED_AT='{"project":"oldapp"}'
      write_project_fixture "$_EXISTING_PROJECT_WITHOUT_CREATED_AT"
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

  Describe "a broken .project.json is not recreated"
    # An existing session.json that --prog / --ai-model would change, then the snapshot
    _snapshot_with_session() {
      write_session_fixture '{"active":null,"prog":"go","ai_model":"sonnet"}'
      _snapshot_local_files
    }

    Describe "with a broken content"
      # Column 1 is the case number, column 2 the category, column 3 what the file holds, column 4 its content
      Parameters
        '01' 'Error' 'no byte' ''
        '02' 'Error' 'invalid JSON' '{"project":'
        '03' 'Error' 'several JSON values' '{}{}'
        '04' 'Error' 'a top-level array' '[1]'
        '05' 'Error' 'a NaN literal' '{"project":NaN}'
        '06' 'Edge' 'an object created_at' '{"created_at":{}}'
        '07' 'Error' 'a UTF-8 BOM before an object' $'\xef\xbb\xbf{"project":"old"}'
        '08' 'Error' 'an array project_type' '{"project_type":["lib"]}'
      End

      It "[$2] T-CLI-PRJ-54-$1: .project.json holding $3 -> read error, exit 1, no file changed"
        write_project_fixture "$4"
        _snapshot_with_session
        When run bash "$SCRIPT" --project myapp --prog rust --ai-model opus
        The status should equal 1
        The stderr should equal "Error: write_project: failed to read: ${DECKRD_LOCAL_DATA}/.project.json"
        The output should be blank
        The result of function _local_files_unchanged should equal "unchanged"
      End
    End

    Describe "with a path that is not a regular file"
      It "[Edge] T-CLI-PRJ-76: a directory at the .project.json path -> read error, exit 1, no file changed"
        mkdir -p "${DECKRD_LOCAL_DATA}/.project.json"
        _snapshot_with_session
        When run bash "$SCRIPT" --project myapp --prog rust --ai-model opus
        The status should equal 1
        The stderr should equal "Error: write_project: failed to read: ${DECKRD_LOCAL_DATA}/.project.json"
        The output should be blank
        The result of function _local_files_unchanged should equal "unchanged"
      End
    End
  End

  # --ai-model reaches session.json only when given on the command line
  Describe "T-CLI-SSAM: sync_session_ai_model"
    _session_ai_model() { session_query '.ai_model'; }

    Describe "When: project.sh is run with --ai-model"
      Describe "Then: [N-084-01] - ai_model is written to session.json"
        It "[Normal] T-CLI-SSAM-01: --ai-model opus replaces the session ai_model and keeps other keys"
          write_session_fixture '{"active":null,"prog":"go","ai_model":"sonnet"}'
          When run bash "$SCRIPT" --project myapp --ai-model opus
          The status should equal 0
          The output should include "Deckrd project configured."
          The value "$(session_query '[.ai_model, .prog, .active] | tojson')" should equal '["opus","go",null]'
        End

        It "[Normal] T-CLI-SSAM-02: --prog rust and --ai-model opus are both written to session.json"
          write_session_fixture '{"active":null,"prog":"go","ai_model":"sonnet"}'
          When run bash "$SCRIPT" --project myapp --prog rust --ai-model opus
          The status should equal 0
          The output should include "Deckrd project configured."
          The value "$(session_query '[.prog, .ai_model] | join(",")')" should equal "rust,opus"
        End
      End

      Describe "Then: [N-084-01] - a failed ai_model write stops main"
        _snapshot_session() { cp "${DECKRD_LOCAL_DATA}/session.json" "${DECKRD_TMPDIR}/session.before"; }
        _session_unchanged() { cmp "${DECKRD_LOCAL_DATA}/session.json" "${DECKRD_TMPDIR}/session.before" && echo unchanged; }

        _write_session_raw() {
          write_session_fixture ''
          printf '%s' "$1" > "${DECKRD_LOCAL_DATA}/session.json"
        }

        Parameters
          "01" '[]' "an array"
          "02" '{"active":null,' "a broken JSON"
          "03" 'null' "a null"
          "04" '' "a 0-byte"
        End

        It "[Error] T-CLI-SSAM-03-$1: $3 session.json exits 1 after writing .project.json, stays byte-identical and leaves no tmp"
          _write_session_raw "$2"
          _snapshot_session
          When run bash "$SCRIPT" --project myapp --ai-model opus
          The status should equal 1
          The stderr should include "Error: session_set_ai_model"
          The result of function _project_ai_model should equal "opus"
          The output should not include "Deckrd project configured."
          The result of function _session_unchanged should equal "unchanged"
          The value "$(_list_session_tmp)" should be blank
        End
      End

      Describe "Then: [N-084-01] - the explicit default and a missing file"
        It "[Edge] T-CLI-SSAM-04: an explicit --ai-model sonnet (the default) replaces a session opus"
          write_session_fixture '{"active":null,"ai_model":"opus"}'
          When run bash "$SCRIPT" --project myapp --ai-model sonnet
          The status should equal 0
          The output should include "Deckrd project configured."
          The result of function _session_ai_model should equal "sonnet"
        End
      End
    End

    Describe "When: project.sh is run with --ai-model and without --prog"
      Describe "Then: [N-140-03] - nothing about prog changes"
        It "[Edge] T-CLI-SSAM-10: --ai-model opus keeps a legacy lang python and adds no prog"
          write_session_fixture '{"active":null,"lang":"python"}'
          When run bash "$SCRIPT" --project app --ai-model opus
          The status should equal 0
          The output should include "Deckrd project configured."
          The value "$(session_query '[.ai_model, .lang, has("prog")] | tojson')" should equal '["opus","python",false]'
        End
      End
    End

    Describe "When: project.sh is run without --ai-model"
      Describe "Then: [N-084-02] - session.json ai_model is left as it was"
        It "[Normal] T-CLI-SSAM-05: without .project.json a session opus is kept and the default is not copied"
          write_session_fixture '{"active":null,"ai_model":"opus"}'
          When run bash "$SCRIPT" --project myapp
          The status should equal 0
          The output should include "Deckrd project configured."
          The result of function _session_ai_model should equal "opus"
          The result of function _project_ai_model should equal "sonnet"
        End

        It "[Normal] T-CLI-SSAM-07: a .project.json opus is not copied over a session sonnet"
          _write_full_project typescript opus
          write_session_fixture '{"active":null,"prog":"go","ai_model":"sonnet"}'
          When run bash "$SCRIPT" --project myapp
          The status should equal 0
          The output should include "Deckrd project configured."
          The result of function _session_ai_model should equal "sonnet"
          The result of function _project_ai_model should equal "opus"
        End

        It "[Edge] T-CLI-SSAM-08: a session.json without ai_model does not get the key"
          _write_full_project typescript opus
          write_session_fixture '{"active":null,"prog":"go"}'
          When run bash "$SCRIPT" --project myapp
          The status should equal 0
          The output should include "Deckrd project configured."
          The value "$(session_query 'has("ai_model")')" should equal "false"
        End

        It "[Edge] T-CLI-SSAM-09: --prog rust writes prog and leaves the session ai_model"
          _write_full_project typescript opus
          write_session_fixture '{"active":null,"prog":"go","ai_model":"sonnet"}'
          When run bash "$SCRIPT" --project myapp --prog rust
          The status should equal 0
          The output should include "Deckrd project configured."
          The value "$(session_query '[.prog, .ai_model] | join(",")')" should equal "rust,sonnet"
        End
      End
    End

    Describe "When: project.sh is run with --ai-model and there is no session.json"
      Describe "Then: [N-084-01] - session.json is not created"
        It "[Edge] T-CLI-SSAM-06: a missing session.json is not created"
          When run bash "$SCRIPT" --project myapp --ai-model opus
          The status should equal 0
          The output should include "Deckrd project configured."
          The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
        End
      End
    End
  End
End
