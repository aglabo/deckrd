#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/spec_helper.unit.spec.sh
# @(#) : BDD unit tests for spec_helper.sh - make_spec_tmpdir
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- Target ---

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- Internal helpers ---

# Functions

# _output_kind - Print "directory" when the captured stdout names an existing directory
# @arg $1 string Captured stdout
_output_kind() {
  [[ -d ${1%$'\n'} ]] && printf 'directory\n'
}

# _remove_output_dir - Remove the directory named by the captured stdout
# @arg $1 string Captured stdout
_remove_output_dir() {
  rmdir "${1%$'\n'}" && printf 'removed\n'
}

# _use_spec_tmpbase - Point TMPDIR at the temp directory of ShellSpec, saving the old TMPDIR
_use_spec_tmpbase() {
  _SAVED_TMPDIR="${TMPDIR-}"
  _HAD_TMPDIR="${TMPDIR+yes}"
  export TMPDIR="$SHELLSPEC_TMPBASE"
}

# _restore_tmpdir - Undo _use_spec_tmpbase
_restore_tmpdir() {
  if [[ -n $_HAD_TMPDIR ]]; then export TMPDIR="$_SAVED_TMPDIR"; else unset TMPDIR; fi
  unset _SAVED_TMPDIR _HAD_TMPDIR
}

# _without_tmpdir - Call make_spec_tmpdir with TMPDIR unset, print the path and remove it
# TEMP is a drive-letter path that does not exist, so it has to be skipped.
# @stdout The created directory (only if the call succeeds)
_without_tmpdir() {
  (
    unset TMPDIR
    export TEMP='X:/deckrd-no-such-temp'
    dir="$(make_spec_tmpdir)" || exit
    printf '%s\n' "$dir"
    rmdir "$dir"
  )
}

# _with_nonexistent_tmpdir - Call make_spec_tmpdir with a nonexistent TMPDIR, print the path and remove it
# TEMP is a good directory, so it has to be taken.
# @stdout The created directory (only if the call succeeds)
_with_nonexistent_tmpdir() {
  (
    export TMPDIR="${SHELLSPEC_TMPBASE}/deckrd-no-such-temp" TEMP="$SHELLSPEC_TMPBASE"
    dir="$(make_spec_tmpdir)" || exit
    printf '%s\n' "$dir"
    rmdir "$dir"
  )
}

# --- Tests ---

Describe 'T-SHR-BSMT: spec_helper.sh: make_spec_tmpdir'
  Before '_use_spec_tmpbase'
  After '_restore_tmpdir'

  Describe 'Given: TMPDIR is the temp directory of ShellSpec'
    Describe 'When: make_spec_tmpdir is called'
      Describe 'Then: [T-01-01] - creates a temp directory and prints its path'
        It '[Normal] T-SHR-BSMT-01: without a prefix -> deckrd-temp.XXXXXX under TMPDIR'
          When call make_spec_tmpdir
          The status should be success
          The output should match pattern "${SHELLSPEC_TMPBASE}/deckrd-temp.??????"
          The result of function _output_kind should equal directory
          The result of function _remove_output_dir should equal removed
        End

        It '[Normal] T-SHR-BSMT-02: with a prefix -> <prefix>-temp.XXXXXX under TMPDIR'
          When call make_spec_tmpdir deckrd-ids
          The status should be success
          The output should match pattern "${SHELLSPEC_TMPBASE}/deckrd-ids-temp.??????"
          The result of function _output_kind should equal directory
          The result of function _remove_output_dir should equal removed
        End
      End
    End
  End

  Describe 'Given: TMPDIR is unset and TEMP is a drive-letter path'
    Describe 'When: make_spec_tmpdir is called'
      Describe 'Then: [T-01-01] - falls back to /tmp'
        It '[Edge] T-SHR-BSMT-04: nonexistent TEMP -> deckrd-temp.XXXXXX under /tmp'
          When call _without_tmpdir
          The status should be success
          The output should match pattern '/tmp/deckrd-temp.??????'
          The stderr should equal ''
        End
      End
    End
  End

  Describe 'Given: a prefix with a disallowed character'
    Describe 'When: make_spec_tmpdir is called'
      Describe 'Then: [T-01-02] - returns the status of make_temp'
        It "[Error] T-SHR-BSMT-03: bad.prefix -> status 1 and no path"
          When call make_spec_tmpdir 'bad.prefix'
          The status should equal 1
          The output should equal ''
          The stderr should equal 'Error: invalid prefix: bad.prefix'
        End
      End
    End
  End

  Describe 'Given: TMPDIR is nonexistent and TEMP is a fixture directory'
    Describe 'When: make_spec_tmpdir is called'
      Describe 'Then: [T-01-01] - creates the directory under TEMP'
        It '[Edge] T-SHR-BSMT-05: nonexistent TMPDIR -> deckrd-temp.XXXXXX under TEMP'
          When call _with_nonexistent_tmpdir
          The status should be success
          The output should match pattern "${SHELLSPEC_TMPBASE}/deckrd-temp.??????"
          The stderr should equal ''
        End
      End
    End
  End
End
