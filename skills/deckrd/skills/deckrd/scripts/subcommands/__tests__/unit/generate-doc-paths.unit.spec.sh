#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-paths.unit.spec.sh
# @(#) : ShellSpec unit tests for the path and output helpers in generate-doc.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2016,SC2287

# ============================================================================
# Test infrastructure
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# Code under test
# ============================================================================

# shellcheck source=../generate-doc.sh
. "${SUBCOMMANDS_DIR}/generate-doc.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# Functions

# _setup_output_base - create an isolated DECKRD_BASE
_setup_output_base() {
  setup_deckrd_tmpdir
  DECKRD_BASE="$DECKRD_DOCS_DIR"
}

# ============================================================================
# Tests
# ============================================================================

# anchor_at_project_root keeps absolute paths and prefixes PROJECT_ROOT to the others.
Describe "T-SUB-APR: generate-doc.sh anchor_at_project_root"

  Before 'PROJECT_ROOT=/proj'

  Describe "When: normal case (absolute path)"
    Parameters
      "01" '/a'
      "02" '\a'
      "03" 'C:/a'
      "04" 'c:\a'
    End

    It "Then: [Normal] T-SUB-APR-01-$1: $2 is kept"
      When call anchor_at_project_root "$2"
      The output should equal "$2"
    End
  End

  Describe "When: edge case (not absolute)"
    Parameters
      "01" ''
      "02" 'a/b'
      "03" 'C:'
      "04" ' /a'
    End

    It "Then: [Edge] T-SUB-APR-02-$1: '$2' is placed under PROJECT_ROOT"
      When call anchor_at_project_root "$2"
      The output should equal "/proj/$2"
    End
  End
End

# is_safe_module keeps a module name from leaving the progress directories.
Describe "T-SUB-ISM: config.lib.sh is_safe_module"

  Describe "When: normal case (safe name)"
    Parameters
      "01" 'ns/mod'
      "02" 'ns\mod'
    End

    It "Then: [Normal] T-SUB-ISM-01-$1: $2 is safe"
      When call is_safe_module "$2"
      The status should equal 0
    End
  End

  Describe "When: error case (unsafe name)"
    Parameters
      "01" ''
      "02" '..'
      "03" '../mod'
      "04" 'ns/..'
      "05" 'ns\..'
      "06" '\mod'
      "07" 'C:mod'
      "08" '.'
      "09" './'
      "10" '.\'
      "11" './mod'
      "12" 'ns/.'
      "13" 'ns\.'
      "14" 'ns/./mod'
      "15" 'ns'
      "16" 'a/b/c'
      "17" 'ns/'
      "18" 'mod/'
      "19" 'ns//mod'
      "20" 'ns/a.b'
      "21" 'ns/.hidden'
      "22" 'ns/a..b'
      "23" 'ns/...'
    End

    It "Then: [Error] T-SUB-ISM-02-$1: '$2' is rejected"
      When call is_safe_module "$2"
      The status should equal 1
    End
  End
End

# is_progress_path matches a T- progress file of one kind directly in a directory.
Describe "T-SUB-IPP: generate-doc.sh is_progress_path"

  Describe "When: normal case"
    It "Then: [Normal] T-SUB-IPP-01: a T- task list in the directory matches"
      When call is_progress_path '/t/tasklist/mod/T-01.tasklist.md' '/t/tasklist/mod' tasklist
      The status should equal 0
    End
  End

  Describe "When: edge case (no match)"
    Parameters
      "01" ''
      "02" '/t/tasklist/mod/T-01.checklist.md'
      "03" '/t/tasklist/mod/sub/T-01.tasklist.md'
      "04" '/t/tasklist/mod/T-01.tasklist.md '
    End

    It "Then: [Edge] T-SUB-IPP-02-$1: '$2' does not match"
      When call is_progress_path "$2" '/t/tasklist/mod' tasklist
      The status should equal 1
    End
  End
End

# output_result writes to stdout, or to the given file.
Describe "T-SUB-OR: generate-doc.sh output_result"

  Before "_setup_output_base"
  After "teardown_deckrd_tmpdir"

  Describe "When: edge case (no output file)"
    Parameters
      "01" ''
      "02" '  padded  '
    End

    It "Then: [Edge] T-SUB-OR-01-$1: result '$2' goes to stdout unchanged"
      When call output_result "$2" ""
      The status should equal 0
      The output should equal "$2"
      The stderr should be blank
    End
  End

  Describe "When: edge case (nested path with spaces)"
    It "Then: [Edge] T-SUB-OR-02: missing directories are created and the file is written"
      When call output_result "body" "${DECKRD_BASE}/a b/c/out file.md"
      The status should equal 0
      The stderr should include 'Output written to:'
      The contents of file "${DECKRD_BASE}/a b/c/out file.md" should equal "body"
    End
  End
End
