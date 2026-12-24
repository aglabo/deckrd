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

# The caller's DECKRD_LOCK_WAIT must not reach the library: an invalid value makes the load fail
unset DECKRD_LOCK_WAIT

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

# _rid_use_docs_dir - point at a docs directory and create the tasks/ directory of the module
#
# @arg $1 string Docs directory
# @set DECKRD_DOCS_DIR the docs directory
# @set _RID_MODULE_DIR the directory of the module
# @set _RID_TASKS_DIR  the tasks/ directory of the module
# @set _RID_TASK_FILE_INDEX the task-file index file
# @set _RID_TASK_ID_INDEX the task-id index file
# @set _RID_N_ID_INDEX the n-id index file
# @set _RID_N_ID_LOCK  the lock file of the n-id index
# @return 0 on success
_rid_use_docs_dir() {
  DECKRD_DOCS_DIR="$1"
  _RID_MODULE_DIR="${DECKRD_DOCS_DIR}/${_RID_MODULE}"
  _RID_TASKS_DIR="${_RID_MODULE_DIR}/tasks"
  _RID_TASK_FILE_INDEX="${_RID_TASKS_DIR}/tasks.index"
  _RID_TASK_ID_INDEX="${_RID_TASKS_DIR}/tasks.t-id.index"
  _RID_N_ID_INDEX="${_RID_TASKS_DIR}/tasks.n-tasklist.index"
  _RID_N_ID_LOCK="${_RID_MODULE_DIR}/temp/tasks.n-tasklist.index.lock"
  mkdir -p "$_RID_TASKS_DIR"
}

# _rid_setup - create an isolated docs directory holding the tasks/ directory of the module
#
# @set DECKRD_DOCS_DIR the temporary docs directory
# @set _RID_* paths of the module (see _rid_use_docs_dir)
# @set DECKRD_LOCAL_* local data directories under the temporary docs directory
# @return 0 on success
_rid_setup() {
  unset DECKRD_LOCK_WAIT
  _rid_use_docs_dir "$(make_spec_tmpdir)"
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
  find "${_RID_MODULE_DIR}/temp" -name '*.lock'
}

# _rid_write_n_id_index - write the n-id index of the module byte for byte
#
# @arg $1 string printf format of the content
# @return 0 on success
_rid_write_n_id_index() { printf -- "$1" >"$_RID_N_ID_INDEX"; }

# _rid_keep_n_id_index_copy - keep a copy of the n-id index as it is before the call
#
# @set _RID_INDEX_COPY the copy of the index
# @return 0 on success
_rid_keep_n_id_index_copy() {
  _RID_INDEX_COPY="${DECKRD_DOCS_DIR}/index-before"
  cp "$_RID_N_ID_INDEX" "$_RID_INDEX_COPY"
}

# _rid_compare_index - compare the bytes of the n-id index with the copy
#
# The result of a failing function is not captured, so the difference is printed with status 0.
#
# @stdout same, or different
# @return 0 on success
_rid_compare_index() {
  cmp -s "$_RID_INDEX_COPY" "$_RID_N_ID_INDEX" && echo same || echo different
}

# _rid_given_n_id_index_with_list - write an n-id index and a basic task list
#
# @arg $1 int Value of the index
# @arg $2 string Number in the name of the task list (default 007)
# @return 0 on success
_rid_given_n_id_index_with_list() {
  _rid_write_n_id_index "$1\n"
  _rid_write_tasks_file "N-${2:-007}-a.tasklist.md" '# list'
}

# _rid_write_task_file_index - write the task-file index
#
# @arg $1 int Value of the index
# @return 0 on success
_rid_write_task_file_index() { echo "$1" >"$_RID_TASK_FILE_INDEX"; }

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

# _rid_first_call - request one n-id number and discard the result, a failure included
_rid_first_call() { get_reserved_id "$_RID_MODULE" n-id >/dev/null 2>&1 || :; }

# _rid_call_twice - request two n-id numbers in a row
#
# @stdout the two numbers, one per line
# @return 0 on success, the status of the failing call otherwise
_rid_call_twice() {
  get_reserved_id "$_RID_MODULE" n-id && get_reserved_id "$_RID_MODULE" n-id
}

# _rid_call_twice_reporting - request two n-id numbers and report each result
#
# @stdout per call, "status <status>:" followed by the printed number and by every
#   lock file and temporary index file that is left
# @stderr the messages of both calls
# @return 0 on success
_rid_call_twice_reporting() {
  local call status printed
  for call in 1 2; do
    status=0
    printed="$(get_reserved_id "$_RID_MODULE" n-id)" || status=$?
    echo "status ${status}:${printed}$(_rid_find_locks)$(find "$_RID_TASKS_DIR" -name 'tasks.n-tasklist.index.*')"
  done
}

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

# _rid_write_task_id_index - write the task-id index
#
# @arg $1 int Value of the index
# @return 0 on success
_rid_write_task_id_index() { echo "$1" >"$_RID_TASK_ID_INDEX"; }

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
_rid_check_default_wait_limit() { _rid_check_bound "$(_lock_get_wait_limit)" 180; }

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

# _rid_check_no_temporary_indexes - check that no temporary file is left beside any index
_rid_check_no_temporary_indexes() { _rid_check_none _rid_find_temporary_indexes; }

# _rid_given_temp_is_file - put a regular file at the temp/ path of the module
_rid_given_temp_is_file() { : >"${_RID_MODULE_DIR}/temp"; }

# _rid_given_index_is_directory - put a directory at an index path
#
# @arg $1 string Index file name (default tasks.n-tasklist.index)
_rid_given_index_is_directory() { mkdir "${_RID_TASKS_DIR}/${1:-tasks.n-tasklist.index}"; }

# _rid_given_unreadable_index - replace _index_get_highest with a stub that cannot read the index
#
# The index stays a regular file, so only the status of the read tells the failure.
#
# @return 0 on success
_rid_given_unreadable_index() {
  _index_get_highest() {
    echo "Error: cannot read index: '$1'" >&2
    return 2
  }
}

