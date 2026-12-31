#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/module-get-default-ns.unit.spec.sh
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

  # git reports a mixed-case repository root
  # shellcheck disable=SC2329
  stub_git_root_myrepo() {
    git() { echo "/home/user/projects/MyRepo"; }
  }

  # --------------------------------------------------------------------------
  # Given: .project.json exists with valid project name
  # --------------------------------------------------------------------------

  Describe "Given: .project.json exists with valid project name"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    setup_project_json() {
      write_project_fixture '{"project":"my-project","project_type":"feature","language":"shell","ai_model":"sonnet","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
    }
    Before "setup_project_json"

    Describe "When: call _get_default_ns"
      It "[Normal] T-CLI-GDN-01: Should: return 0 and output the project name"
        When call _get_default_ns
        The status should equal 0
        The output should equal "my-project"
      End

      It "[Normal] T-CLI-GDN-06: Should: read through the session library, with no jq call of its own"
        When call declare -f _get_default_ns
        The output should include "session_load"
        The output should not include "jq"
      End

      It "[Normal] T-CLI-GDN-07: Should: leave .project.json byte-identical"
        write_project_fixture '{"project":"my-project","x":[1]}'
        cp "${DECKRD_LOCAL_DATA}/.project.json" "${DECKRD_TMPDIR}/project.orig.json"
        When call _get_default_ns
        The status should equal 0
        The output should equal "my-project"
        Assert cmp -s "${DECKRD_TMPDIR}/project.orig.json" "${DECKRD_LOCAL_DATA}/.project.json"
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
      write_project_fixture "$2"
      stub_git_root_myrepo
      When call _get_default_ns
      The status should equal 0
      The output should equal "myrepo"
      The stderr should equal ""
    End
  End

  Describe "Given: .project.json is a directory"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Error] T-CLI-GDN-09: .project.json is a directory -> falls back to the repository name, no stderr"
      mkdir -p "${DECKRD_LOCAL_DATA}/.project.json"
      stub_git_root_myrepo
      When call _get_default_ns
      The status should equal 0
      The output should equal "myrepo"
      The stderr should equal ""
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
