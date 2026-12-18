#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# --- test foundation ---

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/__tests__/spec_helper.sh"

# --- test target ---

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
# The cases assign DECKRD_DOCS_DIR, so keep the runtime variables writable
bootstrap_finalize() { :; }
Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh"

# --- internal helpers ---

# constants

# _RID_MODULE - module that the cases request numbers from
_RID_MODULE="ns/mod"

# _RID_NO_MODULE - module that has no directory
_RID_NO_MODULE="ns/none"

# _RID_BARE_MODULE - module whose directory holds neither tasks/ nor temp/
_RID_BARE_MODULE="ns/bare"

# _RID_BOOTSTRAP_LIB - bootstrap library that a case loads first to override a step
_RID_BOOTSTRAP_LIB="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"

# _RID_LIB - library that the cases source in a fresh bash process
_RID_LIB="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh"

# _RID_PROBE_LOCK - command that tells whether DECKRD_DOCS_DIR is readonly in the shell that runs it
_RID_PROBE_LOCK='(DECKRD_DOCS_DIR=x) 2>/dev/null && echo writable || echo readonly'

# functions

# _rid_setup - create an isolated docs directory holding the tasks/ directory of the module
#
# @set DECKRD_DOCS_DIR the temporary docs directory
# @set _RID_MODULE_DIR the directory of the module
# @set _RID_TASKS_DIR  the tasks/ directory of the module
# @set _RID_N_ID_INDEX the n-id index file
# @set _RID_N_ID_LOCK  the lock file of the n-id index
# @set DECKRD_LOCAL_* local data directories under the temporary docs directory
# @return 0 on success
_rid_setup() {
  unset DECKRD_LOCK_WAIT
  DECKRD_DOCS_DIR="$(mktemp -d)"
  _RID_MODULE_DIR="${DECKRD_DOCS_DIR}/${_RID_MODULE}"
  _RID_TASKS_DIR="${_RID_MODULE_DIR}/tasks"
  _RID_N_ID_INDEX="${_RID_TASKS_DIR}/tasks.n-tasklist.index"
  _RID_N_ID_LOCK="${_RID_MODULE_DIR}/temp/tasks.n-tasklist.index.lock"
  mkdir -p "$_RID_TASKS_DIR"
  export_sandbox_local_dirs "${DECKRD_DOCS_DIR}/local"
}

# _rid_write_indexes - write the three indexes: task-file 3, task-id 4, n-id 7
#
# @arg $1 string tasks/ directory of a module
# @return 0 on success
_rid_write_indexes() {
  mkdir -p "$1"
  echo 3 >"$1/tasks.index"
  echo 4 >"$1/tasks.t-id.index"
  echo 7 >"$1/tasks.n-tasklist.index"
}

# _rid_find_reservations - list the id-reservations entries under the sandbox
#
# The local data directory is inside the temporary docs directory, so both places are searched.
#
# @stdout path of each entry
# @return 0 on success
_rid_find_reservations() {
  find "$DECKRD_DOCS_DIR" -path '*id-reservations*'
}

# _rid_find_locks - list the lock files in the temp/ directory of the module
#
# @stdout path of each lock file
# @return 0 on success
_rid_find_locks() {
  find "${DECKRD_DOCS_DIR}/${_RID_MODULE}/temp" -name '*.lock'
}

# _rid_write_n_id_index - write the n-id index of the module byte for byte
#
# @arg $1 string printf format of the content
# @return 0 on success
_rid_write_n_id_index() { printf -- "$1" >"$_RID_N_ID_INDEX"; }

# _rid_given_n_id_index - write an n-id index holding 7 and one LF
_rid_given_n_id_index() { _rid_write_n_id_index '7\n'; }

# _rid_given_used_n_id_index - write an n-id index holding 5
_rid_given_used_n_id_index() { _rid_write_n_id_index '5\n'; }

# _rid_given_broken_n_id_index - write an n-id index holding 008
_rid_given_broken_n_id_index() { _rid_write_n_id_index '008\n'; }

# _rid_given_empty_n_id_index - write an empty n-id index
_rid_given_empty_n_id_index() { _rid_write_n_id_index ''; }

# _rid_given_text_n_id_index - write an n-id index holding abc
_rid_given_text_n_id_index() { _rid_write_n_id_index 'abc\n'; }

# _rid_given_zero_n_id_index - write an n-id index holding 0
_rid_given_zero_n_id_index() { _rid_write_n_id_index '0\n'; }

# _rid_given_two_line_endings_index - write an n-id index holding 7 and two LF
_rid_given_two_line_endings_index() { _rid_write_n_id_index '7\n\n'; }

# _rid_keep_n_id_index_copy - keep a copy of the n-id index as it is before the call
#
# @set _RID_INDEX_COPY the copy of the index
# @return 0 on success
_rid_keep_n_id_index_copy() {
  _RID_INDEX_COPY="${DECKRD_DOCS_DIR}/index-before"
  cp "$_RID_N_ID_INDEX" "$_RID_INDEX_COPY"
}

# _rid_given_leading_space_index - write an n-id index holding 7 after a space
_rid_given_leading_space_index() { _rid_write_n_id_index ' 7\n'; }

