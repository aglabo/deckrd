#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-resolve-deckrd-base.unit.spec.sh
# @(#) : ShellSpec tests for resolve_deckrd_base in generate-doc.sh
#
# Unit test design:
#   - bootstrap is called with --no-finalize. finalize makes DECKRD_DOCS_DIR
#     readonly, so cases could no longer set up their preconditions.
#   - setup_deckrd_tmpdir is not used at group level. spec_helper exports DECKRD_DOCS_DIR,
#     so the "both unset" precondition would never hold.
#     Setting and unsetting env vars is confined to each case's Before / After.
#   - Expected values are built from an oracle independent of the code under test. Only the both-unset case
#     asks git for the repository root, and does not copy the implementation's expression.
#   - Sentinels are non-existent paths. The target is the priority order of the returned string,
#     not whether the path exists, so no assertion assumes existence.
#   - There is no error case. resolve_deckrd_base takes no arguments and has no failure path
#     (a git rev-parse failure falls back to pwd by design), so
#     there is no equivalence class of invalid input.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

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

# Constants

# _UNSET - marker telling _apply_env to unset that variable. A unique value that never collides with a real path
_UNSET='<unset>'

# _SENTINEL_DOCS - absolute sentinel put in DECKRD_DOCS. Used to confirm it is returned with top priority
_SENTINEL_DOCS='/deckrd-sentinel/docs-override'

# _SENTINEL_DOCS_DIR - sentinel put in DECKRD_DOCS_DIR. Always differs from _SENTINEL_DOCS
_SENTINEL_DOCS_DIR='/deckrd-sentinel/docs-dir'

# _EXPECTED_REPO_BASE - expected value when both are unset. Built by asking git, independent of the implementation's expression
#
# With --execdir @specfile, the cwd the implementation sees is this spec's directory,
# so the root of the same repository is returned. pwd and git spell paths differently on Windows / WSL,
# so the value is aligned to git's spelling instead of joining SHELLSPEC_PROJECT_ROOT.
_EXPECTED_REPO_BASE="$(git -C "${SHELLSPEC_PROJECT_ROOT}" rev-parse --show-toplevel)/docs/.deckrd"

# _BOOTSTRAP_DOCS_DIR - DECKRD_DOCS_DIR resolved by bootstrap. Saved so After can restore the original value
_BOOTSTRAP_DOCS_DIR="${DECKRD_DOCS_DIR:-}"

# Functions

# _apply_env - set DECKRD_DOCS / DECKRD_DOCS_DIR to the precondition state of a case
#
# Some case checks that "unset" and "empty string" are not different inputs
# for resolve_deckrd_base, so both can be told apart through the arguments.
# Only the variable given $_UNSET is unset; the others are exported as is, even if empty.
#
# @arg $1 string  value for DECKRD_DOCS. Unset if $_UNSET
# @arg $2 string  value for DECKRD_DOCS_DIR. Unset if $_UNSET
# @return 0 always
_apply_env() {
  local _docs="$1" _docs_dir="$2"

  if [[ "$_docs" == "$_UNSET" ]]; then
    unset DECKRD_DOCS
  else
    export DECKRD_DOCS="$_docs"
  fi

  if [[ "$_docs_dir" == "$_UNSET" ]]; then
    unset DECKRD_DOCS_DIR
  else
    export DECKRD_DOCS_DIR="$_docs_dir"
  fi
}

# _restore_env - restore the env vars a case touched to their state right after bootstrap
#
# DECKRD_DOCS is never set by anyone, so unset is the original state.
# DECKRD_DOCS_DIR was exported by bootstrap, so it goes back to the saved value.
#
# @return 0 always
_restore_env() {
  unset DECKRD_DOCS
  export DECKRD_DOCS_DIR="$_BOOTSTRAP_DOCS_DIR"
}

# ============================================================================
# Tests
# ============================================================================

# DECKRD_BASE resolution in generate-doc.sh.
# Delegates to resolve_deckrd_docs_dir: DECKRD_DOCS -> DECKRD_DOCS_DIR -> docs/.deckrd under PROJECT_ROOT,
# with relative values anchored at PROJECT_ROOT.
# Each case changes only the env var state and checks which step the returned string came from.
Describe "T-SUB-RDB: generate-doc.sh resolve_deckrd_base"

  After "_restore_env"

  Describe "Given: DECKRD_DOCS and DECKRD_DOCS_DIR are set to different values"
    Before "_apply_env '$_SENTINEL_DOCS' '$_SENTINEL_DOCS_DIR'"

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-RDB-01: returns DECKRD_DOCS with top priority"
        When call resolve_deckrd_base
        The status should equal 0
        The output should equal "$_SENTINEL_DOCS"
        The stderr should be blank
      End
    End
  End

  Describe "Given: DECKRD_DOCS is unset and only DECKRD_DOCS_DIR is set"
    Before "_apply_env '$_UNSET' '$_SENTINEL_DOCS_DIR'"

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-RDB-02: returns DECKRD_DOCS_DIR"
        When call resolve_deckrd_base
        The status should equal 0
        The output should equal "$_SENTINEL_DOCS_DIR"
        The stderr should be blank
      End
    End
  End

  Describe "Given: both DECKRD_DOCS and DECKRD_DOCS_DIR are unset"
    Before "_apply_env '$_UNSET' '$_UNSET'"

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-RDB-03: returns docs/.deckrd under the repository root"
        When call resolve_deckrd_base
        The status should equal 0
        The output should equal "$_EXPECTED_REPO_BASE"
        The stderr should be blank
      End
    End
  End

  Describe "Given: DECKRD_DOCS is an empty string and DECKRD_DOCS_DIR is set"
    Before "_apply_env '' '$_SENTINEL_DOCS_DIR'"

    Describe "When: edge case"
      It "Then: [Edge] T-SUB-RDB-04: treats the empty string as unset and returns DECKRD_DOCS_DIR"
        When call resolve_deckrd_base
        The status should equal 0
        The output should equal "$_SENTINEL_DOCS_DIR"
        The stderr should be blank
      End
    End
  End

  Describe "Given: DECKRD_DOCS is a relative path"
    Before "_apply_env 'rel/docs' '$_UNSET'"

    Describe "When: edge case"
      It "Then: [Edge] T-SUB-RDB-05: returns it anchored at PROJECT_ROOT"
        When call resolve_deckrd_base
        The status should equal 0
        The output should equal "${PROJECT_ROOT}/rel/docs"
        The stderr should be blank
      End
    End
  End
End
