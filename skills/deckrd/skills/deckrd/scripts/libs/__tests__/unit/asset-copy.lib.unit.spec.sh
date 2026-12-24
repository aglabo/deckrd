#!/usr/bin/env bash
# asset-copy.lib.unit.spec.sh - ShellSpec tests for asset-copy.lib.sh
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

Describe "T-LIB-ASCP: asset-copy.lib.sh"
  # Helper: write <content> to <dir>/<name>, creating <dir>
  put_file() {
    mkdir -p "$1"
    printf '%s\n' "$3" >"$1/$2"
  }

  # Helper: set the mtime of <path> to the past, so the other side is newer
  make_old() {
    touch -d '2000-01-01 00:00:00' "$1"
  }

  # Helper: succeed when <a> and <b> have the same mtime (in seconds)
  same_mtime() {
    [[ "$(stat -c %Y "$1")" == "$(stat -c %Y "$2")" ]]
  }

  # Helper: succeed when <path> still has the past mtime set by make_old
  is_old() {
    [[ "$(stat -c %Y "$1")" == "$(date -d '2000-01-01 00:00:00' +%s)" ]]
  }

  # Helper: succeed when <a> is newer than <b>
  is_newer() {
    [[ "$1" -nt "$2" ]]
  }

  # Helper: create a symlink <link> pointing to <target>, creating the parent of <link>
  # MSYS=winsymlinks:nativestrict makes Git Bash create a native link; harmless elsewhere.
  put_symlink() {
    mkdir -p "$(dirname "$2")"
    MSYS=winsymlinks:nativestrict ln -s "$1" "$2"
  }

  # Helper: report whether this host cannot create a dangling symlink
  # Keeps the negation inside the function so that `Skip if` works.
  # @return 0 if a dangling symlink cannot be created, 1 if it can
  dangling_symlink_unsupported() {
    local probe_dir rc=1
    probe_dir="$(make_spec_tmpdir)" || return 0
    { MSYS=winsymlinks:nativestrict ln -s "${probe_dir}/missing" "${probe_dir}/link" 2>/dev/null &&
      [[ -L "${probe_dir}/link" ]]; } || rc=0
    rm -rf "$probe_dir"
    return "$rc"
  }

  # Helper: report whether this host cannot create a symlink to a regular file
  # Keeps the negation inside the function so that `Skip if` works.
  # @return 0 if a symlink to a regular file cannot be created, 1 if it can
  symlink_unsupported() {
    local probe_dir rc=1
    probe_dir="$(make_spec_tmpdir)" || return 0
    { : >"${probe_dir}/target" &&
      MSYS=winsymlinks:nativestrict ln -s "${probe_dir}/target" "${probe_dir}/link" 2>/dev/null &&
      [[ -L "${probe_dir}/link" ]]; } || rc=0
    rm -rf "$probe_dir"
    return "$rc"
  }

  Describe "copy_asset_file"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: the source file exists and the parent directory of the destination exists"
      setup_parent_exists() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "alpha"
        mkdir -p "${NAMING_TMPDIR}/dest"
      }
      BeforeEach "setup_parent_exists"

      Describe "When: copy_asset_file is called"
        It "Then: [Normal] T-LIB-ASCP-01: creates the destination file with the source content"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "alpha"
        End
      End
    End

    Describe "Given: the source file exists and the parent directory of the destination does not exist"
      setup_parent_missing() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "alpha"
      }
      BeforeEach "setup_parent_missing"

      Describe "When: copy_asset_file is called with a multi-level destination path"
        It "Then: [Normal] T-LIB-ASCP-02: creates the parent directories and copies"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/x/y/a.md"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/x/y/a.md" should equal "alpha"
        End
      End
    End

    Describe "Given: the source file does not exist"
      Describe "When: copy_asset_file is called"
        It "Then: [Error] T-LIB-ASCP-03: returns non-zero and does not create the destination file"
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
        It "Then: [Edge] T-LIB-ASCP-04: overwrites with the source content"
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
        It "Then: [Normal] T-LIB-ASCP-32: sets the destination modification time to the source's"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          Assert same_mtime "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    # Differs from T-LIB-ASCP-04: dest is a symlink to a file outside dest, so the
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
        It "Then: [Normal] T-LIB-ASCP-54: removes the destination link, copies as a regular file, and leaves the link target unchanged"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should not be symlink
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "NEW"
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
        End
      End
    End

    # Same Given style as T-LIB-ASCP-03, but dest is a symlink to a file outside dest.
    Describe "Given: the source file does not exist and the destination is a symlink to a file outside the project"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_missing_src_dest_symlink() {
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_missing_src_dest_symlink"

      Describe "When: copy_asset_file is called"
        # Characterization: `cp` fails on the missing source before writing anything,
        # so the link target stays as is with or without the -L guard (verified by a
        # mutation that truncates dest before `cp`: the test then fails).
        # Whether dest/a.md is still a link is implementation-dependent and not checked.
        It "Then: [Error] T-LIB-ASCP-55: returns non-zero without a source and leaves the link target unchanged"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should be failure
          The output should equal ""
          The stderr should be present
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
        It "Then: [Edge] T-LIB-ASCP-56: removes the dangling destination, creates a regular file, and does not create the link target"
          When call copy_asset_file "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
          The status should equal 0
          The output should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should not be symlink
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "NEW"
          The path "${NAMING_TMPDIR}/missing-target.md" should not be exist
        End
      End
    End
  End

  Describe "copy_assets"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: the source has nested directories and a top-level file, and the destination does not exist"
      setup_nested_and_top_src() {
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
      }
      BeforeEach "setup_nested_and_top_src"

      Describe "When: copy_assets is called"
        It "Then: [Normal] T-LIB-ASCP-14: copies all files keeping the nesting and prints dst_rel"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The line 1 of output should equal "rules/a.md"
          The line 2 of output should equal "top.md"
          The lines of output should equal 2
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/rules/a.md" should equal "A"
          The contents of file "${NAMING_TMPDIR}/dest/top.md" should equal "T"
        End
      End
    End

    Describe "Given: the source has a dotfile with .org and the destination does not exist"
      setup_org_src() {
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "ignored"
      }
      BeforeEach "setup_org_src"

      Describe "When: copy_assets is called"
        It "Then: [Normal] T-LIB-ASCP-15: copies under the name without .org and does not create a .org file"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "rules/.gitignore"
          The contents of file "${NAMING_TMPDIR}/dest/rules/.gitignore" should equal "ignored"
          The path "${NAMING_TMPDIR}/dest/rules/.gitignore.org" should not be exist
        End
      End
    End

    # Differs from T-LIB-ASCP-16: dest is a symlink.
    Describe "Given: the destination is a symlink to an older file outside the project with different content"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_copy_dest_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        make_old "${NAMING_TMPDIR}/outside/a.md"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_copy_dest_symlink"

      Describe "When: copy_assets is called"
        # Characterization: passes since the -L guard in _asset_can_update (T-01);
        # without it a.md is listed and copy_asset_file replaces the link with a
        # regular file (dest/a.md is no longer a symlink).
        It "Then: [Normal] T-LIB-ASCP-48: does not copy to a link destination and changes neither the link target's content nor its modification time"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
          Assert is_old "${NAMING_TMPDIR}/outside/a.md"
        End
      End
    End

    Describe "Given: the destination is a dangling symlink"
      Skip if "dangling symlinks are not supported on this host" dangling_symlink_unsupported
      setup_copy_dest_dangling_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_symlink "${NAMING_TMPDIR}/missing-target.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_copy_dest_dangling_symlink"

      Describe "When: copy_assets is called"
        # Characterization: passes since the -L guard in _asset_can_update (T-01);
        # without it the dangling link is listed and replaced by a regular file
        # (dest/a.md is no longer a symlink, output is "a.md").
        It "Then: [Error] T-LIB-ASCP-49: does not copy to a dangling destination and does not create the link target"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The path "${NAMING_TMPDIR}/missing-target.md" should not be exist
        End
      End
    End

    Describe "Given: the destination has a link to an older file with different content, and another file is not yet placed"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_copy_symlink_and_missing() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        make_old "${NAMING_TMPDIR}/outside/a.md"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_copy_symlink_and_missing"

      Describe "When: copy_assets is called"
        # Characterization: passes since the -L guard in _asset_can_update (T-01);
        # without it a.md is listed too and the link is replaced by a regular file
        # (output becomes "a.md\nb.md").
        It "Then: [Edge] T-LIB-ASCP-50: skips the link destination and copies only the unplaced b.md"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "b.md"
          The contents of file "${NAMING_TMPDIR}/dest/b.md" should equal "B"
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
        End
      End
    End

    Describe "Given: an older file with different content that matches a keep pattern exists at the destination"
      setup_dest_keep_outdated() {
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "upstream"
        put_file "${NAMING_TMPDIR}/dest/rules" ".gitignore" "user"
        make_old "${NAMING_TMPDIR}/dest/rules/.gitignore"
      }
      BeforeEach "setup_dest_keep_outdated"

      Describe "When: copy_assets is called with the keep pattern '*/.gitignore'"
        It "Then: [Edge] T-LIB-ASCP-20: does not overwrite and prints nothing"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" '*/.gitignore'
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/rules/.gitignore" should equal "user"
        End
      End
    End

    Describe "Given: the source directory does not exist"
      Describe "When: copy_assets is called"
        It "Then: [Error] T-LIB-ASCP-25: returns 0 with no output"
          When call copy_assets "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End

      Describe "When: copy_assets is called with --force as the first argument"
        It "Then: [Error] T-LIB-ASCP-43: creates the destination and returns 0 with no output"
          When call copy_assets --force "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest" should be directory
        End
      End
    End

    Describe "Given: the parent path of the destination is a regular file"
      setup_dest_parent_blocked() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}" "blocker" "file"
      }
      BeforeEach "setup_dest_parent_blocked"

      Describe "When: copy_assets is called"
        It "Then: [Error] T-LIB-ASCP-26: reports a directory creation error and returns 1"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/blocker/dest"
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: failed to create directory: ${NAMING_TMPDIR}/blocker/dest"
        End
      End
    End

    Describe "Given: a regular file exists where a destination subdirectory should be"
      setup_dest_subdir_blocked() {
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
        put_file "${NAMING_TMPDIR}/dest" "rules" "file"
      }
      BeforeEach "setup_dest_subdir_blocked"

      Describe "When: copy_assets is called"
        It "Then: [Error] T-LIB-ASCP-27: reports a copy error and returns 1"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: failed to copy file: ${NAMING_TMPDIR}/dest/rules/a.md"
        End
      End
    End

    Describe "Given: a regular file exists where a destination subdirectory should be, and dest is given with \ separators"
      setup_backslash_dest_subdir_blocked() {
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
        put_file "${NAMING_TMPDIR}/dest" "rules" "file"
        bs="${NAMING_TMPDIR//\//\\}"
      }
      BeforeEach "setup_backslash_dest_subdir_blocked"

      Describe "When: copy_assets is called"
        It "Then: [Error] T-LIB-ASCP-30: with a \ separated dest, reports a copy error with a / separated path and returns 1"
          When call copy_assets "${NAMING_TMPDIR}/src" "${bs}\\dest"
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: failed to copy file: ${NAMING_TMPDIR}/dest/rules/a.md"
          The stderr should not include "\\"
        End
      End
    End

    Describe "Given: the source has a file, and src/dest are given with \ separators and a trailing separator"
      setup_backslash_src_dest() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src/rules" "b.md" "B"
        bs="${NAMING_TMPDIR//\//\\}"
      }
      BeforeEach "setup_backslash_src_dest"

      Describe "When: copy_assets is called"
        It "Then: [Edge] T-LIB-ASCP-29: places the file and prints dst_rel"
          When call copy_assets "${bs}\\src\\" "${bs}\\dest\\"
          The status should equal 0
          The output should equal "$(printf '%s\n' a.md rules/b.md)"
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest/rules/b.md" should be file
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "A"
          The contents of file "${NAMING_TMPDIR}/dest/rules/b.md" should equal "B"
        End
      End
    End

    Describe "Given: the source has a.md and a.md.org and the destination is empty"
      setup_plain_and_org_src() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "plain"
        put_file "${NAMING_TMPDIR}/src" "a.md.org" "org"
        mkdir -p "${NAMING_TMPDIR}/dest"
      }
      BeforeEach "setup_plain_and_org_src"

      Describe "When: copy_assets is called"
        # Both sources map to dst_rel `a.md`. The list is byte-sorted (a.md before
        # a.md.org) and captured before the first copy, so the .org copy runs last.
        It "Then: [Edge] T-LIB-ASCP-31: copies from the source of each line, and the content of a.md.org, later in sort order, remains"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' a.md a.md)"
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "org"
          The path "${NAMING_TMPDIR}/dest/a.md.org" should not be exist
        End
      End
    End

    Describe "Given: the source has a.org.org with a doubled .org and the destination does not exist"
      setup_double_org_src() {
        put_file "${NAMING_TMPDIR}/src" "a.org.org" "x"
      }
      BeforeEach "setup_double_org_src"

      Describe "When: copy_assets is called"
        It "Then: [Edge] T-LIB-ASCP-64: removes the trailing .org only once and copies as a.org"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.org"
          The contents of file "${NAMING_TMPDIR}/dest/a.org" should equal "x"
          The path "${NAMING_TMPDIR}/dest/a.org.org" should not be exist
          The path "${NAMING_TMPDIR}/dest/a" should not be exist
        End
      End
    End

    Describe "Given: the source has a directory rules.org whose name ends with .org and the destination does not exist"
      setup_org_dir_src() {
        put_file "${NAMING_TMPDIR}/src/rules.org" "a.md" "x"
      }
      BeforeEach "setup_org_dir_src"

      Describe "When: copy_assets is called"
        It "Then: [Edge] T-LIB-ASCP-65: does not remove .org from the directory name and copies as rules.org/a.md"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "rules.org/a.md"
          The contents of file "${NAMING_TMPDIR}/dest/rules.org/a.md" should equal "x"
          The path "${NAMING_TMPDIR}/dest/rules/a.md" should not be exist
        End
      End
    End

    Describe "Given: an older file with the same name and the same content exists at the destination"
      setup_dest_old_identical() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_old_identical"

      Describe "When: copy_assets is called"
        It "Then: [Normal] T-LIB-ASCP-33: prints nothing, keeps the content, and sets the modification time to the source's"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "same"
          Assert same_mtime "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    Describe "Given: an older file with the same content that matches a keep pattern exists at the destination"
      setup_dest_keep_old_identical() {
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "same"
        put_file "${NAMING_TMPDIR}/dest/rules" ".gitignore" "same"
        make_old "${NAMING_TMPDIR}/dest/rules/.gitignore"
      }
      BeforeEach "setup_dest_keep_old_identical"

      Describe "When: copy_assets is called with the keep pattern '*/.gitignore'"
        It "Then: [Edge] T-LIB-ASCP-34: leaves the old modification time unchanged"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" '*/.gitignore'
          The status should equal 0
          The output should equal ""
          Assert is_old "${NAMING_TMPDIR}/dest/rules/.gitignore"
        End
      End
    End

    Describe "Given: a file with the same name, newer than the source and with different content, exists at the destination (user edit)"
      setup_dest_newer_edited() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "upstream"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "user"
        make_old "${NAMING_TMPDIR}/src/a.md"
      }
      BeforeEach "setup_dest_newer_edited"

      Describe "When: copy_assets is called"
        It "Then: [Edge] T-LIB-ASCP-35: changes neither the content nor the modification time"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "user"
          Assert is_newer "${NAMING_TMPDIR}/dest/a.md" "${NAMING_TMPDIR}/src/a.md"
        End
      End

      Describe "When: copy_assets is called with --force as the first argument"
        It "Then: [Normal] T-LIB-ASCP-40: overwrites with the source content and prints dst_rel"
          When call copy_assets --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "upstream"
        End
      End

      # --force is only recognized as $1; in any other position it does not enable force mode
      Describe "When: copy_assets is called with --force as the third argument"
        It "Then: [Edge] T-LIB-ASCP-44: does not enter force mode and changes neither the content nor the modification time"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" --force
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "user"
          Assert is_newer "${NAMING_TMPDIR}/dest/a.md" "${NAMING_TMPDIR}/src/a.md"
        End
      End
    End

    Describe "Given: an older file with the same name and different content exists at the destination (modification time check)"
      setup_dest_old_different() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "new"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "old"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_old_different"

      Describe "When: copy_assets is called"
        It "Then: [Normal] T-LIB-ASCP-36: overwrites, prints dst_rel, and sets the modification time to the source's"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "new"
          Assert same_mtime "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    Describe "Given: the source has a.md and the destination does not"
      setup_dest_missing() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "new"
      }
      BeforeEach "setup_dest_missing"

      Describe "When: copy_assets is called with --missing-only as the first argument"
        It "Then: [Normal] T-LIB-ASCP-57: copies the unplaced a.md and prints dst_rel"
          When call copy_assets --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "new"
        End
      End
    End

    # sync_asset_mtimes is replaced inside each It by a stub that records its
    # arguments to sync.log (or fails, in T-LIB-ASCP-63), so the tests observe
    # whether copy_assets calls it and how it handles a failure.
    Describe "Given: the source has a.md and the destination does not exist (sync_asset_mtimes call check)"
      setup_sync_call_src() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
      }
      BeforeEach "setup_sync_call_src"

      Describe "When: copy_assets is called with --force as the first argument"
        It "Then: [Normal] T-LIB-ASCP-60: copies a.md and does not call sync_asset_mtimes"
          # shellcheck disable=SC2329 # called indirectly from copy_assets
          sync_asset_mtimes() { printf '%s\n' "$*" >>"${NAMING_TMPDIR}/sync.log"; }
          When call copy_assets --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "NEW"
          The path "${NAMING_TMPDIR}/sync.log" should not be exist
        End
      End

      Describe "When: copy_assets is called"
        It "Then: [Normal] T-LIB-ASCP-61: copies a.md and calls sync_asset_mtimes once with src and dest"
          # shellcheck disable=SC2329 # called indirectly from copy_assets
          sync_asset_mtimes() { printf '%s\n' "$*" >>"${NAMING_TMPDIR}/sync.log"; }
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/sync.log" should equal "${NAMING_TMPDIR}/src ${NAMING_TMPDIR}/dest"
        End

        It "Then: [Error] T-LIB-ASCP-63: when sync_asset_mtimes fails, prints the copied a.md and returns 1"
          # shellcheck disable=SC2329 # called indirectly from copy_assets
          sync_asset_mtimes() { return 1; }
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 1
          The output should equal "a.md"
          The stderr should equal ""
        End
      End

      Describe "When: copy_assets is called with --missing-only as the first argument"
        It "Then: [Normal] T-LIB-ASCP-62: copies a.md and calls sync_asset_mtimes once with src and dest"
          # shellcheck disable=SC2329 # called indirectly from copy_assets
          sync_asset_mtimes() { printf '%s\n' "$*" >>"${NAMING_TMPDIR}/sync.log"; }
          When call copy_assets --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/sync.log" should equal "${NAMING_TMPDIR}/src ${NAMING_TMPDIR}/dest"
        End
      End
    End

    # Differs from T-LIB-ASCP-16 / 36: --missing-only, so the outdated dest is kept.
    Describe "Given: an older file with the same name and different content exists at the destination (--missing-only)"
      setup_dest_outdated_missing_only() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "new"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "old"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_outdated_missing_only"

      Describe "When: copy_assets is called with --missing-only as the first argument"
        It "Then: [Edge] T-LIB-ASCP-58: does not overwrite the existing a.md and prints nothing"
          When call copy_assets --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "old"
        End
      End

      # --missing-only is only recognized as $1; in any other position it does not enable missing-only mode
      Describe "When: copy_assets is called with --missing-only as the third argument"
        It "Then: [Edge] T-LIB-ASCP-59: does not enter missing-only mode, overwrites as usual, and prints dst_rel"
          When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" --missing-only
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "new"
        End
      End
    End

    Describe "Given: a protected .gitignore exists at the destination"
      setup_dest_protected() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "upstream"
        put_file "${NAMING_TMPDIR}/dest" ".gitignore" "user"
      }
      BeforeEach "setup_dest_protected"

      Describe "When: copy_assets is called with --force as the first argument and ASSET_KEEP_PATTERNS"
        It "Then: [Edge] T-LIB-ASCP-41: ignores protection, overwrites with the source content, and prints dst_rel"
          When call copy_assets --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal ".gitignore"
          The contents of file "${NAMING_TMPDIR}/dest/.gitignore" should equal "upstream"
        End
      End
    End

    Describe "Given: a file with the same name, newer than the source and with the same content, exists at the destination"
      setup_dest_newer_identical() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
        make_old "${NAMING_TMPDIR}/src/a.md"
      }
      BeforeEach "setup_dest_newer_identical"

      Describe "When: copy_assets is called with --force as the first argument"
        It "Then: [Edge] T-LIB-ASCP-42: copies, prints dst_rel, and sets the modification time to the source's"
          When call copy_assets --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "same"
          Assert same_mtime "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    # Differs from T-LIB-ASCP-40: dest is a symlink, so force mode must replace
    # the link itself instead of writing through it to the link target.
    Describe "Given: the destination is a symlink to an older file outside the project with different content (force mode)"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_force_dest_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        make_old "${NAMING_TMPDIR}/outside/a.md"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_force_dest_symlink"

      Describe "When: copy_assets is called with --force as the first argument"
        It "Then: [Normal] T-LIB-ASCP-51: in force mode, removes the link and copies as a regular file"
          When call copy_assets --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The path "${NAMING_TMPDIR}/dest/a.md" should not be symlink
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "NEW"
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
          Assert is_old "${NAMING_TMPDIR}/outside/a.md"
        End
      End
    End

    # Same checks as T-LIB-ASCP-51, but the link points to a directory: without the
    # -L guard in copy_asset_file, `cp -p` copies into outside/dir and dest stays a link.
    Describe "Given: the destination is a symlink to a directory outside the project (force mode)"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_force_dest_dir_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        mkdir -p "${NAMING_TMPDIR}/outside/dir"
        put_symlink "${NAMING_TMPDIR}/outside/dir" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_force_dest_dir_symlink"

      Describe "When: copy_assets is called with --force as the first argument"
        It "Then: [Error] T-LIB-ASCP-52: also removes a link to a directory and does not copy into the directory"
          When call copy_assets --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The path "${NAMING_TMPDIR}/dest/a.md" should not be symlink
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "NEW"
          The path "${NAMING_TMPDIR}/outside/dir/a.md" should not be exist
        End
      End
    End

    # Differs from T-LIB-ASCP-41: the protected .gitignore is a symlink. Force mode
    # still ignores the keep patterns, and replaces the link instead of writing
    # through it; without the -L guard in copy_asset_file outside/gitignore is overwritten.
    Describe "Given: the protected .gitignore at the destination is a symlink to a file outside the project (force mode)"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_force_dest_keep_symlink() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "gitignore" "OLD"
        put_symlink "${NAMING_TMPDIR}/outside/gitignore" "${NAMING_TMPDIR}/dest/.gitignore"
      }
      BeforeEach "setup_force_dest_keep_symlink"

      Describe "When: copy_assets is called with --force as the first argument and ASSET_KEEP_PATTERNS"
        It "Then: [Edge] T-LIB-ASCP-53: in force mode, also removes a link that matches a keep pattern and leaves the link target unchanged"
          When call copy_assets --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal ".gitignore"
          The path "${NAMING_TMPDIR}/dest/.gitignore" should not be symlink
          The contents of file "${NAMING_TMPDIR}/dest/.gitignore" should equal "NEW"
          The contents of file "${NAMING_TMPDIR}/outside/gitignore" should equal "OLD"
        End
      End
    End

    Describe "Given: the source directory is empty"
      setup_copy_empty_src() {
        mkdir -p "${NAMING_TMPDIR}/src"
      }
      BeforeEach "setup_copy_empty_src"

      It "Then: [Edge] T-LIB-ASCP-69: creates the destination and returns 0 with no output"
        When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The path "${NAMING_TMPDIR}/dest" should be directory
      End
    End

    Describe "Given: the destination directory is an empty string"
      It "Then: [Error] T-LIB-ASCP-70: reports a directory creation error and returns 1"
        When call copy_assets "${NAMING_TMPDIR}/src" ""
        The status should equal 1
        The output should equal ""
        The stderr should include "Error: failed to create directory: "
      End
    End

    Describe "Given: a source file name has leading and trailing spaces"
      setup_spaced_name() {
        put_file "${NAMING_TMPDIR}/src" " a.md " "A"
      }
      BeforeEach "setup_spaced_name"

      It "Then: [Edge] T-LIB-ASCP-71: copies under the untrimmed name"
        When call copy_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
        The status should equal 0
        The output should equal " a.md "
        The contents of file "${NAMING_TMPDIR}/dest/ a.md " should equal "A"
      End
    End
  End

  Describe "sync_asset_mtimes"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: the source directory does not exist"
      Describe "When: sync_asset_mtimes is called"
        It "Then: [Edge] T-LIB-ASCP-37: returns 0 with no output"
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
        It "Then: [Error] T-LIB-ASCP-38: reports a modification time error and returns 1"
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
        It "Then: [Edge] T-LIB-ASCP-39: leaves the modification time of the protected file and aligns the unprotected file to the source"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          Assert is_old "${NAMING_TMPDIR}/dest/.gitignore"
          Assert same_mtime "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    Describe "Given: the destination is a symlink to an older file outside the project with the same content"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_sync_dest_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "A"
        make_old "${NAMING_TMPDIR}/outside/a.md"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_sync_dest_symlink"

      Describe "When: sync_asset_mtimes is called"
        It "Then: [Normal] T-LIB-ASCP-45: skips the link destination and does not change the link target's modification time"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          Assert is_old "${NAMING_TMPDIR}/outside/a.md"
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
        End
      End
    End

    Describe "Given: the destination is a dangling symlink"
      Skip if "dangling symlinks are not supported on this host" dangling_symlink_unsupported
      setup_sync_dest_dangling_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_symlink "${NAMING_TMPDIR}/missing-target.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_sync_dest_dangling_symlink"

      Describe "When: sync_asset_mtimes is called"
        # Characterization: passes without the -L guard too (`! -f` already skips a
        # dangling link); without both guards `touch -r` would create the target.
        It "Then: [Error] T-LIB-ASCP-46: skips a dangling destination and does not create the link target"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The path "${NAMING_TMPDIR}/missing-target.md" should not be exist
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
        It "Then: [Edge] T-LIB-ASCP-47: skips the link and aligns only the regular file's modification time to the source"
          When call sync_asset_mtimes "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          Assert is_old "${NAMING_TMPDIR}/outside/a.md"
          Assert same_mtime "${NAMING_TMPDIR}/src/b.md" "${NAMING_TMPDIR}/dest/b.md"
          The path "${NAMING_TMPDIR}/dest/b.md" should not be symlink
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
        It "Then: [Error] T-LIB-ASCP-72: returns 1 with one error line and no 'Broken pipe'"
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

    # Helper: succeed when <dir> exists and has no entries
    is_empty_dir() {
      [[ -d "$1" && -z "$(ls -A "$1")" ]]
    }

    Describe "Given: the source and the destination exist as empty directories"
      setup_empty_dirs() {
        mkdir -p "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
      }
      BeforeEach "setup_empty_dirs"

      Describe "When: _copy_listed_assets is called with an empty list"
        It "Then: [Normal] T-LIB-ASCP-66: copies nothing and returns 0 with no output"
          When call _copy_listed_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" ""
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          Assert is_empty_dir "${NAMING_TMPDIR}/dest"
        End
      End
    End

    Describe "Given: the source has .gitignore.org and b.md, and the destination is empty"
      setup_org_and_plain() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "IGNORE"
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        mkdir -p "${NAMING_TMPDIR}/dest"
      }
      BeforeEach "setup_org_and_plain"

      Describe "When: _copy_listed_assets is called with a two-item list"
        It "Then: [Normal] T-LIB-ASCP-67: copies under the name without .org and prints each dst_rel"
          When call _copy_listed_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" $'.gitignore.org\nb.md'
          The status should equal 0
          The line 1 of output should equal ".gitignore"
          The line 2 of output should equal "b.md"
          The lines of output should equal 2
          The contents of file "${NAMING_TMPDIR}/dest/.gitignore" should equal "IGNORE"
          The contents of file "${NAMING_TMPDIR}/dest/b.md" should equal "B"
          The path "${NAMING_TMPDIR}/dest/.gitignore.org" should not be exist
        End
      End
    End

    Describe "Given: the source has sub/a.md and a regular file exists where the destination subdirectory should be"
      setup_listed_dest_subdir_blocked() {
        put_file "${NAMING_TMPDIR}/src/sub" "a.md" "A"
        put_file "${NAMING_TMPDIR}/dest" "sub" "file"
      }
      BeforeEach "setup_listed_dest_subdir_blocked"

      Describe "When: _copy_listed_assets is called with a list of sub/a.md"
        It "Then: [Error] T-LIB-ASCP-68: reports a copy error and returns 1"
          When call _copy_listed_assets "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "sub/a.md"
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: failed to copy file: ${NAMING_TMPDIR}/dest/sub/a.md"
        End
      End
    End
  End
End
