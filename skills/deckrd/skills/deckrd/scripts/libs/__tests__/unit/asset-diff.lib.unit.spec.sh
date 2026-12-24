#!/usr/bin/env bash
# asset-diff.lib.unit.spec.sh - ShellSpec tests for asset-diff.lib.sh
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
  # Helper: write <content> to <dir>/<name>, creating <dir>
  put_file() {
    mkdir -p "$1"
    printf '%s\n' "$3" >"$1/$2"
  }

  # Helper: set the mtime of <path> to the past, so the other side is newer
  make_old() {
    touch -d '2000-01-01 00:00:00' "$1"
  }

  # Helper: create symlink <link> pointing at <target>, creating the parent of <link>
  # MSYS=winsymlinks:nativestrict lets Git Bash create a native (even dangling) symlink; harmless elsewhere.
  put_symlink() {
    mkdir -p "$(dirname "$2")"
    MSYS=winsymlinks:nativestrict ln -s "$1" "$2"
  }

  # Helper: succeed when <path> still has the past mtime set by make_old
  is_old() {
    [[ "$(stat -c %Y "$1")" == "$(date -d '2000-01-01 00:00:00' +%s)" ]]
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
  # only run natively on Windows Git Bash: `SHELLSPEC_NO_WSL=1 pnpm run test:sh <this spec>`.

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

    Describe "Given: the source directory is empty"
      setup_empty_src() {
        mkdir -p "${NAMING_TMPDIR}/src"
      }
      Before "setup_empty_src"

      Describe "When: _list_all_files is called"
        It "Then: [Edge] T-LIB-LALF-04: prints nothing"
          When call _list_all_files "${NAMING_TMPDIR}/src"
          The status should equal 0
          The output should equal ""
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

    Describe "Given: the source directory has a file, and the path is given with a trailing slash"
      setup_single_file() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "a"
      }
      Before "setup_single_file"

      Describe "When: _list_all_files is called"
        It "Then: [Edge] T-LIB-LALF-06: prints relative paths without a leading /"
          When call _list_all_files "${NAMING_TMPDIR}/src/"
          The status should equal 0
          The output should equal "a.md"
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
  End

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

    Describe "Given: a file with the same name, newer than the source and with the same content, exists at the destination"
      setup_dest_up_to_date() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "same"
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "same"
      }
      BeforeEach "setup_dest_up_to_date"

      Describe "When: list_asset_files is called"
        It "Then: [Normal] T-LIB-LAF-04: prints nothing because the file is already placed and up to date"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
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

    Describe "Given: an older file with different content that matches a keep pattern exists at the destination"
      setup_dest_keep_outdated() {
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "upstream"
        put_file "${NAMING_TMPDIR}/dest/rules" ".gitignore" "user"
        make_old "${NAMING_TMPDIR}/dest/rules/.gitignore"
      }
      BeforeEach "setup_dest_keep_outdated"

      Describe "When: list_asset_files is called with the keep pattern '*/.gitignore'"
        It "Then: [Edge] T-LIB-LAF-08: prints nothing for keep matches and leaves the destination unchanged"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" '*/.gitignore'
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/rules/.gitignore" should equal "user"
        End
      End
    End

    Describe "Given: the source has a dotfile that matches a keep pattern and the destination does not exist"
      setup_keep_src_only() {
        put_file "${NAMING_TMPDIR}/src/rules" ".gitignore.org" "upstream"
      }
      BeforeEach "setup_keep_src_only"

      Describe "When: list_asset_files is called with the keep pattern '*/.gitignore'"
        It "Then: [Edge] T-LIB-LAF-09: prints src_rel even for a keep match because it is not yet placed"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" '*/.gitignore'
          The status should equal 0
          The output should equal "rules/.gitignore.org"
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

    Describe "Given: the source has a nested file and the destination directory does not exist"
      setup_nested_src_no_dest() {
        put_file "${NAMING_TMPDIR}/src/rules" "a.md" "A"
      }
      BeforeEach "setup_nested_src_no_dest"

      Describe "When: list_asset_files is called"
        It "Then: [Edge] T-LIB-LAF-13: prints src_rel but does not create the destination directory"
          When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "rules/a.md"
          The path "${NAMING_TMPDIR}/dest" should not be exist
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
        # Differs from T-LIB-LAF-09 (nested only, pattern '*/.gitignore', no dest dir):
        # covers the top-level `.gitignore` with the real ASSET_KEEP_PATTERNS and an existing dest dir.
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

      Describe "When: list_asset_files is called with --force"
        # Differs from T-LIB-LAF-04: --force ignores dest mtime and content.
        It "Then: [Normal] T-LIB-LAF-18: prints src_rel even if placed and up to date"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "a.md"
        End
      End

      Describe "When: list_asset_files is called with --force as the third argument"
        # Differs from T-LIB-LAF-18: --force is recognized only as $1; elsewhere it does not enable force mode.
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
        # Differs from T-LIB-LAF-08: --force ignores keep patterns.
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

    Describe "Given: the source directory is empty and the destination does not exist (force mode)"
      setup_force_empty_src() {
        mkdir -p "${NAMING_TMPDIR}/src"
      }
      BeforeEach "setup_force_empty_src"

      Describe "When: list_asset_files is called with --force"
        It "Then: [Edge] T-LIB-LAF-25: prints nothing and ends with status 0"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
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

    Describe "Given: an older file with the same name and different content exists at the destination (missing-only mode)"
      setup_missing_only_dest_outdated() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "new"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "old"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_missing_only_dest_outdated"

      Describe "When: list_asset_files is called with --missing-only"
        # Differs from T-LIB-LAF-03: --missing-only ignores dest mtime and content.
        It "Then: [Normal] T-LIB-LAF-27: prints nothing because it is placed and leaves the destination content and mtime unchanged"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "old"
          Assert is_old "${NAMING_TMPDIR}/dest/a.md"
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
        End
      End
    End

    Describe "Given: a file with the same name, newer than the source and with different content (user edit), exists at the destination (missing-only mode)"
      setup_missing_only_dest_user_edited() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "upstream"
        make_old "${NAMING_TMPDIR}/src/a.md"
        put_file "${NAMING_TMPDIR}/dest" "a.md" "user"
      }
      BeforeEach "setup_missing_only_dest_user_edited"

      Describe "When: list_asset_files is called with --missing-only"
        It "Then: [Normal] T-LIB-LAF-30: prints nothing because it is placed and leaves the destination unchanged"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The contents of file "${NAMING_TMPDIR}/dest/a.md" should equal "user"
        End
      End
    End

    Describe "Given: the destination is a symlink to a file outside the project (missing-only mode)"
      Skip if "symlinks are not supported on this host" symlink_unsupported
      setup_missing_only_dest_symlink() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "NEW"
        put_file "${NAMING_TMPDIR}/outside" "a.md" "OLD"
        put_symlink "${NAMING_TMPDIR}/outside/a.md" "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_missing_only_dest_symlink"

      Describe "When: list_asset_files is called with --missing-only"
        It "Then: [Edge] T-LIB-LAF-31: treats a link as placed, prints nothing, and leaves the link target unchanged"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal ""
          The path "${NAMING_TMPDIR}/dest/a.md" should be symlink
          The contents of file "${NAMING_TMPDIR}/outside/a.md" should equal "OLD"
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

      Describe "When: list_asset_files is called with --missing-only and ASSET_KEEP_PATTERNS"
        It "Then: [Edge] T-LIB-LAF-37: in missing-only mode too, excludes files that would be placed onto themselves and prints nothing"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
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

      Describe "When: list_asset_files is called with --missing-only and ASSET_KEEP_PATTERNS"
        It "Then: [Edge] T-LIB-LAF-40: in missing-only mode too, excludes files under the linked subdirectory and prints only top.md"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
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

      Describe "When: list_asset_files is called with --missing-only and ASSET_KEEP_PATTERNS"
        It "Then: [Edge] T-LIB-LAF-43: in missing-only mode too, excludes files under the link to a different level and prints only a.md and top.md"
          When call list_asset_files --missing-only "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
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

    Describe "Given: the destination is an older 0-byte file"
      setup_zero_byte_dest() {
        put_file "${NAMING_TMPDIR}/src" "a.md" "A"
        mkdir -p "${NAMING_TMPDIR}/dest"
        : >"${NAMING_TMPDIR}/dest/a.md"
        make_old "${NAMING_TMPDIR}/dest/a.md"
      }
      BeforeEach "setup_zero_byte_dest"

      It "Then: [Edge] T-LIB-LAF-56: lists it as outdated"
        When call list_asset_files "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
        The status should equal 0
        The output should equal "a.md"
      End
    End
  End

  Describe "T-LIB-IAD: init_asset_dirs"
    # Helper: clear asset variables so each case starts from an unset state
    unset_asset_vars() {
      unset INITS_DIR RULES_SRC_DIR RULES_INDEX_SRC_DIR CLAUDE_RULES_SRC_DIR DOCS_SRC_DIR \
        LOCAL_SRC_DIR DECKRD_RULES_DIR DOCS_RULES_ROOT_DIR CLAUDE_RULES_DIR CLAUDE_RULES_INDEX_DIR \
        ASSET_TARGETS
    }
    Before "unset_asset_vars"

    Describe "Given: the asset variables are unset"
      Describe "When: init_asset_dirs is called"
        It "Then: [Normal] T-LIB-IAD-01: ASSET_TARGETS has 5 entries in the defined order"
          When call init_asset_dirs
          The status should equal 0
          The value "${#ASSET_TARGETS[@]}" should equal 5
          The value "${ASSET_TARGETS[0]}" should equal "claude-rules|${CLAUDE_RULES_SRC_DIR}|${CLAUDE_RULES_DIR}"
          The value "${ASSET_TARGETS[1]}" should equal "deckrd-rules-index|${RULES_INDEX_SRC_DIR}|${CLAUDE_RULES_INDEX_DIR}"
          The value "${ASSET_TARGETS[2]}" should equal "docs|${DOCS_SRC_DIR}|${DECKRD_DOCS_DIR}|rules/*"
          The value "${ASSET_TARGETS[3]}" should equal "docs|${DOCS_SRC_DIR}|${PROJECT_ROOT}/docs/.deckrd|!(rules/*)"
          The value "${ASSET_TARGETS[4]}" should equal "local-deckrd|${LOCAL_SRC_DIR}|${DECKRD_LOCAL_DATA}"
        End

        It "Then: [Normal] T-LIB-IAD-02: default values are set"
          When call init_asset_dirs
          The status should equal 0
          The variable CLAUDE_RULES_SRC_DIR should equal "${DECKRD_ROOT}/assets/inits/claude-rules"
          The variable CLAUDE_RULES_DIR should equal "${PROJECT_ROOT}/.claude/rules/claude-rules"
          The variable CLAUDE_RULES_INDEX_DIR should equal "${PROJECT_ROOT}/.claude/rules/deckrd-rules"
          The value "${ASSET_TARGETS[0]}" should equal "claude-rules|${DECKRD_ROOT}/assets/inits/claude-rules|${PROJECT_ROOT}/.claude/rules/claude-rules"
        End

        It "Then: [Normal] T-LIB-IAD-03: RULES_SRC_DIR and DECKRD_RULES_DIR are not set"
          When call init_asset_dirs
          The status should equal 0
          The variable RULES_SRC_DIR should be undefined
          The variable DECKRD_RULES_DIR should be undefined
        End
      End
    End

    Describe "Given: CLAUDE_RULES_SRC_DIR and CLAUDE_RULES_DIR are preset"
      preset_claude_rules_dirs() {
        CLAUDE_RULES_SRC_DIR="/tmp/src/claude-rules"
        CLAUDE_RULES_DIR="/tmp/dst/claude-rules"
      }
      Before "preset_claude_rules_dirs"

      Describe "When: init_asset_dirs is called"
        It "Then: [Normal] T-LIB-IAD-04: the preset values are reflected in ASSET_TARGETS"
          When call init_asset_dirs
          The status should equal 0
          The value "${ASSET_TARGETS[0]}" should equal "claude-rules|/tmp/src/claude-rules|/tmp/dst/claude-rules"
        End
      End
    End

    Describe "Given: CLAUDE_RULES_SRC_DIR is set to an empty string"
      preset_empty_claude_rules_src() {
        CLAUDE_RULES_SRC_DIR=""
      }
      Before "preset_empty_claude_rules_src"

      Describe "When: init_asset_dirs is called"
        It "Then: [Error] T-LIB-IAD-05: an empty variable falls back to its default"
          When call init_asset_dirs
          The status should equal 0
          The variable CLAUDE_RULES_SRC_DIR should equal "${DECKRD_ROOT}/assets/inits/claude-rules"
        End
      End
    End

    Describe "Given: only INITS_DIR is preset"
      preset_inits_dir() {
        # shellcheck disable=SC2034  # read by init_asset_dirs
        INITS_DIR="/tmp/inits"
      }
      Before "preset_inits_dir"

      Describe "When: init_asset_dirs is called"
        It "Then: [Edge] T-LIB-IAD-06: each source directory is under INITS_DIR"
          When call init_asset_dirs
          The status should equal 0
          The value "${ASSET_TARGETS[2]}" should equal "docs|/tmp/inits/docs|${DECKRD_DOCS_DIR}|rules/*"
          The variable LOCAL_SRC_DIR should equal "/tmp/inits/local-deckrd"
        End
      End
    End

    Describe "Given: after init_asset_dirs has been called once"
      Before "init_asset_dirs"

      Describe "When: init_asset_dirs is called again"
        It "Then: [Edge] T-LIB-IAD-07: ASSET_TARGETS stays at 5 entries after a repeated call"
          When call init_asset_dirs
          The status should equal 0
          The value "${#ASSET_TARGETS[@]}" should equal 5
        End
      End
    End
  End

  Describe "T-LIB-WRM: workspaces_rule_missing"
    # Test data: gitignore contents passed as the argument (the function reads no file)
    _GITIGNORE_NO_RULE=$'*\n!README*\n!.gitignore'
    _GITIGNORE_NO_RULE_CRLF=$'*\r\n!README*\r\n!.gitignore\r\n'
    _GITIGNORE_NEAR_MISS=$'!/workspaces/**\n# !/workspaces/\n !/workspaces/'
    _GITIGNORE_RULE=$'*\n!/workspaces/'
    _GITIGNORE_RULE_CRLF=$'*\r\n!/workspaces/\r\n'

    Describe "Given: gitignore content without a !/workspaces/ line"
      Describe "When: normal cases"
        It "Then: [Normal] T-LIB-WRM-01: LF content is judged as missing the rule and ends with status 0"
          When call workspaces_rule_missing "$_GITIGNORE_NO_RULE"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-WRM-02: CRLF content is also judged as missing the rule and ends with status 0"
          When call workspaces_rule_missing "$_GITIGNORE_NO_RULE_CRLF"
          The status should equal 0
        End
      End
    End

    Describe "Given: content with only lines that resemble !/workspaces/ but do not match exactly"
      Describe "When: error cases"
        It "Then: [Error] T-LIB-WRM-03: partial matches, comments and lines with leading spaces are not treated as the rule and end with status 0"
          When call workspaces_rule_missing "$_GITIGNORE_NEAR_MISS"
          The status should equal 0
        End
      End
    End

    Describe "Given: content with a !/workspaces/ line, or empty content"
      Describe "When: edge cases"
        It "Then: [Edge] T-LIB-WRM-04: an LF rule line is judged as having the rule and ends with status 1"
          When call workspaces_rule_missing "$_GITIGNORE_RULE"
          The status should equal 1
        End

        It "Then: [Edge] T-LIB-WRM-05: ignores a trailing CR, is judged as having the rule, prints nothing, and ends with status 1"
          When call workspaces_rule_missing "$_GITIGNORE_RULE_CRLF"
          The status should equal 1
          The output should equal ""
          The stderr should equal ""
        End

        It "Then: [Edge] T-LIB-WRM-06: empty content is judged as missing the rule and ends with status 0"
          When call workspaces_rule_missing ""
          The status should equal 0
        End
      End
    End

    Describe "Given: a rule line with trailing whitespace"
      It "Then: [Edge] T-LIB-WRM-07: is not treated as the rule and ends with status 0"
        When call workspaces_rule_missing "!/workspaces/ "
        The status should equal 0
      End
    End
  End

  Describe "T-LIB-WRB: workspaces_rule_block"
    # Test data: template contents passed as the argument (the function reads no file)
    _TEMPLATE_TWO_SECTIONS=$'*
