#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-diff.lib.list-all.unit.spec.sh
# @(#) : ShellSpec tests for asset-diff.lib.sh - _list_all_files
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/asset-diff.lib.sh"
. "$SCRIPT"

Describe "asset-diff.lib.sh"
  Describe "T-LIB-LALF: _list_all_files"
    Before "setup_tmpdir"
    After "teardown_tmpdir"

    Describe "Given: files were created in a nested source directory in unsorted order"
      setup_nested() {
        put_file "${NAMING_TMPDIR}/src" "z.md" "z"
        put_file "${NAMING_TMPDIR}/src" "a.md" "a"
        put_file "${NAMING_TMPDIR}/src/rules" "b.md" "b"
      }
      Before "setup_nested"

      Describe "When: _list_all_files is called"
        It "Then: [Normal] T-LIB-LALF-01: prints relative paths recursively, sorted"
          When call _list_all_files "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal "$(printf '%s\n' a.md rules/b.md z.md)"
        End
      End
    End

    Describe "Given: only a dotfile exists in the source directory"
      setup_dotfile_only() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "ignore"
      }
      Before "setup_dotfile_only"

      Describe "When: _list_all_files is called"
        It "Then: [Normal] T-LIB-LALF-02: prints dotfiles too"
          When call _list_all_files "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal ".gitignore.org"
        End
      End
    End

    Describe "Given: the source directory does not exist"
      Describe "When: _list_all_files is called"
        It "Then: [Error] T-LIB-LALF-03: prints nothing and ends with status 0"
          When call _list_all_files "${NAMING_TMPDIR}/no-such-src"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: only an empty subdirectory exists in the source directory"
      setup_empty_subdir() {
        mkdir -p "${NAMING_TMPDIR}/src/rules"
      }
      Before "setup_empty_subdir"

      Describe "When: _list_all_files is called"
        It "Then: [Edge] T-LIB-LALF-05: does not print directories"
          When call _list_all_files "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: the source directory has a file, and the path is given with backslash separators and a trailing backslash"
      setup_backslash_src() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "a"
        put_file "${NAMING_TMPDIR}/src/rules" "b.md" "b"
        bs="${NAMING_TMPDIR//\//\\}"
      }
      Before "setup_backslash_src"

      Describe "When: _list_all_files is called"
        It "Then: [Edge] T-LIB-LALF-07: prints relative paths separated by /"
          When call _list_all_files "${bs}\\src\\"
          The status should equal 0
          The output should equal "$(printf '%s\n' a.md rules/b.md)"
        End
      End
    End

    Describe "Given: find prints a relative path containing a backslash"
      # Helper: create the empty src dir the -d guard requires
      setup_empty_src_for_stub() {
        mkdir -p "${NAMING_TMPDIR}/src"
      }
      Before "setup_empty_src_for_stub"

      # Helper: stub find; a real `a\b.md` cannot be created on Windows/MSYS
      find() {
        printf '%s\n' './sub/a\b.md' './z.md'
      }

      Describe "When: _list_all_files is called"
        It "Then: [Edge] T-LIB-LALF-08: normalizes \ to / in the output"
          When call _list_all_files "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal "$(printf '%s\n' sub/a/b.md z.md)"
        End
      End
    End

    Describe "Given: the source directory has a regular file and a symlink to a file"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_file_link() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "a"
        put_file "${NAMING_TMPDIR}/outside" "b.md" "b"
        put_symlink "${NAMING_TMPDIR}/outside/b.md" "${NAMING_TMPDIR}/src/link.md"
      }
      Before "setup_file_link"

      Describe "When: _list_all_files is called"
        It "Then: [Edge] T-LIB-LALF-09: omits the symlink"
          When call _list_all_files "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal "a.md"
        End
      End
    End

    Describe "Given: the source directory is given through a symlink"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_src_link() {
        put_file "${NAMING_TMPDIR}/real" "a.md" "a"
        put_symlink "${NAMING_TMPDIR}/real" "${NAMING_TMPDIR}/src"
      }
      Before "setup_src_link"

      Describe "When: _list_all_files is called"
        It "Then: [Edge] T-LIB-LALF-10: lists the files of the target directory"
          When call _list_all_files "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal "a.md"
        End
      End
    End
  End
End