# _rid_given_trailing_space_index - write an n-id index holding 7 and a space
_rid_given_trailing_space_index() { _rid_write_n_id_index '7 \n'; }

# _rid_given_plus_sign_index - write an n-id index holding +7
_rid_given_plus_sign_index() { _rid_write_n_id_index '+7\n'; }

# _rid_given_negative_n_id_index - write an n-id index holding -7
_rid_given_negative_n_id_index() { _rid_write_n_id_index '-7\n'; }

# _rid_given_second_number_line_index - write an n-id index holding 7 and a second line with 8
_rid_given_second_number_line_index() { _rid_write_n_id_index '7\n8'; }

# _rid_given_no_line_ending_index - write an n-id index holding 7 without a line ending
_rid_given_no_line_ending_index() { _rid_write_n_id_index '7'; }

# _rid_given_one_crlf_index - write an n-id index holding 7 and one CRLF
_rid_given_one_crlf_index() { _rid_write_n_id_index '7\r\n'; }

# _rid_compare_index - compare the bytes of the n-id index with the copy
#
# The result of a failing function is not captured, so the difference is printed with status 0.
#
# @stdout same, or different
# @return 0 on success
_rid_compare_index() {
  cmp -s "$_RID_INDEX_COPY" "$_RID_N_ID_INDEX" && echo same || echo different
}

# _rid_given_n_id_index_with_list_007 - write an n-id index and a basic task list numbered 007
#
# @arg $1 int Value of the index
# @return 0 on success
_rid_given_n_id_index_with_list_007() {
  _rid_write_n_id_index "$1\n"
  _rid_write_tasks_file N-007-a.tasklist.md '# list'
}

# _rid_given_stale_n_id_index - write an n-id index holding 3 and a basic task list numbered 007
_rid_given_stale_n_id_index() { _rid_given_n_id_index_with_list_007 3; }

# _rid_given_boundary_n_id_index - write an n-id index holding 7 and a basic task list numbered 007
_rid_given_boundary_n_id_index() { _rid_given_n_id_index_with_list_007 7; }

# _rid_given_gap_n_id_index - write an n-id index holding 10 and a basic task list numbered 007
_rid_given_gap_n_id_index() { _rid_given_n_id_index_with_list_007 10; }

# _rid_fail_on_stale_index - request one n-id number from a stale index, discarding the failure
_rid_fail_on_stale_index() { get_reserved_id "$_RID_MODULE" n-id >/dev/null 2>&1 || :; }

# _rid_given_task_file_index - write a task-file index holding 3
_rid_given_task_file_index() { echo 3 >"${_RID_TASKS_DIR}/tasks.index"; }

# _rid_given_stale_task_file_index - write a task-file index holding 3 and a task file numbered 07
_rid_given_stale_task_file_index() {
  _rid_given_task_file_index
  _rid_write_tasks_file task-07-a.tasks.md '# tasks'
}

# _rid_given_task_id_index - write a task-id index holding 4
_rid_given_task_id_index() { echo 4 >"${_RID_TASKS_DIR}/tasks.t-id.index"; }

# _rid_given_wide_task_id_index - write a task-id index holding 100
_rid_given_wide_task_id_index() { echo 100 >"${_RID_TASKS_DIR}/tasks.t-id.index"; }

# _rid_given_all_indexes - write the three indexes of the module
_rid_given_all_indexes() { _rid_write_indexes "$_RID_TASKS_DIR"; }

# _rid_given_two_modules - write the three indexes of the module and of a second module
#
# @set _RID_OTHER_TASKS_DIR the tasks/ directory of the second module
# @return 0 on success
_rid_given_two_modules() {
  _RID_OTHER_TASKS_DIR="${DECKRD_DOCS_DIR}/ns/other/tasks"
  _rid_write_indexes "$_RID_TASKS_DIR"
  _rid_write_indexes "$_RID_OTHER_TASKS_DIR"
}

# _rid_first_call - request one n-id number and discard it, writing no record
_rid_first_call() { get_reserved_id "$_RID_MODULE" n-id >/dev/null; }

# _rid_write_tasks_file - write a file into the tasks/ directory of the module
#
# @arg $1 string File name
# @arg $@ string Lines of the file
# @return 0 on success
_rid_write_tasks_file() {
  local name="$1"
  shift
  printf '%s\n' "$@" >"${_RID_TASKS_DIR}/${name}"
}

# _rid_given_task_file - write a task file numbered 04
_rid_given_task_file() { _rid_write_tasks_file task-04-a.tasks.md '## T-01: a'; }

# _rid_given_tasks_up_to_05 - write a task file holding tasks up to T-05
_rid_given_tasks_up_to_05() { _rid_write_tasks_file task-01-a.tasks.md '## T-01: a' '## T-05: b'; }

# _rid_given_two_task_files - write two task files, the first holding the highest task T-09
_rid_given_two_task_files() {
  _rid_write_tasks_file task-01-a.tasks.md '## T-09: a'
  _rid_write_tasks_file task-02-b.tasks.md '## T-03: b'
}

# _rid_given_tasks_md - write a tasks.md holding tasks up to T-07
_rid_given_tasks_md() { _rid_write_tasks_file tasks.md '## T-01: a' '## T-07: b'; }