# _rid_given_failing_mv - make every mv fail, so that an index cannot be replaced
_rid_given_failing_mv() { mv() { return 1; }; }

# _rid_find_temporary_indexes - list the temporary files left beside any index
#
# @stdout path of each temporary file
# @return 0 on success
_rid_find_temporary_indexes() {
  find "$_RID_TASKS_DIR" -name '*.index.*'
}

# _rid_get_highest_with_nounset - read the n-id index with set -u active
#
# The body is a subshell, so the option does not reach other cases.
#
# @stdout the output of _index_get_highest
# @return the status of _index_get_highest, or non-zero on an unset variable
_rid_get_highest_with_nounset() (
  set -u
  _index_get_highest "$_RID_N_ID_INDEX"
)

# _rdi_read_index_with - write the n-id index with the given content, then read it
#
# Folds the fixture write and the _index_get_highest call of the T-NL-RDI group.
#
# @arg $1 string printf format of the raw index content (e.g. '7\r\n'); it holds no % character
# @stdout the output of _index_get_highest
# @return the status of _index_get_highest
_rdi_read_index_with() {
  _rid_write_n_id_index "$1"
  _index_get_highest "$_RID_N_ID_INDEX"
}

# _rid_given_failing_scans - replace both number scans with stubs that record the call and fail
#
# @set _RID_SCANS the record: one line per scan call, absent when none was made
# @return 0 on success
_rid_given_failing_scans() {
  _RID_SCANS="${DECKRD_DOCS_DIR}/scans"
  _filename_get_highest() {
    echo filename >>"$_RID_SCANS"
    return 1
  }
  _taskid_get_highest() {
    echo taskid >>"$_RID_SCANS"
    return 1
  }
}

# _rid_given_recorded_reads - record every read of the tasks/ files, keeping its behavior
#
# The reads are those of the functions that look for the highest number or for one number.
#
# @set _RID_READS the record: one line per read, "<function> <arguments after the directory>"
# @return 0 on success
_rid_given_recorded_reads() {
  local name
  _RID_READS="${DECKRD_DOCS_DIR}/reads"
  for name in _filename_get_highest _taskid_get_highest _filename_find_number _taskid_find_number; do
    eval "_rid_real$(declare -f "$name")"
    eval "${name}() { echo \"${name} \${*:2}\" >>\"\$_RID_READS\"; _rid_real${name} \"\$@\"; }"
  done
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

# _rid_given_nested_docs - move the docs directory two levels down inside the temporary directory
#
# A rejected path such as ../.. then still resolves inside the sandbox.
#
# @set _RID_SANDBOX the temporary directory that holds everything
# @set DECKRD_DOCS_DIR and the _RID_* paths of the module, under the sandbox
# @return 0 on success
_rid_given_nested_docs() {
  _RID_SANDBOX="$DECKRD_DOCS_DIR"
  _rid_use_docs_dir "${_RID_SANDBOX}/outer/docs"
}

# _rid_list_sandbox - list every path under the sandbox
#
# @stdout one path per line, sorted
# @return 0 on success
_rid_list_sandbox() { find "$_RID_SANDBOX" | LC_ALL=C sort; }

# _rid_given_listed_sandbox - create a directory, then keep the listing of the sandbox
#
# @arg $1 string Directory under DECKRD_DOCS_DIR that a rejected path resolves to
# @set _RID_LISTING the listing before the call
# @return 0 on success
_rid_given_listed_sandbox() {
  mkdir -p "${DECKRD_DOCS_DIR}/$1"
  _RID_LISTING="$(_rid_list_sandbox)"
}

# _rid_compare_listing - compare the sandbox with the listing kept before the call
#
# @stdout same, or the current listing
# @return 0 on success
_rid_compare_listing() {
  local now
  now="$(_rid_list_sandbox)"
  [[ $now == "$_RID_LISTING" ]] && echo same || echo "$now"
}

# _rid_cleanup_sandbox - remove the whole sandbox of a nested docs directory
#
# @return 0 on success
_rid_cleanup_sandbox() { rm -rf "$_RID_SANDBOX"; }

# --- test body ---

# _rid_validate_in_utf8_locale - validate a module name in a caller that runs under a UTF-8 locale
#
# @arg $1 string Module name
# @return the status of validate_module_name
_rid_validate_in_utf8_locale() {
  local LC_ALL=en_US.UTF-8
  validate_module_name "$1"
}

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

  Describe "Given: an n-id index holding 7 and scans that record each call and fail"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_failing_scans"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - issues the index number without looking for the highest number"
        It "[Normal] T-NL-RID-01-01: prints 007, stores 8, and calls no highest-number scan"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
          The path "$_RID_SCANS" should not be exist
        End
      End
    End
  End

  Describe "Given: a task-id index holding 4 and scans that record each call and fail"
    BeforeEach "_rid_write_task_id_index 4" "_rid_given_failing_scans"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-01-01] - issues the index number without looking for the highest number"
        It "[Normal] T-NL-RID-04-01: prints 04, stores 5, and calls no highest-number scan"
          When call get_reserved_id "$_RID_MODULE" task-id
          The status should be success
          The output should equal "04"
          The contents of file "$_RID_TASK_ID_INDEX" should equal "5"
          The path "$_RID_SCANS" should not be exist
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

  Describe "Given: a task-id index holding 4"
    BeforeEach "_rid_write_task_id_index 4"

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

  Describe "Given: a basic task list numbered 009 and no n-id index"
    BeforeEach "_rid_given_task_list"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-02] - seeds the index from basic task list file names"
        It "[Normal] T-NL-RID-13: prints 010"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "010"
          The error should include "set to 10"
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
        It "[Normal] T-NL-RID-14: prints 001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The output should equal "001"
          The error should include "set to 1"
        End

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

  Describe "Given: a task file holding tasks up to T-05 and an Origin: line naming T-40"
    BeforeEach "_rid_given_origin_line"

    Describe "When: a number is requested for task-id"
      Describe "Then: [T-02-02] - ignores a T-xx in an Origin: line"
        It "[Normal] T-NL-RID-16: prints 06"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "06"
          The error should include "set to 6"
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
          The error should include "set to 13"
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

  Describe "Given: an n-id index holding 7 and a held lock that is released within the wait limit"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_lock_released_later"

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
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_held_lock" "_rid_given_short_wait"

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
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_held_lock" "_rid_given_summing_sleep"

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
          The error should include "set to 6"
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
          The error should include "set to 101"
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
          The error should include "set to 13"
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
          The error should include "set to 1001"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and an mv wrapper that records the lock files"
    BeforeEach "_rid_write_n_id_index '7\n'" "_rid_given_recording_mv"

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
          # one record for the correction, one for the issue
          The contents of file "$_RID_MV_LOCKS" should equal "${_RID_N_ID_LOCK}
