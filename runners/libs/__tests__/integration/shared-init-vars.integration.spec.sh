#!/usr/bin/env bash
# src: ./runners/libs/__tests__/integration/shared-init-vars.integration.spec.sh
# @(#) : BDD integration tests for the init-vars.lib.sh copy used by scripts/
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# The behavior of init-vars.lib.sh is tested by ../unit/init-vars.lib.unit.spec.sh. This spec keeps the copy
# identical to it, and checks that the copy loads scripts/libs/path.lib.sh and puts a relative path under the
# project root.

# Prints a library without its "# src:" line, the only line allowed to differ
_body_of() {
  grep -v '^# src:' "${SHELLSPEC_PROJECT_ROOT}/$1"
}

# Runs a command in a fresh bash that has sourced the copy, so that guards and inherited values do not count
_with_copy() {
  env -u PROJECT_ROOT bash -c '. "$1" && eval "$2"' bash "${SHELLSPEC_PROJECT_ROOT}/scripts/libs/init-vars.lib.sh" "$1"
}

Describe "T-SCR-INI: scripts/libs/init-vars.lib.sh"
  Describe "Given: the runners init-vars.lib.sh as the source of truth"
    Describe "When: the two files are compared"
      Describe "Then: [T-02-01] - they differ only in the src line"
        It "[Normal] T-SCR-INI-01: the copy has the same body"
          When call _body_of scripts/libs/init-vars.lib.sh
          The status should be success
          The output should eq "$(_body_of runners/libs/init-vars.lib.sh)"
        End
      End
    End
  End

  Describe "Given: a shell that sources the copy"
    Describe "When: normalize_path is looked up"
      Describe "Then: [T-02-02] - it is usable"
        It "[Normal] T-SCR-INI-02: path.lib.sh is loaded from scripts/libs"
          When call _with_copy 'shopt -s extdebug; declare -F normalize_path'
          The status should be success
          The output should end with "/scripts/libs/path.lib.sh"
        End
      End
    End

    Describe "When: a relative path is normalized"
      Describe "Then: [T-02-02] - it is put under the project root"
        It "[Normal] T-SCR-INI-03: normalize_path resolves it under the project root"
          When call _with_copy 'normalize_path scripts/libs'
          The status should be success
          The output should eq "${SHELLSPEC_PROJECT_ROOT}/scripts/libs"
        End
      End
    End
  End
End
