#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.index.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - index files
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

# create_index_files creates the missing indexes of one module without issuing a number
Describe "T-NL-CIF: create_index_files"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: no n-id index and no basic task list"
    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-CIF-23: stores 1 in the n-id index"
          When call create_index_files "$_RID_MODULE_DIR"
          The contents of file "$_RID_N_ID_INDEX" should equal "1"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 5"
    BeforeEach "_rid_write_n_id_index '5\n'"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates only the missing indexes"
        It "[Normal] T-NL-CIF-90: keeps 5 and leaves no temporary or lock file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should be success
          The path "$_RID_TASK_FILE_INDEX" should be file
          The path "$_RID_TASK_ID_INDEX" should be file
          The contents of file "$_RID_N_ID_INDEX" should equal "5"
          The result of function _rid_check_no_temporary_indexes should equal "none"
          The result of function _rid_check_no_locks should equal "none"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 008"
    BeforeEach "_rid_write_n_id_index '008\n'"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-CIF-27: leaves 008 with status 0"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should be success
          The contents of file "$_RID_N_ID_INDEX" should equal "008"
        End
      End
    End
  End

  Describe "Given: a held task-file lock and no index file"
    BeforeEach "_rid_given_held_task_file_lock" "_rid_given_short_wait"

    Describe "When: the index files are created with a shortened wait limit"
      Describe "Then: [T-02-11] - stops when exclusive access is not obtained"
        It "[Error] T-NL-CIF-44: fails with status 2 and creates no index file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The error should be present
          The result of function _rid_check_no_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: a directory at the n-id index path"
    BeforeEach "_rid_given_index_is_directory"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - rejects an index path that is a directory"
        It "[Error] T-NL-CIF-91: fails with status 2, names the index, and leaves no temporary or lock file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The output should equal ""
          The error should equal "Error: cannot write index: '${_RID_N_ID_INDEX}'"
          The path "$_RID_N_ID_INDEX" should be empty directory
          The result of function _rid_check_no_temporary_indexes should equal "none"
          The result of function _rid_check_no_locks should equal "none"
        End
      End
    End
  End

  Describe "Given: a directory at the task-file index path"
    BeforeEach "_rid_given_index_is_directory tasks.index"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - rejects an index path that is a directory"
        It "[Error] T-NL-CIF-92: fails with status 2, names the index, and leaves no temporary or lock file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The error should include "cannot write index: '${_RID_TASK_FILE_INDEX}'"
          The path "$_RID_TASK_FILE_INDEX" should be empty directory
          The result of function _rid_check_no_temporary_indexes should equal "none"
          The result of function _rid_check_no_locks should equal "none"
        End
      End
    End
  End

  Describe "Given: a directory at the task-id index path"
    BeforeEach "_rid_given_index_is_directory tasks.t-id.index"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - rejects an index path that is a directory"
        It "[Error] T-NL-CIF-93: fails with status 2, names the index, and leaves no temporary or lock file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The error should include "cannot write index: '${_RID_TASK_ID_INDEX}'"
          The path "$_RID_TASK_ID_INDEX" should be empty directory
          The result of function _rid_check_no_temporary_indexes should equal "none"
          The result of function _rid_check_no_locks should equal "none"
        End
      End
    End
  End


  Describe "Given: an empty module directory argument"
    # _cif_given_recording_filesystem - stub the commands that change the filesystem
    #
    # Without a module directory the paths start at the filesystem root, so
    # mkdir, mktemp, mv, and rm only record the call and fail.
    #
    # @set _CIF_CALLS the record: one line per call, absent when none was made
    _cif_given_recording_filesystem() {
      _CIF_CALLS="${DECKRD_DOCS_DIR}/filesystem-calls"
      mkdir() { echo "mkdir $*" >>"$_CIF_CALLS" && return 1; }
      mktemp() { echo "mktemp $*" >>"$_CIF_CALLS" && return 1; }
      mv() { echo "mv $*" >>"$_CIF_CALLS" && return 1; }
      rm() { echo "rm $*" >>"$_CIF_CALLS" && return 1; }
    }

    # The stubs go away before _rid_cleanup, which needs the real rm
    _cif_restore_filesystem() { unset -f mkdir mktemp mv rm; }

    # _cif_call_without_argument - call with no argument and set -u active
    #
    # The body is a subshell, so the option does not reach other cases.
    #
    # @return the status of create_index_files, or non-zero on an unset variable
    _cif_call_without_argument() (
      set -u
      create_index_files
    )

    BeforeEach "_cif_given_recording_filesystem"
    AfterEach "_cif_restore_filesystem"

    Describe "When: the index files are created"
      Describe "Then: [T-01-01] - rejects an empty module directory"
        It "[Error] T-NL-CIF-01: fails with status 1 and changes nothing"
          When call create_index_files ""
          The status should equal 1
          The output should equal ""
          The error should equal "Error: missing module directory: ''"
          The path "$_CIF_CALLS" should not be exist
          The path "/temp/tasks.index.lock" should not be exist
          The path "/tasks/tasks.index" should not be exist
        End
      End

      Describe "Then: [T-01-02] - rejects a call without an argument"
        It "[Edge] T-NL-CIF-02: fails with status 1 and changes nothing, also with set -u"
          When call _cif_call_without_argument
          The status should equal 1
          The output should equal ""
          The error should equal "Error: missing module directory: ''"
          The path "$_CIF_CALLS" should not be exist
          The path "/temp/tasks.index.lock" should not be exist
          The path "/tasks/tasks.index" should not be exist
        End
      End
    End
  End

  Describe "Given: a regular file at the temp/ path of the module"
    BeforeEach "_rid_given_temp_is_file"

    Describe "When: the index files are created"
      Describe "Then: [T-01-03] - stops when a module directory cannot be created"
        It "[Error] T-NL-CIF-03: fails with status 2, names temp/, and creates no index"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The output should equal ""
          The error should include "cannot create directory: '${_RID_MODULE_DIR}/temp'"
          The result of function _rid_check_no_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: a held n-id lock, the last of the three"
    BeforeEach "_rid_given_held_lock" "_rid_given_short_wait"

    Describe "When: the index files are created"
      Describe "Then: [T-01-04] - keeps the indexes created before the failed lock"
        It "[Error] T-NL-CIF-04: fails with status 2 after the first two indexes and keeps the lock"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The output should equal ""
          The error should include "cannot lock index '${_RID_N_ID_INDEX}'"
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "1"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "1"
          The path "$_RID_N_ID_INDEX" should not be exist
          The path "$_RID_LOCK" should be exist
        End
      End
    End
  End