# _rid_given_task_list - write a basic task list numbered 009
_rid_given_task_list() { _rid_write_tasks_file N-009-a.tasklist.md '# list'; }

# _rid_given_two_numbered_task_files - write the task files numbered 02 and 05
_rid_given_two_numbered_task_files() {
  _rid_write_tasks_file task-02-a.tasks.md '# tasks'
  _rid_write_tasks_file task-05-b.tasks.md '# tasks'
}

# _rid_given_leading_zero_task_file - write a task file numbered 08, which is not an octal number
_rid_given_leading_zero_task_file() { _rid_write_tasks_file task-08-a.tasks.md '# tasks'; }

# _rid_given_unordered_task_files - write task files whose name order puts 100 before 99
_rid_given_unordered_task_files() {
  _rid_write_tasks_file task-100-a.tasks.md '# tasks'
  _rid_write_tasks_file task-99-b.tasks.md '# tasks'
}

# _rid_given_two_task_lists - write the basic task lists numbered 004 and 012
_rid_given_two_task_lists() {
  _rid_write_tasks_file N-004-a.tasklist.md '# list'
  _rid_write_tasks_file N-012-b.tasklist.md '# list'
}

# _rid_given_unordered_task_lists - write basic task lists whose name order puts 1000 before 999
_rid_given_unordered_task_lists() {
  _rid_write_tasks_file N-1000-a.tasklist.md '# list'
  _rid_write_tasks_file N-999-b.tasklist.md '# list'
}

# _rid_given_origin_line - add an Origin: line naming T-40 to the task file holding tasks up to T-05
_rid_given_origin_line() {
  _rid_given_tasks_up_to_05
  echo '- Origin: T-40' >>"${_RID_TASKS_DIR}/task-01-a.tasks.md"
}

# _rid_given_checked_case_line - write a task file holding only a checked Case line
_rid_given_checked_case_line() { _rid_write_tasks_file task-01-a.tasks.md '- [x] **T-12-01-01**: a'; }

# _rid_given_stale_superseded_task_id_index - write a task-id index holding 3 and a superseded task T-05
_rid_given_stale_superseded_task_id_index() {
  echo 3 >"${_RID_TASKS_DIR}/tasks.t-id.index"
  _rid_write_tasks_file task-01-a.tasks.md '## T-05: a' 'status: superseded'
}

# _rid_given_bare_module - create the module directory that has neither tasks/ nor temp/
_rid_given_bare_module() { mkdir -p "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}"; }

# _rid_given_no_tasks_dir - remove the tasks/ directory of the module
_rid_given_no_tasks_dir() { rmdir "$_RID_TASKS_DIR"; }

# _rid_hold_lock - create a lock file of the module, as another call holding it does
#
# @arg $1 string Index file name
# @set _RID_LOCK the lock file of that index
# @return 0 on success
_rid_hold_lock() {
  _RID_LOCK="${_RID_MODULE_DIR}/temp/$1.lock"
  mkdir -p "${_RID_LOCK%/*}"
  : >"$_RID_LOCK"
}

# _rid_given_held_lock - hold the n-id lock of the module
#
# @set _RID_LOCK the lock file of the n-id index
# @return 0 on success
_rid_given_held_lock() { _rid_hold_lock tasks.n-tasklist.index; }

# _rid_given_held_task_file_lock - hold the task-file lock of the module
_rid_given_held_task_file_lock() { _rid_hold_lock tasks.index; }

# _rid_given_lock_released_later - hold the n-id lock and release it after 1 second
#
# The holder leaves a marker before the release, so a call that did not wait finds none.
#
# @set _RID_RELEASED the marker of the release
# @return 0 on success
_rid_given_lock_released_later() {
  _rid_given_held_lock
  _RID_RELEASED="${DECKRD_DOCS_DIR}/released"
  (
    sleep 1
    : >"$_RID_RELEASED"
    rm -f "$_RID_LOCK"
  ) >/dev/null 2>&1 &
}

# _rid_given_short_wait - shorten the lock wait to 1 second
_rid_given_short_wait() { export DECKRD_LOCK_WAIT=1; }

# _rid_given_long_wait - set a lock wait of 600 seconds, above the limit
_rid_given_long_wait() { export DECKRD_LOCK_WAIT=600; }

# _rid_given_summing_sleep - replace sleep with a stub that records its arguments without waiting
#
# A lock wait without a working bound would never end, so the stub removes the held lock
# at the 360th call. The call under test then succeeds and the case fails.
#
# @set _RID_SLEEPS the record: one line per sleep call holding its argument
# @set _RID_SLEEP_CALLS the number of sleep calls
# @return 0 on success
_rid_given_summing_sleep() {
  _RID_SLEEPS="${DECKRD_DOCS_DIR}/sleeps"
  _RID_SLEEP_CALLS=0
  : >"$_RID_SLEEPS"
  sleep() {
    echo "$1" >>"$_RID_SLEEPS"
    ((++_RID_SLEEP_CALLS < 360)) || rm -f "$_RID_LOCK"
  }
}

# _rid_total_sleep - add up the recorded sleep arguments
#
# @stdout the total in seconds
# @return 0 on success
_rid_total_sleep() { awk '{ total += $1 } END { print total + 0 }' "$_RID_SLEEPS"; }

