#!/usr/bin/env bash
# src: runners/__tests__/unit/run-markdownlint.unit.spec.sh
# @(#) : BDD unit tests for runners/run-markdownlint.sh main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

_MDL_RUNNER="${SHELLSPEC_PROJECT_ROOT}/runners/run-markdownlint.sh"

# @description Create a project with a local config and a work directory holding docs/
_mdl_setup() {
  _MDL_TMP="$(mktemp -d)"
  mkdir -p "${_MDL_TMP}/project/configs" "${_MDL_TMP}/work/docs"
  : > "${_MDL_TMP}/project/configs/.markdownlint-cli2.yaml"
}

_mdl_teardown() {
  [[ -n ${_MDL_TMP:-} && -d $_MDL_TMP ]] && rm -rf "$_MDL_TMP"
  unset _MDL_TMP
}

# @description Create empty files in the work directory
# @arg $@ Paths relative to the work directory
_mdl_touch() {
  local file
  for file in "$@"; do
    : > "${_MDL_TMP}/work/${file}"
  done
}

# @description Make the work directory a git root that ignores the given paths
# @arg $@ .gitignore lines
_mdl_gitignore() {
  mkdir -p "${_MDL_TMP}/work/.git"
  printf '%s\n' "$@" > "${_MDL_TMP}/work/.gitignore"
}

# @description Run main() in a subshell with markdownlint replaced by a stub that prints its arguments
# @arg $@ Arguments passed to main
_mdl_run_main() {
  (
    cd "${_MDL_TMP}/work" || exit 99
    export PROJECT_ROOT="${_MDL_TMP}/project"
    # shellcheck disable=SC1090
    . "$_MDL_RUNNER"
    markdownlint() {
      local arg
      for arg in "$@"; do
        printf '[%s]' "${arg//${_MDL_TMP}/<tmp>}"
      done
      printf '\n'
    }
    main "$@"
  )
}

# @description Run main() with a stub rg that exits 2 first on PATH
# @arg $@ Arguments passed to main
_mdl_run_main_rg_fails() {
  mkdir -p "${_MDL_TMP}/bin"
  printf '#!/bin/sh\nexit 2\n' > "${_MDL_TMP}/bin/rg"
  chmod +x "${_MDL_TMP}/bin/rg"
  PATH="${_MDL_TMP}/bin:${PATH}" _mdl_run_main "$@"
}

# markdownlint arguments expected for the config the specs create
_MDL_CONFIG_ARGS='[--config][<tmp>/project/configs/.markdownlint-cli2.yaml]'

