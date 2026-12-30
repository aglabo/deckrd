#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-copy.lib.sync.unit.spec.sh
# @(#) : ShellSpec tests for asset-copy.lib.sh - sync_asset_mtimes and _copy_listed_assets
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

Describe "T-LIB-ASCS: asset-copy.lib.sh"
  Describe "sync_asset_mtimes"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: the source directory does not exist"
      Describe "When: sync_asset_mtimes is called"
        It "Then: [Edge] T-LIB-ASCS-37: returns 0 with no output"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: an older file with the same content exists at the destination and touch fails"
      setup_sync_target() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_sync_target"

      Describe "When: sync_asset_mtimes is called"
        It "Then: [Error] T-LIB-ASCS-38: reports a modification time error and returns 1"
          touch() { return 1; }
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 1
          The output should equal ""
          The stderr should equal "Error: failed to update timestamp: ${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    Describe "Given: older files with the same content, one matching a keep pattern and one not, exist at the destination"
      setup_sync_keep_and_plain() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "same"
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        put_file "${NAMING_TMPDIR}/dest" ".gitignore" "same"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
        make_old "${NAMING_TMPDIR}/dest/.gitignore"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_sync_keep_and_plain"

      Describe "When: sync_asset_mtimes is called with ASSET_KEEP_PATTERNS"
        It "Then: [Edge] T-LIB-ASCS-39: leaves the modification time of the protected file and aligns the unprotected file to the source"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          Assert is_old "${NAMING_TMPDIR}/dest/.gitignore"
          Assert same_mtime "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    Describe "Given: the destination has both a link and a regular file, both older with the same content"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_sync_symlink_and_plain() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "A"
        make_old "${NAMING_TMPDIR}/outside/a.md"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
        put_file "${NAMING_TMPDIR}/dest" "b.md" "B"
        make_old "${NAMING_TMPDIR}/dest/b.md"
      }
      BeforeEach "setup_sync_symlink_and_plain"

      Describe "When: sync_asset_mtimes is called"
        It "Then: [Edge] T-LIB-ASCS-47: skips the link and aligns only the regular file's modification time to the source"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          Assert is_old "${NAMING_TMPDIR}/outside/a.md"
          Assert same_mtime "${NAMING_TMPDIR}/src/b.md" "${NAMING_TMPDIR}/dest/b.md"
          The path "${NAMING_TMPDIR}/dest/b.md" should not be symlink
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
        End
      End
    End

    Describe "Given: an older file with different content exists at the destination"
      setup_sync_old_different() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "new"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "old"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_sync_old_different"

      Describe "When: sync_asset_mtimes is called"
        It "Then: [Edge] T-LIB-ASCS-74: keeps the old modification time and the content"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "old"
          Assert is_old "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    Describe "Given: a newer file with the same content exists at the destination"
      setup_sync_newer_identical() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
      }
      BeforeEach "setup_sync_newer_identical"

      Describe "When: sync_asset_mtimes is called"
        It "Then: [Edge] T-LIB-ASCS-75: does not move the modification time back to the source's"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          Assert is_newer "${NAMING_TMPDIR}/dest/a.md" "${NAMING_TMPDIR}/src/a.md"
        End
      End
    End
  End

  Describe "sync_asset_mtimes with SIGPIPE ignored"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: touch fails while the candidate list is still being written"
      setup_sync_slow_list() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_sync_slow_list"

      # _sync_ignoring_pipe - Run sync_asset_mtimes with SIGPIPE ignored, merging stderr into stdout
      #   (cat also waits for the output of the process substitution)
      _sync_ignoring_pipe() {
        (
          trap '' PIPE
          sync_asset_mtimes "$@"
        ) 2>&1 | cat
        return "${PIPESTATUS[0]}"
      }

      Describe "When: sync_asset_mtimes is called"
        It "Then: [Error] T-LIB-ASCS-72: returns 1 with one error line and no 'Broken pipe'"
          touch() { return 1; }
          # The second name is written after the reader has seen the first one
          _list_candidate_files() {
            printf '%s\n' a.md
            sleep 0.3
            printf '%s\n' b.md
          }
          When call _sync_ignoring_pipe "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 1
          The output should equal "Error: failed to update timestamp: ${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End
  End

  Describe "_copy_listed_assets"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: the source has sub/a.md and a regular file exists where the destination subdirectory should be"
      setup_listed_dest_subdir_blocked() {
        put_file "${NAMING_TMPDIR}/src/sub" "a.md" "A"
        put_file "${NAMING_TMPDIR}/dest" "sub" "file"
      }
      BeforeEach "setup_listed_dest_subdir_blocked"

      Describe "When: _copy_listed_assets is called with a list of sub/a.md"
        It "Then: [Error] T-LIB-ASCS-68: reports a copy error and returns 1"
          When call _copy_listed_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "sub/a.md"
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: failed to copy file: ${NAMING_TMPDIR}/dest/sub/a.md"
        End
      End
    End

    Describe "Given: the first listed file cannot be copied and the second can"
      setup_listed_first_blocked() {
        put_file "${NAMING_TMPDIR}/src/sub" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        put_file "${NAMING_TMPDIR}/dest" "sub" "file"
      }
      BeforeEach "setup_listed_first_blocked"

      Describe "When: _copy_listed_assets is called with both"
        It "Then: [Error] T-LIB-ASCS-76: returns 1 and does not copy the second file"
          When call _copy_listed_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" $'sub/a.md\nb.md'
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: failed to copy file: ${NAMING_TMPDIR}/dest/sub/a.md"
          The path "${NAMING_TMPDIR}/dest/b.md" should not be exist
        End
      End
    End
  End
End
