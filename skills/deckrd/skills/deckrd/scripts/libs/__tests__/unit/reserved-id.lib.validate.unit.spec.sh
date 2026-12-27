#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.validate.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - module path, module name and lock wait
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

Describe "T-NL-NMP: normalize_module_path"
  Describe "Given: a well-formed module path"
    Describe "When: the path is normalized"
      Describe "Then: [T-01-01] - prints each element on its own line"
        It "[Normal] T-NL-NMP-01: splits a slash-separated path with status 0"
          When call normalize_module_path 'ns/mod'
          The output should equal $'ns\nmod'
          The status should be success
        End

        It "[Normal] T-NL-NMP-02: splits a backslash-separated path with status 0"
          When call normalize_module_path 'ns\mod'
          The output should equal $'ns\nmod'
          The status should be success
        End

        It "[Normal] T-NL-NMP-03: prints a bare module name as one line with status 0"
          When call normalize_module_path 'mod'
          The output should equal "mod"
          The status should be success
        End
      End
    End
  End

  Describe "Given: a module path with unusual characters"
    Describe "When: the path is normalized"
      Describe "Then: [T-01-02] - checks no character of an element"
        It "[Edge] T-NL-NMP-05: keeps spaces and glob characters of an element unchanged"
          When call normalize_module_path 'My Ns/*'
          The output should equal $'My Ns\n*'
          The status should be success
        End
      End
    End
  End

  Describe "Given: a module path that is empty, too long, or has an empty element"
    Describe "When: the path is normalized"
      Describe "Then: [T-01] - rejects it with status 1 and prints nothing"
        It "[Error] T-NL-NMP-04: rejects four elements with mixed separators"
          When call normalize_module_path 'a\b/c\d'
          The status should equal 1
          The output should be blank
          The error should include "module path"
        End

        Parameters
          "01" '' "an empty string"
          "02" 'a/b/c' "three elements"
          "03" '/mod' "a leading separator"
          "04" 'ns/' "an empty name after the separator"
          "05" 'ns//mod' "a doubled separator"
          "06" 'ns/mod/' "a trailing slash after two elements"
          "07" 'ns\mod\' "a trailing backslash after two elements"
          "08" 'a/b/c/' "a trailing slash after three elements"
        End

        It "[Error] T-NL-NMP-06-$1: rejects $3"
          When call normalize_module_path "$2"
          The status should equal 1
          The output should be blank
          The error should include "module path"
        End
      End
    End
  End
End

Describe "T-NL-VMN: validate_module_name"
  Describe "Given: a name that matches the module name pattern"
    Describe "When: the name is validated"
      Describe "Then: [T-02-01] - accepts it with status 0 and prints nothing"
        Parameters
          "01" 'mod' "a lowercase name"
          "02" 'bdd-coder' "a name with a hyphen"
          "03" 'natural_language' "a name with an underscore"
          "04" 'oauth2' "a name with a digit"
          "05" 'a' "a single letter"
          "06" 'mod-' "a trailing hyphen"
          "07" 'mod_' "a trailing underscore"
        End

        It "[Normal] T-NL-VMN-01-$1: accepts $3"
          When call validate_module_name "$2"
          The status should be success
          The output should be blank
          The error should be blank
        End
      End
    End
  End

  Describe "Given: a name outside the module name pattern"
    Describe "When: the name is validated"
      Describe "Then: [T-02-02] - rejects it with status 1 and an error"
        Parameters
          "01" '' "an empty string"
          "02" '2fa' "a leading digit"
          "03" '-a' "a leading hyphen"
          "04" '_a' "a leading underscore"
          "05" 'Mod' "an uppercase letter"
          "06" 'a.b' "a dot inside"
          "07" '.' "a single dot"
          "08" '..' "a double dot"
          "09" 'a b' "a space"
          "10" 'a\b' "a backslash"
          "11" 'a^b' "a caret"
          "12" $'mod\n' "a trailing newline"
        End

        It "[Error] T-NL-VMN-02-$1: rejects $3"
          When call validate_module_name "$2"
          The status should equal 1
          The output should be blank
          The error should include "module name"
        End
      End
    End
  End

  Describe "Given: a caller that runs under a UTF-8 locale"
    Describe "When: a name with a non-ASCII letter is validated"
      Describe "Then: [T-02-03] - judges it with LC_ALL=C and rejects it"
        It "[Edge] T-NL-VMN-03: rejects a non-ASCII letter"
          When call _rid_validate_in_utf8_locale $'mod\xc3\xa9'
          The status should equal 1
          The output should be blank
          The error should include "module name"
        End
      End
    End
  End

  Describe "Given: a MODULE_SYMBOL from the environment that matches anything"
    Describe "When: a name with a dot is validated in a fresh bash process"
      Describe "Then: [T-02-03] - takes the pattern from the bootstrap library"
        It "[Edge] T-NL-VMN-04: rejects the name"
          When run env MODULE_SYMBOL='.*' bash -c '. "$1" && validate_module_name a.b' _ "$_RID_LIB"
          The status should equal 1
          The output should be blank
          The error should include "module name"
        End
      End
    End
  End
