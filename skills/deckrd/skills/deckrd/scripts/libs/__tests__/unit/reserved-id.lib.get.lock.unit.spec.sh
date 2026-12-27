#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.get.lock.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - get_reserved_id: locks and DECKRD_LOCK_WAIT
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# --- test foundation ---

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/__tests__/spec_helper.sh"

# --- test target ---

# The caller's DECKRD_LOCK_WAIT must not reach the library: an invalid value makes the load fail
unset DECKRD_LOCK_WAIT

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
# The cases assign DECKRD_DOCS_DIR, so keep the runtime variables writable
bootstrap_finalize() { :; }
Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/reserved-id.helper.sh"

# get_reserved_id issues the next number of one kind in one module
Describe "T-NL-RIDL: get_reserved_id"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an n-id index holding 7 and a held lock that is released within the wait limit"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_lock_released_later"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-04] - takes exclusive access"
        It "[Normal] T-NL-RIDL-20: waits for the release and returns status 0"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should be present
          The path "$_RID_RELEASED" should be exist
        End
      End
    End
  End

  Describe "Given: a held lock and no n-id index"
    BeforeEach "_rid_given_held_lock" "_rid_given_short_wait"

    Describe "When: a number is requested for n-id with a shortened wait limit"
      Describe "Then: [T-02-04] - takes exclusive access"
        It "[Normal] T-NL-RIDL-21: creates no index file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be failure
          The error should be present
          The path "$_RID_N_ID_INDEX" should not be exist
        End
      End

      Describe "Then: [T-02-11] - stops when exclusive access is not obtained"
        It "[Error] T-NL-RIDL-39: fails with status 2 and prints no number"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should be present
        End

        It "[Error] T-NL-RIDL-40: names the index file in the error"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_N_ID_INDEX"
        End

        It "[Error] T-NL-RIDL-41: names the lock file in the error"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_LOCK"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a held lock"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_held_lock" "_rid_given_short_wait"

    Describe "When: a number is requested for n-id with a shortened wait limit"
      Describe "Then: [T-02-11] - stops when exclusive access is not obtained"
        It "[Error] T-NL-RIDL-42: leaves the index at 7"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
        End

        It "[Error] T-NL-RIDL-43: keeps the lock of the other holder"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The path "$_RID_LOCK" should be exist
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7, a leftover lock, and a sleep stub"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_held_lock" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id with no wait override"
      Describe "Then: [T-02-20] - waits with the default limit"
        It "[Error] T-NL-RIDL-73: fails with status 2 after waiting exactly 180 seconds"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_total_sleep should equal "180"
        End
      End
    End
  End

  Describe "Given: a leftover lock, DECKRD_LOCK_WAIT=1, and a sleep stub"
    BeforeEach "_rid_given_held_lock" "_rid_given_short_wait" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-28] - shortens the wait by the variable"
        It "[Normal] T-NL-RIDL-84: fails with status 2 after waiting exactly 1 second"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_total_sleep should equal "1"
        End
      End
    End
  End

  Describe "Given: a leftover lock, DECKRD_LOCK_WAIT=600, and a sleep stub"
    BeforeEach "_rid_given_held_lock" "_rid_given_long_wait" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-29] - keeps the upper limit"
        It "[Edge] T-NL-RIDL-86: fails with status 2 after waiting exactly 180 seconds"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_total_sleep should equal "180"
        End
      End
    End
  End

  Describe "Given: an mv wrapper that records the lock files and no n-id index"
    BeforeEach "_rid_given_recording_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-28] - names the lock after the index"
        It "[Normal] T-NL-RIDL-83: records only temp/tasks.n-tasklist.index.lock"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          # one record for the correction, one for the issue
          The contents of file "$_RID_MV_LOCKS" should equal "${_RID_N_ID_LOCK}
${_RID_N_ID_LOCK}"
          The error should include "set to 1"
        End
      End
    End
  End

  Describe "Given: DECKRD_LOCK_WAIT=abc"
    BeforeEach "_rid_given_invalid_wait"

    Describe "When: the library is sourced in a fresh bash process"
      Describe "Then: [T-01-02] - fails to load when bootstrap fails"
        It "[Error] T-NL-RIDL-88: fails with status 1, names the variable, and writes no output"
          When call _rid_in_fresh_bash '. "$1"'
          The status should equal 1
          The error should include "DECKRD_LOCK_WAIT"
          The output should equal ""
        End
      End
    End
  End
End