# _rid_check_bound - check seconds against a wait bound
#
# @arg $1 int Seconds
# @arg $2 int Upper bound in seconds
# @stdout within when 0 < seconds <= bound, else the seconds
# @return 0 on success
_rid_check_bound() {
  local seconds="$1" bound="$2"
  ((seconds > 0 && seconds <= bound)) && echo within || echo "seconds: ${seconds}"
}

# _rid_check_default_total_sleep - check the sleep total against the default bound
_rid_check_default_total_sleep() { _rid_check_bound "$(_rid_total_sleep)" 180; }

# _rid_check_default_wait_limit - check the configured wait limit against the default bound
_rid_check_default_wait_limit() { _rid_check_bound "$(_lock_wait_limit)" 180; }

# _rid_check_short_total_sleep - check the sleep total against a bound of 1 second
_rid_check_short_total_sleep() { _rid_check_bound "$(_rid_total_sleep)" 1; }

# _rid_given_recording_mv - wrap mv so that it records the lock files present at each call
#
# @set _RID_MV_LOCKS the record: one lock file path per line for each mv call
# @return 0 on success
_rid_given_recording_mv() {
  _RID_MV_LOCKS="${DECKRD_DOCS_DIR}/mv-locks"
  mv() {
    _rid_find_locks >>"$_RID_MV_LOCKS"
    command mv "$@"
  }
}

# _rid_find_indexes - list the index files of the module
#
# @stdout path of each index file
# @return 0 on success
_rid_find_indexes() {
  find "$_RID_TASKS_DIR" -name '*.index'
}

# _rid_check_none - check that a find helper succeeds and lists nothing
#
# The result of a failing function is not captured, so the failure is printed with status 0.
#
# @arg $1 string find helper
# @stdout none, the listed paths, or failed
# @return 0 on success
_rid_check_none() {
  local found
  found="$("$1")" || found=failed
  echo "${found:-none}"
}

# _rid_check_no_reservations - check that there is no id-reservations entry
_rid_check_no_reservations() { _rid_check_none _rid_find_reservations; }

# _rid_check_no_locks - check that temp/ holds no lock file
_rid_check_no_locks() { _rid_check_none _rid_find_locks; }

# _rid_check_no_indexes - check that tasks/ holds no index file
_rid_check_no_indexes() { _rid_check_none _rid_find_indexes; }

# _rid_check_no_temporary_indexes - check that no temporary file is left beside the n-id index
_rid_check_no_temporary_indexes() { _rid_check_none _rid_find_temporary_indexes; }

# _rid_given_temp_is_file - put a regular file at the temp/ path of the module
_rid_given_temp_is_file() { : >"${_RID_MODULE_DIR}/temp"; }

# _rid_given_index_is_directory - put a directory at the n-id index path
_rid_given_index_is_directory() { mkdir "$_RID_N_ID_INDEX"; }

# _rid_given_failing_mv - make every mv fail, so that an index cannot be replaced
_rid_given_failing_mv() { mv() { return 1; }; }

# _rid_find_temporary_indexes - list the temporary files left beside the n-id index
#
# @stdout path of each temporary file
# @return 0 on success
_rid_find_temporary_indexes() {
  find "$_RID_TASKS_DIR" -name 'tasks.n-tasklist.index.*'
}

# _rid_cleanup - remove the temporary docs directory
#
# @return 0 on success
_rid_cleanup() {
  unset DECKRD_LOCK_WAIT
  unset_sandbox_local_dirs
  rm -rf "$DECKRD_DOCS_DIR"
}

# _rid_in_fresh_bash - run commands in a new bash process, where the load guard is not set
#
# DECKRD_DOCS is unset there, because it takes priority over DECKRD_DOCS_DIR.
#
# @arg $1 string Commands to run; they get the library path as $1 and the bootstrap library path as $2
# @return The status of the commands
_rid_in_fresh_bash() {
  env -u DECKRD_DOCS bash -c "$1" _ "$_RID_LIB" "$_RID_BOOTSTRAP_LIB"
}

# _rid_source_with_docs_dir - source the library and report DECKRD_DOCS_DIR and whether it is locked
#
# @stdout "<DECKRD_DOCS_DIR>:readonly" or "<DECKRD_DOCS_DIR>:writable"
# @return The status of sourcing when it fails, 0 otherwise
_rid_source_with_docs_dir() {
  _rid_in_fresh_bash '. "$1" || exit
    printf "%s:" "$DECKRD_DOCS_DIR"
    '"$_RID_PROBE_LOCK"
}

# _rid_source_with_overridden_finalize - override bootstrap_finalize, then source the library
#
# DECKRD_DOCS_DIR is unset before the sourcing, so a value shows that bootstrap ran.
#
# @stdout "set:" when DECKRD_DOCS_DIR has a value, ":" otherwise, then "writable" or "readonly"
# @return The status of sourcing when it fails, 0 otherwise
_rid_source_with_overridden_finalize() {
  _rid_in_fresh_bash 'unset DECKRD_DOCS_DIR
    . "$2" || exit
    bootstrap_finalize() { :; }
    . "$1" || exit
    printf "%s:" "${DECKRD_DOCS_DIR:+set}"
    '"$_RID_PROBE_LOCK"
}

