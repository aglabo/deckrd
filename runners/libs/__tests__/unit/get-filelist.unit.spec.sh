#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/get-filelist.unit.spec.sh
# @(#) : BDD unit tests for get-filelist.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# get-filelist.unit.spec.sh - BDD spec for get-filelist.lib.sh and the rg stub helper

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# --- Internal helpers -------------------------------------------------------

# Creates the fixtures under _TEST_DIR.
#   .ignore             : allow-lists .hidden/ so rg lists it, as the repo's .gitignore does for .github/
#   .hidden/x/a.spec.sh : hidden path (rg output has no ./ prefix)
#   visible/b.spec.sh   : visible path (rg output gets ./ prefix)
_setup_env() {
  make_temp_dir _TEST_DIR || return 1
  mkdir -p "${_TEST_DIR}/.hidden/x" "${_TEST_DIR}/visible"
  printf '%s\n' '!.hidden/' > "${_TEST_DIR}/.ignore"
  : > "${_TEST_DIR}/.hidden/x/a.spec.sh"
  : > "${_TEST_DIR}/visible/b.spec.sh"
}

# Creates the fixtures under _TEST_DIR, without any .gitignore.
#   a.spec.sh, sub/b.spec.sh       : outside node_modules
#   node_modules/pkg/c.spec.sh     : directly under node_modules
#   sub/node_modules/pkg/d.spec.sh : under a nested node_modules
_setup_node_modules_env() {
  make_temp_dir _TEST_DIR || return 1
  mkdir -p "${_TEST_DIR}/node_modules/pkg" "${_TEST_DIR}/sub/node_modules/pkg"
  touch "${_TEST_DIR}/a.spec.sh" "${_TEST_DIR}/sub/b.spec.sh" \
    "${_TEST_DIR}/node_modules/pkg/c.spec.sh" "${_TEST_DIR}/sub/node_modules/pkg/d.spec.sh"
}

# Succeeds when rg is not installed (used by Skip)
_rg_missing() { ! command -v rg > /dev/null 2>&1; }

_GFL_LIB="${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# @description Create a search root holding one spec file under __tests__/unit
_gfl_setup() {
  _rgs_setup
  mkdir -p "${_RGS_TMP}/root/a/__tests__/unit"
  : > "${_RGS_TMP}/root/a/__tests__/unit/x.spec.sh"
}

# @description Run get_filelist in a subshell against the search root
# @arg $@ Arguments after the root, passed to get_filelist
_gfl_run() {
  (
    # shellcheck disable=SC1090
    . "$_GFL_LIB"
    get_filelist "${_RGS_TMP}/root" "$@"
  )
}

# @description Run get_filelist against an explicit root
# @arg $1 string Search root
# @arg $@ Arguments after the root, passed to get_filelist
_gfl_run_in_root() {
  (
    # shellcheck disable=SC1090
    . "$_GFL_LIB"
    get_filelist "$@"
  )
}

# @description Run get_filelist with a stub rg first on PATH
# @arg $1 string Body of the stub rg script
# @arg $@ Arguments after the root, passed to get_filelist
_gfl_run_stub() {
  _rgs_write_stub "$1"
  shift
  PATH="${_RGS_TMP}/bin:${PATH}" _gfl_run "$@"
}

# @description Run get_filelist with a PATH holding sed but no rg
# @arg $@ Arguments after the root, passed to get_filelist
_gfl_run_without_rg() {
  local __sed
  __sed="$(command -v sed)"
  mkdir -p "${_RGS_TMP}/no-bin"
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$__sed" > "${_RGS_TMP}/no-bin/sed"
  chmod +x "${_RGS_TMP}/no-bin/sed"
  PATH="${_RGS_TMP}/no-bin" _gfl_run "$@"
}

# @description Call _rgs_write_stub with _RGS_TMP pointing at a bad directory, then restore it
#   The bad value is a child of the real temp dir, so nothing outside it can be written.
# @arg $1 string missing (a nonexistent child dir) or empty (_RGS_TMP set to "")
# @stdout status=<N> created=<yes|no> (whether the child dir or an rg file appeared)
_gfl_probe_stub_guard() {
  local __base="$_RGS_TMP" __status=0 __created=no
  case "$1" in
    missing) _RGS_TMP="${__base}/missing" ;;
    empty) _RGS_TMP="" ;;
  esac
  (cd "$__base" && _rgs_write_stub 'exit 0') 2> /dev/null || __status=$?
  _RGS_TMP="$__base"
  [[ -e "${__base}/missing" || -e "${__base}/rg" || -e "${__base}/bin" ]] && __created=yes
  printf 'status=%s created=%s\n' "$__status" "$__created"
}

# @description Run get_filelist with a listing rg that succeeds and a sed stub that exits 1
# @arg $@ Arguments after the root, passed to get_filelist
_gfl_run_failing_sed() {
  _rgs_write_stub 'echo a/__tests__/unit/x.spec.sh'
  printf '#!/bin/sh\ncat > /dev/null\nexit 1\n' > "${_RGS_TMP}/bin/sed"
  chmod +x "${_RGS_TMP}/bin/sed"
  PATH="${_RGS_TMP}/bin:${PATH}" _gfl_run "$@"
}

# @description Create empty files under the search root
# @arg $@ Paths relative to the search root
_gfl_make_files() {
  local __f
  for __f in "$@"; do
    mkdir -p "$(dirname "${_RGS_TMP}/root/${__f}")"
    : > "${_RGS_TMP}/root/${__f}"
  done
}

# @description Run resolve_lint_filelist in a subshell, with the search root as the working directory
# @arg $@ Lint arguments, including '!' exclusions
# @stdout One LINT_FILES element per line
_gfl_run_excluding() {
  (
    cd "${_RGS_TMP}/root" || exit 99
    # shellcheck disable=SC1090
    . "$_GFL_LIB"
    resolve_lint_filelist '' "$@" || exit $?
    printf '%s\n' "${LINT_FILES[@]}"
  )
}

# @description Succeed when a backslash is not a path separator (anywhere but Windows)
_gfl_no_backslash_paths() {
  [[ ! -d "${_RGS_TMP}\root" ]]
}

# Stub rg prefix: the listing call (--files) succeeds with one path; the filter call falls through
_GFL_LISTING_OK='[[ $1 == --files ]] && { echo a/__tests__/unit/x.spec.sh; exit 0; }; '

# --- Test cases -------------------------------------------------------------

