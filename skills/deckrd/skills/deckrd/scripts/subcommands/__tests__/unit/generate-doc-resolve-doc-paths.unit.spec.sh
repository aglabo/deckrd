#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-resolve-doc-paths.unit.spec.sh
# @(#) : ShellSpec tests for resolve_doc_paths in generate-doc.sh
#
# Unit test design:
#   - DECKRD_ASSETS_DIR uses the real value resolved by bootstrap.lib.sh as is.
#     The spec must not set it. Overriding it with a fixture would
#     let a resolution failure in generate-doc.sh slip through.
#   - Expected values are built from an oracle independent of the code under test. The helper's ASSETS_DIR
#     is derived from SHELLSPEC_PROJECT_ROOT and does not go through bootstrap,
#     so it is used for expectations. Building them from DECKRD_ASSETS_DIR
#     would be self-referential and could not detect an "existing but wrong path".
#   - T-SUB-GDAV statically inspects the source text of generate-doc.sh
#     and fails if the removed own definition or the suppress directive comes back.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2287

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# shellcheck source=../generate-doc.sh
. "${SUBCOMMANDS_DIR}/generate-doc.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# Functions

# _all_lines_are_existing_files - check that every stdin line is an existing file
#
# Takes the output of resolve_doc_paths (one path per line) and applies -f to each line.
# Fails when there are no lines (empty output must not count as "all lines exist").
# Also handles a last line without a trailing newline.
#
# @stdin  text with one path per line
# @return 0 every line is an existing file, 1 some line is missing / there are no lines
_all_lines_are_existing_files() {
  local _path
  local _count=0
  while IFS= read -r _path || [[ -n "$_path" ]]; do
    [[ -f "$_path" ]] || return 1
    _count=$((_count + 1))
  done
  [[ "$_count" -gt 0 ]]
}

# _source_has_pattern - check whether a regex appears in the generate-doc.sh source
#
# Shares the file read between the two static checks.
# The path is relative to SUBCOMMANDS_DIR.
#
# @arg $1 string pattern  regex passed to grep -E
# @stdout "found" if present, "absent" otherwise
# @return 0 always
_source_has_pattern() {
  local _pattern="$1"
  if grep -qE "$_pattern" "${SUBCOMMANDS_DIR}/generate-doc.sh"; then
    printf 'found\n'
  else
    printf 'absent\n'
  fi
}

# ============================================================================
# Tests
# ============================================================================

Describe "T-SUB-RDP: generate-doc.sh resolve_doc_paths"

  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "Given: the real asset tree resolved by bootstrap"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-RDP-01: requirements -> exit 0, returns existing prompt/template paths"
        When call resolve_doc_paths "requirements"
        The status should equal 0
        The lines of output should equal 2
        The line 1 of output should equal "${ASSETS_DIR}/prompts/requirements.prompt.md"
        The line 2 of output should equal "${ASSETS_DIR}/templates/requirements.template.md"
        The output should satisfy _all_lines_are_existing_files
        The stderr should be blank
      End
    End

    Describe "When: error case"
      It "Then: [Error] T-SUB-RDP-02: bogus -> exit 1, stderr has Prompt file not found and stdout is empty"
        When call resolve_doc_paths "bogus"
        The status should equal 1
        The output should be blank
        The stderr should include 'Error: Prompt file not found:'
      End
    End

    Describe "When: edge case"
      It "Then: [Edge] T-SUB-RDP-03: empty string -> exit 1, stderr has Prompt file not found and stdout is empty"
        When call resolve_doc_paths ""
        The status should equal 1
        The output should be blank
        The stderr should include 'Error: Prompt file not found:'
      End
    End
  End
End

Describe "T-SUB-GDAV: removal of the own DECKRD_ASSETS_DIR definition in generate-doc.sh"

  Describe "Given: the source text of the fixed generate-doc.sh"
    Describe "When: statically inspected"
      It "Then: [Normal] T-SUB-GDAV-01: generate-doc.sh does not define DECKRD_ASSETS_DIR itself"
        When call _source_has_pattern '^DECKRD_ASSETS_DIR='
        The output should equal "absent"
      End

      It "Then: [Normal] T-SUB-GDAV-02: generate-doc.sh has no SC2153 suppression"
        When call _source_has_pattern 'disable=SC2153'
        The output should equal "absent"
      End
    End
  End
End