# _rid_given_invalid_wait - set a wait limit that the startup check rejects
#
# @set DECKRD_LOCK_WAIT "abc", exported
# @return 0 on success
_rid_given_invalid_wait() { export DECKRD_LOCK_WAIT=abc; }

# --- test body ---

# get_reserved_id issues the next number of one kind in one module
Describe "T-NL-RID: get_reserved_id"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an n-id index holding 7"
    BeforeEach "_rid_given_n_id_index"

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

        It "[Normal] T-NL-RID-08: creates no id-reservations entry"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The result of function _rid_check_no_reservations should equal "none"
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
    BeforeEach "_rid_given_task_file_index"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-01] - pads the number to 2 digits"
        It "[Normal] T-NL-RID-03: prints 03"
          When call get_reserved_id "$_RID_MODULE" task-file
          The output should equal "03"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 4"
    BeforeEach "_rid_given_task_id_index"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-01] - pads the number to 2 digits"
        It "[Normal] T-NL-RID-04: prints 04"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "04"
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
          The contents of file "${_RID_TASKS_DIR}/tasks.index" should equal "3"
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
        End

        It "[Normal] T-NL-RID-15: stores 7"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should be present
          The contents of file "${_RID_TASKS_DIR}/tasks.t-id.index" should equal "7"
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
        End
      End
    End
  End

  Describe "Given: a basic task list numbered 009 and no n-id index"
    BeforeEach "_rid_given_task_list"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-02] - seeds the index from basic task list file names"
        It "[Normal] T-NL-RID-13: prints 010"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "010"
        End
      End
    End
  End

  Describe "Given: no n-id index and no basic task list"
    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-02] - starts at 1 when no number exists"
        It "[Normal] T-NL-RID-14: prints 001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "001"
        End
      End
    End
  End

  Describe "Given: a task file holding tasks up to T-05 and an Origin: line naming T-40"
    BeforeEach "_rid_given_origin_line"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-02] - ignores a T-xx in an Origin: line"
        It "[Normal] T-NL-RID-16: prints 06"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "06"
        End
      End
    End
  End

  Describe "Given: a task file holding only a checked Case line and no task-id index"
    BeforeEach "_rid_given_checked_case_line"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-02] - counts a checked Case line"
        It "[Normal] T-NL-RID-17: prints 13"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "13"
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
        End
      End
    End
  End

  Describe "Given: a module without a temp/ directory"
    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-03] - prepares the missing module directories"
        It "[Normal] T-NL-RID-19: creates the temp/ directory"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The path "${DECKRD_DOCS_DIR}/${_RID_MODULE}/temp" should be directory
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a held lock that is released within the wait limit"
    BeforeEach "_rid_given_n_id_index" "_rid_given_lock_released_later"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-04] - takes exclusive access"
        It "[Normal] T-NL-RID-20: waits for the release and returns status 0"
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
        It "[Normal] T-NL-RID-21: creates no index file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be failure
          The error should be present
          The path "$_RID_N_ID_INDEX" should not be exist
        End
      End

      Describe "Then: [T-02-11] - stops when exclusive access is not obtained"
        It "[Error] T-NL-RID-39: fails with status 2 and prints no number"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should be present
        End

        It "[Error] T-NL-RID-40: names the index file in the error"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_N_ID_INDEX"
        End

        It "[Error] T-NL-RID-41: names the lock file in the error"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_LOCK"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a held lock"
    BeforeEach "_rid_given_n_id_index" "_rid_given_held_lock" "_rid_given_short_wait"

    Describe "When: a number is requested for n-id with a shortened wait limit"
      Describe "Then: [T-02-11] - stops when exclusive access is not obtained"
        It "[Error] T-NL-RID-42: leaves the index at 7"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
        End

        It "[Error] T-NL-RID-43: keeps the lock of the other holder"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The path "$_RID_LOCK" should be exist
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7, a leftover lock, and a sleep stub"
    BeforeEach "_rid_given_n_id_index" "_rid_given_held_lock" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id with no wait override"
      Describe "Then: [T-02-20] - waits with the default limit"
        It "[Error] T-NL-RID-73: fails with status 2 after waiting no more than 180 seconds"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_check_default_total_sleep should equal "within"
        End
      End
    End
  End

  Describe "Given: a leftover lock, DECKRD_LOCK_WAIT=1, and a sleep stub"
    BeforeEach "_rid_given_held_lock" "_rid_given_short_wait" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-28] - shortens the wait by the variable"
        It "[Normal] T-NL-RID-84: fails with status 2 after waiting no more than 1 second"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_check_short_total_sleep should equal "within"
        End
      End
    End
  End

  Describe "Given: a leftover lock, DECKRD_LOCK_WAIT=600, and a sleep stub"
    BeforeEach "_rid_given_held_lock" "_rid_given_long_wait" "_rid_given_summing_sleep"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-29] - keeps the upper limit"
        It "[Edge] T-NL-RID-86: fails with status 2 after waiting no more than 180 seconds"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_check_default_total_sleep should equal "within"
        End
      End
    End
  End

  Describe "Given: task files numbered 02 and 05 and no task-file index"
    BeforeEach "_rid_given_two_numbered_task_files"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-07] - seeds the index from the highest of several files"
        It "[Normal] T-NL-RID-29: prints 06"
          When call get_reserved_id "$_RID_MODULE" task-file
          The output should equal "06"
        End
      End
    End
  End

  Describe "Given: task files numbered 100 and 99, in that name order, and no task-file index"
    BeforeEach "_rid_given_unordered_task_files"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-07] - seeds the index from the highest of several files"
        It "[Normal] T-NL-RID-30: prints 101"
          When call get_reserved_id "$_RID_MODULE" task-file
          The output should equal "101"
        End
      End
    End
  End

  Describe "Given: basic task lists numbered 004 and 012 and no n-id index"
    BeforeEach "_rid_given_two_task_lists"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-07] - seeds the index from the highest of several files"
        It "[Normal] T-NL-RID-31: prints 013"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "013"
        End
      End
    End
  End

  Describe "Given: basic task lists numbered 1000 and 999, in that name order, and no n-id index"
    BeforeEach "_rid_given_unordered_task_lists"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-07] - seeds the index from the highest of several files"
        It "[Normal] T-NL-RID-32: prints 1001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "1001"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and an mv wrapper that records the lock files"
    BeforeEach "_rid_given_n_id_index" "_rid_given_recording_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-08] - holds exclusive access until the update ends"
        It "[Normal] T-NL-RID-33: keeps the lock while the index is replaced"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The contents of file "$_RID_MV_LOCKS" should equal "$_RID_N_ID_LOCK"
        End
      End
    End
  End

  Describe "Given: an mv wrapper that records the lock files and no n-id index"
    BeforeEach "_rid_given_recording_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-28] - names the lock after the index"
        It "[Normal] T-NL-RID-83: records only temp/tasks.n-tasklist.index.lock"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should be present
          The contents of file "$_RID_MV_LOCKS" should equal "$_RID_N_ID_LOCK"
        End
      End
    End
  End

  Describe "Given: no arguments"
    Describe "When: a number is requested"
      Describe "Then: [T-02-10] - rejects invalid arguments"
        It "[Error] T-NL-RID-34: fails with status 1 and an error message"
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
        It "[Error] T-NL-RID-35: fails with status 1 and an error message"
          When call get_reserved_id "$_RID_MODULE"
          The status should equal 1
          The error should be present
        End
      End
    End

    Describe "When: a number is requested for the unknown kind x-id"
      Describe "Then: [T-02-10] - rejects invalid arguments"
        It "[Error] T-NL-RID-36: fails with status 1 and an error message"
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
        It "[Error] T-NL-RID-37: fails with status 1 and an error message"
          When call get_reserved_id "$_RID_NO_MODULE" n-id
          The status should equal 1
          The error should be present
        End

        It "[Error] T-NL-RID-38: creates no directory, index file, or lock file"
          When call get_reserved_id "$_RID_NO_MODULE" n-id
          The status should be failure
          The error should be present
          The path "${DECKRD_DOCS_DIR}/${_RID_NO_MODULE}" should not be exist
        End
      End
    End
  End

  Describe "Given: an empty n-id index"
    BeforeEach "_rid_given_empty_n_id_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - rejects broken index content"
        It "[Error] T-NL-RID-45: fails with status 2 and names the empty index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_N_ID_INDEX"
        End
      End
    End
  End

  Describe "Given: an n-id index holding abc"
    BeforeEach "_rid_given_text_n_id_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - rejects broken index content"
        It "[Error] T-NL-RID-46: fails with status 2 and names the non-numeric index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_N_ID_INDEX"
        End
      End

      Describe "Then: [T-02-19] - releases exclusive access after a failed call"
        It "[Error] T-NL-RID-71: leaves no lock file after broken content"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End
    End
  End

  Describe "Given: an n-id index holding 008"
    BeforeEach "_rid_given_broken_n_id_index" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - rejects broken index content"
        It "[Error] T-NL-RID-47: fails with status 2 and names the padded index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_N_ID_INDEX"
        End

        It "[Error] T-NL-RID-50: leaves the index byte-for-byte unchanged"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 0"
    BeforeEach "_rid_given_zero_n_id_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - rejects broken index content"
        It "[Error] T-NL-RID-48: fails with status 2 and names the zero index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_N_ID_INDEX"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and two LF"
    BeforeEach "_rid_given_two_line_endings_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - rejects broken index content"
        It "[Error] T-NL-RID-49: fails with status 2 and names the index with two line endings"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should include "$_RID_N_ID_INDEX"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 3 and a basic task list numbered 007"
    BeforeEach "_rid_given_stale_n_id_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-13] - stops on a stale index"
        It "[Error] T-NL-RID-51: fails with status 2, prints no number, and names the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "$_RID_N_ID_INDEX"
        End

        It "[Error] T-NL-RID-52: sets the index to 8"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End

      Describe "Then: [T-02-19] - releases exclusive access after a failed call"
        It "[Error] T-NL-RID-70: leaves no lock file after a stale index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End
    End

    Describe "When: a number is requested again after one stale-index failure"
      BeforeEach "_rid_given_short_wait" "_rid_fail_on_stale_index"

      Describe "Then: [T-02-13] - stops on a stale index"
        It "[Error] T-NL-RID-53: prints 008 with status 0"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "008"
          The status should be success
        End
      End
    End
  End

  Describe "Given: a regular file at the temp/ path of the module"
    BeforeEach "_rid_given_temp_is_file" "_rid_given_short_wait"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a store failure"
        It "[Error] T-NL-RID-54: fails with status 2 and names the temp/ path without taking the lock"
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
        It "[Error] T-NL-RID-55: fails with status 2, prints no number, and names the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "cannot read index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End

  Describe "Given: an index replacement that fails at mv"
    BeforeEach "_rid_given_failing_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a store failure"
        It "[Error] T-NL-RID-56: fails with status 2, prints no number, and names the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "cannot write index: '${_RID_N_ID_INDEX}'"
        End

        It "[Error] T-NL-RID-57: leaves no temporary file beside the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End
      End
    End

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-18] - fails when a new index cannot be written"
        It "[Error] T-NL-RID-68: fails with status 2 and prints no number"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The output should be blank
          The error should be present
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and an mv that fails"
    BeforeEach "_rid_given_n_id_index" "_rid_given_failing_mv"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-14] - stops on a store failure"
        It "[Error] T-NL-RID-58: keeps the index at 7"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
        End
      End

      Describe "Then: [T-02-19] - releases exclusive access after a failed call"
        It "[Error] T-NL-RID-72: leaves no lock file after a write failure"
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
        It "[Error] T-NL-RID-59: fails with status 1 and an error message"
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
        It "[Error] T-NL-RID-60: creates neither tasks/ nor temp/"
          When call get_reserved_id "$_RID_BARE_MODULE" x-id
          The status should equal 1
          The error should be present
          The path "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}/tasks" should not be exist
          The path "${DECKRD_DOCS_DIR}/${_RID_BARE_MODULE}/temp" should not be exist
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 after a space"
    BeforeEach "_rid_given_leading_space_index" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - rejects further broken index content"
        It "[Error] T-NL-RID-61: fails with status 2 and keeps the index with a leading space"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a space"
    BeforeEach "_rid_given_trailing_space_index" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - rejects further broken index content"
        It "[Error] T-NL-RID-62: fails with status 2 and keeps the index with a trailing space"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: an n-id index holding +7"
    BeforeEach "_rid_given_plus_sign_index" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - rejects further broken index content"
        It "[Error] T-NL-RID-63: fails with status 2 and keeps the index with a plus sign"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: an n-id index holding -7"
    BeforeEach "_rid_given_negative_n_id_index" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - rejects further broken index content"
        It "[Error] T-NL-RID-64: fails with status 2 and keeps the index with a negative number"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a second line with 8"
    BeforeEach "_rid_given_second_number_line_index" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - rejects further broken index content"
        It "[Error] T-NL-RID-65: fails with status 2 and keeps the index with a second number line"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: a task-file index holding 3 and a task file numbered 07"
    BeforeEach "_rid_given_stale_task_file_index"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-17] - stops on a stale task-file index"
        It "[Error] T-NL-RID-66: fails with status 2 and prints no number"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The output should be blank
          The error should be present
        End

        It "[Error] T-NL-RID-67: sets the index to 8"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The error should be present
          The contents of file "${_RID_TASKS_DIR}/tasks.index" should equal "8"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 without a line ending"
    BeforeEach "_rid_given_no_line_ending_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-21] - accepts a permitted line ending"
        It "[Edge] T-NL-RID-74: accepts a value without a line ending"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and one LF"
    BeforeEach "_rid_given_n_id_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-21] - accepts a permitted line ending"
        It "[Edge] T-NL-RID-75: accepts a value followed by one LF"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and one CRLF"
    BeforeEach "_rid_given_one_crlf_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-21] - accepts a permitted line ending"
        It "[Edge] T-NL-RID-76: accepts a value followed by one CRLF"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 100"
    BeforeEach "_rid_given_wide_task_id_index"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-22] - keeps all digits beyond the padding width"
        It "[Edge] T-NL-RID-77: prints 100"
          When call get_reserved_id "$_RID_MODULE" task-id
          The status should be success
          The output should equal "100"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a basic task list numbered 007"
    BeforeEach "_rid_given_boundary_n_id_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-23] - treats a value equal to the highest number as stale"
        It "[Edge] T-NL-RID-78: fails with status 2, prints no number, and reports a stale index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "stale index"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 10 and a basic task list numbered 007"
    BeforeEach "_rid_given_gap_n_id_index"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-24] - keeps a gap unused"
        It "[Edge] T-NL-RID-79: prints 010 from the index above a number gap"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "010"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 3 and a task file whose T-05 is superseded"
    BeforeEach "_rid_given_stale_superseded_task_id_index"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-25] - counts superseded tasks as used numbers"
        It "[Edge] T-NL-RID-80: fails with status 2 and sets the index to 6"
          When call get_reserved_id "$_RID_MODULE" task-id
          The status should equal 2
          The error should include "stale index"
          The contents of file "${_RID_TASKS_DIR}/tasks.t-id.index" should equal "6"
        End
      End
    End
  End

  Describe "Given: no wait override"
    Describe "When: the configured wait limit is read"
      Describe "Then: [T-02-26] - bounds the default wait at 3 minutes"
        It "[Edge] T-NL-RID-81: configures a default limit above 0 and at most 180 seconds"
          When call _rid_check_default_wait_limit
          The output should equal "within"
        End
      End
    End
  End

  Describe "Given: a task file numbered 08 and no task-file index"
    BeforeEach "_rid_given_leading_zero_task_file"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-02-27] - seeds from a number with a leading zero"
        It "[Edge] T-NL-RID-82: reads 08 as decimal and prints 09"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should be success
          The output should equal "09"
        End
      End
    End
  End

  Describe "Given: DECKRD_DOCS_DIR set to an absolute path"
    Describe "When: the library is sourced in a fresh bash process"
      Describe "Then: [T-01-01] - initializes through bootstrap"
        It "[Normal] T-NL-RID-87: keeps the value, locks it, and writes no error"
          When call _rid_source_with_docs_dir
          The status should equal 0
          The output should equal "${DECKRD_DOCS_DIR}:readonly"
          The error should equal ""
        End
      End
    End
  End

  Describe "Given: DECKRD_LOCK_WAIT=abc"
    BeforeEach "_rid_given_invalid_wait"

    Describe "When: the library is sourced in a fresh bash process"
      Describe "Then: [T-01-02] - fails to load when bootstrap fails"
        It "[Error] T-NL-RID-88: fails with status 1, names the variable, and writes no output"
          When call _rid_in_fresh_bash '. "$1"'
          The status should equal 1
          The error should include "DECKRD_LOCK_WAIT"
          The output should equal ""
        End
      End
    End
  End

  Describe "Given: bootstrap_finalize overridden after bootstrap.lib.sh is sourced"
    Describe "When: the library is sourced in a fresh bash process"
      Describe "Then: [T-01-03] - keeps a bootstrap step that the caller overrides"
        It "[Edge] T-NL-RID-89: sets DECKRD_DOCS_DIR and leaves it writable"
          When call _rid_source_with_overridden_finalize
          The status should equal 0
          The output should equal "set:writable"
        End
      End
    End
  End