${_RID_N_ID_LOCK}"
          The error should include "set to 1"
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
    BeforeEach "_rid_write_n_id_index ''"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - corrects broken index content and continues"
        It "[Error] T-NL-RID-45: corrects the empty index and issues 001"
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

  Describe "Given: an n-id index holding abc"
    BeforeEach "_rid_write_n_id_index 'abc\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - corrects broken index content and continues"
        It "[Error] T-NL-RID-46: corrects the non-numeric index and issues 001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "001"
          The contents of file "$_RID_N_ID_INDEX" should equal "2"
          The error should include "'${_RID_N_ID_INDEX}' set to 1"
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End

      Describe "Then: [T-02-19] - releases exclusive access after a failed call"
        It "[Error] T-NL-RID-71: leaves no lock file after correcting broken content"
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
        It "[Error] T-NL-RID-46-01: issues 008, the highest existing number plus 1, and stores 9"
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

  Describe "Given: an n-id index holding 008"
    BeforeEach "_rid_write_n_id_index '008\n'" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - corrects broken index content and continues"
        It "[Error] T-NL-RID-47: corrects the padded index and issues 001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "001"
          The contents of file "$_RID_N_ID_INDEX" should equal "2"
          The error should include "'${_RID_N_ID_INDEX}' set to 1"
          The path "$_RID_N_ID_LOCK" should not be exist
        End

        It "[Error] T-NL-RID-50: replaces the padded index with 2"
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

  Describe "Given: an n-id index holding 0"
    BeforeEach "_rid_write_n_id_index '0\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - corrects broken index content and continues"
        It "[Error] T-NL-RID-48: corrects the zero index and issues 001"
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

  Describe "Given: an n-id index holding 7 and two LF"
    BeforeEach "_rid_write_n_id_index '7\n\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-12] - corrects broken index content and continues"
        It "[Error] T-NL-RID-49: corrects the index with two line endings and issues 001"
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

  Describe "Given: an n-id index holding 3 and a basic task list numbered 007"
    BeforeEach "_rid_given_n_id_index_with_list 3"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - issues a free number without a stale-index failure"
        It "[Normal] T-NL-RID-51-01: prints 003, stores 4, and reports nothing"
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
        It "[Error] T-NL-RID-51: fails with status 2, prints no number, and names 007 and the file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should equal ""
          The error should include "number 007"
          The error should include "N-007-a.tasklist.md"
        End

        It "[Error] T-NL-RID-52: leaves the index unchanged byte for byte"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End

        It "[Error] T-NL-RID-70: leaves no lock file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The error should be present
          The path "$_RID_N_ID_LOCK" should not be exist
        End
      End
    End

    Describe "When: a number is requested for n-id again after the failed call"
      BeforeEach "_rid_given_short_wait" "_rid_first_call"

      Describe "Then: [T-01-04] - never corrects the duplicate"
        It "[Error] T-NL-RID-53: fails with status 2 again, prints no number, and keeps the index"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should equal ""
          The error should be present
          The result of function _rid_compare_index should equal "same"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a basic task list numbered 006"
    BeforeEach "_rid_given_n_id_index_with_list 7 006"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-01] - takes a neighbor number as no duplicate"
        It "[Edge] T-NL-RID-79-01: prints 007 and stores 8"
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
        It "[Edge] T-NL-RID-79-02: prints 007 and stores 8"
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
        It "[Normal] T-NL-RID-01-03: reads the n-id file list exactly once"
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
        It "[Normal] T-NL-RID-04-02: reads the task files for task-id exactly once"
          When call get_reserved_id "$_RID_MODULE" task-id
          The output should equal "04"
          The contents of file "$_RID_READS" should equal "_taskid_find_number 4"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and a basic task list numbered 007, for a repeated call"
    BeforeEach "_rid_given_n_id_index_with_list 7" "_rid_keep_n_id_index_copy" "_rid_given_short_wait"

    Describe "When: a number is requested for n-id twice in a row"
      Describe "Then: [T-01-01] - fails the same way every time"
        It "[Error] T-NL-RID-53-01: gives status 2 and the same message twice, leaving no lock or temporary file"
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
        It "[Normal] T-NL-RID-51-02: fails after reading the n-id file list exactly once and keeps 7"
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
        It "[Edge] T-NL-RID-77-01: fails with status 2, names 1000 and the file, and keeps 1000"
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
        It "[Edge] T-NL-RID-77-02: prints 1000 and stores 1001"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "1000"
          The contents of file "$_RID_N_ID_INDEX" should equal "1001"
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
        It "[Error] T-NL-RID-55-01: fails with status 2, keeps 7, and leaves no lock or temporary file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should be blank
          The error should include "cannot read index: '${_RID_N_ID_INDEX}'"
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
          The result of function _rid_check_no_locks should equal "none"
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End

        It "[Error] T-NL-RID-55-02: reports no correction"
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
      Describe "Then: [T-02-18] - fails when the next number cannot be written"
        It "[Error] T-NL-RID-68: fails with status 2 and prints no number"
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
    BeforeEach "_rid_write_n_id_index ' 7\n'" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - corrects further broken index content and continues"
        It "[Error] T-NL-RID-61: corrects the index with a leading space and issues 001"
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

  Describe "Given: an n-id index holding 7 and a space"
    BeforeEach "_rid_write_n_id_index '7 \n'" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - corrects further broken index content and continues"
        It "[Error] T-NL-RID-62: corrects the index with a trailing space and issues 001"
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

  Describe "Given: an n-id index holding +7"
    BeforeEach "_rid_write_n_id_index '+7\n'" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - corrects further broken index content and continues"
        It "[Error] T-NL-RID-63: corrects the index with a plus sign and issues 001"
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

  Describe "Given: an n-id index holding -7"
    BeforeEach "_rid_write_n_id_index '-7\n'" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - corrects further broken index content and continues"
        It "[Error] T-NL-RID-64: corrects the index with a negative number and issues 001"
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

  Describe "Given: an n-id index holding 7 and a second line with 8"
    BeforeEach "_rid_write_n_id_index '7\n8'" "_rid_keep_n_id_index_copy"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-16] - corrects further broken index content and continues"
        It "[Error] T-NL-RID-65: corrects the index with a second number line and issues 001"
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

  Describe "Given: a task-file index holding 7 and a task file numbered 07"
    BeforeEach "_rid_write_task_file_index 7" "_rid_write_tasks_file task-07-a.tasks.md '# tasks'"

    Describe "When: a number is requested for task-file"
      Describe "Then: [T-01-02] - fails on the ID duplicate and changes nothing"
        It "[Error] T-NL-RID-66: fails with status 2, prints no number, and names 07 and the file"
          When call get_reserved_id "$_RID_MODULE" task-file
          The status should equal 2
          The output should equal ""
          The error should include "number 07"
          The error should include "task-07-a.tasks.md"
        End

        It "[Error] T-NL-RID-67: leaves the index at 7"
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
        It "[Edge] T-NL-RID-66-01: fails with status 2, names 08 and the file, and keeps 8"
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

  Describe "Given: an n-id index holding 7 without a line ending"
    BeforeEach "_rid_write_n_id_index '7'"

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
    BeforeEach "_rid_write_n_id_index '7\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-21] - accepts a permitted line ending"
        It "[Edge] T-NL-RID-75: accepts a value followed by one LF"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
          The error should equal ""
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 7 and one CRLF"
    BeforeEach "_rid_write_n_id_index '7\r\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-21] - accepts a permitted line ending"
        It "[Edge] T-NL-RID-76: accepts a value followed by one CRLF"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "007"
          The error should equal ""
          The contents of file "$_RID_N_ID_INDEX" should equal "8"
        End
      End
    End
  End

  Describe "Given: a task-id index holding 100"
    BeforeEach "_rid_write_task_id_index 100"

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
    BeforeEach "_rid_given_n_id_index_with_list 7"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-02] - fails on a value equal to the highest number"
        It "[Edge] T-NL-RID-78: fails with status 2, prints no number, and keeps 7 followed by LF"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should equal ""
          The error should include "number 007"
          The contents of file "$_RID_N_ID_INDEX" should equal "7"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 10 and a basic task list numbered 007"
    BeforeEach "_rid_given_n_id_index_with_list 10"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-24] - keeps a gap unused"
        It "[Edge] T-NL-RID-79: prints 010 from the index above a number gap"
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
        It "[Normal] T-NL-RID-05-01: prints 010 then 011 and stores 12"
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
        It "[Edge] T-NL-RID-80: fails with status 2, names 05 and the file, and keeps 5"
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
        It "[Error] T-NL-RID-80-01: fails with status 2, names 12 and the file, and keeps 12"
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
          The error should include "set to 9"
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

  Describe "Given: an n-id index of ns/mod holding 7 in a nested docs directory"
    BeforeEach "_rid_given_nested_docs" "_rid_write_n_id_index '7\n'"
    AfterEach "_rid_cleanup_sandbox"

    Describe "When: a number is requested for n-id with a backslash separator"
      Describe "Then: [T-01-01] - uses the normalized names"
        It "[Normal] T-NL-RID-97: prints 007 and stores 8 for ns/mod"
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

        It "[Error] T-NL-RID-98-$1: rejects $2"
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

        It "[Edge] T-NL-RID-99-$1: rejects $2"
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
          The contents of file "$_RID_TASK_ID_INDEX" should equal "6"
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
          The path "$_RID_TASK_FILE_INDEX" should be file
          The path "$_RID_TASK_ID_INDEX" should be file
          The path "$_RID_N_ID_INDEX" should be file
        End
      End
    End
  End

  Describe "Given: an n-id index holding 5"
    BeforeEach "_rid_write_n_id_index '5\n'"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - creates an index without issuing a number"
        It "[Normal] T-NL-RID-26: keeps 5"
          When call create_index_files "$_RID_MODULE_DIR"
          The contents of file "$_RID_N_ID_INDEX" should equal "5"
        End
      End

      Describe "Then: [T-02-05] - creates only the missing indexes"
        It "[Normal] T-NL-RID-90: keeps 5 and leaves no temporary or lock file"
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
        It "[Normal] T-NL-RID-27: leaves 008 with status 0"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should be success
          The contents of file "$_RID_N_ID_INDEX" should equal "008"
        End
      End
    End
  End

  Describe "Given: an n-id index holding 3 and a basic task list numbered 007"
    BeforeEach "_rid_given_n_id_index_with_list 3"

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
          The error should include "cannot write index: '${_RID_TASK_FILE_INDEX}'"
          The path "${_RID_MODULE_DIR}/temp/tasks.index.lock" should not be exist
        End
      End
    End
  End

  Describe "Given: a directory at the n-id index path"
    BeforeEach "_rid_given_index_is_directory"

    Describe "When: the index files are created"
      Describe "Then: [T-02-05] - rejects an index path that is a directory"
        It "[Error] T-NL-RID-91: fails with status 2, names the index, and leaves no temporary or lock file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The error should include "cannot write index: '${_RID_N_ID_INDEX}'"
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
        It "[Error] T-NL-RID-92: fails with status 2, names the index, and leaves no temporary or lock file"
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
        It "[Error] T-NL-RID-93: fails with status 2, names the index, and leaves no temporary or lock file"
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
End