End

# _index_create creates one missing index under its lock
Describe "T-NL-IXC: _index_create"
  BeforeEach "_rid_setup" "_rid_given_bare_module"
  AfterEach "_rid_cleanup"

  Describe "Given: a module directory without tasks/ and temp/"
    Describe "When: the index of an unknown kind is created"
      Describe "Then: [T-01-01] - fails before anything is created"
        It "[Error] T-NL-IXC-01: fails with status 1 and creates neither tasks/ nor temp/"
          When call _index_create "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}" bogus
          The status should equal 1
          The output should equal ""
          The error should equal "Error: missing or unknown kind: 'bogus'"
          The path "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}/tasks" should not be exist
          The path "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}/temp" should not be exist
        End
      End
    End
  End
End

# _index_write replaces an index file by rename
Describe "T-NL-IXW: _index_write"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an index path whose parent directory does not exist"
    Describe "When: the index is written"
      Describe "Then: [T-01-01] - fails without creating the directory"
        It "[Error] T-NL-IXW-01: fails with status 2 and names the index"
          When call _index_write "${DECKRD_DOCS_DIR}/absent/tasks.index" 5
          The status should equal 2
          The output should equal ""
          The error should include "cannot write index: '${DECKRD_DOCS_DIR}/absent/tasks.index'"
          The path "${DECKRD_DOCS_DIR}/absent" should not be exist
        End
      End
    End
  End
End