Describe 'T-LIB-GFL: get_filelist()'
  Before 'setup_temp_specs'
  After 'teardown_temp_specs'

  Describe 'When: Normal cases'
    It '[Normal] T-LIB-GFL-01: returns all spec files'
      When call get_filelist "$TEMP_DIR" "*.spec.sh"
      The output should include '.spec.sh'
      The status should be success
    End

    It '[Normal] T-LIB-GFL-02: output has no backslashes'
      When call get_filelist "$TEMP_DIR" "*.spec.sh"
      # shellcheck disable=SC1003
      The output should not include '\'
      The status should be success
    End

    It '[Normal] T-LIB-GFL-03: filters by plain string kv-store'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" "kv-store"
      The output should include 'kv-store'
      The output should not include 'args-normalize'
      The status should be success
    End

    It '[Normal] T-LIB-GFL-04: filters by glob init*'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" "init*"
      The output should include 'init'
      The status should be success
    End

    It '[Normal] T-LIB-GFL-05: restricts to runners/ directory'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" "runners/"
      The output should include 'runners/'
      The output should not include 'skills/'
      The status should be success
    End

    It '[Normal] T-LIB-GFL-06: restricts to runners/libs/__tests__/unit path'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" "runners/libs/__tests__/unit"
      The output should include '__tests__/unit'
      The output should not include 'integration'
      The status should be success
    End

    It '[Normal] T-LIB-GFL-07: restricts to __tests__/unit path filter'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" "__tests__/unit"
      The output should include '__tests__/unit'
      The output should not include 'integration'
      The status should be success
    End

    It '[Normal] T-LIB-GFL-08: combines runners/ + kv-store'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" "runners/" "kv-store"
      The output should include 'kv-store'
      The output should not include 'skills/'
      The status should be success
    End

    # Only these examples use the _TEST_DIR fixture tree
    Describe 'Fixture: hidden/visible tree'
      Before '_setup_env'
      After 'remove_temp_dir _TEST_DIR'

      It '[Normal] T-LIB-GFL-09: filter "./.hidden/x" -> ".hidden/x/a.spec.sh"'
        When call get_filelist "${_TEST_DIR}" "*.spec.sh" "./.hidden/x"
        The output should equal ".hidden/x/a.spec.sh"
      End

      It '[Normal] T-LIB-GFL-10: filter "./visible" -> "./visible/b.spec.sh"'
        When call get_filelist "${_TEST_DIR}" "*.spec.sh" "./visible"
        The output should equal "./visible/b.spec.sh"
      End

      It '[Normal] T-LIB-GFL-11: filter ".hidden/x" -> ".hidden/x/a.spec.sh"'
        When call get_filelist "${_TEST_DIR}" "*.spec.sh" ".hidden/x"
        The output should equal ".hidden/x/a.spec.sh"
      End
    End
  End

  Describe 'When: Edge cases'
    It '[Edge] T-LIB-GFL-12: handles backslash dir_filter'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" 'runners\libs\__tests__\unit'
      The output should include '__tests__/unit'
      The output should not include 'integration'
      The status should be success
    End

    It '[Edge] T-LIB-GFL-13: returns empty for nonexistent filter'
      When call get_filelist "$TEMP_DIR" "*.spec.sh" "nonexistent-filter-xyz"
      The output should equal ''
      The status should be success
    End

    Describe 'Fixture: node_modules tree'
      Skip if 'rg is not installed' _rg_missing
      Before '_setup_node_modules_env'
      After 'remove_temp_dir _TEST_DIR'

      # The order of the files is not part of the contract, so it is not asserted
      It '[Edge] T-LIB-GFL-14: omits files under direct and nested node_modules without .gitignore'
        When call get_filelist "${_TEST_DIR}" "*.spec.sh"
        The output should include './a.spec.sh'
        The output should include './sub/b.spec.sh'
        The lines of output should equal 2
        The status should be success
      End
    End
  End

  # Exit status contract of get_filelist(), observed with a real or stubbed rg
  Describe 'Fixture: single spec tree'
    BeforeEach '_gfl_setup'
    AfterEach '_rgs_teardown'

    Describe "Given: a search root with one spec file"
      Describe "When: rg finds the spec file"
        Describe "Then: [T-01-01-01] - the file is listed with exit 0"
          It "[Normal] T-LIB-GFL-15: the spec file is printed ./-prefixed"
            When call _gfl_run "*.spec.sh"
            The status should be success
            The output should eq "./a/__tests__/unit/x.spec.sh"
          End
        End
      End

      Describe "When: the listing rg exits 2"
        Describe "Then: [T-01-02-01] - get_filelist fails with an error"
          It "[Error] T-LIB-GFL-16: non-zero status, empty stdout, Error: on stderr"
            When call _gfl_run_stub 'exit 2' "*.spec.sh"
            The status should be failure
            The output should eq ""
            The error should include "Error:"
          End
        End
      End

      Describe "When: the filter rg exits 2 after a successful listing"
        Describe "Then: [T-01-02-02] - get_filelist fails with an error"
          It "[Error] T-LIB-GFL-17: non-zero status, empty stdout, Error: on stderr"
            When call _gfl_run_stub "${_GFL_LISTING_OK}exit 2" "*.spec.sh" "[/]__tests__/"
            The status should be failure
            The output should eq ""
            The error should include "Error:"
          End
        End
      End

      Describe "When: rg is not on PATH"
        Describe "Then: [T-01-02-03] - get_filelist fails with an error"
          It "[Error] T-LIB-GFL-18: non-zero status, empty stdout, Error: on stderr"
            When call _gfl_run_without_rg "*.spec.sh"
            The status should be failure
            The output should eq ""
            The error should include "Error:"
          End
        End
      End

      Describe "When: the listing rg exits 1 (no match)"
        Describe "Then: [T-01-03-01] - get_filelist succeeds with empty output"
          It "[Edge] T-LIB-GFL-19: exit 0, empty stdout"
            When call _gfl_run_stub 'exit 1' "*.spec.sh"
            The status should be success
            The output should eq ""
          End
        End
      End

      Describe "When: the filter rg exits 1 (no match) after a successful listing"
        Describe "Then: [T-01-03-02] - get_filelist succeeds with empty output"
          It "[Edge] T-LIB-GFL-20: exit 0, empty stdout"
            When call _gfl_run_stub "${_GFL_LISTING_OK}exit 1" "*.spec.sh" "[/]__tests__/"
            The status should be success
            The output should eq ""
          End
        End
      End

      Describe "When: the search root does not exist"
        Describe "Then: [T-01-02-04] - get_filelist fails with an error naming the root"
          It "[Error] T-LIB-GFL-21: non-zero status, empty stdout, Error: naming the root on stderr"
            When call _gfl_run_in_root "${_RGS_TMP}/no-such-root" "*.spec.sh"
            The status should be failure
            The output should eq ""
            The error should include "Error:"
            The error should include "no-such-root"
          End
        End
      End

      Describe "When: the listing succeeds but sed exits 1"
        Describe "Then: [T-01-02-05] - get_filelist fails with an error"
          It "[Error] T-LIB-GFL-22: non-zero status, empty stdout, Error: on stderr"
            When call _gfl_run_failing_sed "*.spec.sh"
            The status should be failure
            The output should eq ""
            The error should include "Error:"
          End
        End
      End
    End
  End
