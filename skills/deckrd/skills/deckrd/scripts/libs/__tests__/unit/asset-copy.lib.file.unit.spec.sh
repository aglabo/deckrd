#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-copy.lib.file.unit.spec.sh
# @(#) : ShellSpec tests for asset-copy.lib.sh - copy_asset_file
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

SCRIPT="${DECKRD_LIB_DIR}/asset-copy.lib.sh"
. "$SCRIPT"

Describe "T-LIB-ASCF: asset-copy.lib.sh"
  Describe "copy_asset_file"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: the source file exists and the parent directory of the destination does not exist"
      setup_parent_missing() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "alpha"
      }
      BeforeEach "setup_parent_missing"

      Describe "When: copy_asset_file is called with a multi-level destination path"
        It "Then: [Normal] T-LIB-ASCF-02: creates the parent directories and copies"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/x/y/a.md"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/x/y/a.md" should equal "alpha"
        End
      End
    End

    Describe "Given: the source file does not exist"
      Describe "When: copy_asset_file is called"
        It "Then: [Error] T-LIB-ASCF-03: returns non-zero and does not create the destination file"
          When call copy_asset_file "${NAMING_TMPDIR}/src/missing.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should be failure
          The output should equal ""
          The stderr should be present
          The path "${NAMING_TMPDIR}/dest/a.md" should not be exist
        End
      End
    End

    Describe "Given: a file with old content exists at the destination"
      setup_dest_exists() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "new"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "old"
      }
      BeforeEach "setup_dest_exists"

      Describe "When: copy_asset_file is called"
        It "Then: [Edge] T-LIB-ASCF-04: overwrites with the source content"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "new"
        End
      End
    End

    Describe "Given: a source file with a past modification time exists"
      setup_old_src() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "alpha"
        make_old "${NAMING_TMPDIR}/src/a.md"
      }
      BeforeEach "setup_old_src"

      Describe "When: copy_asset_file is called"
        It "Then: [Normal] T-LIB-ASCF-32: sets the destination modification time to the source's"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          Assert same_mtime "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    # Differs from T-LIB-ASCF-04: dest is a symlink to a file outside dest, so the
    # link itself is replaced instead of writing through it.
    Describe "Given: the destination is a symlink to a file outside the project"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_file_dest_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_file_dest_symlink"

      Describe "When: copy_asset_file is called"
        # Characterization: passes since the -L guard in copy_asset_file;
        # without it `cp -p` writes through the link and overwrites outside/a.md.
        It "Then: [Normal] T-LIB-ASCF-54: removes the destination link, copies as a regular file, and leaves the link target unchanged"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should not be symlink
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "NEW"
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
        End
      End
    End

    Describe "Given: the destination is a dangling symlink"
      Skip if "dangling symlinks are not supported on this host" dangling_symlink_unsupported
      setup_file_dest_dangling_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_symlink "${NAMING_TMPDIR}/missing-target.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_file_dest_dangling_symlink"

      Describe "When: copy_asset_file is called"
        # Characterization: passes since the -L guard in copy_asset_file;
        # without it `cp` follows the dangling link and creates missing-target.md.
        It "Then: [Edge] T-LIB-ASCF-56: removes the dangling destination, creates a regular file, and does not create the link target"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should not be symlink
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "NEW"
          The path "${NAMING_TMPDIR}/missing-target.md" should not be exist
        End
      End
    End

    Describe "Given: the parent path of the destination is a regular file"
      setup_file_parent_blocked() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "alpha"
        put_file "${NAMING_TMPDIR}" "blocker" "file"
      }
      BeforeEach "setup_file_parent_blocked"

      Describe "When: copy_asset_file is called"
        It "Then: [Error] T-LIB-ASCF-77: returns non-zero and leaves the file unchanged"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/blocker/a.md"
          The status should be failure
          The output should equal ""
          The stderr should be present
          The contents of file "${NAMING_TMPDIR}/blocker" should equal "file"
        End
      End
    End
  End
End