Describe "T-NL-RDI: _index_get_highest"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an n-id index holding 7"
    BeforeEach "_rid_write_n_id_index '7\n'"

    Describe "When: the index is read with set -u active"
      Describe "Then: [T-02-01] - reads a valid index"
        It "[Normal] T-NL-RDI-94: prints 7 with status 0"
          When call _rid_get_highest_with_nounset
          The output should equal "7"
          The status should be success
        End
      End
    End
  End

  Describe "Given: an n-id index that does not exist"
    Describe "When: the index is read with set -u active"
      Describe "Then: [T-02-14] - stops on a read failure"
        It "[Error] T-NL-RDI-95: fails with status 1 and names the missing index"
          When call _rid_get_highest_with_nounset
          The status should equal 1
          The output should equal ""
          The error should include "missing index: '${_RID_N_ID_INDEX}'"
          The error should not include "broken index"
        End
      End
    End
  End

  Describe "Given: an empty n-id index"
    BeforeEach "_rid_write_n_id_index ''"

    Describe "When: the index is read with set -u active"
      Describe "Then: [T-02-12] - rejects broken index content"
        It "[Error] T-NL-RDI-96: fails with status 3 and names the empty index"
          When call _rid_get_highest_with_nounset
          The status should equal 3
          The output should equal ""
          The error should include "broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End


  Describe "Given: an n-id index holding 1"
    Describe "When: the index is read"
      Describe "Then: [T-02-01] - reads the smallest valid value"
        It "[Edge] T-NL-RDI-01: prints 1 with status 0"
          When call _rdi_read_index_with '1\n'
          The output should equal "1"
          The status should be success
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 with a CRLF ending"
    Describe "When: the index is read"
      Describe "Then: [T-01-01-01] - prints the number without the line ending"
        It "[Normal] T-NL-RDI-09: prints 7 with status 0"
          When call _rdi_read_index_with '7\r\n'
          The output should equal "7"
          The status should be success
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 with no line ending"
    Describe "When: the index is read"
      Describe "Then: [T-01-01-02] - prints the number as it is"
        It "[Normal] T-NL-RDI-10: prints 7 with status 0"
          When call _rdi_read_index_with '7'
          The output should equal "7"
          The status should be success
        End
      End
    End
  End

  Describe "Given: an n-id index holding 0"
    Describe "When: the index is read"
      Describe "Then: [T-01-02-01] - fails on the broken number 0"
        It "[Error] T-NL-RDI-11: fails with status 3 and names the index"
          When call _rdi_read_index_with '0\n'
          The status should equal 3
          The output should equal ""
          The error should include "broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 1000"
    Describe "When: the index is read"
      Describe "Then: [T-01-03-01] - prints a number of 4 digits as it is"
        It "[Edge] T-NL-RDI-12: prints 1000 with status 0"
          When call _rdi_read_index_with '1000\n'
          The output should equal "1000"
          The status should be success
        End
      End
    End
  End

  Describe "Given: a directory at the n-id index path"
    BeforeEach "_rid_given_index_is_directory"

    Describe "When: the index is read"
      Describe "Then: [T-01-02] - fails on an index that cannot be read"
        It "[Error] T-NL-RDI-03: fails with status 2 and names the index"
          When call _index_get_highest "$_RID_N_ID_INDEX"
          The status should equal 2
          The output should equal ""
          The error should include "cannot read index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an n-id index holding further broken content"
    Describe "When: the index is read"
      Describe "Then: [T-01-03] - fails on broken index content"
        Parameters
          "01" ' 7\n' "a leading space"
          "02" '7 \n' "a trailing space"
          "03" '+7\n' "a plus sign"
          "04" '-7\n' "a negative number"
          "05" '7\n\n' "two line endings"
          "06" '7\n8' "a second number line without a line ending"
          "07" '\n' "only a line ending"
          "08" '7\r\r\n' "two CR before the LF"
        End

        It "[Error] T-NL-RDI-13-$1: fails with status 3 on $3"
          When call _rdi_read_index_with "$2"
          The status should equal 3
          The output should equal ""
          The error should equal "Error: broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an n-id index holding abc"
    Describe "When: the index is read"
      Describe "Then: [T-01-03] - fails on broken index content"
        It "[Error] T-NL-RDI-04: fails with status 3 and names the index"
          When call _rdi_read_index_with 'abc\n'
          The status should equal 3
          The output should equal ""
          The error should include "broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 07 with a leading zero"
    Describe "When: the index is read"
      Describe "Then: [T-01-03] - fails on broken index content"
        It "[Error] T-NL-RDI-05: fails with status 3 and names the index"
          When call _rdi_read_index_with '07\n'
          The status should equal 3
          The output should equal ""
          The error should include "broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 with a lone CR"
    Describe "When: the index is read"
      Describe "Then: [T-01-03] - fails on broken index content"
        It "[Error] T-NL-RDI-06: fails with status 3 and names the index"
          When call _rdi_read_index_with '7\r'
          The status should equal 3
          The output should equal ""
          The error should include "broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an n-id index holding two lines"
    Describe "When: the index is read"
      Describe "Then: [T-01-03] - fails on broken index content"
        It "[Error] T-NL-RDI-07: fails with status 3 and names the index"
          When call _rdi_read_index_with '7\n8\n'
          The status should equal 3
          The output should equal ""
          The error should include "broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End
