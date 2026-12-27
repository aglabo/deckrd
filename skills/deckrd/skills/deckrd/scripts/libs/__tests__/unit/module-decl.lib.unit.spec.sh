#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/module-decl.lib.unit.spec.sh
# @(#) : ShellSpec tests for module-decl.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- Test base ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- Target under test ---
Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/doc.lib.sh"

# --- Internal helpers ---

# Constants

# _MDL_SUFFIX - location of the declaration file relative to the <ns>/<mod> directory. Expected values are written without using the lib constant
_MDL_SUFFIX='workspaces/module/module.md'

# Functions

# _mdl_setup - create an empty temp directory and use a path under it as the docs root _MDL_DOCS
#   (the docs root itself is not created)
# @return 0 on success
_mdl_setup() {
  _MDL_TMPDIR="$(make_spec_tmpdir)"
  _MDL_DOCS="${_MDL_TMPDIR}/docs"
}

# _mdl_teardown - remove the temp directory created by _mdl_setup
# @return 0 always
_mdl_teardown() {
  [[ -n "${_MDL_TMPDIR:-}" && -d "$_MDL_TMPDIR" ]] && rm -rf "$_MDL_TMPDIR"
  unset _MDL_TMPDIR _MDL_DOCS
}

# _mdl_add_file - put a non-empty file under the docs root. Create the parent directory if missing
# Precondition: _mdl_setup has been called
# @arg $1 string path relative to the docs root
# @return 0 on success
_mdl_add_file() {
  local path="${_MDL_DOCS}/$1"
  mkdir -p "${path%/*}"
  printf -- '---\ntest_scope: SMP\n---\n' >"$path"
}

# _mdl_round_trip - resolve a reference to a path and derive the reference again from that path
# @arg $1 string docs root
# @arg $2 string module reference (<ns>/<mod>)
# @set _MODULE_FILE, _MODULE_REF
# @return 0 on success
_mdl_round_trip() {
  module_decl_file_of "$1" "$2"
  module_decl_ref_of "$1" "$_MODULE_FILE"
}

# --- Tests ---

Describe "doc.lib.sh (module-decl)"

  # List module declarations under the docs root
  Describe "T-LIB-MDLS: module_decl_list"
    Before "_mdl_setup"
    After "_mdl_teardown"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-MDLS-01: prints the declarations under workspaces/module as sorted full paths"
        _mdl_add_file "ns/beta/${_MDL_SUFFIX}"
        _mdl_add_file "ns/alpha/${_MDL_SUFFIX}"
        When call module_decl_list "$_MDL_DOCS"
        The status should be success
        The lines of output should equal 2
        The line 1 of output should equal "${_MDL_DOCS}/ns/alpha/${_MDL_SUFFIX}"
        The line 2 of output should equal "${_MDL_DOCS}/ns/beta/${_MDL_SUFFIX}"
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-MDLS-02: succeeds and prints nothing when the docs root is missing"
        When call module_decl_list "${_MDL_TMPDIR}/absent"
        The status should be success
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-MDLS-03: does not list the old layout <ns>/<mod>/module.md"
        _mdl_add_file "ns/legacy/module.md"
        When call module_decl_list "$_MDL_DOCS"
        The status should be success
        The output should equal ""
      End
    End

    Describe "When: the docs root is empty"
      It "Then: [Edge] T-LIB-MDLS-04: succeeds and prints nothing"
        When call module_decl_list ""
        The status should be success
        The output should equal ""
        The stderr should equal ""
      End
    End
  End

  # Derive the <ns>/<mod> reference from the path of a declaration file. The inverse of module_decl_file_of
  Describe "T-LIB-MDRF: module_decl_ref_of"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-MDRF-01: assigns <ns>/<mod> from the declaration file path to _MODULE_REF and prints nothing"
        When call module_decl_ref_of "/r/docs" "/r/docs/ns/alpha/${_MDL_SUFFIX}"
        The status should be success
        The output should equal ""
        The variable _MODULE_REF should equal "ns/alpha"
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-MDRF-02: for a path outside the docs root, strips only the suffix"
        When call module_decl_ref_of "/r/docs" "/other/ns/alpha/${_MDL_SUFFIX}"
        The status should be success
        The variable _MODULE_REF should equal "/other/ns/alpha"
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-MDRF-03: keeps a multi-level namespace"
        When call module_decl_ref_of "/r/docs" "/r/docs/ns/sub/alpha/${_MDL_SUFFIX}"
        The status should be success
        The variable _MODULE_REF should equal "ns/sub/alpha"
      End

      It "Then: [Edge] T-LIB-MDRF-04: strips a docs root that ends with a slash"
        When call module_decl_ref_of "/r/docs/" "/r/docs/ns/alpha/${_MDL_SUFFIX}"
        The status should be success
        The variable _MODULE_REF should equal "ns/alpha"
      End
    End
  End

  # Resolve a <ns>/<mod> reference to the path of a declaration file. The file need not exist
  Describe "T-LIB-MDFL: module_decl_file_of"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-MDFL-01: assigns the reference to _MODULE_FILE as a declaration file path and prints nothing"
        When call module_decl_file_of "/r/docs" "ns/alpha"
        The status should be success
        The output should equal ""
        The variable _MODULE_FILE should equal "/r/docs/ns/alpha/${_MDL_SUFFIX}"
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-MDFL-02: a reference without a declaration file still resolves a path and leaves no previous value"
        _MODULE_FILE="stale"
        When call module_decl_file_of "/r/docs" "ns/missing"
        The status should be success
        The variable _MODULE_FILE should equal "/r/docs/ns/missing/${_MDL_SUFFIX}"
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-MDFL-04: with a docs root containing spaces, a reference round-trips through the path"
        When call _mdl_round_trip "/r x/docs" "ns/alpha"
        The status should be success
        The variable _MODULE_REF should equal "ns/alpha"
      End
    End
  End
End
