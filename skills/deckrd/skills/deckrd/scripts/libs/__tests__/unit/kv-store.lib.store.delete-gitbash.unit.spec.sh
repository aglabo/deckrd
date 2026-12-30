#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.delete-gitbash.unit.spec.sh
# @(#) : ShellSpec unit tests for kv_delete that need Git Bash
#
# Git Bash (MSYS) turns an argument starting with "/" into a Windows path when it starts a native jq.
# WSL has no such conversion, so these cases are skipped there. Run them with `pnpm run test:sh:gitbash`.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words KSDG

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

# not_git_bash - succeed outside Git Bash, where no path conversion happens
not_git_bash() { [[ $OSTYPE != msys* && $OSTYPE != cygwin* ]]; }

Describe "kv-store.lib.sh (store, Git Bash)"
  Describe "T-LIB-KSDG: kv_delete"
    Skip if "the shell is not Git Bash" not_git_bash

    Describe "Given: a file holding a name with a leading slash"
      Before "_setup_data_tmpdir"
      After "teardown_tmpdir"

      Describe "When: kv_delete is called with such a name as the key"
        Describe "Then: [N-127-06] - exactly that key is deleted"
          It "[Edge] T-LIB-KSDG-01: a key with a leading slash is not turned into a Windows path"
            When call _delete_from '{"/usr/bin":1,"usr":{"bin":2}}' /usr/bin
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"usr":{"bin":2}}'
          End
        End
      End

      Describe "When: kv_delete is called with such a name as a segment"
        Describe "Then: [N-127-06] - exactly that object is edited"
          It "[Edge] T-LIB-KSDG-02: a segment with a leading slash is not turned into a Windows path"
            When call _delete_from '{"/usr/bin":{"k":1,"x":2},"usr":{"bin":{"k":3}}}' k /usr/bin
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"/usr/bin":{"x":2},"usr":{"bin":{"k":3}}}'
          End
        End
      End
    End
  End
End
