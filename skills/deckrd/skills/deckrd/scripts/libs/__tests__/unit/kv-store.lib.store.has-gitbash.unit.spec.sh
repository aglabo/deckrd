#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.has-gitbash.unit.spec.sh
# @(#) : ShellSpec unit tests for kv_has that need Git Bash
#
# Git Bash (MSYS) turns an argument starting with "/" into a Windows path when it starts a native jq.
# WSL has no such conversion, so these cases are skipped there. Run them with `pnpm run test:sh:gitbash`.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words KSHG

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

# not_git_bash - succeed outside Git Bash, where no path conversion happens
not_git_bash() { [[ $OSTYPE != msys* && $OSTYPE != cygwin* ]]; }

Describe "kv-store.lib.sh (store, Git Bash)"
  Describe "T-LIB-KSHG: kv_has"
    # _has_in - Write a JSON text to data/data.json and run kv_has on it
    #
    # @arg $1 string Text of the file
    # @arg $@ string Key and segments
    # @return kv_has exit code
    _has_in() {
      _write_data data.json "$1"
      shift
      kv_has "${NAMING_TMPDIR}/data/data.json" "$@"
    }

    Skip if "the shell is not Git Bash" not_git_bash

    Describe "Given: a file holding names with a leading slash"
      Before "_setup_data_tmpdir"
      After "teardown_tmpdir"

      Describe "When: kv_has is called with such names as the key and a segment"
        Describe "Then: [N-132-01] - the names are not converted"
          It "[Edge] T-LIB-KSHG-01: returns 0 for a key and a segment with a leading slash"
            When call _has_in '{"/usr/bin":{"/k":1}}' /k /usr/bin
            The status should equal 0
            The stderr should equal ""
          End
        End
      End
    End
  End
End
