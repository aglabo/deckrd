#!/usr/bin/env bash
# src: runners/__tests__/unit/run-textlint.unit.spec.sh
# @(#) : BDD unit tests for runners/run-textlint.sh main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

_TXL_RUNNER="${SHELLSPEC_PROJECT_ROOT}/runners/run-textlint.sh"

# @description Create a project with a local config and a work directory holding docs/
_txl_setup() {
  _TXL_TMP="$(mktemp -d)"
  mkdir -p "${_TXL_TMP}/project/configs" "${_TXL_TMP}/work/docs"
  : > "${_TXL_TMP}/project/configs/textlintrc.yaml"
}

_txl_teardown() {
  [[ -n ${_TXL_TMP:-} && -d $_TXL_TMP ]] && rm -rf "$_TXL_TMP"
  unset _TXL_TMP
}

# @description Create empty files in the work directory
# @arg $@ Paths relative to the work directory
_txl_touch() {
  local file
  for file in "$@"; do
    : > "${_TXL_TMP}/work/${file}"
  done
}

# @description Make the work directory a git root that ignores the given paths
# @arg $@ .gitignore lines
_txl_gitignore() {
  mkdir -p "${_TXL_TMP}/work/.git"
  printf '%s\n' "$@" > "${_TXL_TMP}/work/.gitignore"
}

# @description Run main() in a subshell with textlint replaced by a stub that prints its arguments
# @arg $@ Arguments passed to main
_txl_run_main() {
  (
    cd "${_TXL_TMP}/work" || exit 99
    export PROJECT_ROOT="${_TXL_TMP}/project"
    # shellcheck disable=SC1090
    . "$_TXL_RUNNER"
    textlint() {
      local arg
      for arg in "$@"; do
        printf '[%s]' "${arg//${_TXL_TMP}/<tmp>}"
      done
      printf '\n'
    }
    main "$@"
  )
}

# @description Run main() with a README.md and a stub rg that exits 2 first on PATH
# @arg $@ Arguments passed to main
_txl_run_main_rg_fails() {
  mkdir -p "${_TXL_TMP}/bin"
  printf '#!/bin/sh\nexit 2\n' > "${_TXL_TMP}/bin/rg"
  chmod +x "${_TXL_TMP}/bin/rg"
  _txl_touch README.md
  PATH="${_TXL_TMP}/bin:${PATH}" _txl_run_main "$@"
}

# textlint arguments expected before the targets, for the config the specs create
_TXL_BASE_ARGS='[--config][<tmp>/project/configs/textlintrc.yaml][--cache][--cache-location][.cache/textlint/textlintcache]'

