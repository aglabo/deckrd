#!/usr/bin/env bash
# asset-diff.lib.list.unit.spec.sh - ShellSpec tests for asset-diff.lib.sh - list_asset_files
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
  # Helper: report whether this host cannot create a symlink, or its filesystem is case-sensitive
  # A case-variant path names the same directory only on a case-insensitive filesystem.
  # @return 0 if a case-variant symlink cannot name the source, 1 if it can
  case_variant_symlink_unsupported() {
    local probe_dir rc=1
    symlink_unsupported && return 0
    probe_dir="$(make_spec_tmpdir)" || return 0
    mkdir "${probe_dir}/case"
    [[ -d "${probe_dir}/CASE" ]] || rc=0
    rm -rf "$probe_dir"
    return "$rc"
  }

  # Note: the case-variant (T-LIB-LAF-46) and drive-letter (T-LIB-LAF-50, 51) cases need
  # a case-insensitive filesystem and `cygpath`, so they are skipped under the default WSL runner and
  # only run natively on Windows Git Bash: `pnpm run test:sh:gitbash`.

  # Helper: report whether this host cannot spell paths with a drive letter, or cannot create a symlink
  # Drive-letter paths (`C:/...`) come from `cygpath -m`, which only Git Bash / Cygwin provide.
  # @return 0 if drive-letter symlink cases cannot run, 1 if they can
  drive_path_symlink_unsupported() {
    command -v cygpath >/dev/null 2>&1 || return 0
    symlink_unsupported
  }

  # Helper: print <path> in drive-letter form (`C:/...`)
  drive_path() {
    cygpath -m "$1"
  }

  # Helper: call list_asset_files in <mode> (`default`, `--missing-only`, or `--force`)
  # @arg $1 Mode; `default` passes no mode flag
  # @arg $2+ Arguments for list_asset_files
  list_in_mode() {
    local mode="$1"
    shift
    if [[ "$mode" == 'default' ]]; then
      list_asset_files "$@"
    else
      list_asset_files "$mode" "$@"
    fi
  }

  Describe "T-LIB-LAF: list_asset_files"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: the source has nested directories and a top-level file, and the destination does not exist"
      setup_nested_and_top_src() {
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
      }
      BeforeEach "setup_nested_and_top_src"

      Describe "When: list_asset_files is called"
        It "Then: [Normal] T-LIB-LAF-01: prints all files as src_rel in listing order"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' rules/a.md top.md)"
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest" should not be exist
        End
      End
    End

    Describe "Given: the source has a dotfile with .org and the destination does not exist"
      setup_org_src() {
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "ignored"
      }
      BeforeEach "setup_org_src"

      Describe "When: list_asset_files is called"
        It "Then: [Normal] T-LIB-LAF-02: prints the source relative path keeping .org"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "rules/.gitignore.org"
        End
      End
    End

    Describe "Given: an older file with the same name and different content exists at the destination"
      setup_dest_outdated() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "new"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "old"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_outdated"

      Describe "When: list_asset_files is called"
        It "Then: [Normal] T-LIB-LAF-03: prints src_rel and leaves the destination file unchanged"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "old"
        End
      End
    End

    Describe "Given: the source directory does not exist"
      Describe "When: list_asset_files is called"
        It "Then: [Error] T-LIB-LAF-05: prints nothing and ends with status 0"
          When call list_asset_files "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a file with the same name, newer than the source and with different content (user edit), exists at the destination"
      setup_dest_user_edited() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "upstream"
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "user edit"
      }
      BeforeEach "setup_dest_user_edited"

      Describe "When: list_asset_files is called"
        It "Then: [Edge] T-LIB-LAF-06: treats it as a user edit, prints nothing, and leaves the destination unchanged"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "user edit"
        End
      End
    End

    Describe "Given: a file with the same name, older than the source and with the same content, exists at the destination"
      setup_dest_old_same() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_old_same"

      Describe "When: list_asset_files is called"
        It "Then: [Edge] T-LIB-LAF-07: prints nothing because the content is the same"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: the destination is a symlink to a nonexistent target (dangling)"
      Skip if "dangling symlinks are not supported on this host" dangling_symlink_unsupported
      setup_dest_dangling_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_symlink "${NAMING_TMPDIR}/missing-target.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_dangling_symlink"

      Describe "When: list_asset_files is called"
        It "Then: [Edge] T-LIB-LAF-10: treats it as placed, prints nothing, and keeps the symlink"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The path "${NAMING_TMPDIR}/missing-target.md" should not be exist
        End
      End
    End

    Describe "Given: the destination is a symlink to an older file outside the project with different content"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_symlink_outdated() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        make_old "${NAMING_TMPDIR}/outside/a.md"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_symlink_outdated"

      Describe "When: list_asset_files is called"
        It "Then: [Normal] T-LIB-LAF-11: treats it as placed and prints nothing even if the link target is older and differs"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
          Assert is_old "${NAMING_TMPDIR}/outside/a.md"
        End
      End
    End

    Describe "Given: the destination is a symlink pointing to itself (loop)"
      Skip if "dangling symlinks are not supported on this host" dangling_symlink_unsupported
      setup_dest_symlink_loop() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_symlink "${NAMING_TMPDIR}/dest/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_symlink_loop"

      Describe "When: list_asset_files is called"
        # Characterization: passes before the symlink guard; RED confirmed by dropping `! -L` from the existence check.
        It "Then: [Error] T-LIB-LAF-12: treats a looping link as placed and prints nothing"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
        End
      End
    End

    Describe "Given: there are placed and unplaced files, and src/dest are given with \ separators and a trailing separator"
      setup_backslash_src_dest() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src/rules" "b.md" "B"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "A"
        make_old "${NAMING_TMPDIR}/src/a.md"
        bs="${NAMING_TMPDIR//\//\\}"
      }
      BeforeEach "setup_backslash_src_dest"

      Describe "When: list_asset_files is called"
        It "Then: [Edge] T-LIB-LAF-14: resolves the destination correctly and prints only the unplaced src_rel"
          When call list_asset_files "${bs}\\src\\" "${bs}\\dest\\"
          The status should equal 0
          The output should equal "rules/b.md"
          The stderr should equal ""
        End
      End
    End

    Describe "Given: the source directory is empty and the destination does not exist"
      setup_empty_src_no_dest() {
        mkdir -p "${NAMING_TMPDIR}/src"
      }
      BeforeEach "setup_empty_src_no_dest"

      Describe "When: list_asset_files is called"
        It "Then: [Edge] T-LIB-LAF-15: prints nothing"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: top-level and nested .gitignore and my.gitignore are placed, older and with different content"
      setup_dest_gitignores_outdated() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "up1"
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "up2"
        put_file "${NAMING_TMPDIR}/src" "my.gitignore" "up3"
        put_file "${NAMING_TMPDIR}/dest" ".gitignore" "u1"
        put_file "${NAMING_TMPDIR}/dest/rules" ".gitignore" "u2"
        put_file "${NAMING_TMPDIR}/dest" "my.gitignore" "u3"
        make_old "${NAMING_TMPDIR}/dest/.gitignore"
        make_old "${NAMING_TMPDIR}/dest/rules/.gitignore"
        make_old "${NAMING_TMPDIR}/dest/my.gitignore"
      }
      BeforeEach "setup_dest_gitignores_outdated"

      Describe "When: list_asset_files is called with ASSET_KEEP_PATTERNS"
        # Boundary: `.gitignore` at the top level and at any depth is kept;
        # `my.gitignore` only ends in `.gitignore`, so it must still be reported.
        It "Then: [Edge] T-LIB-LAF-16: excludes only .gitignore at any depth and prints my.gitignore"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal "my.gitignore"
          The contents of file "${NAMING_TMPDIR}/dest/.gitignore" should equal "u1"
          The contents of file "${NAMING_TMPDIR}/dest/rules/.gitignore" should equal "u2"
          The contents of file "${NAMING_TMPDIR}/dest/my.gitignore" should equal "u3"
        End
      End
    End

    Describe "Given: the source has top-level and nested .gitignore.org and the destination has no .gitignore"
      setup_dest_gitignores_missing() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "up1"
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "up2"
        mkdir -p "${NAMING_TMPDIR}/dest"
      }
      BeforeEach "setup_dest_gitignores_missing"

      Describe "When: list_asset_files is called with ASSET_KEEP_PATTERNS"
        # The keep patterns do not hide a file that is not placed yet:
        # top-level and nested `.gitignore` with the real ASSET_KEEP_PATTERNS and an existing dest dir.
        It "Then: [Edge] T-LIB-LAF-17: prints .gitignore.org and rules/.gitignore.org for unplaced protected files"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The line 1 of output should equal ".gitignore.org"
          The line 2 of output should equal "rules/.gitignore.org"
          The lines of output should equal 2
          The path "${NAMING_TMPDIR}/dest/.gitignore" should not be exist
          The path "${NAMING_TMPDIR}/dest/rules/.gitignore" should not be exist
        End
      End
    End

    Describe "Given: a file with the same name, newer than the source and with the same content, exists at the destination (--force check)"
      setup_force_dest_up_to_date() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "A"
      }
      BeforeEach "setup_force_dest_up_to_date"

      Describe "When: list_asset_files is called with --force as the third argument"
        # --force is recognized only as $1; elsewhere it does not enable force mode.
        It "Then: [Edge] T-LIB-LAF-19: does not enter force mode and prints nothing"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" --force
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: a file with the same name, newer than the source and with different content (user edit), exists at the destination (force mode)"
      setup_force_dest_user_edited() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "upstream"
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "user"
      }
      BeforeEach "setup_force_dest_user_edited"

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-06: --force reports user-edited files too.
        It "Then: [Normal] T-LIB-LAF-20: prints src_rel even if user-edited and leaves the destination unchanged"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "user"
        End
      End
    End

    Describe "Given: the destination is a symlink to a file outside the project (force mode)"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_force_dest_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_force_dest_symlink"

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-11: --force ignores the symlink check.
        # Characterization: passes before the symlink guard; RED confirmed by disabling the --force branch.
        It "Then: [Edge] T-LIB-LAF-21: in force mode, prints src_rel even for a link and leaves the destination unchanged"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
        End
      End
    End

    Describe "Given: the source directory does not exist (force mode)"
      Describe "When: list_asset_files is called with --force"
        It "Then: [Error] T-LIB-LAF-22: prints nothing, ends with status 0, and does not create the destination"
          When call list_asset_files --force "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest" should not be exist
        End
      End
    End

    Describe "Given: a .gitignore that matches a keep pattern exists at the destination (force mode)"
      setup_force_dest_keep_exists() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "upstream"
        put_file "${NAMING_TMPDIR}/dest" ".gitignore" "user"
      }
      BeforeEach "setup_force_dest_keep_exists"

      Describe "When: list_asset_files is called with --force and ASSET_KEEP_PATTERNS"
        # Differs from T-LIB-LAF-16: --force ignores keep patterns.
        It "Then: [Edge] T-LIB-LAF-23: prints .gitignore.org even for a keep match and leaves the destination unchanged"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal ".gitignore.org"
          The contents of file "${NAMING_TMPDIR}/dest/.gitignore" should equal "user"
        End
      End
    End

    Describe "Given: unplaced, nested and placed files are mixed (force mode)"
      setup_force_mixed() {
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        put_file "${NAMING_TMPDIR}/src" "Z.md" "Z"
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src/rules" "c.md" "C"
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "A"
      }
      BeforeEach "setup_force_mixed"

      Describe "When: list_asset_files is called with --force"
        It "Then: [Edge] T-LIB-LAF-24: prints all files byte-sorted and does not create the destination directory"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' Z.md a.md b.md rules/c.md)"
          The path "${NAMING_TMPDIR}/dest/rules" should not be exist
        End
      End
    End

    Describe "Given: the source has top-level and nested files and the destination does not exist (missing-only mode)"
      setup_missing_only_no_dest() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src/sub" "b.md" "B"
      }
      BeforeEach "setup_missing_only_no_dest"

      Describe "When: list_asset_files is called with --missing-only"
        It "Then: [Normal] T-LIB-LAF-26: prints all files as src_rel and does not create the destination directory"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' a.md sub/b.md)"
          The path "${NAMING_TMPDIR}/dest" should not be exist
        End
      End
    End

    Describe "Given: the source directory does not exist (missing-only mode)"
      Describe "When: list_asset_files is called with --missing-only"
        It "Then: [Error] T-LIB-LAF-28: prints nothing, ends with status 0, and does not create the destination"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
          The path "${NAMING_TMPDIR}/dest" should not be exist
        End
      End
    End

    Describe "Given: placed and unplaced files, nested and with .org, are mixed (missing-only mode)"
      setup_missing_only_mixed() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        put_file "${NAMING_TMPDIR}/src/sub" "c.md" "C"
        put_file "${NAMING_TMPDIR}/src/sub" "d.md.org" "D"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "old-a"
        put_file "${NAMING_TMPDIR}/dest/sub" "d.md" "old-d"
        make_old "${NAMING_TMPDIR}/dest/a.md"
        make_old "${NAMING_TMPDIR}/dest/sub/d.md"
      }
      BeforeEach "setup_missing_only_mixed"

      Describe "When: list_asset_files is called with --missing-only"
        # Differs from the default mode: outdated a.md and sub/d.md are excluded because they exist.
        It "Then: [Normal] T-LIB-LAF-29: excludes files present at the destination and prints only the unplaced ones"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' b.md sub/c.md)"
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "old-a"
          The contents of file "${NAMING_TMPDIR}/dest/sub/d.md" should equal "old-d"
          Assert is_old "${NAMING_TMPDIR}/dest/a.md"
        End
      End
    End

    Describe "Given: the destination is a symlink to a nonexistent target (dangling, missing-only mode)"
      Skip if "dangling symlinks are not supported on this host" dangling_symlink_unsupported
      setup_missing_only_dest_dangling() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_symlink "${NAMING_TMPDIR}/missing-target.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_missing_only_dest_dangling"

      Describe "When: list_asset_files is called with --missing-only"
        It "Then: [Edge] T-LIB-LAF-32: treats a dangling link as placed and prints nothing"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The path "${NAMING_TMPDIR}/missing-target.md" should not be exist
        End
      End
    End

    Describe "Given: the destination directory is a symlink to a directory other than the source"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_dir_symlink_outside() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        make_old "${NAMING_TMPDIR}/outside/a.md"
        put_symlink "${NAMING_TMPDIR}/outside" "${NAMING_TMPDIR}/dest"
      }
      BeforeEach "setup_dest_dir_symlink_outside"

      Describe "When: list_asset_files is called"
        # Differs from T-LIB-LAF-36: dest_dir links to a directory other than src_dir, so it is not a self-deploy.
        # Characterization: passes before the fix; RED confirmed by making _asset_dest_is_blocked always block.
        It "Then: [Normal] T-LIB-LAF-33: prints the older file in the link target as an update candidate and leaves the link target unchanged"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The path "${NAMING_TMPDIR}/dest" should be symlink
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
        End
      End
    End

    Describe "Given: the destination file path is a symlink to a directory other than the source (force mode)"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_force_dest_file_dir_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/outside-dir" "x.md" "X"
        put_symlink "${NAMING_TMPDIR}/outside-dir" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_force_dest_file_dir_symlink"

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-35: a symlink to a directory is not a real directory, so --force still lists it.
        # Characterization: passes before the fix; RED confirmed by dropping `! -L` from the directory check.
        It "Then: [Edge] T-LIB-LAF-34: prints src_rel even for a link to a directory and leaves the link unchanged"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The path "${NAMING_TMPDIR}/outside-dir/a.md" should not be exist
        End
      End
    End

    Describe "Given: a regular directory exists at the destination file path (force mode)"
      setup_force_dest_file_is_dir() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        put_file "${NAMING_TMPDIR}/dest/a.md" "keep.txt" "K"
      }
      BeforeEach "setup_force_dest_file_is_dir"

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-24: --force skips a destination that is a real directory.
        It "Then: [Error] T-LIB-LAF-35: excludes directory destinations from the output and leaves the directory unchanged"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "b.md"
          The path "${NAMING_TMPDIR}/dest/a.md" should be directory
          The contents of file "${NAMING_TMPDIR}/dest/a.md/keep.txt" should equal "K"
          The path "${NAMING_TMPDIR}/dest/a.md/a.md" should not be exist
        End
      End
    End

    Describe "Given: the destination directory is a symlink to the source directory itself"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_dir_symlink_self() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "G"
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
        put_symlink "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
      }
      BeforeEach "setup_dest_dir_symlink_self"

      Describe "When: list_asset_files is called with ASSET_KEEP_PATTERNS"
        # Differs from T-LIB-LAF-17: .gitignore.org would deploy onto the source tree itself, so it is excluded.
        It "Then: [Edge] T-LIB-LAF-36: excludes files that would be placed onto themselves and prints nothing"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal ""
          The path "${NAMING_TMPDIR}/src/.gitignore" should not be exist
        End
      End

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-24: --force also skips self-deploy, since copying a file onto itself fails.
        It "Then: [Edge] T-LIB-LAF-38: in force mode too, excludes files that would be placed onto themselves and prints nothing"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: the destination subdirectory is a symlink to the source's subdirectory of the same name"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_subdir_symlink_self() {
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "G"
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
        mkdir -p "${NAMING_TMPDIR}/dest"
        put_symlink "${NAMING_TMPDIR}/src/rules" "${NAMING_TMPDIR}/dest/rules"
      }
      BeforeEach "setup_dest_subdir_symlink_self"

      Describe "When: list_asset_files is called with ASSET_KEEP_PATTERNS"
        # Differs from T-LIB-LAF-36: only the files under the linked subdirectory are self-deploys.
        It "Then: [Edge] T-LIB-LAF-39: excludes files under the linked subdirectory and prints only top.md"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal "top.md"
          The path "${NAMING_TMPDIR}/src/rules/.gitignore" should not be exist
        End
      End

      Describe "When: list_asset_files is called with --force"
        It "Then: [Edge] T-LIB-LAF-41: in force mode too, excludes files under the linked subdirectory and prints only top.md"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "top.md"
        End
      End
    End

    Describe "Given: the destination subdirectory is a symlink to the source root (a different level)"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_subdir_symlink_root() {
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
        put_file "${NAMING_TMPDIR}/src" "a.md" "ORIG"
        # Older than src/rules/a.md, so the default mode would overwrite it through dest/rules/a.md
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "RULE"
        # No counterpart at the source root, so only the location check can exclude rules/only-in-rules.md
        put_file "${NAMING_TMPDIR}/src/rules" "only-in-rules.md" "R"
        mkdir -p "${NAMING_TMPDIR}/dest"
        put_symlink "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest/rules"
      }
      BeforeEach "setup_dest_subdir_symlink_root"

      Describe "When: list_asset_files is called with ASSET_KEEP_PATTERNS"
        # Differs from T-LIB-LAF-39: the link points to the source root, one level above the matching subdirectory.
        It "Then: [Edge] T-LIB-LAF-42: excludes files under the link to a different level and prints only a.md and top.md"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal "$(printf '%s\n' a.md top.md)"
        End
      End

      Describe "When: list_asset_files is called with --force"
        It "Then: [Edge] T-LIB-LAF-44: in force mode too, excludes files under the link to a different level and prints only a.md and top.md"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' a.md top.md)"
        End
      End
    End

    Describe "Given: the destination subdirectory points to the source root through an intermediate directory not in the source"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_subdir_symlink_root_missing_mid() {
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
        put_file "${NAMING_TMPDIR}/src/rules/new" "b.md" "B"
        mkdir -p "${NAMING_TMPDIR}/dest"
        put_symlink "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest/rules"
      }
      BeforeEach "setup_dest_subdir_symlink_root_missing_mid"

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-44: dest/rules/new does not exist, so the check falls back to the nearest existing ancestor.
        It "Then: [Edge] T-LIB-LAF-45: even without the intermediate directory, excludes files under the link to a different level and prints only top.md"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "top.md"
        End
      End
    End

    Describe "Given: the destination subdirectory is a symlink to a source root that differs only in letter case"
      Skip if "case-variant symlinks are not supported on this host" case_variant_symlink_unsupported
      setup_dest_subdir_symlink_root_case_variant() {
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
        put_file "${NAMING_TMPDIR}/src/rules" "only-in-rules.md" "R"
        mkdir -p "${NAMING_TMPDIR}/dest"
        put_symlink "${NAMING_TMPDIR}/SRC" "${NAMING_TMPDIR}/dest/rules"
      }
      BeforeEach "setup_dest_subdir_symlink_root_case_variant"

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-44: the link target differs from src_dir only in letter case, so a string comparison misses it.
        It "Then: [Edge] T-LIB-LAF-46: excludes files under the case-different link and prints only top.md"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "top.md"
        End
      End
    End

    Describe "Given: the destination subdirectory is a symlink to another directory whose name starts with the source's name"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_subdir_symlink_prefix_sibling() {
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
        mkdir -p "${NAMING_TMPDIR}/src2" "${NAMING_TMPDIR}/dest"
        put_symlink "${NAMING_TMPDIR}/src2" "${NAMING_TMPDIR}/dest/rules"
      }
      BeforeEach "setup_dest_subdir_symlink_prefix_sibling"

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-44: src2 only shares a name prefix with src and is not under it, so nothing is blocked.
        It "Then: [Edge] T-LIB-LAF-47: does not exclude files under a link pointing outside the source and prints rules/a.md and top.md"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' rules/a.md top.md)"
        End
      End
    End

    Describe "Given: the destination directory is given as a relative path and its parent does not exist"
      setup_relative_dest_missing() {
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
        cd "${NAMING_TMPDIR}" || return 1
      }
      BeforeEach "setup_relative_dest_missing"

      Describe "When: list_asset_files is called with --force and a relative path"
        # The ancestor walk ends at the current directory, which is outside src, so nothing is blocked.
        It "Then: [Edge] T-LIB-LAF-48: finishes the check without an existing ancestor and prints top.md"
          When call list_asset_files --force "src" "missing/dest"
          The status should equal 0
          The output should equal "top.md"
        End
      End
    End

    Describe "Given: the current directory is inside the source directory and the relative destination path does not exist"
      setup_relative_dest_missing_in_src() {
        put_file "${NAMING_TMPDIR}/src" "top.md" "T"
        cd "${NAMING_TMPDIR}/src" || return 1
      }
      BeforeEach "setup_relative_dest_missing_in_src"

      Describe "When: list_asset_files is called with --force and a relative path"
        # Differs from T-LIB-LAF-48: the walk ends at the current directory, which is src itself, so dest is in the source tree.
        It "Then: [Edge] T-LIB-LAF-49: prints nothing because the destination resolves inside the source tree"
          When call list_asset_files --force "." "out"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: with a drive-letter path, the destination subdirectory is a symlink to the source's subdirectory of the same name"
      Skip if "drive-letter paths or symlinks are not supported on this host" drive_path_symlink_unsupported
      setup_drive_dest_subdir_symlink_self() {
        DRIVE_TMPDIR="$(drive_path "$NAMING_TMPDIR")"
        put_file "${DRIVE_TMPDIR}/src" "top.md" "T"
        put_file "${DRIVE_TMPDIR}/src/rules" "a.md" "A"
        # Deploys to rules/b.md, which does not exist through the link, so only the location check can exclude it
        put_file "${DRIVE_TMPDIR}/src/rules" "b.md.org" "B"
        mkdir -p "${DRIVE_TMPDIR}/dest"
        put_symlink "${DRIVE_TMPDIR}/src/rules" "${DRIVE_TMPDIR}/dest/rules"
      }
      BeforeEach "setup_drive_dest_subdir_symlink_self"

      Describe "When: list_asset_files is called in each mode with a drive-letter path and ASSET_KEEP_PATTERNS"
        Parameters
          "default"
          "--missing-only"
          "--force"
        End

        # Differs from T-LIB-LAF-39..41: Git Bash folds `..` in a drive-letter path textually, so the check must not walk `..`.
        It "Then: [Edge] T-LIB-LAF-50: $1 also excludes files under the linked subdirectory and prints only top.md"
          When call list_in_mode "$1" "${DRIVE_TMPDIR}/src" "${DRIVE_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal "top.md"
        End
      End
    End

    Describe "Given: with a drive-letter path, the destination subdirectory is a symlink to the source root (a different level)"
      Skip if "drive-letter paths or symlinks are not supported on this host" drive_path_symlink_unsupported
      setup_drive_dest_subdir_symlink_root() {
        DRIVE_TMPDIR="$(drive_path "$NAMING_TMPDIR")"
        put_file "${DRIVE_TMPDIR}/src" "top.md" "T"
        # No counterpart at the source root, so only the location check can exclude rules/only-in-rules.md
        put_file "${DRIVE_TMPDIR}/src/rules" "only-in-rules.md" "R"
        mkdir -p "${DRIVE_TMPDIR}/dest"
        put_symlink "${DRIVE_TMPDIR}/src" "${DRIVE_TMPDIR}/dest/rules"
      }
      BeforeEach "setup_drive_dest_subdir_symlink_root"

      Describe "When: list_asset_files is called in each mode with a drive-letter path and ASSET_KEEP_PATTERNS"
        Parameters
          "default"
          "--missing-only"
          "--force"
        End

        # Differs from T-LIB-LAF-50: the link points to the source root, one level above the matching subdirectory.
        It "Then: [Edge] T-LIB-LAF-51: $1 also excludes files under the link to a different level and prints only top.md"
          When call list_in_mode "$1" "${DRIVE_TMPDIR}/src" "${DRIVE_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal "top.md"
        End
      End
    End

    Describe "Given: the destination file path is a symlink to a directory outside the source, and its parent is the source itself"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_dest_file_dir_symlink_in_src() {
        put_file "${NAMING_TMPDIR}/src" "a.md.org" "A"
        mkdir -p "${NAMING_TMPDIR}/outside"
        put_symlink "${NAMING_TMPDIR}/outside" "${NAMING_TMPDIR}/src/a.md"
      }
      BeforeEach "setup_dest_file_dir_symlink_in_src"

      Describe "When: list_asset_files is called with --force and the source directory as the destination"
        # Differs from T-LIB-LAF-34: the parent of the linked dest is src itself, so the check must start at the parent, not follow the link.
        # Only --force is meaningful: the other modes already skip a dest that is a symlink.
        It "Then: [Edge] T-LIB-LAF-52: judges by the parent directory, not the link target, and prints nothing as a self-placement"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: a source directory whose name starts with - is given as a path relative to the current directory"
      setup_relative_src_dash() {
        put_file "${NAMING_TMPDIR}/-s" "t.md" "T"
        cd "${NAMING_TMPDIR}" || return 1
      }
      BeforeEach "setup_relative_src_dash"

      Describe "When: list_asset_files is called with --force and the same directory as the destination"
        # Differs from T-LIB-LAF-49: a leading `-` must not be taken as a find option, or the source tree list ends up empty.
        It "Then: [Edge] T-LIB-LAF-53: prints nothing as a self-placement even for a source starting with -"
          When call list_asset_files --force "-s" "-s"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: the destination file is a hard link to the source file"
      setup_dest_hardlink_to_src() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src" "b.md" "B"
        mkdir -p "${NAMING_TMPDIR}/dest"
        ln "${NAMING_TMPDIR}/src/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_dest_hardlink_to_src"

      Describe "When: list_asset_files is called with --force"
        # cp onto the same file fails, so a hard-linked dest must not be listed even in --force mode.
        It "Then: [Edge] T-LIB-LAF-54: excludes the hard-linked a.md and prints only b.md"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "b.md"
        End
      End
    End


    Describe "Given: a protected-looking file is older and the keep pattern is an empty string"
      setup_empty_keep() {
        put_file "${NAMING_TMPDIR}/src" ".gitignore.org" "upstream"
        put_file "${NAMING_TMPDIR}/dest" ".gitignore" "user"
        make_old "${NAMING_TMPDIR}/dest/.gitignore"
      }
      BeforeEach "setup_empty_keep"

      It "Then: [Edge] T-LIB-LAF-55: an empty keep pattern keeps nothing"
        When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" ""
        The status should equal 0
        The output should equal ".gitignore.org"
      End
    End

    Describe "Given: the source has files inside and outside rules/ and ASSET_EXCLUDE is set"
      setup_exclude_src() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        put_file "${NAMING_TMPDIR}/src/rules" "b.md" "B"
        put_file "${NAMING_TMPDIR}/src/rules/s" "c.md" "C"
      }
      BeforeEach "setup_exclude_src"

      Describe "When: list_asset_files is called with ASSET_EXCLUDE='rules/*'"
        Parameters
          "01" "default"
          "02" "--missing-only"
          "03" "--force"
        End

        It "Then: [Normal] T-LIB-LAF-57-$1: $2 excludes everything under rules/ at any depth"
          ASSET_EXCLUDE='rules/*'
          When call list_in_mode "$2" "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
        End
      End

      Describe "When: list_asset_files is called with ASSET_EXCLUDE='!(rules/*)'"
        Parameters
          "01" "default"
          "02" "--missing-only"
          "03" "--force"
        End

        It "Then: [Normal] T-LIB-LAF-58-$1: $2 lists only the files under rules/"
          ASSET_EXCLUDE='!(rules/*)'
          When call list_in_mode "$2" "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "$(printf '%s\n' rules/b.md rules/s/c.md)"
        End
      End
    End
  End

  Describe "T-LIB-ANDR: _asset_nearest_dir"
    # Helper: run _asset_nearest_dir and print REPLY
    print_nearest_dir() {
      local REPLY
      _asset_nearest_dir "$1"
      printf '%s\n' "$REPLY"
    }

    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

    Describe "Given: no directory of the path exists"
      It "Then: [Edge] T-LIB-ANDR-01: an absolute path walks up to /"
        When call print_nearest_dir "/deckrd-nonexist/x/y"
        The status should equal 0
        The output should equal "/"
      End

      It "Then: [Edge] T-LIB-ANDR-02: a relative path stops at ./"
        cd "${NAMING_TMPDIR}" || return 1
        When call print_nearest_dir "deckrd-nonexist/b"
        The status should equal 0
        The output should equal "./"
      End
    End
  End

  Describe "T-LIB-ARPT: _asset_rooted_path"
    # Helper: run _asset_rooted_path and print REPLY
    print_rooted_path() {
      local REPLY
      _asset_rooted_path "$1"
      printf '%s\n' "$REPLY"
    }

    Describe "Given: paths of each form"
      Parameters
        "01" "C:/x" "C:/x"
        "02" "-s" "./-s"
      End

      It "Then: [Edge] T-LIB-ARPT-01-$1: '$2' is rooted as '$3'"
        When call print_rooted_path "$2"
        The status should equal 0
        The output should equal "$3"
      End
    End
  End
End
