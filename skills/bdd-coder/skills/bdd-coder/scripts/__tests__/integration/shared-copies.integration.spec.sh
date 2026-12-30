#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/integration/shared-copies.integration.spec.sh
# @(#) : BDD integration tests for the shared copies bdd-coder takes from deckrd
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"

# --- Internal helpers ---

# Constants
# The bdd-coder skill under test
_SKILL_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder"
# The deckrd skill (source of truth) the copies come from. Used by the T-SHR-SCL comparison
_SOURCE_SKILL_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd"

# Functions
# Creates an empty fixture directory and sets the two paths to compare. Does not create those directories
_setup_fixture() {
  _FIXTURE="$(make_spec_tmpdir)"
  _SRC="${_FIXTURE}/src"
  _DST="${_FIXTURE}/dst"
}

# Removes the fixture directory
_teardown_fixture() {
  rm -rf "$_FIXTURE"
}

# Creates a file in the fixture. $1: path relative to the root, $2: file content
_write_file() {
  local path="${_FIXTURE}/$1"
  mkdir -p "${path%/*}"
  printf '%s\n' "$2" >"$path"
}

# @description creates an a.lib.sh with the same content in every given directory
# @arg $@ string directories relative to the fixture root
_write_a_lib() {
  local dir
  for dir in "$@"; do
    _write_file "${dir}/a.lib.sh" a
  done
}

# @description points the two skill directories at the fixture
_use_fixture_skill_dirs() {
  _SOURCE_SKILL_DIR="$_SRC"
  _SKILL_DIR="$_DST"
}

# @description checks that the copy matches the source of truth. Does not compare the source side __tests__.
#   Assumes the copy is a real directory (not a symlink) with no __tests__ directly under it
# @arg $1 string source directory
# @arg $2 string copy directory (no trailing slash; a symlink cannot be detected with one)
# @arg $@ string further diff options (optional)
# @stdout mismatch reason and paths that differ
# @stderr diff error when the source does not exist
# @exitcode 0 match
# @exitcode >0 mismatch, or the comparison is not possible
_compare_copy() {
  local src="$1" dst="$2"
  [[ ! -L $dst ]] || { echo "symlink: ${dst}"; return 1; }
  [[ -d $dst ]] || { echo "not a directory: ${dst}"; return 1; }
  [[ ! -e ${dst}/__tests__ ]] || { echo "unexpected: ${dst}/__tests__"; return 1; }
  diff -r -x __tests__ "${@:3}" "$src" "$dst"
}

# @description compares the shared copy in the real tree with the source at the same location in deckrd.
# @arg $1 string path relative to the skill directory
# @stdout mismatch reason and paths that differ
# @stderr diff error when the source does not exist
# @exitcode 0 match
# @exitcode >0 mismatch, or the comparison is not possible
_compare_shared() {
  _compare_copy "${_SOURCE_SKILL_DIR}/$1" "${_SKILL_DIR}/$1"
}

# @description lists symlinks under the given directory, including dangling ones
# @arg $1 string directory to scan
# @stdout symlink paths (one per line)
# @stderr find error when the directory does not exist
# @exitcode 0 scan succeeded
# @exitcode >0 scan failed
_list_symlinks() {
  find "$1" -type l
}

# @description copies only bdd-coder into the fixture. Symlinks are copied as they are, not followed
_copy_skill() {
  _COPY="${_FIXTURE}/bdd-coder"
  cp -R "$_SKILL_DIR" "$_COPY"
}

# @description runs a script of the copied bdd-coder
# @arg $1 string script name directly under the scripts directory
# @arg $@ string arguments passed to the script
_run_copy_script() {
  local script="$1"
  shift
  bash "${_COPY}/scripts/${script}" "$@"
}

# @description runs the copied resolve-docs-dir.sh from a subdirectory of a new git project next to
#   the copy, with PROJECT_ROOT unset and DECKRD_DOCS naming <toplevel>/my-docs. Only a project root
#   taken from git gives the relative form
# @stdout the printed docs directory
# @exitcode 0 the script succeeded
# @exitcode >0 git or the script failed
_run_copy_resolver_in_git_project() {
  local proj="${_FIXTURE}/proj" top
  (
    unset PROJECT_ROOT DECKRD_DOCS DECKRD_DOCS_DIR DECKRD_ROOT DECKRD_LIB_DIR GIT_DIR GIT_WORK_TREE
    git init -q "$proj" && mkdir "${proj}/sub" && cd "${proj}/sub" || exit
    top="$(git rev-parse --show-toplevel)" || exit
    DECKRD_DOCS="${top}/my-docs" _run_copy_script resolve-docs-dir.sh
  )
}