End

Describe "T-NL-LWL: _lock_get_wait_limit"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  # _rid_limit_with_wait - call _lock_get_wait_limit with DECKRD_LOCK_WAIT set to $1
  #
  # @arg $1 string Value of DECKRD_LOCK_WAIT
  # @stdout Output of _lock_get_wait_limit
  # @return Status of _lock_get_wait_limit
  _rid_limit_with_wait() { DECKRD_LOCK_WAIT="$1" _lock_get_wait_limit; }

  Describe "Given: a valid DECKRD_LOCK_WAIT, up to and including both boundaries"
    Describe "When: the wait limit is read"
      Describe "Then: [T-01] - prints the value unchanged"
        Parameters
          "01" 1
          "02" 10
          "03" 0
          "04" 180
          "05" 100
          "06" 179
        End

        It "[Normal] T-NL-LWL-01-$1: prints $2 for DECKRD_LOCK_WAIT=$2"
          When call _rid_limit_with_wait "$2"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End
  End

  # _rid_limit_without_wait - call _lock_get_wait_limit with DECKRD_LOCK_WAIT unset
  #
  # @stdout Output of _lock_get_wait_limit
  # @return Status of _lock_get_wait_limit
  _rid_limit_without_wait() {
    unset DECKRD_LOCK_WAIT
    _lock_get_wait_limit
  }

  Describe "Given: DECKRD_LOCK_WAIT unset"
    Describe "When: the wait limit is read"
      Describe "Then: [T-01-01] - uses the default"
        It "[Normal] T-NL-LWL-08: prints 180 for an unset DECKRD_LOCK_WAIT"
          When call _rid_limit_without_wait
          The status should equal 0
          The output should equal "180"
        End
      End
    End
  End

  Describe "Given: DECKRD_LOCK_WAIT set to the empty string"
    Describe "When: the wait limit is read"
      Describe "Then: [T-01-01] - uses the default"
        It "[Normal] T-NL-LWL-09: prints 180 for an empty DECKRD_LOCK_WAIT"
          When call _rid_limit_with_wait ''
          The status should equal 0
          The output should equal "180"
        End
      End
    End
  End

  Describe "Given: a DECKRD_LOCK_WAIT above 180"
    Describe "When: the wait limit is read"
      Describe "Then: [T-01-02] - caps the value at 180"
        Parameters
          "01" 181
          "02" 600
          "03" 999
          "04" 1000
        End

        It "[Edge] T-NL-LWL-10-$1: prints 180 for DECKRD_LOCK_WAIT=$2"
          When call _rid_limit_with_wait "$2"
          The status should equal 0
          The output should equal "180"
        End
      End
    End
  End

  Describe "Given: a DECKRD_LOCK_WAIT too large for Bash integer arithmetic"
    Describe "When: the wait limit is read"
      Describe "Then: [T-01-03] - caps the value at 180"
        Parameters
          "01" 9223372036854775808
          "02" 99999999999999999999
          "03" 18446744073709551616
        End

        It "[Error] T-NL-LWL-11-$1: prints 180 for DECKRD_LOCK_WAIT=$2"
          When call _rid_limit_with_wait "$2"
          The status should equal 0
          The output should equal "180"
        End
      End
    End
  End

  # _rid_given_wait - set DECKRD_LOCK_WAIT after the library is loaded
  #
  # @arg $1 string Value of DECKRD_LOCK_WAIT
  # @set DECKRD_LOCK_WAIT the value, exported
  # @return 0 on success
  _rid_given_wait() { export DECKRD_LOCK_WAIT="$1"; }

  # _rid_find_bare_entries - list everything in the directory of the bare module
  #
  # @stdout path of each entry
  # @return 0 on success
  _rid_find_bare_entries() { find "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}" -mindepth 1; }

  # _rid_check_no_bare_entries - check that nothing was created in the bare module
  _rid_check_no_bare_entries() { _rid_check_none _rid_find_bare_entries; }

  # _rid_get_with_nounset - request an n-id number of the bare module with set -u active
  #
  # The body is a subshell, so the option does not reach other cases.
  #
  # @stdout the output of get_reserved_id
  # @return the status of get_reserved_id, or non-zero on an unset variable
  _rid_get_with_nounset() (
    set -u
    get_reserved_id "$_RID_BARE_MODULE" n-id
  )

  # _rid_create_with_nounset - create the index files of the bare module with set -u active
  #
  # The body is a subshell, so the option does not reach other cases.
  #
  # @stdout the output of create_index_files
  # @return the status of create_index_files, or non-zero on an unset variable
  _rid_create_with_nounset() (
    set -u
    create_index_files "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}"
  )

  Describe "Given: a free lock and an invalid DECKRD_LOCK_WAIT set after the library is loaded"
    BeforeEach "_rid_given_bare_module"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - rejects the value and creates nothing"
        Parameters
          "01" 'abc' "a value that is not a number"
          "02" '08' "a value with a leading zero"
          "03" '-1' "a negative value"
          "04" '1.5' "a decimal value"
          "05" '1+1' "an arithmetic expression"
        End

        It "[Error] T-NL-LWL-02-$1: rejects $3"
          _rid_given_wait "$2"
          When call get_reserved_id "$_RID_BARE_MODULE" n-id
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The result of function _rid_check_no_bare_entries should equal "none"
        End
      End
    End
  End

  Describe "Given: a held n-id lock, a sleep stub, and an invalid DECKRD_LOCK_WAIT"
    BeforeEach "_rid_given_held_lock" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-02] - rejects the value without waiting for the lock"
        It "[Error] T-NL-LWL-03: fails with status 1, never sleeps, and keeps the held lock"
          _rid_given_invalid_wait
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The result of function _rid_check_no_indexes should equal "none"
          The path "$_RID_LOCK" should be exist
          The contents of file "$_RID_SLEEPS" should equal ""
        End
      End
    End
  End

  Describe "Given: a free lock, an invalid DECKRD_LOCK_WAIT, and set -u"
    BeforeEach "_rid_given_bare_module"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-03] - rejects the value and creates nothing"
        It "[Edge] T-NL-LWL-04: fails with status 1 and names the variable under set -u"
          _rid_given_invalid_wait
          When call _rid_get_with_nounset
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The result of function _rid_check_no_bare_entries should equal "none"
        End
      End
    End
  End

  Describe "Given: a free lock and an invalid DECKRD_LOCK_WAIT, for a module without tasks/ and temp/"
    BeforeEach "_rid_given_bare_module"

    Describe "When: the index files are created"
      Describe "Then: [T-02-01] - rejects the value and creates nothing"
        It "[Error] T-NL-LWL-05: fails with status 1 and names the variable"
          _rid_given_invalid_wait
          When call create_index_files "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}"
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The result of function _rid_check_no_bare_entries should equal "none"
        End
      End
    End
  End

  Describe "Given: a held task-file lock, a sleep stub, and an invalid DECKRD_LOCK_WAIT"
    BeforeEach "_rid_given_held_task_file_lock" "_rid_given_summing_sleep"

    Describe "When: the index files are created"
      Describe "Then: [T-02-01] - rejects the value without waiting for the lock"
        It "[Error] T-NL-LWL-06: fails with status 1, never sleeps, and keeps the held lock"
          _rid_given_invalid_wait
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The result of function _rid_check_no_indexes should equal "none"
          The path "$_RID_LOCK" should be exist
          The contents of file "$_RID_SLEEPS" should equal ""
        End
      End
    End
  End

  Describe "Given: a free lock, an invalid DECKRD_LOCK_WAIT, and set -u, for a module without tasks/ and temp/"
    BeforeEach "_rid_given_bare_module"

    Describe "When: the index files are created"
      Describe "Then: [T-02-02] - rejects the value and creates nothing"
        It "[Edge] T-NL-LWL-07: fails with status 1 and names the variable under set -u"
          _rid_given_invalid_wait
          When call _rid_create_with_nounset
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The result of function _rid_check_no_bare_entries should equal "none"
        End
      End
    End
  End

  # _rid_list_index_values - print the values of the task-file, task-id, and n-id indexes on one line
  #
  # @stdout the three values separated by a space
  # @return 0 on success
  _rid_list_index_values() {
    echo "$(<"$_RID_TASK_FILE_INDEX") $(<"$_RID_TASK_ID_INDEX") $(<"$_RID_N_ID_INDEX")"
  }

  Describe "Given: all three index files and an invalid DECKRD_LOCK_WAIT set after the library is loaded"
    BeforeEach "_rid_given_all_indexes"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-01] - keeps the existing indexes"
        It "[Error] T-NL-LWL-12: fails with status 1 and leaves the indexes at 3, 4, and 7"
          _rid_given_invalid_wait
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The result of function _rid_list_index_values should equal "3 4 7"
        End
      End
    End

  End

  Describe "Given: task-file and task-id indexes, no n-id index, and an invalid DECKRD_LOCK_WAIT"
    BeforeEach "_rid_write_task_file_index 3" "_rid_write_task_id_index 4"

    Describe "When: the index files are created"
      Describe "Then: [T-02-01] - creates no missing index and keeps the existing ones"
        It "[Error] T-NL-LWL-13: fails with status 1, creates no n-id index, and leaves 3 and 4"
          _rid_given_invalid_wait
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 1
          The output should be blank
          The error should include "DECKRD_LOCK_WAIT"
          The path "$_RID_N_ID_INDEX" should not be exist
          The contents of file "$_RID_TASK_FILE_INDEX" should equal "3"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "4"
        End
      End
    End
  End

  # _rid_given_zero_wait - set a lock wait of 0 seconds, the smallest valid value
  _rid_given_zero_wait() { export DECKRD_LOCK_WAIT=0; }

  Describe "Given: a held n-id lock, a sleep stub, and DECKRD_LOCK_WAIT=0"
    BeforeEach "_rid_given_held_lock" "_rid_given_zero_wait" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-08-01] - gives up without waiting"
        It "[Edge] T-NL-LWL-14: fails with status 2 and never sleeps"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "cannot lock index"
          The contents of file "$_RID_SLEEPS" should equal ""
        End
      End
    End
  End
