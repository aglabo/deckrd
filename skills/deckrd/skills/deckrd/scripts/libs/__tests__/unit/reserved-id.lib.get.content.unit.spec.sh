#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.get.content.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - get_reserved_id: broken and boundary index content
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
Describe "T-NL-RIDC: get_reserved_id"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an n-id index holding abc"
    BeforeEach "_rid_write_n_id_index 'abc\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - corrects broken index content and continues"
        It "[Error] T-NL-RIDC-46: corrects the non-numeric index and issues 001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "001"
          The contents of file "$_RID_N_ID_INDEX" should equal "2"
          The error should include "'${_RID_N_ID_INDEX}' set to 1"
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End
    End
  End

  Describe "Given: an n-id index holding abc and a basic task list numbered 007"
    BeforeEach "_rid_given_n_id_index_with_list abc"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - corrects broken index content and continues"
        It "[Error] T-NL-RIDC-46-01: issues 008, the highest existing number plus 1, and stores 9"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "008"
          The contents of file "$_RID_N_ID_INDEX" should equal "9"
          The error should include "'${_RID_N_ID_INDEX}' set to 8"
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End
    End
  End

  Describe "Given: an n-id index holding 3 and a basic task list numbered 007"
    BeforeEach "_rid_given_n_id_index_with_list 3"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - issues a free number without a stale-index failure"
        It "[Normal] T-NL-RIDC-51-01: prints 003, stores 4, and reports nothing"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "003"
          The error should equal ""
          The contents of file "$_RID_N_ID_INDEX" should equal "4"
        End
      End
    End

  End

  Describe "Given: an n-id index holding 7 with CRLF and a basic task list numbered 007"
    BeforeEach "_rid_write_n_id_index '7\r\n'" "_rid_write_tasks_file N-007-a.tasklist.md '# list'" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-02] - fails on the ID duplicate and changes nothing"
        It "[Error] T-NL-RIDC-51: fails with status 2, prints no number, and names 007 and the file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should equal ""
          The error should include "number 007"
          The error should include "N-007-a.tasklist.md"
        End

        It "[Error] T-NL-RIDC-52: leaves the index unchanged byte for byte"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End

        It "[Error] T-NL-RIDC-70: leaves no lock file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End
    End
  End

  Describe "Given: a task-file index holding 7 and a task file numbered 07"
    BeforeEach "_rid_write_task_file_index 7" "_rid_write_tasks_file task-07-a.tasks.md '# tasks'"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-01-02] - fails on the ID duplicate and changes nothing"
        It "[Error] T-NL-RIDC-66: fails with status 2, prints no number, and names 07 and the file"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The output should equal ""
          The error should include "number 07"
          The error should include "task-07-a.tasks.md"
        End

        It "[Error] T-NL-RIDC-67: leaves the index at 7"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The error should be present
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "7"
        End
      End
    End
  End

  Describe "Given: a task-file index holding 8 and a task file numbered 08"
    BeforeEach "_rid_write_task_file_index 8" "_rid_given_leading_zero_task_file"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-01-03] - reads the number in the file name as decimal"
        It "[Edge] T-NL-RIDC-66-01: fails with status 2, names 08 and the file, and keeps 8"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The output should equal ""
          The error should include "number 08"
          The error should include "task-08-a.tasks.md"
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "8"
        End
      End
    End
  End
End