End

# --- Argument normalization -------------------------------------------------

Describe 'T-LIB-ATF: args_to_filter()'
  Describe 'When: Normal cases'
    It '[Normal] T-LIB-ATF-01: converts trailing wildcard init* to init.*'
      When call args_to_filter "init*"
      The output should equal "init.*"
      The status should be success
    End

    It '[Normal] T-LIB-ATF-02: converts single-char wildcard init? to init.'
      When call args_to_filter "init?"
      The output should equal "init."
      The status should be success
    End

    It '[Normal] T-LIB-ATF-03: returns kv-store unchanged (no glob)'
      When call args_to_filter "kv-store"
      The output should equal "kv-store"
      The status should be success
    End

    It '[Normal] T-LIB-ATF-04: converts path with wildcard unit/init* to unit/init.*'
      When call args_to_filter "unit/init*"
      The output should equal "unit/init.*"
      The status should be success
    End
  End
End

Describe 'normalize_path()'
  Describe 'T-LIB-NP: backslash to forward slash conversion'
    Describe 'When: Normal cases'
      It '[Normal] T-LIB-NP-01: converts backslash separator to forward slash'
        When call normalize_path 'runners\libs\tests'
        The output should equal 'runners/libs/tests'
        The status should be success
      End

      It '[Normal] T-LIB-NP-02: converts spec file path with multiple backslashes'
        When call normalize_path 'runners\libs\tests\unit\kv-store.spec.sh'
        The output should equal 'runners/libs/tests/unit/kv-store.spec.sh'
        The status should be success
      End
    End

    Describe 'When: Edge cases'
      It '[Edge] T-LIB-NP-03: leaves forward slash path unchanged'
        When call normalize_path 'runners/libs/tests'
        The output should equal 'runners/libs/tests'
        The status should be success
      End

      It '[Edge] T-LIB-NP-04: leaves plain filename unchanged'
        When call normalize_path 'kv-store.spec.sh'
        The output should equal 'kv-store.spec.sh'
        The status should be success
      End
    End
  End
End

Describe 'T-LIB-IGP: is_glob_pattern()'
  Describe 'When: Normal cases'
    It '[Normal] T-LIB-IGP-01: returns success for trailing wildcard init*'
      When call is_glob_pattern 'init*'
      The status should be success
    End

    It '[Normal] T-LIB-IGP-02: returns success for single-char wildcard init?'
      When call is_glob_pattern 'init?'
      The status should be success
    End

    It '[Normal] T-LIB-IGP-03: returns success for path with wildcard unit/init*'
      When call is_glob_pattern 'unit/init*'
      The status should be success
    End
  End

  Describe 'When: Error cases'
    It '[Error] T-LIB-IGP-04: returns failure for plain name kv-store'
      When call is_glob_pattern 'kv-store'
      The status should be failure
    End

    It '[Error] T-LIB-IGP-05: returns failure for full file path without glob'
      When call is_glob_pattern 'runners/libs/tests/unit/kv-store.spec.sh'
      The status should be failure
    End
  End
End

#
# Guard of the rg stub writer in runners/__tests__/spec_helper.sh:
# a bad _RGS_TMP must never make it write outside its temp dir.
#
Describe 'T-LIB-RGS: _rgs_write_stub()'
  BeforeEach '_rgs_setup'
  AfterEach '_rgs_teardown'

  Describe "Given: an unusable _RGS_TMP"
    Describe "When: _RGS_TMP names a directory that does not exist"
      Describe "Then: [T-01-04-01] - _rgs_write_stub refuses and creates nothing"
        It "[Error] T-LIB-RGS-01: non-zero status, the missing directory is not created"
          When call _gfl_probe_stub_guard missing
          The output should eq "status=1 created=no"
        End
      End
    End

    Describe "When: _RGS_TMP is empty"
      Describe "Then: [T-01-04-02] - _rgs_write_stub refuses and creates nothing"
        It "[Error] T-LIB-RGS-02: non-zero status, no rg or bin appears in the temp dir"
          When call _gfl_probe_stub_guard empty
          The output should eq "status=1 created=no"
        End
      End
    End
  End
End

# @description Create a git work tree as the search root; ignored.md is gitignored
_rlf_setup() {
  _rgs_setup
  _gfl_make_files README.md CHANGELOG.md docs/guide.md ignored.md .git/.keep
  echo ignored.md > "${_RGS_TMP}/root/.gitignore"
}

# @description Run resolve_lint_filelist in a subshell, with the search root as the working directory
# @arg $1 string Space-separated options that take a value
# @arg $@ Lint arguments
# @stdout One "option: <arg>" line per LINT_OPTIONS element, then one "file: <path>" line per LINT_FILES element
_rlf_run_with() {
  (
    cd "${_RGS_TMP}/root" || exit 99
    # the runners call it under these options
    set -euo pipefail
    # shellcheck disable=SC1090
    . "$_GFL_LIB"
    resolve_lint_filelist "$@" || exit $?
    local __e
    for __e in ${LINT_OPTIONS[@]+"${LINT_OPTIONS[@]}"}; do printf 'option: %s\n' "$__e"; done
    for __e in ${LINT_FILES[@]+"${LINT_FILES[@]}"}; do printf 'file: %s\n' "$__e"; done
  )
}

# @description Run resolve_lint_filelist with no value-taking options
# @arg $@ Lint arguments
_rlf_run() {
  _rlf_run_with '' "$@"
}

