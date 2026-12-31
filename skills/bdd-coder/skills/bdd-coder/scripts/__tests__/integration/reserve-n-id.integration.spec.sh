#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/integration/reserve-n-id.integration.spec.sh
# @(#) : BDD integration tests for reserve-n-id.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"

# --- Internal helpers ---

# Constants
# The script under test. Run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/reserve-n-id.sh"

# Functions
# Creates an empty fixture directory, used as the deckrd local data directory
_setup_fixture() {
  _D="$(make_spec_tmpdir)"
}

# Removes the fixture directory
_teardown_fixture() {
  rm -rf "$_D"
}

# Runs two reservations of 20 IDs at the same time against the fixture.
# Prints the total, unique, and entry counts. Fails when either run fails
_reserve_in_parallel() {
  local first second
  bash "$_SCRIPT" "$_D" 20 >"${_D}/first.out" &
  first=$!
  bash "$_SCRIPT" "$_D" 20 >"${_D}/second.out" &
  second=$!
  wait "$first" || return 1
  wait "$second" || return 1

  local -a ids unique entries
  mapfile -t ids < <(cat "${_D}/first.out" "${_D}/second.out")
  mapfile -t unique < <(printf '%s\n' "${ids[@]}" | sort -u)
  entries=("${_D}/id-reservations"/N-*)
  echo "total=${#ids[@]} unique=${#unique[@]} entries=${#entries[@]}"
}

# --- Tests ---

# Concurrent runs of reserve-n-id.sh against one local data directory
Describe 'T-IDR-RNII: reserve-n-id.sh'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  It '[Edge] T-IDR-RNII-01: two parallel runs -> never hand out the same ID'
    When call _reserve_in_parallel
    The status should be success
    The output should equal 'total=40 unique=40 entries=40'
    The error should equal ''
  End
End