End

Describe "T-NL-ISK: _index_select_kind"
  # _isk_run - select a kind and print what the caller receives
  #
  # @arg $1 string Kind
  # @stdout file, width, highest-finder words, and number-finder words, joined by a bar
  # @return status of _index_select_kind
  _isk_run() {
    local file width find_highest find_number status
    _index_select_kind "$1"
    status=$?
    ((status == 0)) && printf '%s|%s|%s|%s\n' "$file" "$width" "${find_highest[*]}" "${find_number[*]}"
    return "$status"
  }

  Describe "Given: a kind whose numbers come from file names"
    Describe "When: the kind is selected"
      Describe "Then: [T-03-01] - the finder reads file names with the kind's prefix"
        It "[Normal] T-NL-ISK-01: finds task-file numbers by the task- prefix"
          When call _isk_run task-file
          The status should equal 0
          The output should equal "tasks.index|2|_filename_get_highest task-|_filename_find_number task- .tasks.md"
        End

        It "[Normal] T-NL-ISK-02: finds n-id numbers by the N- prefix"
          When call _isk_run n-id
          The status should equal 0
          The output should equal "tasks.n-tasklist.index|3|_filename_get_highest N-|_filename_find_number N- .tasklist.md"
        End
      End
    End
  End

  Describe "Given: the task-id kind"
    Describe "When: the kind is selected"
      Describe "Then: [T-03-02] - the finder reads task headings, not file names"
        It "[Error] T-NL-ISK-03: keeps _taskid_get_highest for task-id"
          When call _isk_run task-id
          The status should equal 0
          The output should equal "tasks.t-id.index|2|_taskid_get_highest|_taskid_find_number"
        End
      End
    End
  End

  Describe "Given: an unknown kind"
    Describe "When: the kind is selected"
      Describe "Then: [T-03-03] - it fails and names the kind"
        It "[Edge] T-NL-ISK-04: fails with status 1 for bogus"
          When call _isk_run bogus
          The status should equal 1
          The output should equal ""
          The error should equal "Error: missing or unknown kind: 'bogus'"
        End

        It "[Edge] T-NL-ISK-05: fails with status 1 for an empty kind"
          When call _isk_run ''
          The status should equal 1
          The output should equal ""
          The error should equal "Error: missing or unknown kind: ''"
        End
      End
    End
  End
End