Describe "T-RUN-TXL: run-textlint.sh main()"
  BeforeEach '_txl_setup'
  AfterEach '_txl_teardown'

  Describe "Given: a config file is available"
    Describe "When: main is called without a path"
      Describe "Then: [T-01-01-01] - the default glob is linted"
        It "[Normal] T-RUN-TXL-01: textlint receives the files of the default glob"
          _txl_touch README.md docs/guide.md
          When call _txl_run_main
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md][./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with an existing path"
      Describe "Then: [T-01-01-02] - a directory is linted as its md files"
        It "[Normal] T-RUN-TXL-02: textlint receives the directory's md files"
          _txl_touch README.md docs/guide.md
          When call _txl_run_main docs
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with a gitignored file named directly"
      Describe "Then: [T-01-01-04] - the named file is linted"
        It "[Normal] T-RUN-TXL-16: textlint receives the gitignored file as named"
          _txl_gitignore draft.md
          _txl_touch draft.md
          When call _txl_run_main draft.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[draft.md]"
        End
      End
    End

    Describe "When: main is called with two named files and an exclusion matching one"
      Describe "Then: [T-01-06-02] - the excluded file is absent from the arguments"
        It "[Normal] T-RUN-TXL-08: textlint receives only the file that is not excluded"
          _txl_touch README.md CHANGELOG.md
          When call _txl_run_main CHANGELOG.md README.md '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md]"
        End
      End
    End

    Describe "When: main is called with --fix and an exclusion"
      Describe "Then: [T-01-01-07] - the option is kept and the excluded file is not passed"
        It "[Normal] T-RUN-TXL-17: textlint receives --fix and the surviving file"
          _txl_touch README.md CHANGELOG.md
          When call _txl_run_main --fix '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--fix][./README.md]"
        End
      End
    End

    Describe "When: main is called with a path that does not exist"
      Describe "Then: [T-01-02-01] - it fails without running textlint"
        It "[Error] T-RUN-TXL-03: exit 1 with a path-not-found message"
          When call _txl_run_main no-such-dir/none.md
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: no-such-dir/none.md'
        End
      End
    End

    Describe "When: main is called with a glob that matches nothing"
      Describe "Then: [T-01-02-02] - it fails without running textlint"
        It "[Error] T-RUN-TXL-18: exit 1 with a no-files message"
          When call _txl_run_main 'docs/**/*.md'
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: no files to lint'
        End
      End
    End

    Describe "When: main is called with an exclusion and a path that does not exist"
      Describe "Then: [T-01-02-01] - it fails on the nonexistent path"
        It "[Error] T-RUN-TXL-09: exit 1 naming the nonexistent path, not the exclusion"
          When call _txl_run_main '!CHANGELOG.md' no-such-dir/none.md
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: no-such-dir/none.md'
        End
      End
    End
  End

  Describe "Given: a config file is available (edge arguments)"
    Describe "When: main is called with an empty string"
      Describe "Then: [T-01-03-01] - it is treated as a nonexistent path"
        It "[Edge] T-RUN-TXL-05: exit 1 with an empty path in the message"
          When call _txl_run_main ''
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: '
        End
      End
    End

    Describe "When: main is called with a glob pattern"
      Describe "Then: [T-01-01-03] - its matches are linted without the gitignored file"
        It "[Normal] T-RUN-TXL-06: textlint receives the matching files that git does not ignore"
          _txl_gitignore draft.md
          _txl_touch docs/guide.md docs/draft.md
          When call _txl_run_main 'docs/**/*.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with only an exclusion"
      Describe "Then: [T-01-06-01] - the default glob is linted without the excluded file"
        It "[Normal] T-RUN-TXL-10: textlint receives the surviving files as literal paths"
          _txl_touch README.md CHANGELOG.md docs/guide.md
          When call _txl_run_main '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md][./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with a '!(...)' exclusion"
      Describe "Then: [T-01-06-03] - the files matching the group are excluded"
        It "[Edge] T-RUN-TXL-12: textlint receives the default glob's files without CHANGELOG*.md"
          _txl_touch README.md CHANGELOG.md CHANGELOG-old.md
          When call _txl_run_main '!(CHANGELOG)*.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md]"
        End
      End
    End

    Describe "When: main is called with exclusions that leave no file"
      Describe "Then: [T-01-06-04] - it fails without running textlint"
        It "[Error] T-RUN-TXL-13: exit 1 with a no-files message"
          _txl_touch CHANGELOG.md
          When call _txl_run_main CHANGELOG.md '!CHANGELOG.md'
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: no files to lint'
        End
      End
    End

    Describe "When: main is called with an exclusion and rg fails"
      Describe "Then: [T-01-06-05] - it fails without running textlint"
        It "[Error] T-RUN-TXL-14: exit 1 with rg's error message"
          When call _txl_run_main_rg_fails README.md '!CHANGELOG.md'
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: rg --files with exclusions failed (exit 2)'
        End
      End
    End

    Describe "When: main is called without an exclusion and rg fails"
      Describe "Then: [T-01-02-04] - it fails without running textlint"
        It "[Error] T-RUN-TXL-19: exit 1 with rg's error message"
          When call _txl_run_main_rg_fails
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: rg --files in . failed (exit 2)'
        End
      End
    End

    Describe "When: main is called with an exclusion and a named symlink"

      Describe "Then: [T-01-07-14] - it fails without running textlint"
        It "[Error] T-RUN-TXL-15: exit 1 with an Error: naming the symlink"
          _txl_touch README.md
          ln -s README.md "${_TXL_TMP}/work/link.md"
          Skip if 'symlinks cannot be created' [ ! -L "${_TXL_TMP}/work/link.md" ]
          When call _txl_run_main link.md README.md '!CHANGELOG.md'
          The status should eq 1
          The output should eq ''
          The error should eq "Error: file cannot be matched against '!' exclusions: link.md"
        End
      End
    End

    Describe "When: main is called with a file outside the working directory"
      Describe "Then: [T-01-03-01] - the file is linted as named"
        It "[Edge] T-RUN-TXL-20: textlint receives ../outside.md"
          : > "${_TXL_TMP}/outside.md"
          When call _txl_run_main ../outside.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[../outside.md]"
        End
      End
    End

    Describe "When: main is called with a file named by its absolute path"
      Describe "Then: [T-01-03-02] - the file is linted as named"
        It "[Edge] T-RUN-TXL-21: textlint receives the absolute path"
          : > "${_TXL_TMP}/outside.md"
          When call _txl_run_main "${_TXL_TMP}/outside.md"
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[<tmp>/outside.md]"
        End
      End
    End

    Describe "When: main is called with '-'"
      Describe "Then: [T-01-03-04] - stdin is not resolved"
        It "[Edge] T-RUN-TXL-23: textlint receives '-' only"
          _txl_touch README.md
          When call _txl_run_main -
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[-]"
        End
      End
    End

    Describe "When: main is called with --stdin in a tree with no md files"
      Describe "Then: [T-01-03-09] - no file is resolved"
        It "[Edge] T-RUN-TXL-27: textlint receives the arguments as given and no file"
          When call _txl_run_main --stdin --stdin-filename draft.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--stdin][--stdin-filename][draft.md]"
        End
      End
    End

    Describe "When: main is called with a file listed in .textlintignore"
      Describe "Then: [T-01-03-05] - ignoring it is left to textlint"
        It "[Edge] T-RUN-TXL-24: textlint receives the file and no overriding option"
          _txl_touch skip.md
          echo skip.md > "${_TXL_TMP}/work/.textlintignore"
          When call _txl_run_main skip.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[skip.md]"
        End
      End
    End

    Describe "When: main is called with a file whose name has glob characters"
      Describe "Then: [T-01-03-06] - the name reaches textlint as a glob matching that file"
        Parameters
          'a[1].md'   'a[[]1].md'
          'd@(e).md'  'd@[(]e).md'
        End

        It "[Edge] T-RUN-TXL-25: textlint receives $2 for $1"
          : > "${_TXL_TMP}/work/$1"
          When call _txl_run_main "$1"
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[$2]"
        End
      End
    End

    Describe "When: main is called with a file whose name has '{'"
      Describe "Then: [T-01-03-08] - it fails without running textlint"
        It "[Error] T-RUN-TXL-26: exit 1 naming the file, because no pattern matches only it"
          _txl_touch 'a{b}.md' 'a b}.md'
          When call _txl_run_main --fix 'a{b}.md'
          The status should eq 1
          The output should eq ''
          The error should eq "Error: path contains '{', which cannot be passed to textlint as a literal path: a{b}.md"
        End
      End
    End

    Describe "When: main is called with option-like arguments"
      Describe "Then: [T-01-03-03] - the option value is not treated as a path"
        It "[Edge] T-RUN-TXL-07: textlint receives '--format json' and the files of the default glob"
          _txl_touch README.md
          When call _txl_run_main --format json
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--format][json][./README.md]"
        End
      End
    End

    Describe "When: main is called with an option that takes a separate value"
      Describe "Then: [T-01-03-03] - the value is not treated as a path"
        Parameters
          '-f'
          '-c'
          '--config'
          '--ignore-path'
          '--stdin-filename'
          '-o'
          '--output-file'
          '--plugin'
          '--rule'
          '--preset'
          '--rulesdir'
          '--cache-location'
          '--rules-base-directory'
        End

        It "[Edge] T-RUN-TXL-22: textlint receives '$1 docs' as option and value, then the default files"
          _txl_touch README.md
          When call _txl_run_main "$1" docs
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[$1][docs][./README.md]"
        End
      End
    End

    Describe "When: main is called with option-like arguments and an exclusion"
      Describe "Then: [T-01-03-02] - the exclusion applies to the default glob"
        It "[Edge] T-RUN-TXL-11: textlint receives '--format json' and the surviving files, not the exclusion"
          _txl_touch README.md CHANGELOG.md
          When call _txl_run_main --format json '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--format][json][./README.md]"
        End
      End
    End
  End

  Describe "Given: no config file is available"
    _txl_remove_configs() {
      rm -f "${_TXL_TMP}/project/configs/textlintrc.yaml"
      mkdir -p "${_TXL_TMP}/home"
    }
    BeforeEach '_txl_remove_configs'

    Describe "When: main is called without a path"
      Describe "Then: [T-01-02-02] - it exits 78 without running textlint"
        It "[Error] T-RUN-TXL-04: exit 78 with a config-not-found message"
          HOME="${_TXL_TMP}/home"
          XDG_CONFIG_HOME=''
          When call _txl_run_main
          The status should eq 78
          The output should eq ''
          The error should start with 'Error: config file not found:'
        End
      End
    End
  End
End
