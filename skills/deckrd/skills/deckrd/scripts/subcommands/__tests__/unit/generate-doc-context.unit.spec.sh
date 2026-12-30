#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-context.unit.spec.sh
# @(#) : ShellSpec unit tests for the context helpers in generate-doc.sh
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

# _setup_context_base - create an isolated DECKRD_BASE
_setup_context_base() {
  setup_deckrd_tmpdir
  DECKRD_BASE="$DECKRD_DOCS_DIR"
}

# _resolve_with_stdin - call resolve_context "-" with the given text on stdin
#
# @arg $1 string stdin text
_resolve_with_stdin() {
  printf '%s' "$1" | resolve_context -
}

# ============================================================================
# Tests
# ============================================================================

# is_glob_context looks for *, ? and [ after a leading @.
Describe "T-SUB-IGC: generate-doc.sh is_glob_context"

  Describe "When: normal case (@ with a glob character)"
    Parameters
      "01" '@*'
      "02" '@a?.md'
      "03" '@a[1].md'
    End

    It "Then: [Normal] T-SUB-IGC-01-$1: $2 is a glob"
      When call is_glob_context "$2"
      The status should equal 0
    End
  End

  Describe "When: edge case (not a glob)"
    Parameters
      "01" ''
      "02" '@'
      "03" '@a.md'
      "04" 'a*.md'
      "05" ' @a*.md'
    End

    It "Then: [Edge] T-SUB-IGC-02-$1: '$2' is not a glob"
      When call is_glob_context "$2"
      The status should equal 1
    End
  End
End

# resolve_context turns one context argument into its text.
Describe "T-SUB-RCTX: generate-doc.sh resolve_context"

  Before "_setup_context_base"
  After "teardown_deckrd_tmpdir"

  Describe "When: edge case (free text)"
    Parameters
      "01" ''
      "02" '   '
      "03" '  padded  '
      "04" ' @a.md'
      "05" '*'
    End

    It "Then: [Edge] T-SUB-RCTX-01-$1: '$2' is returned unchanged"
      When call resolve_context "$2"
      The status should equal 0
      The output should equal "$2"
      The stderr should be blank
    End
  End

  Describe "When: edge case (empty stdin)"
    It "Then: [Edge] T-SUB-RCTX-02: '-' with empty stdin -> exit 0 and no output"
      When call _resolve_with_stdin ''
      The status should equal 0
      The output should equal ''
    End
  End

  Describe "When: error case (@ without a usable path)"
    Parameters
      "01" '@'
      "02" '@ '
    End

    It "Then: [Error] T-SUB-RCTX-03-$1: '$2' -> exit 1, context file not found"
      When call resolve_context "$2"
      The status should equal 1
      The output should be blank
      The stderr should include 'Error: Context file not found:'
    End
  End
End

# resolve_contexts joins every context in order.
Describe "T-SUB-RCTS: generate-doc.sh resolve_contexts"

  Before "_setup_context_base"
  After "teardown_deckrd_tmpdir"

  Describe "When: edge case (empty context among others)"
    It "Then: [Edge] T-SUB-RCTS-01: an empty argument keeps its own line"
      When call resolve_contexts a '' b
      The status should equal 0
      The line 1 of output should equal 'a'
      The line 2 of output should equal ''
      The line 3 of output should equal 'b'
    End
  End
End

# resolve_rev_template reads the first TARGET line of a rev context.
Describe "T-SUB-RRT: generate-doc.sh resolve_rev_template"

  Describe "When: edge case (whitespace around the TARGET value)"
    Parameters
      "01" 'TARGET:impl'
      "02" 'TARGET:   impl   '
      "03" $'TARGET:\timpl\t'
      "04" $'TARGET: impl\r'
    End

    It "Then: [Edge] T-SUB-RRT-01-$1: resolves the implementation template"
      When call resolve_rev_template "$2"
      The status should equal 0
      The output should equal "${DECKRD_ASSETS_DIR}/templates/implementation.template.md"
    End
  End

  Describe "When: error case (no TARGET line)"
    Parameters
      "01" ''
      "02" ' TARGET: impl'
      "03" 'target: impl'
    End

    It "Then: [Error] T-SUB-RRT-02-$1: '$2' -> rev target is required"
      When call resolve_rev_template "$2"
      The status should equal 1
      The output should be blank
      The stderr should include 'Error: rev target is required'
    End
  End

  Describe "When: error case (not a rev target)"
    Parameters
      "01" 'IMPL'
      "02" 'rev'
      "03" 'decision-record'
    End

    It "Then: [Error] T-SUB-RRT-03-$1: TARGET: $2 -> unknown rev target"
      When call resolve_rev_template "TARGET: $2"
      The status should equal 1
      The output should be blank
      The stderr should include "Error: unknown rev target: $2"
    End
  End
End