# _index_correct sets an index from the files of its kind, under the lock that the caller holds
Describe "T-NL-ICR: _index_correct"
  # _icr_correct - call _index_correct with the variables that its caller sets for a kind
  #
  # @arg $1 string Kind (task-file, task-id, n-id)
  # @return status of _index_correct
  _icr_correct() {
    local file width index find_highest
    _index_select_kind "$1" || return
    index="${_RID_TASKS_DIR}/${file}"
    _index_correct
  }

  # _icr_given_recording_correct - replace _index_correct with a stub that records its index
  #
  # @set _ICR_CALLS the record: one index path per call, absent when none was made
  _icr_given_recording_correct() {
    _ICR_CALLS="${DECKRD_DOCS_DIR}/corrections"
    _index_correct() { echo "$index" >>"$_ICR_CALLS"; }
  }

  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: task files numbered 02 and 05 and no task-file index"
    BeforeEach "_rid_given_two_numbered_task_files"

    Describe "When: the task-file index is corrected"
      Describe "Then: [T-01-01] - the index holds the highest existing number plus 1"
        It "[Normal] T-NL-ICR-01: stores 6 silently and leaves no temporary file"
          When call _icr_correct task-file
          The status should be success
          The output should equal ""
          The error should equal ""
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "6"
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: basic task lists numbered 004 and 012 and no n-id index"
    BeforeEach "_rid_given_two_task_lists"

    Describe "When: the n-id index is corrected"
      Describe "Then: [T-01-01] - the index holds the highest existing number plus 1"
        It "[Normal] T-NL-ICR-02: stores 13"
          When call _icr_correct n-id
          The status should be success
          The contents of file "$_RID_N_ID_INDEX" should equal "13"
        End
      End
    End
  End

  Describe "Given: a task file holding T-01 and T-05 and no task-id index"
    BeforeEach "_rid_given_tasks_up_to_05"

    Describe "When: the task-id index is corrected"
      Describe "Then: [T-01-01] - the index holds the highest existing number plus 1"
        It "[Normal] T-NL-ICR-03: stores 6 from the task headings"
          When call _icr_correct task-id
          The status should be success
          The contents of file "$_RID_TASK_ID_INDEX" should equal "6"
        End
      End
    End
  End

  Describe "Given: a task file holding T-05 and a tasks.md holding a Case line of T-07"
    _icr_given_case_line_in_tasks_md() {
      _rid_write_tasks_file task-01-a.tasks.md '## T-05: a'
      _rid_write_tasks_file tasks.md '- [ ] **T-07-01-01**: b'
    }

    BeforeEach "_icr_given_case_line_in_tasks_md"

    Describe "When: the task-id index is corrected"
      Describe "Then: [T-01-01] - the index holds the highest existing number plus 1"
        It "[Normal] T-NL-ICR-04: stores 8 from the Case line in tasks.md"
          When call _icr_correct task-id
          The status should be success
          The contents of file "$_RID_TASK_ID_INDEX" should equal "8"
        End
      End
    End
  End

  Describe "Given: an empty tasks/ directory"
    Describe "When: the n-id index is corrected"
      Describe "Then: [T-01-02] - the index holds 1 without a source, and old content is replaced"
        It "[Edge] T-NL-ICR-05: stores 1"
          When call _icr_correct n-id
          The status should be success
          The contents of file "$_RID_N_ID_INDEX" should equal "1"
        End
      End
    End
  End

  Describe "Given: an n-id index holding abc and a basic task list numbered 007"
    BeforeEach "_rid_given_n_id_index_with_list abc"

    Describe "When: the n-id index is corrected"
      Describe "Then: [T-01-02] - the index holds 1 without a source, and old content is replaced"
        It "[Edge] T-NL-ICR-06: replaces the content with 8, silently"
          When call _icr_correct n-id
          The status should be success
          The output should equal ""
          The error should equal ""
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End
    End
  End

  Describe "Given: a module without index files and an _index_correct that records each index"
    BeforeEach "_icr_given_recording_correct"

    Describe "When: the index files are created"
      Describe "Then: [T-02-01] - creates the missing indexes through _index_correct, silently"
        It "[Normal] T-NL-ICR-07: passes each missing index to _index_correct once"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should be success
          The contents of file "$_ICR_CALLS" should equal "${_RID_TASK_FILE_INDEX}
