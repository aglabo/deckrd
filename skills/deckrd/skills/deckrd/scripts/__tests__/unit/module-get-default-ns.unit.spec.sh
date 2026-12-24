#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/__tests__/unit/module-get-default-ns.unit.spec.sh
# @(#) : BDD unit tests for module.sh - _get_default_ns function
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090
# cspell:words myrepo

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_SCRIPTS_DIR}/module.sh"

# ============================================================================
# module.sh: _get_default_ns
# ============================================================================

Describe "T-CLI-GDN: module.sh: _get_default_ns"

  load_script_with_mocks() {
    # shellcheck disable=SC2329
    validate_env() { return 0; }
    export -f validate_env

    # shellcheck disable=SC1090
    . "$SCRIPT"
  }
  Before "load_script_with_mocks"
  Before "init_vars"

  # --------------------------------------------------------------------------
  # Given: .project.json exists with valid project name
  # --------------------------------------------------------------------------

  Describe "Given: .project.json exists with valid project name"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    setup_project_json() {
      mkdir -p "$DECKRD_LOCAL_DATA"
      printf '{"project":"my-project","project_type":"feature","language":"shell","ai_model":"sonnet","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}\n' \
        >"${DECKRD_LOCAL_DATA}/.project.json"
    }
    Before "setup_project_json"

    Describe "When: call _get_default_ns"
      It "[Normal] T-CLI-GDN-01: Should: return 0 and output the project name"
        When call _get_default_ns
        The status should equal 0
        The output should equal "my-project"
      End
    End
  End

  # --------------------------------------------------------------------------
  # Given: .project.json does not exist, inside a git repository
  # --------------------------------------------------------------------------

  Describe "Given: no .project.json, inside a git repository"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    setup_git_repo() {
      # Mock: git rev-parse --show-toplevel returns the local repository root
      # shellcheck disable=SC2329
      git() {
        if [[ "$1" == "rev-parse" && "$2" == "--show-toplevel" ]]; then
          echo "/home/user/projects/myrepo"
          return 0
        fi
        command git "$@"
      }
      export -f git
    }
    Before "setup_git_repo"

    Describe "When: call _get_default_ns"
      It "[Normal] T-CLI-GDN-02: Should: return 0 and output the repository directory name"
        When call _get_default_ns
        The status should equal 0
        The output should equal "myrepo"
      End
    End
  End

  # --------------------------------------------------------------------------
  # Given: .project.json gives no usable project name, or git gives an unusual root
  # --------------------------------------------------------------------------

  Describe "Given: .project.json without a usable project name"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Parameters
      "01" '{"project":""}'
      "02" '{}'
      "03" '{"project":null}'
      "04" 'not json'
      "05" ''
    End

    It "[Edge] T-CLI-GDN-04-$1: content '$2' -> falls back to the lowercased repository name"
      printf '%s' "$2" >"${DECKRD_LOCAL_DATA}/.project.json"
      git() { echo "/home/user/projects/MyRepo"; }
      When call _get_default_ns
      The status should equal 0
      The output should equal "myrepo"
    End
  End

  Describe "Given: git reports an empty repository root"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Error] T-CLI-GDN-05: Should: return 1 and report that no repository name can be extracted"
      git() { echo ""; }
      When call _get_default_ns
      The status should equal 1
      The stderr should include "Cannot extract repository name"
    End
  End

  # --------------------------------------------------------------------------
  # Given: .project.json does not exist, not in a git repository
  # --------------------------------------------------------------------------

  Describe "Given: no .project.json, not in a git repository"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    setup_no_git_repo() {
      # Mock: git rev-parse --show-toplevel fails
      # shellcheck disable=SC2329
      git() {
        if [[ "$1" == "rev-parse" && "$2" == "--show-toplevel" ]]; then
          return 1
        fi
        command git "$@"
      }
      export -f git
    }
    Before "setup_no_git_repo"

    Describe "When: call _get_default_ns"
      It "[Error] T-CLI-GDN-03: Should: return 1 and output error message to stderr"
        When call _get_default_ns
        The status should equal 1
        The stderr should include "Error"
      End
    End
  End

End
