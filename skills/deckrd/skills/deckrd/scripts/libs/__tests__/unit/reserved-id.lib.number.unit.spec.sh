#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.number.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - numbers from file names and headings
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

  # _tih_run_unterminated - one task file whose last line has no line ending
  #
  # @arg $1 string Content; a literal \n is a line break
  # @stdout The highest T-xx number, or 0
  # @return status of _taskid_get_highest
  _tih_run_unterminated() {
    local dir status
    dir="$(make_spec_tmpdir)"
    printf '%b' "$1" >"${dir}/task-01-a.tasks.md"
    _taskid_get_highest "$dir"
    status=$?
    rm -rf "$dir"
    return "$status"
  }

  Describe "Given: a Case heading, a CRLF heading, or an unterminated last line"
    Describe "When: the highest T-xx is requested"
      Describe "Then: [T-03-04] - the number of the line is counted"
        It "[Normal] T-NL-TIH-07: prints 12 for a Case heading"
          When call _tih_run 'task-01-a.tasks.md=#### T-12-1: c'
          The status should equal 0
          The output should equal "12"
        End

        It "[Edge] T-NL-TIH-08: counts a last line without a line ending"
          When call _tih_run_unterminated '## T-05: a\n## T-09: b'
          The status should equal 0
          The output should equal "9"
        End

        It "[Edge] T-NL-TIH-09: counts a heading with a CRLF ending"
          When call _tih_run 'task-01-a.tasks.md=## T-05: a\r'
          The status should equal 0
          The output should equal "5"
        End
      End
    End
  End

  Describe "Given: lines that only look like T-xx lines"
    Describe "When: the highest T-xx is requested"
      Describe "Then: [T-03-05] - the lines are not counted"
        Parameters
          "01" '- [X] **T-9-1-1**' "a Case line checked with an uppercase X"
          "02" '## T-9 a' "a heading without a colon"
          "03" '### T-9: a' "a heading of level 3"
        End

        It "[Edge] T-NL-TIH-10-$1: prints 0 for $3"
          When call _tih_run "task-01-a.tasks.md=$2"
          The status should equal 0
          The output should equal "0"
        End
      End
    End
  End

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

  # _nph_empty - call _get_max_number with no input line
  _nph_empty() { _get_max_number </dev/null; }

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

  Describe "Given: no number on standard input"
    Describe "When: the highest number is requested"
      Describe "Then: [T-02-03] - 0 is printed"
        It "[Edge] T-NL-NPH-03: prints 0 for a non-number"
          When call _nph_run abc
          The status should equal 0
          The output should equal "0"
        End

        It "[Edge] T-NL-NPH-04: prints 0 for an empty input"
          When call _nph_empty
          The status should equal 0
          The output should equal "0"
        End

        It "[Edge] T-NL-NPH-05: ignores a negative number, a padded number, and trailing letters"
          When call _nph_run -5 ' 7' 3a
          The status should equal 0
          The output should equal "0"
        End
      End
    End
  End
End

Describe "T-NL-TFN: _taskid_find_number"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: a task file that holds the number"
    Describe "When: the number is looked up"
      Describe "Then: [T-01-01] - prints the file"
        Parameters
          "01" 'task-01-a.tasks.md' '## T-08: a' 8 "a task heading with a leading zero"
          "02" 'task-01-a.tasks.md' '#### T-12-1: c' 12 "a Case heading"
          "03" 'tasks.md' '## T-07: b' 7 "a heading that only tasks.md holds"
        End

        It "[Normal] T-NL-TFN-01-$1: prints the file for $5"
          _rid_write_tasks_file "$2" "$3"
          When call _taskid_find_number "$_RID_TASKS_DIR" "$4"
          The status should equal 0
          The output should equal "${_RID_TASKS_DIR}/$2"
        End
      End
    End
  End

  Describe "Given: no line holds the number"
    BeforeEach "_rid_given_tasks_up_to_05"

    Describe "When: the number is looked up"
      Describe "Then: [T-01-02] - prints nothing"
        It "[Edge] T-NL-TFN-02: prints nothing with status 0"
          When call _taskid_find_number "$_RID_TASKS_DIR" 3
          The status should equal 0
          The output should equal ""
        End
      End
    End
  End
End

Describe "T-NL-FFN: _filename_find_number"
  BeforeEach "_rid_setup"
  AfterEach "_rid_cleanup"

  Describe "Given: a task list whose name holds the number"
    Describe "When: the number is looked up"
      Describe "Then: [T-01-01] - prints the file"
        Parameters
          "01" 'N-7-a.tasklist.md' "a number without padding"
          "02" 'N-007-01-b.tasklist.md' "a sub task list"
        End

        It "[Normal] T-NL-FFN-01-$1: prints the file for $3"
          _rid_write_tasks_file "$2" '# list'
          When call _filename_find_number "$_RID_TASKS_DIR" 7 N- .tasklist.md
          The status should equal 0
          The output should equal "${_RID_TASKS_DIR}/$2"
        End
      End
    End
  End

  # _ffn_given_directory - create a directory named like a task list numbered 007
  _ffn_given_directory() { mkdir "${_RID_TASKS_DIR}/N-007-a.tasklist.md"; }

  Describe "Given: only an entry that is not a task list file"
    Describe "When: the number is looked up"
      Describe "Then: [T-01-02] - prints nothing"
        It "[Edge] T-NL-FFN-02: ignores a file with another suffix"
          _rid_write_tasks_file N-007-a.tasks.md '# tasks'
          When call _filename_find_number "$_RID_TASKS_DIR" 7 N- .tasklist.md
          The status should equal 0
          The output should equal ""
        End

        It "[Edge] T-NL-FFN-03: ignores a directory"
          _ffn_given_directory
          When call _filename_find_number "$_RID_TASKS_DIR" 7 N- .tasklist.md
          The status should equal 0
          The output should equal ""
        End
      End
    End
  End
End
