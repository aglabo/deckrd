#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.get.correct.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - get_reserved_id: index against task lists and headings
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
Describe "T-NL-RIDR: get_reserved_id"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an n-id index holding 7 and a basic task list numbered 006"
    BeforeEach "_rid_given_n_id_index_with_list 7 006"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - takes a neighbor number as no duplicate"
        It "[Edge] T-NL-RIDR-79-01: prints 007 and stores 8"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a basic task list numbered 008"
    BeforeEach "_rid_given_n_id_index_with_list 7 008"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - takes a neighbor number as no duplicate"
        It "[Edge] T-NL-RIDR-79-02: prints 007 and stores 8"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7, a basic task list numbered 006, and recorded reads"
    BeforeEach "_rid_given_n_id_index_with_list 7 006" "_rid_given_recorded_reads"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-02] - reads the file list once, only for the duplicate check"
        It "[Normal] T-NL-RIDR-01-03: reads the n-id file list exactly once"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "007"
          The contents of file "$_RID_READS" should equal "_filename_find_number 7 N- .tasklist.md"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 4, a task file holding T-03, and recorded reads"
    BeforeEach "_rid_write_task_id_index 4" "_rid_write_tasks_file task-01-a.tasks.md '## T-03: a'" "_rid_given_recorded_reads"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-01-02] - reads the file list once, only for the duplicate check"
        It "[Normal] T-NL-RIDR-04-02: reads the task files for task-id exactly once"
          When call get_reserved_id "$_RID_MODULE" task-id
          The status should be success
          The output should equal "04"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "5"
          The contents of file "$_RID_READS" should equal "_taskid_find_number 4"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a basic task list numbered 007, for a repeated call"
    BeforeEach "_rid_given_n_id_index_with_list 7" "_rid_keep_n_id_index_copy" "_rid_given_short_wait"

    Describe "When: a number is requested for n-id twice in a row"
      Describe "Then: [T-01-01] - fails the same way every time"
        It "[Error] T-NL-RIDR-53-01: gives status 2 and the same message twice, leaving no lock or temporary file"
          message="Error: ID duplicate: number 007 is already used by '${DECKRD_DOCS_DIR}/ns/mod/tasks/N-007-a.tasklist.md'"
          When call _rid_call_twice_reporting
          The output should equal $'status 2:\nstatus 2:'
          The error should equal "${message}"$'\n'"${message}"
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7, a basic task list numbered 007, and recorded reads"
    BeforeEach "_rid_given_n_id_index_with_list 7" "_rid_given_recorded_reads"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-02] - reads the file list once, only for the duplicate check"
        It "[Normal] T-NL-RIDR-51-02: fails after reading the n-id file list exactly once and keeps 7"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "number 007"
          The contents of file "$_RID_READS" should equal "_filename_find_number 7 N- .tasklist.md"
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 1000 and a basic task list numbered 1000"
    BeforeEach "_rid_given_n_id_index_with_list 1000 1000"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-03] - compares a number over the pad width as a number"
        It "[Edge] T-NL-RIDR-77-01: fails with status 2, names 1000 and the file, and keeps 1000"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should equal ""
          The error should include "number 1000"
          The error should include "N-1000-a.tasklist.md"
          The contents of file "$_RID_N_ID_INDEX" should equal "1000"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 1000 and a basic task list numbered 10000"
    BeforeEach "_rid_given_n_id_index_with_list 1000 10000"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-03] - compares a number over the pad width as a number"
        It "[Edge] T-NL-RIDR-77-02: prints 1000 and stores 1001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "1000"
          The contents of file "$_RID_N_ID_INDEX" should equal "1001"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 100"
    BeforeEach "_rid_write_task_id_index 100"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-22] - keeps all digits beyond the padding width"
        It "[Edge] T-NL-RIDR-77: prints 100"
          When call get_reserved_id "$_RID_MODULE" task-id
          The status should be success
          The output should equal "100"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 10 and a basic task list numbered 007"
    BeforeEach "_rid_given_n_id_index_with_list 10"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-24] - keeps a gap unused"
        It "[Edge] T-NL-RIDR-79: prints 010 from the index above a number gap"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "010"
          The error should equal ""
          The contents of file "$_RID_N_ID_INDEX" should equal "11"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 10 and a basic task list numbered 007, for two calls"
    BeforeEach "_rid_given_n_id_index_with_list 10"

    Describe "When: two numbers are requested for n-id in a row"
      Describe "Then: [T-02-24] - never repeats a number"
        It "[Normal] T-NL-RIDR-05-01: prints 010 then 011 and stores 12"
          When call _rid_call_twice
          The status should be success
          The output should equal $'010\n011'
          The contents of file "$_RID_N_ID_INDEX" should equal "12"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 5 and a task file whose T-05 is superseded"
    BeforeEach "_rid_write_task_id_index 5" "_rid_write_tasks_file task-01-a.tasks.md '## T-05: a' 'status: superseded'"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-01-02] - fails on the ID duplicate and changes nothing"
        It "[Edge] T-NL-RIDR-80: fails with status 2, names 05 and the file, and keeps 5"
          When call get_reserved_id "$_RID_MODULE" task-id
          The status should equal 2
          The output should equal ""
          The error should include "number 05"
          The error should include "task-01-a.tasks.md"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "5"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 12 and a task file holding only a checked Case line"
    BeforeEach "_rid_write_task_id_index 12" "_rid_given_checked_case_line"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-01-02] - fails on the ID duplicate and changes nothing"
        It "[Error] T-NL-RIDR-80-01: fails with status 2, names 12 and the file, and keeps 12"
          When call get_reserved_id "$_RID_MODULE" task-id
          The status should equal 2
          The output should equal ""
          The error should include "number 12"
          The error should include "task-01-a.tasks.md"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "12"
        End
      End
    End
  End
End
