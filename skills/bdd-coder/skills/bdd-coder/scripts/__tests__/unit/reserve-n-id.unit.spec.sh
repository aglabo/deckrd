#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/reserve-n-id.unit.spec.sh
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
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"

# --- Internal helpers ---

# Functions
# Creates an empty fixture directory, used as the deckrd local data directory.
# Sets _D to its absolute path
_setup_fixture() {
  _D="$(make_spec_tmpdir)"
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

# Prints how many reservation entries the fixture holds
_count_reservations() {
  local entries=("${_D}"/id-reservations/N-*)
  echo "${#entries[@]}"
}

# Replaces mkdir with a stub that only records the call, so nothing is created outside the fixture
_record_mkdir() {
  mkdir() { : >"${_D}/mkdir-called"; }
}

# Replaces mkdir with a stub that exits 0 on an existing directory, as uutils mkdir
# does for the loser of a race, and delegates otherwise
_succeed_on_existing_dir() {
  mkdir() {
    [[ ! -d ${!#} ]] || return 0
    command mkdir "$@"
  }
}

# Replaces _max_reserved_number with a stub that reports no reservation, as read
# before another session made its entry
_read_no_reservation() {
  _max_reserved_number() { echo 0; }
}

# Replaces _max_reserved_number with a stub that removes the reservation directory,
# so that no entry can be created, and reports no reservation
_remove_store_before_reserving() {
  _max_reserved_number() { rmdir "$1" && echo 0; }
}

# Replaces _reserve_next with a stub that fails at once, so that a count that is wrongly
# accepted stops the run instead of reserving until the disk is full
_stop_at_first_reservation() {
  _reserve_next() { return 1; }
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
      The path "$_D/id-reservations/N-001" should be file
    End

    It '[Normal] T-IDR-RNI-02: count 3 -> reserves three IDs in ascending order'
      When call reserve_n_id "$_D" 3
      The status should be success
      The output should equal "$(printf '%s\n' N-001 N-002 N-003)"
      The path "$_D/id-reservations/N-001" should be file
      The path "$_D/id-reservations/N-002" should be file
      The path "$_D/id-reservations/N-003" should be file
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

    It '[Normal] T-IDR-RNI-20: count 3 -> reserves exactly three IDs and files'
      When call reserve_n_id "$_D" 3
      The status should be success
      The output should equal "$(printf '%s\n' N-001 N-002 N-003)"
      The error should equal ''
      The path "$_D/id-reservations/N-003" should be file
      The path "$_D/id-reservations/N-004" should not be exist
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
        '06' 'leading space' ' 1'
        '07' 'trailing space' '1 '
        '08' 'trailing newline' $'1\n'
        '09' 'leading zero' '01'
        '10' 'blank only' ' '
        '11' 'long zero-padded' '0000000000000000000000005'
      End

      It "[Error] T-IDR-RNI-08-$1: $2 count -> fails and reserves nothing"
        _stop_at_first_reservation
        When call reserve_n_id "$_D" "$3"
        The status should be failure
        The output should equal ''
        The error should start with 'Error: count must be a positive integer: '
        The path "$_D/id-reservations" should not be exist
      End
    End

    It '[Error] T-IDR-RNI-21: count of 20 digits -> fails without reserving anything'
      _stop_at_first_reservation
      When call reserve_n_id "$_D" 99999999999999999999
      The status should be failure
      The output should equal ''
      The error should start with 'Error:'
      The error should include '99999999999999999999'
      The path "$_D/id-reservations" should not be exist
    End

    It '[Error] T-IDR-RNI-09: reservation directory is a file -> fails with an error'
      : >"$_D/id-reservations"
      When call reserve_n_id "$_D" 1
      The status should be failure
      The output should equal ''
      The error should include 'Error:'
    End

    It '[Error] T-IDR-RNI-10: entry cannot be created -> fails with an error'
      _remove_store_before_reserving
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
      The path "$_D/local data/id-reservations/N-001" should be file
    End

    It '[Edge] T-IDR-RNI-15: number taken just before reserving it -> takes the next number'
      mkdir "$_D/id-reservations"
      : >"$_D/id-reservations/N-001"
      _read_no_reservation
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-002'
    End

    It '[Edge] T-IDR-RNI-16: mkdir succeeds on a taken directory -> takes the next number'
      _reserved N-001
      _succeed_on_existing_dir
      _read_no_reservation
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-002'
    End

    It '[Edge] T-IDR-RNI-19: count 1 -> reserves only one ID'
      When call reserve_n_id "$_D" 1
      The status should be success
      The output should equal 'N-001'
      The path "$_D/id-reservations/N-002" should not be exist
    End

    It '[Edge] T-IDR-RNI-22: count 1000 -> reserves exactly 1000 IDs'
      When call reserve_n_id "$_D" 1000
      The status should be success
      The lines of stdout should equal 1000
      The line 1 of stdout should equal 'N-001'
      The line 1000 of stdout should equal 'N-1000'
      The result of function _count_reservations should equal 1000
    End

    It '[Edge] T-IDR-RNI-23: count 1001 -> fails and leaves the reservations unchanged'
      _reserved N-003
      When call reserve_n_id "$_D" 1001
      The status should be failure
      The output should equal ''
      The error should equal 'Error: count must be at most 1000: 1001'
      The result of function _count_reservations should equal 1
      The path "$_D/id-reservations/N-003" should be exist
    End

    It '[Edge] T-IDR-RNI-17: empty reservation directory -> reserves N-001'
      mkdir "$_D/id-reservations"
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-001'
      The error should equal ''
    End

    It '[Edge] T-IDR-RNI-18: entries not named N-<digits> -> ignored for the maximum'
      _reserved N- N-9a 'N-005 ' ' N-007'
      When call reserve_n_id "$_D"
      The status should be success
      The output should equal 'N-001'
    End
  End
End
