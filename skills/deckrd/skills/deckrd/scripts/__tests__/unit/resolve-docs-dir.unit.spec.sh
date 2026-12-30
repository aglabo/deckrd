#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/resolve-docs-dir.unit.spec.sh
# @(#) : BDD unit tests for resolve-docs-dir.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- Test base ---

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- Code under test ---

_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/resolve-docs-dir.sh"

# --- Internal helpers ---

# Constants
# The script and the libs it sources, which must run on bash 3.2
_BASH32_FILES=(
  "$_SCRIPT"
  "${_SCRIPT%/*}/libs/bootstrap.lib.sh"
  "${_SCRIPT%/*}/libs/utils.lib.sh"
  "${_SCRIPT%/*}/libs/tempfile.lib.sh"
)
# Syntax bash 3.2 lacks: case modification, negative subscripts, 4.x builtins and options,
# -v tests, and an array expansion that is not guarded against being empty under set -u
_BASH4_PATTERN='\$\{[^}]*(,,|\^\^)|\[-[0-9]+\]|(^|[^[:alnum:]_])(mapfile|readarray|coproc)([^[:alnum:]_]|$)|(declare|local) -[a-zA-Z]*[Ang]|\[\[ -v |(^|[^+])"\$\{parts\[@\]\}"'
# A newline, for the value that cannot be printed as one line
_NEWLINE=$'\n'
# A carriage return, for the value that a CRLF file leaves behind
_CR=$'\r'

# Functions

# @description lists the lines of the bash 3.2 files that match _BASH4_PATTERN
# @stdout file:line:text for each match
# @exitcode 0 a match is found
# @exitcode 1 no match
_find_bash4_syntax() {
  grep -nE "$_BASH4_PATTERN" "${_BASH32_FILES[@]}"
}

# @description runs the script with only the given variables among those it depends on
# @arg $@ string NAME=value assignments for env
_run_with() {
  env -u PROJECT_ROOT -u DECKRD_DOCS -u DECKRD_DOCS_DIR -u DECKRD_ROOT -u DECKRD_LIB_DIR \
    "$@" bash "$_SCRIPT"
}

# @description creates <tmp>/proj and <tmp>/outside, with the symlink proj/link -> outside/sub
_setup_link_fixture() {
  _FIXTURE="$(make_spec_tmpdir)"
  mkdir -p "${_FIXTURE}/proj" "${_FIXTURE}/outside/sub"
  ln -s "${_FIXTURE}/outside/sub" "${_FIXTURE}/proj/link"
}

# @description removes the fixture directory
_teardown_fixture() {
  rm -rf "$_FIXTURE"
}

# @description calls _check_absolute of the sourced script, with cwd and PROJECT_ROOT in the fixture
# @arg $1 string docs directory to check
_run_check_absolute() {
  (cd "$_FIXTURE" && env -u DECKRD_DOCS -u DECKRD_DOCS_DIR -u DECKRD_ROOT -u DECKRD_LIB_DIR \
    PROJECT_ROOT="$_FIXTURE" bash -c '. "$1"; _check_absolute "$2"' _ "$_SCRIPT" "$1")
}

# @description runs the script without PROJECT_ROOT from a new directory outside any git repository
_run_outside_git() {
  local dir status=0
  dir="$(make_spec_tmpdir)"
  (cd "$dir" && _run_with GIT_CEILING_DIRECTORIES="${dir%/*}") || status=$?
  rmdir "$dir"
  return "$status"
}

# --- Tests ---