Describe "_index_get_highest"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: an n-id index holding 7"
    BeforeEach "_rid_write_n_id_index '7\n'"

    Describe "When: the index is read with set -u active"
      Describe "Then: [T-02-01] - reads a valid index"
        It "[Normal] T-NL-RID-94: prints 7 with status 0"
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
        It "[Error] T-NL-RID-95: fails with status 1 and names the missing index"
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
        It "[Error] T-NL-RID-96: fails with status 3 and names the empty index"
          When call _rid_get_highest_with_nounset
          The status should equal 3
          The output should equal ""
          The error should include "broken index: '${_RID_N_ID_INDEX}'"
        End
      End
    End
  End
End

Describe "T-NL-RDI: _index_get_highest"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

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

  Describe "Given: an n-id index holding 7"
    Describe "When: the index is read"
      Describe "Then: [T-01-01-01] - prints the stored number"
        It "[Normal] T-NL-RDI-02: prints 7 with status 0"
          When call _rdi_read_index_with '7\n'
          The output should equal "7"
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

  Describe "Given: an n-id index holding abc"
    BeforeEach "_rid_write_n_id_index 'abc\n'"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-01-04] - does not pass the status of the index read on"
        It "[Error] T-NL-RDI-08: succeeds with status 0, not the status 3 of the index read"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should be success
          The output should equal "001"
          The error should include "'${_RID_N_ID_INDEX}' set to 1"
        End
      End
    End
  End
