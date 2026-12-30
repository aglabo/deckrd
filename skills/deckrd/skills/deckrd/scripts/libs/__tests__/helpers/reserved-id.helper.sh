#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/helpers/reserved-id.helper.sh
# @(#) : constants and helpers of the reserved-id.lib.*.unit.spec.sh files
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The variables set here are read by the specs and the libraries,
# and the stub functions are called by the code under test
# shellcheck disable=SC2034,SC2329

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
  echo 3 > "$1/tasks.index"
  echo 4 > "$1/tasks.t-id.index"
  echo 7 > "$1/tasks.n-tasklist.index"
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
# shellcheck disable=SC2059
_rid_write_n_id_index() { printf -- "$1" > "$_RID_N_ID_INDEX"; }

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
_rid_write_task_file_index() { echo "$1" > "$_RID_TASK_FILE_INDEX"; }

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
_rid_first_call() { get_reserved_id "$_RID_MODULE" n-id > /dev/null 2>&1 || :; }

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
  printf '%s\n' "$@" > "${_RID_TASKS_DIR}/${name}"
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
  echo '- Origin: T-40' >> "${_RID_TASKS_DIR}/task-01-a.tasks.md"
}

# _rid_given_checked_case_line - write a task file holding only a checked Case line
_rid_given_checked_case_line() { _rid_write_tasks_file task-01-a.tasks.md '- [x] **T-12-01-01**: a'; }

# _rid_write_task_id_index - write the task-id index
#
# @arg $1 int Value of the index
# @return 0 on success
_rid_write_task_id_index() { echo "$1" > "$_RID_TASK_ID_INDEX"; }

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
  : > "$_RID_LOCK"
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
    : > "$_RID_RELEASED"
    rm -f "$_RID_LOCK"
  ) > /dev/null 2>&1 &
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
  : > "$_RID_SLEEPS"
  sleep() {
    echo "$1" >> "$_RID_SLEEPS"
    ((++_RID_SLEEP_CALLS < 360)) || rm -f "$_RID_LOCK"
  }
}

# _rid_total_sleep - add up the recorded sleep arguments
#
# @stdout the total in seconds
# @return 0 on success
_rid_total_sleep() { awk '{ total += $1 } END { print total + 0 }' "$_RID_SLEEPS"; }

# _rid_given_recording_mv - wrap mv so that it records the lock files present at each call
#
# @set _RID_MV_LOCKS the record: one lock file path per line for each mv call
# @return 0 on success
_rid_given_recording_mv() {
  _RID_MV_LOCKS="${DECKRD_DOCS_DIR}/mv-locks"
  mv() {
    _rid_find_locks >> "$_RID_MV_LOCKS"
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

# _rid_check_no_locks - check that temp/ holds no lock file
_rid_check_no_locks() { _rid_check_none _rid_find_locks; }

# _rid_check_no_indexes - check that tasks/ holds no index file
_rid_check_no_indexes() { _rid_check_none _rid_find_indexes; }

# _rid_check_no_temporary_indexes - check that no temporary file is left beside any index
_rid_check_no_temporary_indexes() { _rid_check_none _rid_find_temporary_indexes; }

# _rid_given_temp_is_file - put a regular file at the temp/ path of the module
_rid_given_temp_is_file() { : > "${_RID_MODULE_DIR}/temp"; }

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
# shellcheck disable=SC2016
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
# shellcheck disable=SC2016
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

# _rid_validate_in_utf8_locale - validate a module name in a caller that runs under a UTF-8 locale
#
# @arg $1 string Module name
# @return the status of validate_module_name
_rid_validate_in_utf8_locale() {
  local LC_ALL=en_US.UTF-8
  validate_module_name "$1"
}