#
# Resolves lint runner arguments (files, directories, globs, '!' exclusions) into LINT_FILES.
#
Describe 'T-LIB-RLF: resolve_lint_filelist()'
  AfterEach '_rgs_teardown'

  # A search root without a git work tree of its own
  Describe 'Fixture: plain search root'
    BeforeEach '_gfl_setup'

    Describe "Given: a search root with markdown files (T-01-05-02)"
      Describe "When: resolve_lint_filelist is called with **/*.md !CHANGELOG.md"
        Describe "Then: [T-01-05-02] - a same-named file in a subdirectory is kept"
          It "[Edge] T-LIB-RLF-44: a same-named file in a subdirectory is kept"
            _gfl_make_files README.md CHANGELOG.md sub/CHANGELOG.md
            When call _gfl_run_excluding '**/*.md' '!CHANGELOG.md'
            The status should be success
            The line 1 of output should eq "./README.md"
            The line 2 of output should eq "./sub/CHANGELOG.md"
            The lines of output should eq 2
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-05-03)"
      Describe "When: resolve_lint_filelist is called with **/*.md !(CHANGELOG|HISTORY)*.md"
        Describe "Then: [T-01-05-03] - every alternative of the group is excluded"
          It "[Normal] T-LIB-RLF-45: every alternative of the group is excluded"
            _gfl_make_files README.md CHANGELOG.md CHANGELOG-old.md HISTORY.md
            When call _gfl_run_excluding '**/*.md' '!(CHANGELOG|HISTORY)*.md'
            The status should be success
            The output should eq "./README.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-05-05)"
      Describe "When: resolve_lint_filelist is called with docs README.md !docs/CHANGELOG.md"
        Describe "Then: [T-01-05-05] - the files of the directory and the named file are listed"
          It "[Normal] T-LIB-RLF-46: the files of the directory and the named file are listed"
            _gfl_make_files README.md docs/guide.md docs/sub/deep.md docs/CHANGELOG.md
            When call _gfl_run_excluding docs README.md '!docs/CHANGELOG.md'
            The status should be success
            The line 1 of output should eq "./README.md"
            The line 2 of output should eq "./docs/guide.md"
            The line 3 of output should eq "./docs/sub/deep.md"
            The lines of output should eq 3
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-05-06)"
      Describe "When: resolve_lint_filelist is called with *.md !CHANGELOG.md"
        Describe "Then: [T-01-05-06] - files in subdirectories are not matched"
          It "[Edge] T-LIB-RLF-47: files in subdirectories are not matched"
            _gfl_make_files README.md CHANGELOG.md docs/guide.md
            When call _gfl_run_excluding '*.md' '!CHANGELOG.md'
            The status should be success
            The output should eq "./README.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-05-08)"
      # @description Run resolve_lint_filelist on a named file with a stub rg first on PATH
      # @arg $1 string Body of the stub rg script
      _gfl_run_excluding_stub() {
        _gfl_make_files README.md
        _rgs_write_stub "$1"
        PATH="${_RGS_TMP}/bin:${PATH}" _gfl_run_excluding README.md '!CHANGELOG.md'
      }

      Describe "When: the exclusion walk rg exits 2"
        Describe "Then: [T-01-05-08] - resolve_lint_filelist fails with rg's status"
          It "[Error] T-LIB-RLF-48: exit 2, empty stdout, Error: on stderr"
            When call _gfl_run_excluding_stub 'exit 2'
            The status should eq 2
            The output should eq ""
            The error should include "Error:"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-01)"
      Describe "When: resolve_lint_filelist is called with a&b !CHANGELOG.md"
        Describe "Then: [T-01-07-01] - the files of a directory named a&b are listed"
          It "[Edge] T-LIB-RLF-49: the files of a directory named a&b are listed"
            _gfl_make_files 'a&b/guide.md'
            When call _gfl_run_excluding 'a&b' '!CHANGELOG.md'
            The status should be success
            The output should eq "./a&b/guide.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-02)"
      Describe "When: resolve_lint_filelist is called with a|b !CHANGELOG.md"
        Describe "Then: [T-01-07-02] - the files of a directory named a|b are listed"
          It "[Edge] T-LIB-RLF-50: the files of a directory named a|b are listed"
            _gfl_make_files 'a|b/guide.md'
            When call _gfl_run_excluding 'a|b' '!CHANGELOG.md'
            The status should be success
            The output should eq "./a|b/guide.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-03)"
      Describe "When: resolve_lint_filelist is called with docs// !CHANGELOG.md"
        Describe "Then: [T-01-07-03] - the files of the directory are listed"
          It "[Edge] T-LIB-RLF-51: the files of the directory are listed"
            _gfl_make_files docs/guide.md
            When call _gfl_run_excluding docs// '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-04)"
      Describe "When: resolve_lint_filelist is called with docs\sub !CHANGELOG.md"
        Describe "Then: [T-01-07-04] - the files of the directory are listed"
          It "[Edge] T-LIB-RLF-52: the files of the directory are listed"
            _gfl_make_files docs/sub/deep.md
            Skip if 'backslash is not a path separator' _gfl_no_backslash_paths
            When call _gfl_run_excluding 'docs\sub' '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/sub/deep.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-05)"
      Describe "When: resolve_lint_filelist is called with docs\guide.md !CHANGELOG.md"
        Describe "Then: [T-01-07-05] - the named file is listed"
          It "[Edge] T-LIB-RLF-53: the named file is listed"
            _gfl_make_files docs/guide.md
            Skip if 'backslash is not a path separator' _gfl_no_backslash_paths
            When call _gfl_run_excluding 'docs\guide.md' '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-06)"
      Describe "When: resolve_lint_filelist is called with docs//guide.md !CHANGELOG.md"
        Describe "Then: [T-01-07-06] - the named file is listed"
          It "[Edge] T-LIB-RLF-54: the named file is listed"
            _gfl_make_files docs/guide.md
            When call _gfl_run_excluding docs//guide.md '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-07)"
      Describe "When: resolve_lint_filelist is called with docs/./guide.md !CHANGELOG.md"
        Describe "Then: [T-01-07-07] - the named file is listed"
          It "[Edge] T-LIB-RLF-55: the named file is listed"
            _gfl_make_files docs/guide.md
            When call _gfl_run_excluding docs/./guide.md '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-08)"
      Describe "When: resolve_lint_filelist is called with readme.md !CHANGELOG.md"
        Describe "Then: [T-01-07-08] - exit non-zero with an Error: naming the argument"
          It "[Error] T-LIB-RLF-56: exit non-zero with an Error: naming the argument"
            _gfl_make_files README.md
            When call _gfl_run_excluding readme.md '!CHANGELOG.md'
            The status should be failure
            The output should eq ''
            The error should eq 'Error: path not found: readme.md'
          End
        End
      End
    End
    Describe "Given: a named file that rg lists under another spelling (T-01-07-10)"
      # @description Run resolve_lint_filelist on readme.md with a stub rg that lists README.md,
      #   which is what a case-insensitive file system gives: -f succeeds, the listing differs
      _gfl_run_excluding_case_variant() {
        _gfl_make_files readme.md
        _rgs_write_stub 'echo README.md'
        PATH="${_RGS_TMP}/bin:${PATH}" _gfl_run_excluding readme.md '!CHANGELOG.md'
      }

      Describe "When: the file exists as named but the listing spells it differently"
        Describe "Then: [T-01-07-10] - it fails instead of dropping the file"
          It "[Error] T-LIB-RLF-57: exit non-zero with an Error: naming the file"
            When call _gfl_run_excluding_case_variant
            The status should be failure
            The output should eq ""
            The error should eq "Error: file cannot be matched against '!' exclusions: readme.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-11)"
      Describe "When: resolve_lint_filelist is called with ignored.md README.md !CHANGELOG.md"
        Describe "Then: [T-01-07-11] - the gitignored named file is listed"
          It "[Edge] T-LIB-RLF-58: the gitignored named file is listed"
            _gfl_make_files README.md ignored.md .git/.keep; echo ignored.md > "${_RGS_TMP}/root/.gitignore"
            When call _gfl_run_excluding ignored.md README.md '!CHANGELOG.md'
            The status should be success
            The line 1 of output should eq "./README.md"
            The line 2 of output should eq "./ignored.md"
            The lines of output should eq 2
          End
        End
      End
    End
    Describe "Given: a search root with markdown files and a broken sort (T-01-07-12)"
      # @description Run resolve_lint_filelist with a sort stub that exits 3 first on PATH
      _gfl_run_excluding_failing_sort() {
        _gfl_make_files README.md
        mkdir -p "${_RGS_TMP}/sortbin"
        printf '#!/bin/sh\ncat > /dev/null\nexit 3\n' > "${_RGS_TMP}/sortbin/sort"
        chmod +x "${_RGS_TMP}/sortbin/sort"
        PATH="${_RGS_TMP}/sortbin:${PATH}" _gfl_run_excluding README.md '!CHANGELOG.md'
      }

      Describe "When: sort exits 3"
        Describe "Then: [T-01-07-12] - resolve_lint_filelist fails with sort's status"
          It "[Error] T-LIB-RLF-59: exit 3, empty stdout"
            When call _gfl_run_excluding_failing_sort
            The status should eq 3
            The output should eq ""
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-07-13)"
      Describe "When: resolve_lint_filelist is called with ./ !CHANGELOG.md"
        Describe "Then: [T-01-07-13] - the files under the working directory are listed"
          It "[Edge] T-LIB-RLF-60: the files under the working directory are listed"
            _gfl_make_files README.md CHANGELOG.md
            When call _gfl_run_excluding ./ '!CHANGELOG.md'
            The status should be success
            The output should eq "./README.md"
          End
        End
      End
    End
    Describe "Given: a search root with a markdown file under node_modules (T-01-08-01)"
      # @description Run resolve_lint_filelist with a pass-through rg that records
      #   what the --no-ignore walks list, then print the distinct recorded paths
      # @arg $1 string A file to create besides README.md, relative to the search root
      # @stdout The result of resolve_lint_filelist, then one "walked: <path>" line per recorded path
      _gfl_run_excluding_recording_walks() {
        _gfl_make_files README.md "$1"
        local __rg __log="${_RGS_TMP}/walked.txt"
        __rg="$(command -v rg)"
        _rgs_write_stub "out=\$('${__rg}' \"\$@\"); rc=\$?
case \" \$* \" in *' --no-ignore '*) printf '%s\\n' \"\$out\" >> '${__log}' ;; esac
printf '%s\\n' \"\$out\"
exit \$rc"
        PATH="${_RGS_TMP}/bin:${PATH}" _gfl_run_excluding README.md '!CHANGELOG.md' || return $?
        LC_ALL=C sort -u "$__log" | while IFS= read -r __line; do
          printf 'walked: %s\n' "$__line"
        done
      }

      Describe "When: a named file outside node_modules is resolved"
        Describe "Then: [T-01-08-01] - the walks do not enter node_modules"
          It "[Edge] T-LIB-RLF-61: nothing under node_modules/ is listed"
            When call _gfl_run_excluding_recording_walks node_modules/pkg/index.md
            The status should be success
            The output should eq "./README.md
