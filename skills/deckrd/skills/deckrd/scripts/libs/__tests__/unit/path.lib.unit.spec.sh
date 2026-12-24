#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.unit.spec.sh
# @(#) : BDD unit tests for the path.lib.sh path library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

_LIB="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/path.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

Describe "T-LIB-NPTH: normalize_path"
  Include "${_LIB}"

  Describe "Given: allowed_dir is a directory"
    Describe "When: normalize_path is called with a path under allowed_dir"
      Describe "Then: [T-01-01] - prints the normalized path"
        Parameters
          "01" "relative path" "sub/a.md" "/base/dir" "/base/dir/sub/a.md"
          "02" "/... path" "/base/dir/a.md" "/base/dir" "/base/dir/a.md"
          "03" "X:/ path" "C:/base/dir/a.md" "C:/base/dir" "C:/base/dir/a.md"
          "04" "backslashes" 'C:\base\dir\a.md' "C:/base/dir" "C:/base/dir/a.md"
          "05" ". and .. in the path" "./x/../sub/./a.md" "/base/dir" "/base/dir/sub/a.md"
          "06" "unnormalized allowed_dir" "a.md" 'C:\base\x\..\.\dir' "C:/base/dir/a.md"
        End

        It "[Normal] T-LIB-NPTH-01-$1: $2"
          When call normalize_path "$3" "$4"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: normalize_path is called with a path not strictly under allowed_dir"
      Describe "Then: [T-01-02] - rejects the path"
        Parameters
          "01" "allowed_dir itself" "."
          "02" "a sibling sharing the prefix" "/base/dir-other/a.md"
          "03" "an absolute path outside" "/etc/passwd"
          "04" ".. escaping allowed_dir" "sub/../../a.md"
        End

        It "[Error] T-LIB-NPTH-02-$1: rejects $2"
          When call normalize_path "$3" "/base/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: $3"
        End
      End
    End
  End

  Describe "Given: allowed_dir is relative or empty"
    Describe "When: normalize_path is called"
      Describe "Then: [T-01-02] - rejects allowed_dir"
        Parameters
          "01" "a relative" "rel/dir"
          "02" "an empty" ""
        End

        It "[Error] T-LIB-NPTH-03-$1: rejects $2 allowed_dir"
          When call normalize_path "a.md" "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: allowed directory is not absolute: $3"
        End
      End
    End
  End

  Describe "Given: a path at the boundary of what normalize_path checks"
    Describe "When: normalize_path is called"
      Describe "Then: [T-01-03] - rejects an empty path"
        It "[Edge] T-LIB-NPTH-04: rejects an empty path as allowed_dir itself"
          When call normalize_path "" "/base/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: "
        End
      End

      Describe "Then: [T-01-03] - keeps what it does not check or expand"
        It "[Edge] T-LIB-NPTH-05: does not expand \${NAME}"
          When call normalize_path '${HOME}/a.md' "/base/dir"
          The status should be success
          The output should eq '/base/dir/${HOME}/a.md'
        End

        It "[Edge] T-LIB-NPTH-06: keeps any name characters and expands no glob"
          When call normalize_path "a b/(x)*.md" "/base/dir"
          The status should be success
          The output should eq "/base/dir/a b/(x)*.md"
        End
      End
    End
  End

  Describe "Given: a symlink under allowed_dir that points outside it"
    # Make <fixture>/dir/link -> <fixture>/outside
    setup_link() {
      FIXTURE_DIR=$(make_spec_tmpdir)
      mkdir "${FIXTURE_DIR}/dir" "${FIXTURE_DIR}/outside"
      ln -s "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/dir/link" 2>/dev/null || true
    }
    cleanup_link() {
      rm -rf "${FIXTURE_DIR}"
    }
    # Succeed when setup_link could not make a real symlink (ln -s may copy instead)
    no_symlink() {
      [ ! -L "${FIXTURE_DIR}/dir/link" ]
    }
    BeforeEach 'setup_link'
    AfterEach 'cleanup_link'

    Describe "When: normalize_path is called with a path through the symlink"
      Describe "Then: [T-01-03] - does not follow the symlink"
        It "[Edge] T-LIB-NPTH-07: keeps the link name in the result"
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "link/a.md" "${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "${FIXTURE_DIR}/dir/link/a.md"
        End
      End
    End
  End
End
