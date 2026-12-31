#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/reserved-id.lib.unit.spec.sh
# @(#) : BDD unit tests for the bdd-coder copy of reserved-id.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1090,SC1091

# --- Target ---

# The caller's DECKRD_LOCK_WAIT must not reach the library: an invalid value makes the load fail
unset DECKRD_LOCK_WAIT

Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"
# The bdd-coder copy. The cases of the numbering itself are in the deckrd spec
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/bootstrap.lib.sh"
# The cases assign DECKRD_DOCS_DIR, so keep the runtime variables writable
bootstrap_finalize() { :; }
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/reserved-id.lib.sh"

# --- Internal helpers ---

# Constants
# The module that the cases request numbers from
_MODULE='ns/mod'

# Functions
# Creates an empty docs directory and points the library at it
_setup_fixture() {
  DECKRD_DOCS_DIR="$(make_spec_tmpdir)"
}

# Removes the docs directory
_teardown_fixture() {
  rm -rf "$DECKRD_DOCS_DIR"
}

# Writes an n-id index holding 7 in the module
_given_n_id_index() {
  mkdir -p "${DECKRD_DOCS_DIR}/${_MODULE}/tasks"
  echo 7 >"${DECKRD_DOCS_DIR}/${_MODULE}/tasks/tasks.n-tasklist.index"
}

# --- Tests ---

# get_reserved_id of the copy that bdd-coder ships
Describe 'T-NL-RIC: get_reserved_id of the bdd-coder copy'
  Before '_setup_fixture'
  After '_teardown_fixture'

  Describe 'Given: an n-id index holding 7'
    Before '_given_n_id_index'

    Describe 'When: the bdd-coder copy is sourced and a number is requested for n-id'
      Describe 'Then: [T-02-09] - behaves the same as the deckrd copy'
        It '[Normal] T-NL-RIC-01: prints 007 with status 0'
          When call get_reserved_id "$_MODULE" n-id
          The output should equal '007'
          The status should be success
        End
      End
    End
  End
End