# --- Tests ---

# Shared libraries and dictionaries that bdd-coder copies from deckrd
Describe 'Shared copies of bdd-coder'
  Before '_setup_fixture'
  After '_teardown_fixture'

  # Decides whether a copy matches the source of truth
  Describe 'T-SHR-SCT: _compare_copy'
    Describe 'When: normal cases'
      It '[Normal] T-SHR-SCT-01: two directories with the same content -> status 0, no output'
        _write_a_lib src dst
        When call _compare_copy "$_SRC" "$_DST"
        The status should equal 0
        The output should equal ''
      End

      It '[Normal] T-SHR-SCT-02: __tests__ only on the source side -> ignored, status 0, no output'
        _write_a_lib src dst
        _write_file src/__tests__/x.spec.sh x
        When call _compare_copy "$_SRC" "$_DST"
        The status should equal 0
        The output should equal ''
      End
    End

    Describe 'When: error cases'
      Before '_write_a_lib src'

      It '[Error] T-SHR-SCT-03: a file with different content -> non-zero, prints a.lib.sh'
        _write_file dst/a.lib.sh b
        When call _compare_copy "$_SRC" "$_DST"
        The status should not equal 0
        The output should include 'a.lib.sh'
      End

      It '[Error] T-SHR-SCT-04: missing on the copy side -> non-zero, prints b.lib.sh'
        _write_file src/b.lib.sh b
        _write_a_lib dst
        When call _compare_copy "$_SRC" "$_DST"
        The status should not equal 0
        The output should include 'b.lib.sh'
      End

      It '[Error] T-SHR-SCT-05: extra file on the copy side -> non-zero, prints c.lib.sh'
        _write_a_lib dst
        _write_file dst/c.lib.sh c
        When call _compare_copy "$_SRC" "$_DST"
        The status should not equal 0
        The output should include 'c.lib.sh'
      End

      It '[Error] T-SHR-SCT-06: __tests__ exists on the copy side -> non-zero, prints __tests__'
        _write_a_lib dst
        _write_file src/__tests__/x.spec.sh x
        _write_file dst/__tests__/x.spec.sh x
        When call _compare_copy "$_SRC" "$_DST"
        The status should not equal 0
        The output should include '__tests__'
      End

      It '[Error] T-SHR-SCT-07: the copy is a symlink to the source -> non-zero, prints the copy path'
        ln -s "$_SRC" "$_DST"
        When call _compare_copy "$_SRC" "$_DST"
        The status should not equal 0
        The output should include "$_DST"
      End
    End

    Describe 'When: edge cases'
      It '[Edge] T-SHR-SCT-08: the source directory does not exist -> non-zero, prints the source path'
        mkdir "$_DST"
        When call _compare_copy "$_SRC" "$_DST"
        The status should not equal 0
        The stderr should include "$_SRC"
      End

      It '[Edge] T-SHR-SCT-09: the copy is a text file -> non-zero, prints the copy path'
        _write_a_lib src
        _write_file dst ../src/
        When call _compare_copy "$_SRC" "$_DST"
        The status should not equal 0
        The output should include "$_DST"
      End
    End
  End

  # Checks that the shared copies of bdd-coder are real files, not symlinks
  Describe 'T-SHR-SCL: placement of the shared copies of bdd-coder'
    Describe 'When: normal cases'
      It '[Normal] T-SHR-SCL-03: the real bdd-coder tree -> no symlinks, status 0, no output'
        When call _list_symlinks "$_SKILL_DIR"
        The status should equal 0
        The output should equal ''
      End

      It '[Normal] T-SHR-SCL-04: scripts/libs -> matches the source, status 0, no output'
        When call _compare_shared scripts/libs
        The status should equal 0
        The output should equal ''
      End

      It '[Normal] T-SHR-SCL-05: assets/dic -> matches the source, status 0, no output'
        When call _compare_shared assets/dic
        The status should equal 0
        The output should equal ''
      End

      It '[Normal] T-SHR-SCL-06: scripts/libs/__tests__ -> not copied, does not exist'
        The path "${_SKILL_DIR}/scripts/libs/__tests__" should not be exist
      End
    End

    Describe 'When: error cases'
      It '[Error] T-SHR-SCL-01: contains a symlink to a directory -> prints the symlink path'
        mkdir "${_FIXTURE}/real"
        ln -s real "${_FIXTURE}/link"
        When call _list_symlinks "$_FIXTURE"
        The status should equal 0
        The output should equal "${_FIXTURE}/link"
      End
    End

    Describe 'When: source-only libraries exist'
      # path.lib.sh and b.lib.sh exist only in the source
      Before '_use_fixture_skill_dirs' \
        '_write_a_lib src/scripts/libs dst/scripts/libs' \
        '_write_file src/scripts/libs/path.lib.sh p' '_write_file src/scripts/libs/b.lib.sh b'

      It '[Error] T-SHR-SCL-07: scripts/libs -> non-zero, prints path.lib.sh and b.lib.sh'
        When call _compare_shared scripts/libs
        The status should not equal 0
        The output should include 'b.lib.sh'
        The output should include 'path.lib.sh'
      End
    End

    Describe 'When: path.lib.sh differs from the source'
      # path.lib.sh has different content on each side
      Before '_use_fixture_skill_dirs' \
        '_write_file src/scripts/libs/path.lib.sh p' '_write_file dst/scripts/libs/path.lib.sh q'

      It '[Error] T-SHR-SCL-08: scripts/libs -> non-zero, prints path.lib.sh'
        When call _compare_shared scripts/libs
        The status should not equal 0
        The output should include 'path.lib.sh'
      End
    End

    Describe 'When: edge cases'
      It '[Edge] T-SHR-SCL-02: a dangling symlink -> prints the symlink path'
        ln -s ../nowhere "${_FIXTURE}/dangling"
        When call _list_symlinks "$_FIXTURE"
        The status should equal 0
        The output should equal "${_FIXTURE}/dangling"
      End
    End
  End

  # Checks that the scripts both skills run (resolve-docs-dir.sh, run-watched.sh) are the same files
  Describe 'T-SHR-SCR: copies of resolve-docs-dir.sh and run-watched.sh'
    Describe 'When: normal cases'
      It '[Normal] T-SHR-SCR-01: scripts/resolve-docs-dir.sh -> matches the source, status 0, no output'
        When run command diff "${_SOURCE_SKILL_DIR}/scripts/resolve-docs-dir.sh" "${_SKILL_DIR}/scripts/resolve-docs-dir.sh"
        The status should equal 0
        The output should equal ''
      End

      It '[Normal] T-SHR-SCR-02: scripts/run-watched.sh -> matches the source, status 0, no output'
        When run command diff "${_SOURCE_SKILL_DIR}/scripts/run-watched.sh" "${_SKILL_DIR}/scripts/run-watched.sh"
        The status should equal 0
        The output should equal ''
      End
    End
  End

  # Checks that the bundled scripts run with only bdd-coder installed
  Describe 'T-SHR-SCS: running a standalone copy of bdd-coder'
    Before '_copy_skill'

    Describe 'When: normal cases'
      It '[Normal] T-SHR-SCS-01: check-test-ids.sh --help -> status 0, prints Usage'
        When run _run_copy_script check-test-ids.sh --help
        The status should equal 0
        The output should equal 'Usage: check-test-ids.sh [--lang <lang>[,<lang>...]]'
      End

      It '[Normal] T-SHR-SCS-02: check-test-abbrs.sh --help -> status 0, prints Usage'
        When run _run_copy_script check-test-abbrs.sh --help
        The status should equal 0
        The output should equal 'Usage: check-test-abbrs.sh [-h|--help]'
      End

      It '[Normal] T-SHR-SCS-05: resolve-docs-dir.sh without PROJECT_ROOT -> uses the git project of the cwd, prints my-docs'
        When run _run_copy_resolver_in_git_project
        The status should equal 0
        The output should equal 'my-docs'
        The stderr should equal ''
      End

      It '[Normal] T-SHR-SCS-06: run-watched.sh --timeout 2 -- echo hi -> status 0, prints hi'
        When run _run_copy_script run-watched.sh --timeout 2 -- echo hi
        The status should equal 0
        The output should equal 'hi'
        The stderr should equal ''
      End
    End

    Describe 'When: error cases'
      It '[Error] T-SHR-SCS-03: check-test-ids.sh --unknown -> status 1, prints the checker argument error'
        When run _run_copy_script check-test-ids.sh --unknown
        The status should equal 1
        The stderr should equal 'Error: Unknown option: --unknown'
      End
    End

    Describe 'When: edge cases'
      It '[Edge] T-SHR-SCS-04: hacker_random -> reads the bundled dictionary, status 0, prints a name'
        When run command bash -c '. "$1" && hacker_random' bash "${_COPY}/scripts/libs/naming.lib.sh"
        The status should equal 0
        The output should be present
        The stderr should equal ''
      End
    End
  End
End