## ---- ##
##  Unrelated section ##
## ---- ##
!README*
## ---- ##
##  Shared notes layer: track workspaces/ only ##
## ---- ##
!/workspaces/
!/workspaces/**'
    _BLOCK_OF_TWO_SECTIONS=$'## ---- ##
##  Shared notes layer: track workspaces/ only ##
## ---- ##
!/workspaces/
!/workspaces/**'
    _TEMPLATE_MARKERLESS=$'*
!README*'
    _TEMPLATE_MARKER_NO_BANNER=$'*
##  Shared notes layer: track workspaces/ only ##'

    # Helper: print a template file from the line just above its first marker line through EOF
    # Computed with grep/tail from the file, independently of the sed in workspaces_rule_block
    _expected_rule_block() {
      local marker_line
      marker_line="$(grep -n -m 1 -F 'Shared notes layer' "$1" | cut -d: -f1)"
      tail -n "+$((marker_line - 1))" "$1"
    }

    Describe "Given: template content with a marker line and the banner line just above it"
      TEMPLATE="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/assets/inits/local-deckrd/.gitignore.org"
      read_bundled_template() {
        TEMPLATE_CONTENT="$(cat -- "$TEMPLATE")"
      }
      Before "read_bundled_template"

      Describe "When: normal cases"
        It "Then: [Normal] T-LIB-WRB-01: prints a block that exactly matches the bundled template from the banner line above the marker to the end"
          When call workspaces_rule_block "$TEMPLATE_CONTENT"
          The status should equal 0
          The output should equal "$(_expected_rule_block "$TEMPLATE")"
        End

        It "Then: [Normal] T-LIB-WRB-02: prints from the banner line above the marker to the end, without the unrelated preceding section"
          When call workspaces_rule_block "$_TEMPLATE_TWO_SECTIONS"
          The status should equal 0
          The output should equal "$_BLOCK_OF_TWO_SECTIONS"
          The output should not include "Unrelated section"
        End
      End
    End

    Describe "Given: template content without a marker line"
      Describe "When: error cases"
        It "Then: [Error] T-LIB-WRB-03: prints nothing and ends with status 1"
          When call workspaces_rule_block "$_TEMPLATE_MARKERLESS"
          The status should equal 1
          The output should equal ""
        End
      End
    End

    Describe "Given: template content with a marker line but no banner line above it"
      Describe "When: edge cases"
        It "Then: [Edge] T-LIB-WRB-04: prints nothing and ends with status 1 because there is no block start"
          When call workspaces_rule_block "$_TEMPLATE_MARKER_NO_BANNER"
          The status should equal 1
          The output should equal ""
        End
      End
    End

    Describe "Given: empty template content"
      It "Then: [Edge] T-LIB-WRB-05: prints nothing and ends with status 1"
        When call workspaces_rule_block ""
        The status should equal 1
        The output should equal ""
      End
    End
  End
End