End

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

Describe "T-NL-PFN: private function naming"
  # _PFN_PATTERN - naming rule of the interface-level private functions: _<prefix>_<process words>
  _PFN_PATTERN='^_(filename|taskid|index|lock|module|number)_[a-z]+(_[a-z]+)*$'

  # _PFN_UTILS - the util functions at the bottom layer: they have no naming rule
  _PFN_UTILS="_get_max_number"

  # _PFN_OLD_WORDS - the old private names without the leading underscore
  #
  # The names are kept as words, never as whole tokens, so the grep case does not match this file.
  _PFN_OLD_WORDS="print_highest find_highest_file_number find_highest_task_id lock_wait_limit acquire_lock select_kind lock_index find_next_number read_index write_index load_number issue_number is_existing_module resolve_module create_index index_read"

  # _PFN_LIBS - the library, this spec, and the bdd-coder copy
  _PFN_LIBS="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh"
  _PFN_FILES="${_PFN_LIBS} ${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.unit.spec.sh ${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/reserved-id.lib.sh"

  # _pfn_old_names - print the old private names, one per line
  _pfn_old_names() {
    local word
    for word in $_PFN_OLD_WORDS; do printf '_%s\n' "$word"; done
  }

  # _pfn_defined_old - print the old private names that the sourced library defines
  _pfn_defined_old() {
    local name
    while IFS= read -r name; do
      declare -F "$name" >/dev/null && printf '%s\n' "$name"
    done < <(_pfn_old_names)
    return 0
  }

  # _pfn_library_private - print the private functions that the library adds
  #
  # A fresh bash process lists the functions once with bootstrap.lib.sh alone and once with the library;
  # the difference holds only what the library defines, so functions of bootstrap, spec helpers, and the
  # shell environment never appear. The public API is dropped from the difference.
  _pfn_library_private() {
    env -u DECKRD_DOCS bash -c '
      lib=$1; boot=$2
      base=$(. "$boot" && bootstrap >/dev/null 2>&1; declare -F | sed "s/^declare -f //" | sort)
      with=$(. "$lib" >/dev/null 2>&1; declare -F | sed "s/^declare -f //" | sort)
      comm -13 <(printf "%s\n" "$base") <(printf "%s\n" "$with") |
        grep -E "^_" |
        grep -vxE "get_reserved_id|create_index_files|normalize_module_path|validate_module_name"
    ' _ "$_RID_LIB" "$_RID_BOOTSTRAP_LIB"
  }

  # _pfn_nonconforming - print the library private functions that break the naming rule
  _pfn_nonconforming() {
    local name count=0
    while IFS= read -r name; do
      count=$((count + 1))
      _pfn_is_util "$name" || [[ $name =~ $_PFN_PATTERN ]] || printf '%s\n' "$name"
    done < <(_pfn_library_private)
    # an empty list would pass vacuously
    ((count > 0)) || echo "no private function found"
    return 0
  }

  # _pfn_references - print the lines of the three files that name an old private name
  _pfn_references() {
    local name
    _pfn_old_names | while IFS= read -r name; do
      # shellcheck disable=SC2086
      grep -nw -e "$name" $_PFN_FILES
    done
    return 0
  }

  # _pfn_is_util - succeed when the name is a util function, which the naming rule does not cover
  _pfn_is_util() { [[ " $_PFN_UTILS " == *" $1 "* ]]; }

  # _pfn_matches - succeed when the name matches the naming rule
  _pfn_matches() { [[ $1 =~ $_PFN_PATTERN ]]; }

  Describe "Given: the library is sourced"
    Describe "When: the old private names are looked up"
      Describe "Then: [T-01-01] - none of them is defined"
        It "[Normal] T-NL-PFN-01: defines none of the 15 old names"
          When call _pfn_defined_old
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "When: the retired scan-and-compare function is looked up"
      Describe "Then: [T-01-04] - it is not defined"
        It "[Normal] T-NL-PFN-10: does not define _index_load_number"
          When call declare -F _index_load_number
          The status should be failure
          The output should equal ""
        End
      End
    End

    Describe "When: the private functions of the library are listed"
      Describe "Then: [T-01-02] - each follows the naming rule"
        It "[Normal] T-NL-PFN-02: lists no private function that breaks the rule"
          When call _pfn_nonconforming
          The status should equal 0
          The output should equal ""
        End
      End
    End
  End

  Describe "Given: the library, this spec, and the bdd-coder copy"
    Describe "When: they are searched for the old private names"
      Describe "Then: [T-01-03] - no old name is referenced"
        It "[Error] T-NL-PFN-03: finds no line that names an old private name"
          When call _pfn_references
          The status should equal 0
          The output should equal ""
        End
      End
    End
  End

  Describe "Given: a name that does not follow the naming rule"
    Describe "When: the name is matched against the rule"
      Describe "Then: [T-01-04] - it is rejected"
        It "[Edge] T-NL-PFN-04: rejects the legacy name without a prefix"
          When call _pfn_matches "_${_PFN_OLD_WORDS%% *}"
          The status should be failure
        End

        It "[Edge] T-NL-PFN-05: rejects a name with an unknown prefix"
          When call _pfn_matches "_util_get_value"
          The status should be failure
        End
      End
    End
  End

  Describe "Given: the names of the file-name and number functions"
    Describe "When: the name is matched against the rule"
      Describe "Then: [T-01-05] - it is accepted"
        It "[Normal] T-NL-PFN-06: accepts _filename_get_highest"
          When call _pfn_matches _filename_get_highest
          The status should be success
        End

        It "[Normal] T-NL-PFN-07: exempts the util _get_max_number from the rule"
          When call _pfn_is_util _get_max_number
          The status should be success
        End
      End
    End
  End

  Describe "Given: the name with the dropped fileid prefix"
    Describe "When: the name is matched against the rule"
      Describe "Then: [T-01-06] - it is rejected"
        It "[Error] T-NL-PFN-08: rejects the fileid prefix"
          # built from two words so that no file holds the old name whole
          When call _pfn_matches "_fileid""_get_highest"
          The status should be failure
        End
      End
    End
  End

  Describe "Given: the deckrd library and its bdd-coder copy"
    Describe "When: the two files are compared"
      Describe "Then: [T-01-07] - they are identical"
        It "[Normal] T-NL-PFN-09: shows no difference between the copies"
          When call diff "$_PFN_LIBS" "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/reserved-id.lib.sh"
          The status should equal 0
          The output should equal ""
        End
      End
    End
  End
