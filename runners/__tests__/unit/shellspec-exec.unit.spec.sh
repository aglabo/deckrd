#!/usr/bin/env bash
# src: ./runners/__tests__/unit/shellspec-exec.unit.spec.sh
# @(#) : BDD unit tests for spec path resolution of shellspec-exec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- internal helpers ---

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# functions
# Build the spec tree under a temporary SPEC_SEARCH_ROOT
setup_spec_tree() {
  unset SHELLSPEC_KEEP_DIR
  make_fixture_dir || return
  (
    cd "$FIXTURE_DIR" || exit
    mkdir -p specs/sub withnm/node_modules other empty
    touch specs/a.unit.spec.sh specs/sub/b.unit.spec.sh specs/helper.sh \
      withnm/d.unit.spec.sh withnm/node_modules/x.unit.spec.sh \
      other/c.unit.spec.sh empty/helper.sh
  ) || return
  # shellcheck disable=SC2034 # Read by resolve_spec_files()
  SPEC_SEARCH_ROOT="$FIXTURE_DIR"
}

# Keep directory arguments as they are
use_keep_dir() {
  # shellcheck disable=SC2034 # Read by resolve_spec_files()
  SHELLSPEC_KEEP_DIR=1
}

# --- test body ---

# Resolution of spec file, glob and directory arguments
Describe "T-RUN-SPE: _resolve_spec_paths"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

  BeforeEach 'setup_spec_tree'
  AfterEach 'cleanup_fixture_dir'

  Describe "Given: a spec tree under SPEC_SEARCH_ROOT"
    Describe "When: a directory is named in the default mode"
      Describe "Then: [T-01-01] - expands the directory into its spec files"
        It "[Normal] T-RUN-SPE-01: expands recursively and skips non-spec files"
          When call resolve_spec_files specs
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/a.unit.spec.sh specs/sub/b.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-RUN-SPE-02: excludes spec files under node_modules"
          When call resolve_spec_files withnm
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "withnm/d.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-RUN-SPE-03: expands when SHELLSPEC_KEEP_DIR is not exactly 1"
          # shellcheck disable=SC2034 # Read by resolve_spec_files()
          SHELLSPEC_KEEP_DIR=0
          When call resolve_spec_files specs
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/a.unit.spec.sh specs/sub/b.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-RUN-SPE-04: keeps argument order between glob, directory and spec file"
          When call resolve_spec_files 'other/*.spec.sh' specs z.unit.spec.sh
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq \
            "other/c.unit.spec.sh specs/a.unit.spec.sh specs/sub/b.unit.spec.sh z.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End
      End
    End

    Describe "When: a directory is named with SHELLSPEC_KEEP_DIR=1"
      Describe "Then: [T-01-02] - keeps the directory as one element"
        BeforeEach 'use_keep_dir'

        It "[Normal] T-RUN-SPE-05: appends the directory without expanding it"
          When call resolve_spec_files specs
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-RUN-SPE-06: keeps argument order between glob, directory and spec file"
          When call resolve_spec_files 'other/*.spec.sh' specs z.unit.spec.sh
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "other/c.unit.spec.sh specs z.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End
      End
    End

    Describe "When: an argument is neither a spec file, a glob nor a directory"
      Describe "Then: [T-01-03] - returns 2 and sets UNKNOWN_SPEC_ARG"
        It "[Error] T-RUN-SPE-07: rejects a nonexistent path"
          When call resolve_spec_files missing
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "missing"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-RUN-SPE-08: rejects an existing non-spec file"
          When call resolve_spec_files specs/helper.sh
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "specs/helper.sh"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-RUN-SPE-09: rejects an empty string instead of resolving SPEC_SEARCH_ROOT"
          When call resolve_spec_files ""
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq ""
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-RUN-SPE-10: rejects a directory found only in the current directory"
          When call resolve_spec_files runners
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "runners"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-RUN-SPE-11: rejects a current-directory-only directory in keep mode"
          use_keep_dir
          When call resolve_spec_files runners
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "runners"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End
      End
    End

    Describe "When: a directory holds no spec file or is written with backslashes"
      Describe "Then: [T-01-04] - resolves the directory at its boundaries"
        It "[Edge] T-RUN-SPE-12: records a directory holding no spec file as unmatched"
          When call resolve_spec_files empty
          The status should be success
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
          The value "${UNMATCHED_SPEC_GLOBS[*]}" should eq "empty"
        End

        It "[Edge] T-RUN-SPE-13: keeps a directory holding no spec file as is in keep mode"
          use_keep_dir
          When call resolve_spec_files empty
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "empty"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Edge] T-RUN-SPE-14: expands a backslash-separated directory with forward slashes"
          When call resolve_spec_files 'specs\sub'
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/sub/b.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Edge] T-RUN-SPE-15: keeps a backslash-separated directory with forward slashes"
          use_keep_dir
          When call resolve_spec_files 'specs\sub'
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/sub"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End
      End
    End
  End
End
