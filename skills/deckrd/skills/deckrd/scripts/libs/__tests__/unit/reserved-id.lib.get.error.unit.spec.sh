#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.get.error.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - get_reserved_id: argument, module and file system errors, docs location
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
Describe "T-NL-RIDE: get_reserved_id"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: no arguments"
    Describe "When: a number is requested"
      Describe "Then: [T-02-10] - rejects invalid arguments"
        It "[Error] T-NL-RIDE-34: fails with status 1 and an error message"
          When call get_reserved_id
          The status should equal 1
          The error should be present
        End
      End
    End
  End

  Describe "Given: an existing module"
    Describe "When: a number is requested without a kind"
      Describe "Then: [T-02-10] - rejects invalid arguments"
        It "[Error] T-NL-RIDE-35: fails with status 1 and an error message"
          When call get_reserved_id "$_RID_MODULE"
          The status should equal 1
          The error should be present
        End
      End
    End

    Describe "When: a number is requested for the unknown kind x-id"
      Describe "Then: [T-02-10] - rejects invalid arguments"
        It "[Error] T-NL-RIDE-36: fails with status 1 and an error message"
          When call get_reserved_id "$_RID_MODULE" x-id
          The status should equal 1
          The error should be present
        End
      End
    End
  End

  Describe "Given: a module that has no directory"
    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-10] - rejects invalid arguments"
        It "[Error] T-NL-RIDE-38: creates no directory, index file, or lock file"
          When call get_reserved_id "$_RID_NO_MODULE" n-id
          The status should equal 1
          The error should be present
          The path "${DECKRD_DOCS_DIR}/${_RID_NO_MODULE}" should not be exist
        End
      End
    End
  End

  Describe "Given: a regular file at the temp/ path of the module"
    BeforeEach "_rid_given_temp_is_file" "_rid_given_short_wait"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a store failure"
        It "[Error] T-NL-RIDE-54: fails with status 2 and names the temp/ path without taking the lock"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "cannot create directory: '${_RID_MODULE_DIR}/temp'"
          The error should not include ".lock"
        End
      End
    End
  End

  Describe "Given: a directory at the n-id index path"
    BeforeEach "_rid_given_index_is_directory"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a store failure"
        It "[Error] T-NL-RIDE-55: fails with status 2, prints no number, and names the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should equal "Error: cannot read index: '${_RID_N_ID_INDEX}'"
          The path "$_RID_N_ID_INDEX" should be empty directory
          The result of function _rid_check_no_locks should equal "none"
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 that cannot be opened"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_unreadable_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a read failure without correcting the index"
        It "[Error] T-NL-RIDE-55-01: fails with status 2, keeps 7, and leaves no lock or temporary file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "cannot read index: '${_RID_N_ID_INDEX}'"
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
          The result of function _rid_check_no_locks should equal "none"
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End

        It "[Error] T-NL-RIDE-55-02: reports no correction"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should not include "set to"
        End
      End
    End
  End

  Describe "Given: an index replacement that fails at mv"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_write_task_file_index 3" "_rid_given_failing_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a store failure"
        It "[Error] T-NL-RIDE-56: fails with status 2, prints no number, and names the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "cannot write index: '${_RID_N_ID_INDEX}'"
        End

        It "[Error] T-NL-RIDE-57: leaves no temporary file beside the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End
      End
    End

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-18] - fails when the next number cannot be written"
        It "[Error] T-NL-RIDE-68: fails with status 2 and prints no number"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The output should be blank
          The error should include "cannot write index: '${_RID_TASK_FILE_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and an mv that fails"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_failing_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a store failure"
        It "[Error] T-NL-RIDE-58: keeps the index at 7"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
        End
      End

      Describe "Then: [T-02-19] - releases exclusive access after a failed call"
        It "[Error] T-NL-RIDE-72: leaves no lock file after a write failure"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End
    End
  End

  Describe "Given: an existing namespace directory"
    Describe "When: a number is requested for the bare module name ns"
      Describe "Then: [T-02-15] - rejects further invalid arguments"
        It "[Error] T-NL-RIDE-59: fails with status 1 and an error message"
          When call get_reserved_id ns n-id
          The status should equal 1
          The error should be present
        End
      End
    End
  End

  Describe "Given: an existing module without tasks/ and temp/"
    BeforeEach "_rid_given_bare_module"

    Describe "When: a number is requested for the unknown kind x-id"
      Describe "Then: [T-02-15] - rejects further invalid arguments"
        It "[Error] T-NL-RIDE-60: creates neither tasks/ nor temp/"
          When call get_reserved_id "$_RID_BARE_MODULE" x-id
          The status should equal 1
          The error should be present
          The path "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}/tasks" should not be exist
          The path "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}/temp" should not be exist
        End
      End
    End
  End

  Describe "Given: DECKRD_DOCS_DIR set to an absolute path"
    Describe "When: the library is sourced in a fresh bash process"
      Describe "Then: [T-01-01] - initializes through bootstrap"
        It "[Normal] T-NL-RIDE-87: keeps the value, locks it, and writes no error"
          When call _rid_source_with_docs_dir
          The status should equal 0
          The output should equal "${DECKRD_DOCS_DIR}:readonly"
          The error should equal ""
        End
      End
    End
  End

  Describe "Given: bootstrap_finalize overridden after bootstrap.lib.sh is sourced"
    Describe "When: the library is sourced in a fresh bash process"
      Describe "Then: [T-01-03] - keeps a bootstrap step that the caller overrides"
        It "[Edge] T-NL-RIDE-89: sets DECKRD_DOCS_DIR and leaves it writable"
          When call _rid_source_with_overridden_finalize
          The status should equal 0
          The output should equal "set:writable"
        End
      End
    End
  End

  Describe "Given: an n-id index of ns/mod holding 7 in a nested docs directory"
    BeforeEach "_rid_given_nested_docs" "_rid_write_n_id_index '7\n'"
    AfterEach "_rid_cleanup_sandbox"

    Describe "When: a number is requested for n-id with a backslash separator"
      Describe "Then: [T-01-01] - uses the normalized names"
        It "[Normal] T-NL-RIDE-97: prints 007 and stores 8 for ns/mod"
          When call get_reserved_id 'ns\mod' n-id
          The status should be success
          The output should equal "007"
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End
    End

    Describe "When: a number is requested for a wrong element count or an invalid name"
      Describe "Then: [T-01-02] - rejects the module and changes nothing"
        Parameters
          "02" '`mod` alone' 'mod' 'mod'
          "03" 'a parent reference as the module' 'ns/..' 'ns'
          "04" 'parent references only' '../..' '../..'
          "05" 'a current-directory namespace' './mod' 'mod'
          "06" 'a name with a dot' 'ns/a.b' 'ns/a.b'
          "07" 'a name starting with a digit' 'ns/2fa' 'ns/2fa'
        End

        It "[Error] T-NL-RIDE-98-$1: rejects $2"
          _rid_given_listed_sandbox "$4"
          When call get_reserved_id "$3" n-id
          The status should equal 1
          The output should be blank
          The error should include "module"
          The result of function _rid_compare_listing should equal "same"
        End
      End
    End

    Describe "When: a number is requested for a boundary form of separators"
      Describe "Then: [T-01-03] - rejects the module and changes nothing"
        Parameters
          "08" 'three elements with a trailing slash' 'a/b/c/' 'a/b/c'
          "09" 'backslash parent references' 'ns/..\..' 'ns/..\..'
          "10" 'a newline instead of a separator' $'ns\nmod' 'ns/mod'
        End

        It "[Edge] T-NL-RIDE-99-$1: rejects $2"
          _rid_given_listed_sandbox "$4"
          When call get_reserved_id "$3" n-id
          The status should equal 1
          The output should be blank
          The error should include "module"
          The result of function _rid_compare_listing should equal "same"
        End
      End
    End
  End
End