End

Describe "T-NL-FIH: _filename_get_highest"
  # _fih_run_with - call _filename_get_highest on a fresh directory filled by a fixture function
  #
  # @arg $1 string Name of the fixture function; it receives the directory and the rest of the arguments
  # @arg $2 string Name prefix
  # @arg $@ string Arguments for the fixture function
  # @stdout The highest number, or 0
  # @return status of _filename_get_highest
  _fih_run_with() {
    local fixture="$1" prefix="$2" dir status
    shift 2
    dir="$(make_spec_tmpdir)"
    "$fixture" "$dir" "$@"
    _filename_get_highest "$dir" "$prefix"
    status=$?
    rm -rf "$dir"
    return "$status"
  }

  # _fih_fixture_files - create empty files; _fih_fixture_text - one file with text; _fih_fixture_dir - one sub-directory
  #
  # @arg $1 string Directory
  # @arg $@ string File names / (file name, text) / sub-directory name
  _fih_fixture_files() {
    local dir="$1" name
    shift
    for name in "$@"; do : >"${dir}/${name}"; done
  }
  _fih_fixture_text() { printf '%s\n' "$3" >"${1}/$2"; }
  _fih_fixture_dir() { mkdir "${1}/$2"; }

  # _fih_run - empty files named by the arguments: <prefix> <file name>...
  _fih_run() { _fih_run_with _fih_fixture_files "$@"; }

  # _fih_run_text - one file with text, prefix task-: <file name> <text>
  _fih_run_text() { _fih_run_with _fih_fixture_text task- "$@"; }

  # _fih_run_dir - only a sub-directory: <prefix> <directory name>
  _fih_run_dir() { _fih_run_with _fih_fixture_dir "$@"; }

  Describe "Given: task files whose names carry numbers"
    Describe "When: the highest number is requested"
      Describe "Then: [T-02-01] - only the highest number is printed"
        It "[Normal] T-NL-FIH-01: prints 5 for task-02 and task-05"
          When call _fih_run task- task-02-a.tasks.md task-05-b.tasks.md
          The status should equal 0
          The output should equal "5"
        End

        It "[Normal] T-NL-FIH-02: does not read the file contents"
          When call _fih_run_text task-03-a.tasks.md "task-99-x"
          The status should equal 0
          The output should equal "3"
        End

        It "[Normal] T-NL-FIH-09: prints 1 for N-001 with a tasklist name"
          When call _fih_run N- N-001-y.tasklist.md
          The status should equal 0
          The output should equal "1"
        End

        It "[Normal] T-NL-FIH-10: ignores the ending after the digits"
          When call _fih_run task- task-07-x.md
          The status should equal 0
          The output should equal "7"
        End
      End
    End
  End

  Describe "Given: no file name carries a number"
    Describe "When: the highest number is requested"
      Describe "Then: [T-02-02] - 0 is printed"
        It "[Error] T-NL-FIH-03: prints 0 for an empty directory"
          When call _fih_run task-
          The status should equal 0
          The output should equal "0"
        End

        It "[Error] T-NL-FIH-04: prints 0 for a non-numeric name"
          When call _fih_run task- task-abc.tasks.md
          The status should equal 0
          The output should equal "0"
        End

        It "[Error] T-NL-FIH-11: prints 0 for a name with another prefix"
          When call _fih_run task- other-09-a.tasks.md
          The status should equal 0
          The output should equal "0"
        End

        It "[Error] T-NL-FIH-14: ignores a directory named task-09"
          When call _fih_run_dir task- task-09
          The status should equal 0
          The output should equal "0"
        End

        It "[Error] T-NL-FIH-15: ignores tasklist-01-x.tasklist.md for the prefix task-"
          When call _fih_run task- tasklist-01-x.tasklist.md
          The status should equal 0
          The output should equal "0"
        End
      End
    End
  End

  Describe "Given: names that are unordered or have leading zeros"
    Describe "When: the highest number is requested"
      Describe "Then: [T-02-03] - the numbers are compared as decimal"
        It "[Edge] T-NL-FIH-05: prints 100 when 100 is listed before 99"
          When call _fih_run task- task-100-a.tasks.md task-99-b.tasks.md
          The output should equal "100"
        End

        It "[Edge] T-NL-FIH-06: prints 1000 when 1000 is listed before 999"
          When call _fih_run N- N-1000-a.tasklist.md N-999-b.tasklist.md
          The output should equal "1000"
        End

        It "[Edge] T-NL-FIH-07: prints 8 for the leading zero 08"
          When call _fih_run task- task-08-a.tasks.md
          The output should equal "8"
        End

        It "[Edge] T-NL-FIH-08: reads 010 as ten, not as octal eight"
          When call _fih_run task- task-010-a.tasks.md task-9-b.tasks.md
          The output should equal "10"
        End

        It "[Edge] T-NL-FIH-13: reads the digits that are followed by a dot"
          When call _fih_run task- task-12.tasks.md
          The status should equal 0
          The output should equal "12"
        End
      End
    End
  End

  # _fih_cannot_create - succeed when the file name cannot be created (? and * on Windows)
  #
  # @arg $1 string File name to probe
  # @return 0 when the file cannot be created
  _fih_cannot_create() {
    local dir status=0
    dir="$(make_spec_tmpdir)"
    : >"${dir}/$1" 2>/dev/null || status=1
    rm -rf "$dir"
    [[ $status -eq 1 ]]
  }

  Describe "Given: a prefix with regex or glob characters"
    Describe "When: the highest number is requested"
      Describe "Then: [T-02-04] - the prefix is matched as literal text"
        It "[Edge] T-NL-FIH-16: does not read . in the prefix as a regex any-character"
          When call _fih_run a.b- aXb-09-x.tasks.md
          The status should equal 0
          The output should equal "0"
        End

        It "[Edge] T-NL-FIH-12: does not read ? in the prefix as a glob"
          When call _fih_run 'a?b-' axb-09-x.tasks.md
          The status should equal 0
          The output should equal "0"
        End

        It "[Edge] T-NL-FIH-17: counts a file whose name has a literal ? in the prefix"
          Skip if "the file name with ? cannot be created here" _fih_cannot_create 'a?b-03-x.tasks.md'
          When call _fih_run 'a?b-' 'a?b-03-x.tasks.md'
          The status should equal 0
          The output should equal "3"
        End

        It "[Edge] T-NL-FIH-18: does not read * in the prefix as a glob"
          When call _fih_run 'a*-' ab-123-x.tasks.md
          The status should equal 0
          The output should equal "0"
        End

        It "[Edge] T-NL-FIH-19: counts a file whose name has a literal * in the prefix"
          Skip if "the file name with * cannot be created here" _fih_cannot_create 'a*-04-x.tasks.md'
          When call _fih_run 'a*-' 'a*-04-x.tasks.md'
          The status should equal 0
          The output should equal "4"
        End

        It "[Edge] T-NL-FIH-20: does not read [a] in the prefix as a glob class"
          When call _fih_run '[a]-' a-1234-x.tasks.md
          The status should equal 0
          The output should equal "0"
        End

        It "[Edge] T-NL-FIH-21: counts a file whose name has a literal [a] in the prefix"
          When call _fih_run '[a]-' '[a]-05-x.tasks.md'
          The status should equal 0
          The output should equal "5"
        End
      End
    End
  End