${_RID_TASK_ID_INDEX}
${_RID_N_ID_INDEX}"
        End
      End
    End
  End

  Describe "Given: a module without index files and with numbered task files and task lists"
    _icr_given_existing_numbers() {
      _rid_write_tasks_file task-05-a.tasks.md '## T-09: a'
      _rid_write_tasks_file N-007-a.tasklist.md '# list'
    }

    BeforeEach "_icr_given_existing_numbers"

    Describe "When: the index files are created"
      Describe "Then: [T-02-01] - creates the missing indexes through _index_correct, silently"
        It "[Normal] T-NL-ICR-08: stores 6, 10, and 8 without a message"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should be success
          The output should equal ""
          The error should equal ""
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "6"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "10"
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End
    End
  End

  Describe "Given: the three indexes, a newer task list, and an _index_correct that records each index"
    BeforeEach "_rid_given_all_indexes" "_rid_given_task_list" "_icr_given_recording_correct"

    Describe "When: the index files are created"
      Describe "Then: [T-02-02] - leaves the existing indexes as they are"
        It "[Edge] T-NL-ICR-09: keeps 3, 4, and 7 and corrects nothing"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should be success
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "3"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "4"
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
          The path "$_ICR_CALLS" should not be exist
        End
      End
    End
  End

  Describe "Given: no n-id index and an mv that fails at issue time"
    BeforeEach "_rid_given_failing_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-01] - passes the failed write on and issues no number"
        It "[Error] T-NL-ICR-12: fails with status 2 and leaves no lock or temporary file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should equal ""
          The error should equal "Error: cannot write index: '${_RID_N_ID_INDEX}'"
          The result of function _rid_check_no_locks should equal "none"
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: a module without index files and an mv that fails at creation"
    BeforeEach "_rid_given_failing_mv"

    Describe "When: the index files are created"
      Describe "Then: [T-03-01] - passes the failed correction write on"
        It "[Error] T-NL-ICR-14: fails with status 2 at the task-file index and creates no index"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The output should equal ""
          The error should equal "Error: cannot write index: '${_RID_TASK_FILE_INDEX}'"
          The result of function _rid_check_no_indexes should equal "none"
          The result of function _rid_check_no_locks should equal "none"
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: task files numbered 100 and 99"
    BeforeEach "_rid_given_unordered_task_files"

    Describe "When: the task-file index is corrected"
      Describe "Then: [T-01-01] - takes the highest number, not the last in name order"
        It "[Normal] T-NL-ICR-16: stores 101"
          When call _icr_correct task-file
          The status should be success
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "101"
        End
      End
    End
  End

  Describe "Given: basic task lists numbered 1000 and 999"
    BeforeEach "_rid_given_unordered_task_lists"

    Describe "When: the n-id index is corrected"
      Describe "Then: [T-01-01] - takes the highest number, not the last in name order"
        It "[Normal] T-NL-ICR-17: stores 1001"
          When call _icr_correct n-id
          The status should be success
          The contents of file "$_RID_N_ID_INDEX" should equal "1001"
        End
      End
    End
  End

  Describe "Given: no task file"
    Describe "When: the task-file index is corrected"
      Describe "Then: [T-01-02] - sets the index to 1 when nothing of the kind exists"
        It "[Edge] T-NL-ICR-18: stores 1"
          When call _icr_correct task-file
          The status should be success
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "1"
        End
      End
    End
  End

  Describe "Given: no task file and no tasks.md"
    Describe "When: the task-id index is corrected"
      Describe "Then: [T-01-02] - sets the index to 1 when nothing of the kind exists"
        It "[Edge] T-NL-ICR-19: stores 1"
          When call _icr_correct task-id
          The status should be success
          The contents of file "$_RID_TASK_ID_INDEX" should equal "1"
        End
      End
    End
  End

  Describe "Given: a task file numbered 08"
    BeforeEach "_rid_given_leading_zero_task_file"

    Describe "When: the task-file index is corrected"
      Describe "Then: [T-01-03] - reads numbers and lines by the seeding rules"
        It "[Edge] T-NL-ICR-20: stores 9"
          When call _icr_correct task-file
          The status should be success
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "9"
        End
      End
    End
  End

  Describe "Given: a task file holding only a checked Case line"
    BeforeEach "_rid_given_checked_case_line"

    Describe "When: the task-id index is corrected"
      Describe "Then: [T-01-03] - reads numbers and lines by the seeding rules"
        It "[Edge] T-NL-ICR-21: stores 13"
          When call _icr_correct task-id
          The status should be success
          The contents of file "$_RID_TASK_ID_INDEX" should equal "13"
        End
      End
    End
  End

  Describe "Given: a task file whose Origin: line names T-40"
    BeforeEach "_rid_given_origin_line"

    Describe "When: the task-id index is corrected"
      Describe "Then: [T-01-03] - reads numbers and lines by the seeding rules"
        It "[Edge] T-NL-ICR-22: stores 6"
          When call _icr_correct task-id
          The status should be success
          The contents of file "$_RID_TASK_ID_INDEX" should equal "6"
        End
      End
    End
  End
End