End

Describe "T-NL-LAQ: _lock_acquire"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  # _laq_given_free_lock - name a lock file that nothing holds
  #
  # @set _RID_LOCK the lock file, absent
  _laq_given_free_lock() { _RID_LOCK="${DECKRD_DOCS_DIR}/free.lock"; }

  Describe "Given: a free lock and a sleep stub"
    BeforeEach "_laq_given_free_lock" "_rid_given_summing_sleep"

    Describe "When: the lock is acquired"
      Describe "Then: [T-01-01] - creates the lock file without waiting"
        It "[Normal] T-NL-LAQ-01: succeeds, creates the lock file, and never sleeps"
          When call _lock_acquire "$_RID_LOCK"
          The status should equal 0
          The path "$_RID_LOCK" should be file
          The contents of file "$_RID_SLEEPS" should equal ""
        End
      End
    End
  End

  # _laq_given_two_second_wait - set a lock wait of 2 seconds
  _laq_given_two_second_wait() { export DECKRD_LOCK_WAIT=2; }

  Describe "Given: a held lock, DECKRD_LOCK_WAIT=2, and a sleep stub"
    BeforeEach "_rid_given_held_lock" "_laq_given_two_second_wait" "_rid_given_summing_sleep"

    Describe "When: the lock is acquired"
      Describe "Then: [T-01-02] - gives up at the wait limit"
        It "[Error] T-NL-LAQ-02: fails with status 2 after exactly 2 sleeps of 1 second"
          When call _lock_acquire "$_RID_LOCK"
          The status should equal 2
          The contents of file "$_RID_SLEEPS" should equal $'1\n1'
          The path "$_RID_LOCK" should be exist
        End
      End
    End
  End
End
