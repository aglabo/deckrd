#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/reserve-n-id.unit.spec.sh
# @(#) : BDD unit tests for reserve-n-id.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- Target ---

# The script under test. Included for the function, and run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/reserve-n-id.sh"
Include "$_SCRIPT"

# --- Internal helpers ---

# Functions
# Creates an empty fixture directory, used as the deckrd local data directory.
# Sets _D to its absolute path
_setup_fixture() {
  _D="$(mktemp -d)"
}

# Removes the fixture directory
_teardown_fixture() {
  rm -rf "$_D"
}

# Creates reservation entries in the fixture.
# $@: entry names such as N-001
_reserved() {
  local name
  for name in "$@"; do
    mkdir -p "${_D}/id-reservations/${name}"
  done
}

# Replaces mkdir with a stub that only records the call, so nothing is created outside the fixture
_record_mkdir() {
  mkdir() { : >"${_D}/mkdir-called"; }
}

# Replaces mkdir with a stub that fails to create any reservation entry, creating nothing
_fail_entry_mkdir() {
  mkdir() {
    [[ ${!#} != */N-* ]] || return 1
    command mkdir "$@"
  }
}

# Replaces mkdir with a stub in which another session creates N-001 just before the target does
_take_first_entry_first() {
  mkdir() {
    [[ ${!#} != */N-001 || -d ${!#} ]] || command mkdir "${!#}"
    command mkdir "$@"
  }
}

# --- Tests ---

# reserve_n_id reserves natural task IDs under the local data directory and prints them
Describe 'T-IDR-RNI: reserve_n_id'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Context 'When: 正常系'
    It '[Normal] T-IDR-RNI-01: no reservation and no count -> reserves N-001'
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-001'
      The path "$_D/id-reservations/N-001" should be directory
    End

    It '[Normal] T-IDR-RNI-02: count 3 -> reserves three IDs in ascending order'
      When call reserve_n_id "$_D" 3
      The status should be success
      The output should equal "$(printf '%s\n' N-001 N-002 N-003)"
      The path "$_D/id-reservations/N-001" should be directory
      The path "$_D/id-reservations/N-002" should be directory
      The path "$_D/id-reservations/N-003" should be directory
    End

    It '[Normal] T-IDR-RNI-03: run as a script -> prints the reserved IDs'
      When run command bash "$_SCRIPT" "$_D" 2
      The status should be success
      The output should equal "$(printf '%s\n' N-001 N-002)"
      The error should equal ''
    End

    It '[Normal] T-IDR-RNI-04: second call -> returns the next number'
      reserve_n_id "$_D" 2 >/dev/null
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-003'
    End

    It '[Normal] T-IDR-RNI-05: gap in the numbers -> returns the number after the maximum'
      _reserved N-001 N-003
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-004'
    End
  End

  Context 'When: 異常系'
    It '[Error] T-IDR-RNI-06: no directory argument under set -u -> fails with an error'
      When run command bash -c 'set -u; . "$1"; reserve_n_id' _ "$_SCRIPT"
      The status should be failure
      The output should equal ''
      The error should start with 'Error:'
    End

    It '[Error] T-IDR-RNI-07: empty directory argument -> fails without creating anything'
      _record_mkdir
      When call reserve_n_id '' 1
      The status should be failure
      The output should equal ''
      The error should start with 'Error:'
      The path "$_D/mkdir-called" should not be exist
    End

    Describe 'count that is not a positive integer'
      Parameters
        '01' 'zero' '0'
        '02' 'negative' '-1'
        '03' 'decimal' '1.5'
        '04' 'non-numeric' 'abc'
        '05' 'explicit empty' ''
      End

      It "[Error] T-IDR-RNI-08-$1: $2 count -> fails and reserves nothing"
        When call reserve_n_id "$_D" "$3"
        The status should be failure
        The output should equal ''
        The error should start with 'Error:'
        The path "$_D/id-reservations" should not be exist
      End
    End

    It '[Error] T-IDR-RNI-09: reservation directory is a file -> fails with an error'
      : >"$_D/id-reservations"
      When call reserve_n_id "$_D" 1
      The status should be failure
      The output should equal ''
      The error should include 'Error:'
    End

    It '[Error] T-IDR-RNI-10: entry creation always fails -> fails with an error'
      mkdir "$_D/id-reservations"
      _fail_entry_mkdir
      When call reserve_n_id "$_D" 1
      The status should be failure
      The output should equal ''
      The error should include 'Error:'
    End
  End

  Context 'When: エッジケース'
    It '[Edge] T-IDR-RNI-11: zero-padded maximum -> not read as octal'
      _reserved N-008
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-009'
      The error should equal ''
    End

    It '[Edge] T-IDR-RNI-12: maximum 999 -> grows to four digits'
      _reserved N-999
      When call reserve_n_id "$_D" 2
      The status should be success
      The output should equal "$(printf '%s\n' N-1000 N-1001)"
    End

    It '[Edge] T-IDR-RNI-13: N-999 and N-1000 -> maximum is numeric, not lexical'
      _reserved N-999 N-1000
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-1001'
    End

    It '[Edge] T-IDR-RNI-14: path with a space -> reserves under that path'
      mkdir "$_D/local data"
      When call reserve_n_id "$_D/local data"
      The status should be success
      The output should equal 'N-001'
      The path "$_D/local data/id-reservations/N-001" should be directory
    End

    It '[Edge] T-IDR-RNI-15: number taken just before reserving it -> takes the next number'
      _take_first_entry_first
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-002'
    End
  End
End