End

Describe "T-NL-TIH: _taskid_get_highest"
  # _tih_run - call _taskid_get_highest on a fresh tasks/ directory
  #
  # Each argument is <file name>=<content>; a literal \n in the content is a line break.
  #
  # @arg $@ string File specifications
  # @stdout The highest T-xx number, or 0
  # @return status of _taskid_get_highest
  _tih_run() {
    local dir status spec
    dir="$(make_spec_tmpdir)"
    for spec in "$@"; do
      printf '%b\n' "${spec#*=}" >"${dir}/${spec%%=*}"
    done
    _taskid_get_highest "$dir"
    status=$?
    rm -rf "$dir"
    return "$status"
  }

  Describe "Given: task files and tasks.md with task headings"
    Describe "When: the highest T-xx is requested"
      Describe "Then: [T-03-01] - only the highest number is printed"
        It "[Normal] T-NL-TIH-01: prints 5 for one task file up to T-05"
          When call _tih_run 'task-01-a.tasks.md=## T-05: Title'
          The status should equal 0
          The output should equal "5"
        End

        It "[Normal] T-NL-TIH-02: prints 9 over several task files and tasks.md"
          When call _tih_run 'task-01-a.tasks.md=## T-09: A' 'task-02-b.tasks.md=## T-03: B' 'tasks.md=## T-07: C'
          The output should equal "9"
        End

        It "[Normal] T-NL-TIH-06: counts a heading of tasks.md above the task files"
          When call _tih_run 'task-01-a.tasks.md=## T-09: A' 'tasks.md=## T-12: B'
          The output should equal "12"
        End
      End
    End
  End

  Describe "Given: no task heading is found"
    Describe "When: the highest T-xx is requested"
      Describe "Then: [T-03-02] - 0 is printed or the line is ignored"
        It "[Error] T-NL-TIH-03: prints 0 without a task file and tasks.md"
          When call _tih_run
          The status should equal 0
          The output should equal "0"
        End

        It "[Error] T-NL-TIH-04: ignores an Origin line"
          When call _tih_run 'task-01-a.tasks.md=## T-05: Title\nOrigin: T-40'
          The output should equal "5"
        End
      End
    End
  End

  Describe "Given: task headings with leading zeros"
    Describe "When: the highest T-xx is requested"
      Describe "Then: [T-03-03] - the numbers are compared as decimal"
        It "[Edge] T-NL-TIH-05: reads T-08 above T-7 as decimal"
          When call _tih_run 'task-01-a.tasks.md=## T-08: A\n## T-7: B'
          The output should equal "8"
        End
      End
    End
  End