walked: README.md
walked: a/__tests__/unit/x.spec.sh"
          End
        End
      End

      Describe "When: a named file outside .git is resolved"
        Describe "Then: [T-01-08-02] - the walks do not enter .git"
          It "[Edge] T-LIB-RLF-62: nothing under .git/ is listed"
            When call _gfl_run_excluding_recording_walks .git/notes/note.md
            The status should be success
            The output should eq "./README.md
walked: README.md
walked: a/__tests__/unit/x.spec.sh"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-08-03)"
      Describe "When: resolve_lint_filelist is called with node_modules/pkg/index.md README.md !CHANGELOG.md"
        Describe "Then: [T-01-08-03] - exit non-zero with an Error: naming the file"
          It "[Error] T-LIB-RLF-63: exit non-zero with an Error: naming the file"
            _gfl_make_files README.md node_modules/pkg/index.md
            When call _gfl_run_excluding node_modules/pkg/index.md README.md '!CHANGELOG.md'
            The status should be failure
            The output should eq ''
            The error should eq "Error: file cannot be matched against '!' exclusions: node_modules/pkg/index.md"
          End
        End
      End
    End
    Describe "Given: a search root with markdown files (T-01-08-04)"
      Describe "When: resolve_lint_filelist is called with .git/notes/note.md README.md !CHANGELOG.md"
        Describe "Then: [T-01-08-04] - exit non-zero with an Error: naming the file"
          It "[Error] T-LIB-RLF-64: exit non-zero with an Error: naming the file"
            _gfl_make_files README.md .git/notes/note.md
            When call _gfl_run_excluding .git/notes/note.md README.md '!CHANGELOG.md'
            The status should be failure
            The output should eq ''
            The error should eq "Error: file cannot be matched against '!' exclusions: .git/notes/note.md"
          End
        End
      End
    End
  End

  # A search root that is a git work tree with a gitignored file
  Describe 'Fixture: git work tree'
    BeforeEach '_rlf_setup'

    Describe "Given: a git work tree with markdown files, one gitignored"
      Describe "When: no argument is given"
        Describe "Then: [T-71-01-01] - the default glob is listed without the gitignored file"
          It "[Normal] T-LIB-RLF-01: the files matching **/*.md that git does not ignore"
            When call _rlf_run
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: an rg that fails when MSYS may rewrite its arguments"
      Describe "When: no argument is given"
        Describe "Then: [T-71-01-01] - every rg call with a '/' argument disables the rewriting"
          It "[Edge] T-LIB-RLF-28: --path-separator is passed with MSYS2_ARG_CONV_EXCL set"
            _rgs_write_stub "case \" \$* \" in
  *' --path-separator '*) [ \"\${MSYS2_ARG_CONV_EXCL:-}\" = '*' ] || exit 2 ;;
esac
exec '$(command -v rg)' \"\$@\""
            PATH="${_RGS_TMP}/bin:${PATH}"
            When call _rlf_run
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a git work tree with markdown files and an exclusion"
      Describe "When: only an exclusion is given"
        Describe "Then: [T-71-01-02] - it is subtracted from the default glob"
          It "[Normal] T-LIB-RLF-02: the default glob's files without the excluded one"
            When call _rlf_run '!CHANGELOG.md'
            The status should be success
            The output should eq "file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a git work tree with markdown files and a glob"
      Describe "When: the glob matches a gitignored file"
        Describe "Then: [T-71-01-03] - the gitignored file is not listed"
          It "[Normal] T-LIB-RLF-03: the files of the glob that git does not ignore"
            When call _rlf_run '*.md'
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md"
          End
        End
      End
    End
    Describe "Given: a git work tree with a directory holding md, txt and a gitignored md"
      Describe "When: the directory is named"
        Describe "Then: [T-71-01-04] - only its md files that git does not ignore are listed"
          It "[Normal] T-LIB-RLF-04: docs/guide.md only"
            _gfl_make_files docs/note.txt docs/ignored.md
            When call _rlf_run docs
            The status should be success
            The output should eq "file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a git work tree as the working directory"
      Describe "When: '.' is named"
        Describe "Then: [T-71-01-05] - it is listed as a directory"
          It "[Normal] T-LIB-RLF-05: the md files under the working directory that git does not ignore"
            When call _rlf_run .
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and a directly named gitignored file"
      Describe "When: the file is named without an exclusion"
        Describe "Then: [T-71-02-01] - the file is listed as named"
          It "[Normal] T-LIB-RLF-06: ignored.md"
            When call _rlf_run ignored.md
            The status should be success
            The output should eq "file: ignored.md"
          End
        End
      End
    End
    Describe "Given: a git work tree, named files and an exclusion matching one"
      Describe "When: the exclusion matches the gitignored named file"
        Describe "Then: [T-71-02-02] - only that file is dropped"
          It "[Normal] T-LIB-RLF-07: README.md is left"
            When call _rlf_run ignored.md README.md '!ignored.md'
            The status should be success
            The output should eq "file: ./README.md"
          End
        End
      End
    End
    Describe "Given: a git work tree, a gitignored named file and a glob"
      Describe "When: the file and the glob are given together"
        Describe "Then: [T-71-02-03] - the union is listed"
          It "[Normal] T-LIB-RLF-08: the named file, then the files of the glob"
            When call _rlf_run ignored.md 'docs/*.md'
            The status should be success
            The output should eq "file: ignored.md
file: ./docs/guide.md"
          End

          It "[Edge] T-LIB-RLF-09: a named file that the glob also matches is listed once, as named"
            When call _rlf_run README.md '*.md'
            The status should be success
            The output should eq "file: README.md
file: ./CHANGELOG.md"
          End
        End
      End
    End
    Describe "Given: a git work tree, an option and an exclusion"
      Describe "When: --fix is given with the exclusion"
        Describe "Then: [T-71-03-01] - the option is kept apart and the exclusion applies"
          It "[Normal] T-LIB-RLF-10: --fix in LINT_OPTIONS, the surviving files in LINT_FILES"
            When call _rlf_run --fix '!CHANGELOG.md'
            The status should be success
            The output should eq "option: --fix
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and an option that takes a value"
      Describe "When: --format json is given with a named file"
        Describe "Then: [T-71-03-02] - the value stays with its option"
          It "[Normal] T-LIB-RLF-11: json is not resolved as a path"
            When call _rlf_run_with '--format' --format json README.md
            The status should be success
            The error should eq ''
            The output should eq "option: --format
option: json
file: README.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and a path that does not exist"
      Describe "When: the path is not a glob"
        Describe "Then: [T-71-04-01] - it fails naming the path"
          It "[Error] T-LIB-RLF-14: exit 1 with a path-not-found message"
            When call _rlf_run missing.md
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: path not found: missing.md'
          End
        End
      End
    End
    Describe "Given: a git work tree and an empty argument"
      Describe "When: the path is the empty string"
        Describe "Then: [T-71-04-02] - it fails as a nonexistent path"
          It "[Error] T-LIB-RLF-15: exit 1 with an empty path in the message"
            When call _rlf_run ''
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: path not found: '
          End
        End
      End
    End
    Describe "Given: a git work tree and an exclusion matching every named file"
      Describe "When: nothing survives the exclusion"
        Describe "Then: [T-71-04-03] - it fails"
          It "[Error] T-LIB-RLF-16: exit 1 with a no-files message"
            When call _rlf_run README.md '!README.md'
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: no files to lint'
          End
        End
      End
    End
    Describe "Given: a git work tree and a glob that matches nothing"
      Describe "When: no exclusion is given"
        Describe "Then: [T-71-04-04] - it fails"
          It "[Error] T-LIB-RLF-17: exit 1 with a no-files message"
            When call _rlf_run 'nomatch-*.md'
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: no files to lint'
          End
        End
      End
    End
    # @description Run resolve_lint_filelist with a stub rg that exits 2 first on PATH
    # @arg $@ Lint arguments
    _rlf_run_rg_fails() {
      _rgs_write_stub 'exit 2'
      PATH="${_RGS_TMP}/bin:${PATH}" _rlf_run "$@"
    }

    Describe "Given: an rg that fails, a glob and an exclusion"
      Describe "When: the glob is resolved with the exclusion"
        Describe "Then: [T-71-04-05] - rg's failure is propagated"
          It "[Error] T-LIB-RLF-18: exit 2 with an Error: line"
            When call _rlf_run_rg_fails '*.md' '!CHANGELOG.md'
            The status should eq 2
            The output should eq ''
            The error should start with 'Error: rg --files'
          End

          It "[Error] T-LIB-RLF-19: exit 2 when only the exclusion walk fails"
            _rgs_write_stub "case \" \$* \" in *' !/CHANGELOG.md '*) exit 2 ;; esac
exec '$(command -v rg)' \"\$@\""
            PATH="${_RGS_TMP}/bin:${PATH}"
            When call _rlf_run '*.md' '!CHANGELOG.md'
            The status should eq 2
            The output should eq ''
            The error should eq 'Error: rg --files with exclusions failed (exit 2)'
          End
        End
      End
    End
    Describe "Given: an rg that fails and a glob"
      Describe "When: the glob is resolved without an exclusion"
        Describe "Then: [T-71-04-06] - rg's failure is propagated"
          It "[Error] T-LIB-RLF-20: exit 2 with an Error: line"
            When call _rlf_run_rg_fails '*.md'
            The status should eq 2
            The output should eq ''
            The error should start with 'Error: rg --files'
          End
        End
      End
    End
    Describe "Given: a git work tree, a named symlink and an exclusion"
      Describe "When: the exclusion does not match the symlink"
        Describe "Then: [T-71-04-07] - it fails instead of dropping the symlink"
          It "[Error] T-LIB-RLF-21: exit 1 with an Error: naming the symlink"
            ln -s README.md "${_RGS_TMP}/root/link.md"
            Skip if 'symlinks cannot be created' [ ! -L "${_RGS_TMP}/root/link.md" ]
            When call _rlf_run README.md link.md '!CHANGELOG.md'
            The status should eq 1
            The output should eq ''
            The error should eq "Error: file cannot be matched against '!' exclusions: link.md"
          End

          It "[Error] T-LIB-RLF-22: exit 1 for a named file outside the working directory"
            _gfl_make_files ../outside.md
            When call _rlf_run README.md ../outside.md '!CHANGELOG.md'
            The status should eq 1
            The output should eq ''
            The error should eq "Error: path outside the working directory cannot be combined with '!' exclusions: ../outside.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and a file outside it"
      Describe "When: the outside file is named without an exclusion"
        Describe "Then: [T-71-05-01] - the file is listed as named"
          It "[Edge] T-LIB-RLF-23: ../outside.md"
            _gfl_make_files ../outside.md
            When call _rlf_run ../outside.md
            The status should be success
            The output should eq "file: ../outside.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and a file named by its absolute path"
      Describe "When: the absolute path is named without an exclusion"
        Describe "Then: [T-71-05-02] - the file is listed as named"
          It "[Edge] T-LIB-RLF-24: the absolute path, unchanged"
            When call _rlf_run "${_RGS_TMP}/root/README.md"
            The status should be success
            The output should eq "file: ${_RGS_TMP}/root/README.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and a symlink to a markdown file"
      Describe "When: the symlink is named without an exclusion"
        Describe "Then: [T-71-05-03] - the symlink is listed as named"
          It "[Edge] T-LIB-RLF-25: link.md"
            ln -s README.md "${_RGS_TMP}/root/link.md"
            Skip if 'symlinks cannot be created' [ ! -L "${_RGS_TMP}/root/link.md" ]
            When call _rlf_run link.md
            The status should be success
            The output should eq "file: link.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and a file under node_modules"
      Describe "When: the file is named without an exclusion"
        Describe "Then: [T-71-05-04] - the file is listed as named"
          It "[Edge] T-LIB-RLF-26: node_modules/pkg/index.md"
            _gfl_make_files node_modules/pkg/index.md
            When call _rlf_run node_modules/pkg/index.md
            The status should be success
            The output should eq "file: node_modules/pkg/index.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and stdin as the target"
      Describe "When: '-' is given"
        Describe "Then: [T-71-05-05] - it is passed through without resolution"
          It "[Edge] T-LIB-RLF-27: '-' only, no default glob"
            When call _rlf_run -
            The status should be success
            The output should eq "file: -"
          End
        End
      End
    End
    Describe "Given: a directory that rg lists under another spelling"
      # @description Run resolve_lint_filelist on DOCS with an rg that lists it only as docs/,
      #   which is what a case-insensitive file system gives
      _rlf_run_case_variant_dir() {
        _gfl_make_files DOCS/guide.md
        _rgs_write_stub "set -o pipefail
if [[ \$PWD == */root ]]; then
  '$(command -v rg)' \"\$@\" | { grep -v '^DOCS/' || true; }
else
  exec '$(command -v rg)' \"\$@\"
fi"
        PATH="${_RGS_TMP}/bin:${PATH}" _rlf_run README.md DOCS
      }

      Describe "When: the directory is named in another case"
        Describe "Then: [T-71-06-01] - it fails instead of dropping the directory's files"
          It "[Error] T-LIB-RLF-29: exit 1 with an Error: naming the directory"
            When call _rlf_run_case_variant_dir
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: files cannot be matched under the given path (another case, or a symlink): DOCS'
          End
        End
      End
    End
    Describe "Given: a symlink to a directory of markdown files"
      Describe "When: the symlinked directory is named"
        Describe "Then: [T-71-06-02] - it fails instead of dropping the directory's files"
          It "[Error] T-LIB-RLF-30: exit 1 with an Error: naming the symlink"
            ln -s docs "${_RGS_TMP}/root/linked"
            Skip if 'symlinks cannot be created' [ ! -L "${_RGS_TMP}/root/linked" ]
            When call _rlf_run README.md linked
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: files cannot be matched under the given path (another case, or a symlink): linked'
          End
        End
      End
    End
    Describe "Given: a git work tree with a markdown file in a hidden directory"
      _rlf_add_hidden() {
        _gfl_make_files .github/pull.md .github/ignored.md .git/notes.md node_modules/pkg/index.md
      }
      BeforeEach '_rlf_add_hidden'

      Describe "When: no argument is given"
        Describe "Then: [T-71-06-03] - the hidden file is listed, without .git and node_modules"
          It "[Normal] T-LIB-RLF-31: the default glob includes .github/pull.md"
            When call _rlf_run
            The status should be success
            The output should eq "file: ./.github/pull.md
file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a git work tree with a hidden directory, named as '.'"
      Describe "When: '.' is named"
        Describe "Then: [T-71-06-04] - the hidden file is listed, without .git and node_modules"
          It "[Normal] T-LIB-RLF-32: '.' includes .github/pull.md"
            _gfl_make_files .github/pull.md .github/ignored.md .git/notes.md node_modules/pkg/index.md
            When call _rlf_run .
            The status should be success
            The output should eq "file: ./.github/pull.md
file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End
    Describe "Given: a git work tree with a hidden directory, named by a glob"
      Describe "When: a glob of the hidden directory is given"
        Describe "Then: [T-71-06-05] - its files that git does not ignore are listed"
          It "[Normal] T-LIB-RLF-33: .github/*.md lists .github/pull.md"
            _gfl_make_files .github/pull.md .github/ignored.md
            When call _rlf_run '.github/*.md'
            The status should be success
            The output should eq "file: ./.github/pull.md"
          End
        End
      End
    End
    Describe "Given: a .gitignore whose negations match only case-insensitively"
      # @description Run resolve_lint_filelist with a stub git that answers core.ignorecase
      # @arg $1 string Value of core.ignorecase: true, false or unset
      _rlf_run_ignorecase() {
        _gfl_make_files release-note.md release-docs/a.md
        printf '%s\n' ignored.md 'release-*' '!Release-Note*' '!Release-Docs' > "${_RGS_TMP}/root/.gitignore"
        local __body='exit 1'
        [[ $1 == unset ]] || __body="echo $1"
        mkdir -p "${_RGS_TMP}/gitbin"
        printf '#!/bin/sh\n[ "$*" = "config --type=bool core.ignorecase" ] || exit 2\n%s\n' "$__body" > "${_RGS_TMP}/gitbin/git"
        chmod +x "${_RGS_TMP}/gitbin/git"
        local __out
        __out="$(PATH="${_RGS_TMP}/gitbin:${PATH}" _rlf_run)" || return $?
        __out="${__out//file: /}"
        printf '%s\n' "${__out//$'\n'/ }"
      }

      Describe "When: no argument is given"
        Describe "Then: [T-01-03-05] - the listing matches .gitignore the way git does"
          Parameters
            true  './CHANGELOG.md ./README.md ./docs/guide.md ./release-docs/a.md ./release-note.md'
            false './CHANGELOG.md ./README.md ./docs/guide.md'
            unset './CHANGELOG.md ./README.md ./docs/guide.md'
          End

          It "[Edge] T-LIB-RLF-40: core.ignorecase $1"
            When call _rlf_run_ignorecase "$1"
            The status should be success
            The output should eq "$2"
          End
        End
      End
    End
    Describe "Given: a git work tree and an argument starting with '#'"
      Describe "When: it is given with a glob"
        Describe "Then: [T-01-03-06] - it excludes like '!', as in markdownlint-cli2"
          It "[Error] T-LIB-RLF-41: '#docs/**' removes the files under docs/"
            When call _rlf_run --fix '**/*.md' '#docs/**'
            The status should be success
            The output should eq "option: --fix
file: ./CHANGELOG.md
file: ./README.md"
          End

          It "[Edge] T-LIB-RLF-42: an existing file named '#notes.md' stays a file"
            _gfl_make_files '#notes.md'
            When call _rlf_run '#notes.md'
            The status should be success
            The output should eq "file: #notes.md"
          End
        End
      End
    End
    Describe "Given: a git work tree and an exclusion with extglob syntax"
      Describe "When: rg cannot express the exclusion"
        Describe "Then: [T-01-03-07] - it fails instead of excluding nothing"
          Parameters
            '!docs/@(guide).md'
            '!docs/+(guide).md'
            '!docs/?(guide).md'
            '!docs/*(guide).md'
            '!docs/!(other).md'
            '!(docs)/@(guide).md'
            '#docs/@(guide).md'
          End

          It "[Error] T-LIB-RLF-43: $1 is rejected"
            When call _rlf_run --fix '**/*.md' "$1"
            The status should eq 1
            The output should eq ''
            The error should eq "Error: unsupported extglob syntax in exclusion: $1"
          End
        End
      End
    End
    Describe "Given: a git work tree and a directory or glob that is outside it or absolute"
      # @description Run resolve_lint_filelist with @ROOT@ in the argument replaced by the search root
      # @arg $1 string Lint argument
      _rlf_run_unsupported() {
        _gfl_make_files ../docs/out.md
        _rlf_run "${1/@ROOT@/${_RGS_TMP}/root}" 2>&1 | sed "s|${_RGS_TMP}/root|@ROOT@|g"
        return "${PIPESTATUS[0]}"
      }

      Describe "When: it is given without an exclusion"
        Describe "Then: [T-71-06-14] - it fails with a message that does not mention exclusions"
          Parameters
            '../docs'
            '../docs/*.md'
            '@ROOT@/docs'
            '@ROOT@/*.md'
          End

          It "[Error] T-LIB-RLF-34: $1 is not supported"
            When call _rlf_run_unsupported "$1"
            The status should eq 1
            The output should eq "Error: directory or glob outside the working directory is not supported: $1"
          End
        End
      End
    End
    Describe "Given: a git work tree, an outside directory and an exclusion"
      Describe "When: the outside directory is named with an exclusion"
        Describe "Then: [T-71-06-10] - it still fails"
          It "[Error] T-LIB-RLF-38: exit 1 with the outside-the-working-directory message"
            _gfl_make_files ../docs/out.md
            When call _rlf_run ../docs '!CHANGELOG.md'
            The status should eq 1
            The output should eq ''
            The error should eq "Error: path outside the working directory cannot be combined with '!' exclusions: ../docs"
          End
        End
      End
    End
    Describe "Given: a git work tree and a file named by its absolute path, with a glob"
      Describe "When: the glob matches the named file under its relative spelling"
        Describe "Then: [T-71-06-11] - the file is listed once, as named"
          It "[Edge] T-LIB-RLF-39: <root>/README.md, then the other match"
            When call _rlf_run "${_RGS_TMP}/root/README.md" '*.md'
            The status should be success
            The output should eq "file: ${_RGS_TMP}/root/README.md
file: ./CHANGELOG.md"
          End
        End
      End
    End
  End
End