# Prints the deckrd docs directory in the form that documents record
Describe 'resolve-docs-dir.sh'
  # Chooses between the project-relative and the absolute form
  Describe 'T-RDD-PTH: printed path'
    Describe 'When: normal cases'
      It '[Normal] T-RDD-PTH-01: no docs variable -> prints docs/.deckrd'
        When run _run_with PROJECT_ROOT=/rdd/proj
        The status should equal 0
        The output should equal 'docs/.deckrd'
      End

      It '[Normal] T-RDD-PTH-02: the docs directory is the project root -> prints .'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS=/rdd/proj
        The status should equal 0
        The output should equal '.'
      End

      It '[Normal] T-RDD-PTH-03: a docs directory outside the project -> prints it as is'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS=/rdd/other
        The status should equal 0
        The output should equal '/rdd/other'
      End

      It '[Normal] T-RDD-PTH-05: a backslash Windows path inside the project -> prints the relative path'
        When run _run_with PROJECT_ROOT=C:/rdd/proj 'DECKRD_DOCS=C:\rdd\proj\docs\sub'
        The status should equal 0
        The output should equal 'docs/sub'
      End

      It '[Normal] T-RDD-PTH-06: /c/ root and C:/ docs of the same project -> prints the relative path'
        When run _run_with PROJECT_ROOT=/c/rdd/proj DECKRD_DOCS=C:/rdd/proj/docs
        The status should equal 0
        The output should equal 'docs'
      End

      It '[Normal] T-RDD-PTH-08: .. segments that stay inside the project -> prints the collapsed relative path'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS=/rdd/proj/a/./../docs
        The status should equal 0
        The output should equal 'docs'
      End

      It '[Normal] T-RDD-PTH-13: drive paths that differ in case -> prints the relative path in its original case'
        When run _run_with PROJECT_ROOT=C:/Rdd/Proj DECKRD_DOCS=c:/rdd/proj/Docs/Sub
        The status should equal 0
        The output should equal 'Docs/Sub'
      End
    End

    Describe 'When: edge cases'
      It '[Edge] T-RDD-PTH-04: a path that only shares a prefix with the project -> prints it as is'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS=/rdd/proj-docs
        The status should equal 0
        The output should equal '/rdd/proj-docs'
      End

      It '[Edge] T-RDD-PTH-07: .. segments that leave the project -> prints the path as is'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS=/rdd/proj/../other
        The status should equal 0
        The output should equal '/rdd/proj/../other'
      End

      It '[Edge] T-RDD-PTH-18: both docs variables empty -> prints the default'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS= DECKRD_DOCS_DIR=
        The status should equal 0
        The output should equal 'docs/.deckrd'
      End

      It '[Edge] T-RDD-PTH-19: empty DECKRD_DOCS -> DECKRD_DOCS_DIR is used'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS= DECKRD_DOCS_DIR=/rdd/proj/alt
        The status should equal 0
        The output should equal 'alt'
      End

      It '[Edge] T-RDD-PTH-20: DECKRD_DOCS wins, so an unusable DECKRD_DOCS_DIR is ignored'
        When run _run_with PROJECT_ROOT=/rdd/proj DECKRD_DOCS=/rdd/proj/docs 'DECKRD_DOCS_DIR=~/x'
        The status should equal 0
        The output should equal 'docs'
      End

      It '[Edge] T-RDD-PTH-21: spaces inside and after a directory name -> kept'
        When run _run_with PROJECT_ROOT=/rdd/proj 'DECKRD_DOCS=/rdd/proj/my docs '
        The status should equal 0
        The output should equal 'my docs '
      End

      Describe 'with a symlink inside the project'
        Before '_setup_link_fixture'
        After '_teardown_fixture'

        It '[Edge] T-RDD-PTH-09: .. after a symlink that points outside -> prints the path as is'
          When run _run_with PROJECT_ROOT="${_FIXTURE}/proj" DECKRD_DOCS="${_FIXTURE}/proj/link/../docs"
          The status should equal 0
          The output should equal "${_FIXTURE}/proj/link/../docs"
        End
      End

      Describe 'with a project root that cannot be compared'
        Before '_setup_link_fixture'
        After '_teardown_fixture'

        It '[Edge] T-RDD-PTH-12: .. after a symlink in PROJECT_ROOT -> prints the docs path as is'
          When run _run_with PROJECT_ROOT="${_FIXTURE}/proj/link/.." DECKRD_DOCS=/rdd/docs
          The status should equal 0
          The output should equal '/rdd/docs'
        End
      End

      It '[Edge] T-RDD-PTH-10: a trailing slash inside the project -> prints no trailing slash'
        When run _run_with PROJECT_ROOT=/rdd/proj/ DECKRD_DOCS=/rdd/proj/docs/
        The status should equal 0
        The output should equal 'docs'
      End

      It '[Edge] T-RDD-PTH-14: a drive docs path equal to the root except for case -> prints .'
        When run _run_with PROJECT_ROOT=/c/Rdd/Proj 'DECKRD_DOCS=C:\rdd\proj'
        The status should equal 0
        The output should equal '.'
      End

      It '[Edge] T-RDD-PTH-15: POSIX paths that differ in case -> prints the path as is'
        When run _run_with PROJECT_ROOT=/rdd/Proj DECKRD_DOCS=/rdd/proj/docs
        The status should equal 0
        The output should equal '/rdd/proj/docs'
      End

      It '[Edge] T-RDD-PTH-16: PROJECT_ROOT=. and docs outside it -> prints the docs path as is'
        When run _run_with PROJECT_ROOT=. DECKRD_DOCS=/rdd/docs
        The status should equal 0
        The output should equal '/rdd/docs'
      End

      It '[Edge] T-RDD-PTH-17: PROJECT_ROOT=.. and docs outside it -> prints the docs path as is'
        When run _run_with PROJECT_ROOT=.. DECKRD_DOCS=/rdd/docs
        The status should equal 0
        The output should equal '/rdd/docs'
      End

      It '[Edge] T-RDD-PTH-11: no PROJECT_ROOT outside git -> resolves against the current directory'
        When run _run_outside_git
        The status should equal 0
        The output should equal 'docs/.deckrd'
      End
    End
  End

  # Rejects what it cannot answer for, and explains itself
  Describe 'T-RDD-CLI: command line'
    Describe 'When: normal cases'
      It '[Normal] T-RDD-CLI-02: --help -> status 0, prints Usage'
        When run bash "$_SCRIPT" --help
        The status should equal 0
        The output should equal 'Usage: resolve-docs-dir.sh [-h|--help]'
      End

      It '[Normal] T-RDD-CLI-10: --help with an unexpanded ~ in DECKRD_DOCS -> status 0, prints Usage'
        When run env 'DECKRD_DOCS=~/docs' bash "$_SCRIPT" --help
        The status should equal 0
        The output should equal 'Usage: resolve-docs-dir.sh [-h|--help]'
        The stderr should equal ''
      End

      It '[Normal] T-RDD-CLI-03: a relative PROJECT_ROOT -> status 0, prints the relative docs directory once'
        When run _run_with PROJECT_ROOT=proj
        The status should equal 0
        The output should equal 'docs/.deckrd'
        The stderr should equal ''
      End
    End

    Describe 'When: error cases'
      It '[Error] T-RDD-CLI-12: an empty string argument -> status 1 and a message on stderr'
        When run bash "$_SCRIPT" ''
        The status should equal 1
        The stderr should equal 'Error: Unexpected argument: '
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-01: an unexpected argument -> status 1 and a message on stderr'
        When run bash "$_SCRIPT" extra
        The status should equal 1
        The stderr should equal 'Error: Unexpected argument: extra'
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-04: a newline in the value -> status 1 and no path on stdout'
        When run _run_with PROJECT_ROOT=/rdd/proj "DECKRD_DOCS=/rdd/a${_NEWLINE}b"
        The status should equal 1
        The stderr should equal 'Error: the docs directory contains a CR or newline'
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-05: a trailing newline in DECKRD_DOCS -> status 1 and no path on stdout'
        When run _run_with PROJECT_ROOT=/rdd/proj "DECKRD_DOCS=/rdd/a${_NEWLINE}"
        The status should equal 1
        The stderr should equal 'Error: the docs directory contains a CR or newline'
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-06: a trailing newline in DECKRD_DOCS_DIR -> status 1 and no path on stdout'
        When run _run_with PROJECT_ROOT=/rdd/proj "DECKRD_DOCS_DIR=/rdd/a${_NEWLINE}"
        The status should equal 1
        The stderr should equal 'Error: the docs directory contains a CR or newline'
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-07: a CR in the value -> status 1 and no path on stdout'
        When run _run_with PROJECT_ROOT=/rdd/proj "DECKRD_DOCS=/rdd/a${_CR}"
        The status should equal 1
        The stderr should equal 'Error: the docs directory contains a CR or newline'
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-08: an unexpanded ~ in DECKRD_DOCS -> status 1 and no path on stdout'
        When run _run_with PROJECT_ROOT=/rdd/proj 'DECKRD_DOCS=~/docs'
        The status should equal 1
        The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/docs'
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-09: an unexpanded ~ in DECKRD_DOCS_DIR -> status 1 and no path on stdout'
        When run _run_with PROJECT_ROOT=/rdd/proj 'DECKRD_DOCS_DIR=~/docs'
        The status should equal 1
        The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/docs'
        The output should equal ''
      End

      It '[Error] T-RDD-CLI-11: a value with both a leading ~ and a newline -> reports the newline'
        When run _run_with PROJECT_ROOT=/rdd/proj "DECKRD_DOCS=~/a${_NEWLINE}b"
        The status should equal 1
        The stderr should equal 'Error: the docs directory contains a CR or newline'
        The output should equal ''
      End
    End
  End
  # Stays within the syntax of the bash that macOS ships
  Describe 'T-RDD-BSH: bash 3.2 portability'
    Describe 'When: normal cases'
      It '[Normal] T-RDD-BSH-01: the script and its libs -> no syntax newer than bash 3.2'
        When call _find_bash4_syntax
        The status should equal 1
        The output should equal ''
      End
    End
  End

  Describe 'T-RDD-ABS: _check_absolute'
    Before '_setup_link_fixture'
    After '_teardown_fixture'

    Describe 'When: error cases'
      It '[Error] T-RDD-ABS-01: a relative value -> status 1 and the value on stderr'
        When call _run_check_absolute a/b
        The status should equal 1
        The stderr should equal 'Error: the docs directory is not an absolute path: a/b'
        The output should equal ''
      End
    End
  End
End
