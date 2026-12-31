#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-diff.lib.list-gitbash.unit.spec.sh
# @(#) : ShellSpec tests for list_asset_files that need Git Bash
#
# The cases need a case-insensitive filesystem or `cygpath`, which WSL does not give, so they are
# skipped there. Run them with `pnpm run test:sh:gitbash`.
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

Describe "asset-diff.lib.sh (Git Bash)"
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

  Describe "T-LIB-LAFG: list_asset_files"
    BeforeEach "setup_tmpdir"
    AfterEach "teardown_tmpdir"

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
        It "Then: [Edge] T-LIB-LAFG-01: excludes files under the case-different link and prints only top.md"
          When call list_asset_files --force "${NAMING_TMPDIR}/src" "${NAMING_TMPDIR}/dest"
          The status should equal 0
          The output should equal "top.md"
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
        It "Then: [Edge] T-LIB-LAFG-02: $1 also excludes files under the linked subdirectory and prints only top.md"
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

        # Differs from T-LIB-LAFG-02: the link points to the source root, one level above the matching subdirectory.
        It "Then: [Edge] T-LIB-LAFG-03: $1 also excludes files under the link to a different level and prints only top.md"
          When call list_in_mode "$1" "${DRIVE_TMPDIR}/src" "${DRIVE_TMPDIR}/dest" "${ASSET_KEEP_PATTERNS[@]}"
          The status should equal 0
          The output should equal "top.md"
        End
      End
    End
  End
End