End

# create_index_files creates the missing indexes of one module without issuing a number
Describe "create_index_files"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: no n-id index and no basic task list"
    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-RID-23: stores 1 in the n-id index"
          When call create_index_files "$_RID_MODULE_DIR"
          The contents of file "$_RID_N_ID_INDEX" should equal "1"
        End
      End
    End
  End

  Describe "Given: a task file holding tasks up to T-05 and no task-id index"
    BeforeEach "_rid_given_tasks_up_to_05"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-RID-24: stores 6 in the task-id index"
          When call create_index_files "$_RID_MODULE_DIR"
          The contents of file "${_RID_TASKS_DIR}/tasks.t-id.index" should equal "6"
        End
      End
    End
  End

  Describe "Given: no index file"
    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-RID-25: prints nothing with status 0"
          When call create_index_files "$_RID_MODULE_DIR"
          The output should be blank
          The status should be success
        End
      End

      Describe "Then: [T-02-28] - creates indexes for a module directory"
        It "[Normal] T-NL-RID-85: creates the three index files under tasks/"
          When call create_index_files "$_RID_MODULE_DIR"
          The path "${_RID_TASKS_DIR}/tasks.index" should be file
          The path "${_RID_TASKS_DIR}/tasks.t-id.index" should be file
          The path "$_RID_N_ID_INDEX" should be file
        End
      End
    End
  End

  Describe "Given: an n-id index holding 5"
    BeforeEach "_rid_given_used_n_id_index"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-RID-26: keeps 5"
          When call create_index_files "$_RID_MODULE_DIR"
          The contents of file "$_RID_N_ID_INDEX" should equal "5"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 008"
    BeforeEach "_rid_given_broken_n_id_index"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-RID-27: leaves 008 with status 0"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should be success
          The contents of file "$_RID_N_ID_INDEX" should equal "008"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 3 and a basic task list numbered 007"
    BeforeEach "_rid_given_stale_n_id_index"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-RID-28: keeps the stale 3"
          When call create_index_files "$_RID_MODULE_DIR"
          The contents of file "$_RID_N_ID_INDEX" should equal "3"
        End
      End
    End
  End

  Describe "Given: a held task-file lock and no index file"
    BeforeEach "_rid_given_held_task_file_lock" "_rid_given_short_wait"

    Describe "When: the index files are created with a shortened wait limit"
      Describe "Then: [T-02-11] - stops when exclusive access is not obtained"
        It "[Error] T-NL-RID-44: fails with status 2 and creates no index file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The error should be present
          The result of function _rid_check_no_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: no index file and an mv that fails"
    BeforeEach "_rid_given_failing_mv"

    Describe "When: the index files are created"
      Describe "Then: [T-02-18] - fails when a new index cannot be written"
        It "[Error] T-NL-RID-69: fails with status 2, names the index, and leaves no lock file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The error should include "cannot write index: '${_RID_TASKS_DIR}/tasks.index'"
          The path "${_RID_MODULE_DIR}/temp/tasks.index.lock" should not be exist
        End
      End
    End
  End
End
