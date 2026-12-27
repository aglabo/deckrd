#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.get.issue.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - get_reserved_id: issuing from indexes and file names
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
Describe "T-NL-RID: get_reserved_id"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an n-id index holding 7"
    BeforeEach "_rid_write_n_id_index '7\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-01] - issues the number from the index"
        It "[Normal] T-NL-RID-01: prints 007 with status 0"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "007"
          The status should be success
        End

        It "[Normal] T-NL-RID-02: stores 8 without padding"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End

      Describe "Then: [T-02-04] - takes exclusive access"
        It "[Normal] T-NL-RID-22: leaves no lock file in temp/"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The result of function _rid_check_no_locks should equal "none"
        End
      End
    End

    Describe "When: a second number is requested with no record written after the first call"
      BeforeEach "_rid_first_call"

      Describe "Then: [T-02-01] - never repeats a number"
        It "[Normal] T-NL-RID-05: prints 008"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "008"
        End
      End
    End
  End

  Describe "Given: a task-file index holding 3"
    BeforeEach "_rid_write_task_file_index 3"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-01] - pads the number to 2 digits"
        It "[Normal] T-NL-RID-03: prints 03"
          When call get_reserved_id "$_RID_MODULE" task-file
          The output should equal "03"
        End
      End
    End
  End

  Describe "Given: all three index files of the module"
    BeforeEach "_rid_given_all_indexes"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-01] - keeps the indexes of other kinds"
        It "[Normal] T-NL-RID-06: leaves task-file at 3 and n-id at 7"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should be present
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "3"
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
        End
      End
    End
  End

  Describe "Given: two modules with index files"
    BeforeEach "_rid_given_two_modules"

    Describe "When: a number is requested for n-id in the first module"
      Describe "Then: [T-02-01] - keeps the indexes of other modules"
        It "[Normal] T-NL-RID-07: leaves the second module at 3, 4, and 7"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The contents of file "${_RID_OTHER_TASKS_DIR}/tasks.index" should equal "3"
          The contents of file "${_RID_OTHER_TASKS_DIR}/tasks.t-id.index" should equal "4"
          The contents of file "${_RID_OTHER_TASKS_DIR}/tasks.n-tasklist.index" should equal "7"
        End
      End
    End
  End

  Describe "Given: a task file numbered 04 and no task-file index"
    BeforeEach "_rid_given_task_file"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-02] - seeds the index from task file names"
        It "[Normal] T-NL-RID-09: prints 05"
          When call get_reserved_id "$_RID_MODULE" task-file
          The output should equal "05"
          The error should include "set to 5"
        End
      End
    End
  End

  Describe "Given: a task file holding tasks up to T-05 and no task-id index"
    BeforeEach "_rid_given_tasks_up_to_05"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-02] - seeds the index from the tasks in task files"
        It "[Normal] T-NL-RID-10: prints 06"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "06"
          The error should include "set to 6"
        End

        It "[Normal] T-NL-RID-15: stores 7"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should be present
          The contents of file "$_RID_TASK_ID_INDEX" should equal "7"
          The error should include "set to 6"
        End
      End
    End
  End

  Describe "Given: two task files holding T-09 and T-03 and no task-id index"
    BeforeEach "_rid_given_two_task_files"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-02] - counts the tasks across all task files"
        It "[Normal] T-NL-RID-11: prints 10"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "10"
          The error should include "set to 10"
        End
      End
    End
  End

  Describe "Given: a tasks.md holding tasks up to T-07 and no task-id index"
    BeforeEach "_rid_given_tasks_md"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-02] - counts the tasks in a remaining tasks.md"
        It "[Normal] T-NL-RID-12: prints 08"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "08"
          The error should include "set to 8"
        End
      End
    End
  End

  Describe "Given: no n-id index and a basic task list numbered 007"
    BeforeEach "_rid_write_tasks_file N-007-a.tasklist.md '# list'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - corrects the missing index and continues"
        It "[Normal] T-NL-RID-01-02: prints 008, stores 9, and reports the corrected value"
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

  Describe "Given: no n-id index and no basic task list"
    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-02] - starts at 1 when no number exists"
        It "[Edge] T-NL-RID-14-01: stores 2, reports the corrected value, and leaves no lock file"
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

  Describe "Given: a module without a tasks/ directory"
    BeforeEach "_rid_given_no_tasks_dir"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-03] - prepares the missing module directories"
        It "[Normal] T-NL-RID-18: creates the tasks/ directory"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The path "$_RID_TASKS_DIR" should be directory
          The error should include "set to 1"
        End
      End
    End
  End

  Describe "Given: a module without a temp/ directory"
    BeforeEach "_rid_write_n_id_index '7\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-03] - prepares the missing module directories"
        It "[Normal] T-NL-RID-19: creates the temp/ directory"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The path "${_RID_MODULE_DIR}/temp" should be directory
        End
      End
    End
  End
End