End

Describe "T-NL-NPH: _get_max_number"
  # _nph_run - feed the lines to _get_max_number
  #
  # @arg $@ string Lines of standard input
  # @stdout The highest number, or 0
  # @return status of _get_max_number
  _nph_run() { printf '%s\n' "$@" | _get_max_number; }

  # _nph_old_name - the name before the rename, built from two words so that no file holds it whole
  _nph_old_name() { printf '_%s_%s_%s\n' number print highest; }

  # _nph_old_defined - succeed when the library still defines the old name
  _nph_old_defined() { declare -F "$(_nph_old_name)" >/dev/null; }

  Describe "Given: numbers on standard input"
    Describe "When: the highest number is requested"
      Describe "Then: [T-02-01] - the highest number is printed"
        It "[Normal] T-NL-NPH-01: prints 12 for 3, 12 and 7"
          When call _nph_run 3 12 7
          The status should equal 0
          The output should equal "12"
        End
      End
    End
  End

  Describe "Given: the library after the rename"
    Describe "When: the old name is looked up"
      Describe "Then: [T-02-02] - it is not defined"
        It "[Error] T-NL-NPH-02: does not define the old name"
          When call _nph_old_defined
          The status should be failure
          The output should equal ""
        End
      End
    End
  End

  Describe "Given: no number on standard input"
    Describe "When: the highest number is requested"
      Describe "Then: [T-02-03] - 0 is printed"
        It "[Edge] T-NL-NPH-03: prints 0 for a non-number"
          When call _nph_run abc
          The status should equal 0
          The output should equal "0"
        End
      End
    End
  End
End

Describe "T-NL-ISK: _index_select_kind"
  # _isk_run - select a kind and print what the caller receives
  #
  # @arg $1 string Kind
  # @stdout file, width, and finder words, joined by a bar
  # @return status of _index_select_kind
  _isk_run() {
    local file width find_highest status
    _index_select_kind "$1"
    status=$?
    ((status == 0)) && printf '%s|%s|%s\n' "$file" "$width" "${find_highest[*]}"
    return "$status"
  }

  Describe "Given: a kind whose numbers come from file names"
    Describe "When: the kind is selected"
      Describe "Then: [T-03-01] - the finder reads file names with the kind's prefix"
        It "[Normal] T-NL-ISK-01: finds task-file numbers by the task- prefix"
          When call _isk_run task-file
          The status should equal 0
          The output should equal "tasks.index|2|_filename_get_highest task-"
        End

        It "[Normal] T-NL-ISK-02: finds n-id numbers by the N- prefix"
          When call _isk_run n-id
          The status should equal 0
          The output should equal "tasks.n-tasklist.index|3|_filename_get_highest N-"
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
          The output should equal "tasks.t-id.index|2|_taskid_get_highest"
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

  Describe "Given: no n-id index and a failing mv"
    BeforeEach "_rid_given_failing_mv"

    Describe "When: the n-id index is corrected"
      Describe "Then: [T-01-01] - a failed write gives status 2 and names the index"
        It "[Error] T-NL-ICR-10: fails with status 2 and leaves no index or temporary file"
          When call _icr_correct n-id
          The status should equal 2
          The output should equal ""
          The error should equal "Error: cannot write index: '${_RID_N_ID_INDEX}'"
          The path "$_RID_N_ID_INDEX" should not be exist
          The result of function _rid_check_no_temporary_indexes should equal "none"
        End
      End
    End
  End

  Describe "Given: a directory at the n-id index path"
    BeforeEach "_rid_given_index_is_directory"

    Describe "When: the n-id index is corrected"
      Describe "Then: [T-01-01] - a failed write gives status 2 and names the index"
        It "[Error] T-NL-ICR-11: fails with status 2 and leaves the directory empty"
          When call _icr_correct n-id
          The status should equal 2
          The output should equal ""
          The error should equal "Error: cannot write index: '${_RID_N_ID_INDEX}'"
          The path "$_RID_N_ID_INDEX" should be empty directory
          The result of function _rid_check_no_temporary_indexes should equal "none"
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

  Describe "Given: a directory at the n-id index path at issue time"
    BeforeEach "_rid_given_index_is_directory"

    Describe "When: a number is requested for n-id"
      Describe "Then: [T-02-01] - passes the failed write on and issues no number"
        It "[Error] T-NL-ICR-13: fails at the read with status 2 and leaves no lock or temporary file"
          When call get_reserved_id "$_RID_MODULE" n-id
          The status should equal 2
          The output should equal ""
          The error should equal "Error: cannot read index: '${_RID_N_ID_INDEX}'"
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

  Describe "Given: a directory at the n-id index path at creation"
    BeforeEach "_rid_given_index_is_directory"

    Describe "When: the index files are created"
      Describe "Then: [T-03-01] - passes the failed correction write on"
        It "[Error] T-NL-ICR-15: fails with status 2 at the n-id index and leaves no lock or temporary file"
          When call create_index_files "$_RID_MODULE_DIR"
          The status should equal 2
          The output should equal ""
          The error should equal "Error: cannot write index: '${_RID_N_ID_INDEX}'"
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