Describe "T-RUN-MDL: run-markdownlint.sh main()"
  BeforeEach '_mdl_setup'
  AfterEach '_mdl_teardown'

  Describe "Given: a config file is available"
    Describe "When: main is called without a path"
      Describe "Then: [T-01-01-01] - the files of the default glob are linted"
        It "[Normal] T-RUN-MDL-01: markdownlint receives --no-globs and the files that git does not ignore"
          _mdl_gitignore draft.md
          _mdl_touch a.md draft.md
          When call _mdl_run_main
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:./a.md]"
        End
      End
    End

    Describe "When: main is called with an existing path"
      Describe "Then: [T-01-01-03] - a directory is linted as its unignored md files"
        It "[Normal] T-RUN-MDL-02: markdownlint receives the directory's md files that git does not ignore"
          _mdl_gitignore docs/draft.md
          _mdl_touch docs/a.md docs/note.txt docs/draft.md
          When call _mdl_run_main docs
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:./docs/a.md]"
        End
      End
    End

    Describe "When: main is called with a gitignored file named directly"
      Describe "Then: [T-01-03-10] - it is linted with the config as is"
        It "[Normal] T-RUN-MDL-12: markdownlint receives the original config path and the file"
          _mdl_gitignore draft.md
          _mdl_touch draft.md
          When call _mdl_run_main draft.md
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:draft.md]"
        End
      End
    End

    Describe "When: main is called with a gitignored file and a glob"
      Describe "Then: [T-01-01-06] - both are linted with the config as is"
        It "[Normal] T-RUN-MDL-14: markdownlint receives the named file, then the matches"
          _mdl_gitignore draft.md
          _mdl_touch draft.md docs/a.md
          When call _mdl_run_main draft.md 'docs/**/*.md'
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:draft.md][:./docs/a.md]"
        End
      End
    End

    Describe "When: main is called with an existing path and an exclusion"
      Describe "Then: [T-01-01-07] - the excluded file is absent from the arguments"
        It "[Normal] T-RUN-MDL-08: markdownlint receives only the named file that is not excluded"
          _mdl_touch README.md CHANGELOG.md
          When call _mdl_run_main README.md CHANGELOG.md '!CHANGELOG.md'
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:./README.md]"
        End
      End
    End

    Describe "When: main is called with --fix and an exclusion"
      Describe "Then: [T-01-01-08] - the option is kept and the excluded file is not passed"
        It "[Normal] T-RUN-MDL-15: markdownlint receives --fix and the surviving file"
          _mdl_touch a.md CHANGELOG.md
          When call _mdl_run_main --fix '!CHANGELOG.md'
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][--fix][:./a.md]"
        End
      End
    End

    Describe "When: main is called with a path that does not exist"
      Describe "Then: [T-01-02-01] - it fails without running markdownlint"
        It "[Error] T-RUN-MDL-03: exit 1 with a path-not-found message"
          When call _mdl_run_main no-such-dir/none.md
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: no-such-dir/none.md'
        End
      End
    End

    Describe "When: main is called with exclusions that leave no file"
      Describe "Then: [T-01-02-02] - it fails without running markdownlint"
        It "[Error] T-RUN-MDL-16: exit 1 with a no-files message"
          _mdl_touch a.md
          When call _mdl_run_main '!a.md'
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: no files to lint'
        End
      End
    End

    Describe "When: main is called with a directory and rg fails"
      Describe "Then: [T-01-02-03] - it fails without running markdownlint"
        It "[Error] T-RUN-MDL-17: exit 1 with rg's error message"
          When call _mdl_run_main_rg_fails docs
          The status should eq 1
          The output should eq ''
          The error should start with 'Error: rg --files'
        End
      End
    End

    Describe "When: main is called with an exclusion and a path that does not exist"
      Describe "Then: [T-01-02-01] - it fails on the nonexistent path"
        It "[Error] T-RUN-MDL-09: exit 1 naming the nonexistent path, not the exclusion"
          When call _mdl_run_main '!CHANGELOG.md' no-such-dir/none.md
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: no-such-dir/none.md'
        End
      End
    End

    Describe "When: main is called with an empty string"
      Describe "Then: [T-01-03-01] - it is treated as a nonexistent path"
        It "[Edge] T-RUN-MDL-05: exit 1 with an empty path in the message"
          When call _mdl_run_main ''
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: '
        End
      End
    End

    Describe "When: main is called with a glob pattern"
      Describe "Then: [T-01-01-02] - its matches are linted without the gitignored file"
        It "[Normal] T-RUN-MDL-06: markdownlint receives the matching files that git does not ignore"
          _mdl_gitignore docs/draft.md
          _mdl_touch docs/a.md docs/draft.md
          When call _mdl_run_main 'docs/**/*.md'
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:./docs/a.md]"
        End
      End
    End

    Describe "When: main is called with only an exclusion"
      Describe "Then: [T-01-01-04] - the default glob is linted without the excluded file"
        It "[Normal] T-RUN-MDL-10: markdownlint receives the surviving files, not the exclusion"
          _mdl_touch a.md CHANGELOG.md
          When call _mdl_run_main '!CHANGELOG.md'
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:./a.md]"
        End
      End
    End

    Describe "When: main is called with a file whose name has glob characters"
      Describe "Then: [T-01-03-04] - the name reaches markdownlint as a literal path"
        It "[Edge] T-RUN-MDL-19: markdownlint receives the unaltered name with the ':' prefix"
          _mdl_touch '#notes[1].md'
          When call _mdl_run_main '#notes[1].md'
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][:#notes[1].md]"
        End
      End
    End

    Describe "When: main is called with a file named by its absolute path on MSYS"
      Describe "Then: [T-01-03-04] - the literal path is one that node can open"
        _mdl_run_main_msys() {
          cygpath() { printf 'C:%s\n' "${2//${_MDL_TMP}/}"; }
          _mdl_run_main "$@"
        }

        It "[Edge] T-RUN-MDL-20: markdownlint receives ':' and the native path"
          : > "${_MDL_TMP}/outside.md"
          When call _mdl_run_main_msys "${_MDL_TMP}/outside.md"
          The status should be success
          The output should include '[--no-globs][:C:/outside.md]'
        End
      End
    End

    Describe "When: main is called with option-like arguments"
      Describe "Then: [T-01-03-01] - the option value is not treated as a path"
        Parameters
          '--configPointer'
          '--config'
        End

        It "[Edge] T-RUN-MDL-07: markdownlint receives '$1 docs' as option and value, then the default files"
          _mdl_touch a.md
          When call _mdl_run_main "$1" docs
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs][$1][docs][:./a.md]"
        End
      End
    End

    Describe "When: main is called with option-like arguments and an exclusion"
      Describe "Then: [T-01-03-02] - stdin is not resolved, and no file is added"
        Parameters
          '-'        '[-]'
          '--format' '[--format][-]'
        End

        It "[Edge] T-RUN-MDL-11: markdownlint receives $2 for $1 and an exclusion"
          _mdl_touch a.md
          When call _mdl_run_main "$1" '!CHANGELOG.md'
          The status should be success
          The output should eq "${_MDL_CONFIG_ARGS}[--no-globs]$2"
        End
      End
    End
  End

  Describe "Given: only a global config file is available"
    _mdl_global_config() {
      _mdl_global="${_MDL_TMP}/home/.config/global-configs"
      rm -f "${_MDL_TMP}/project/configs/.markdownlint-cli2.yaml"
      mkdir -p "$_mdl_global"
      : > "${_mdl_global}/.markdownlint-cli2.yaml"
      _mdl_touch draft.md
    }
    BeforeEach '_mdl_global_config'

    Describe "When: main is called with a file named directly"
      Describe "Then: [T-01-03-03] - the global config is passed as is"
        It "[Edge] T-RUN-MDL-18: markdownlint receives the global config path and the file"
          HOME="${_MDL_TMP}/home"
          XDG_CONFIG_HOME=''
          When call _mdl_run_main draft.md
          The status should be success
          The output should eq "[--config][<tmp>/home/.config/global-configs/.markdownlint-cli2.yaml][--no-globs][:draft.md]"
        End
      End
    End
  End

  Describe "Given: no config file is available"
    _mdl_remove_configs() {
      rm -f "${_MDL_TMP}/project/configs/.markdownlint-cli2.yaml"
      mkdir -p "${_MDL_TMP}/home"
    }
    BeforeEach '_mdl_remove_configs'

    Describe "When: main is called with an existing path"
      Describe "Then: [T-01-02-04] - it exits 78 without running markdownlint"
        It "[Error] T-RUN-MDL-04: exit 78 with a config-not-found message"
          HOME="${_MDL_TMP}/home"
          XDG_CONFIG_HOME=''
          _mdl_touch draft.md
          When call _mdl_run_main draft.md
          The status should eq 78
          The output should eq ''
          The error should start with 'Error: config file not found:'
        End
      End
    End
  End
End