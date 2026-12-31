#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.save-gitbash.unit.spec.sh
# @(#) : ShellSpec unit tests for kv_save that need Git Bash
#
# Git Bash (MSYS) turns an argument starting with "/" into a Windows path when it starts a native jq.
# WSL has no such conversion, so these cases are skipped there. Run them with `pnpm run test:sh:gitbash`.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words KSVG

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

# not_git_bash - succeed outside Git Bash, where no path conversion happens
not_git_bash() { [[ $OSTYPE != msys* && $OSTYPE != cygwin* ]]; }

Describe "T-LIB-KSVG: kv_save (kv-store.lib.sh, Git Bash)"
  # _save_slash - Set `k` in a new store and save it to data/data.json
  #
  # @arg $1 string Value
  # @arg $@ string Path segments
  # @return kv_save exit code
  _save_slash() {
    local value="$1"
    shift
    kv_init "slash_store" "k|"
    kv_set "slash_store" "k" "$value"
    kv_save "slash_store" "${NAMING_TMPDIR}/data/data.json" "$@"
  }

  # _saved_json - Print the saved file as compact JSON with sorted keys
  _saved_json() { _sorted_json "${NAMING_TMPDIR}/data/data.json"; }

  Skip if "the shell is not Git Bash" not_git_bash

  Describe "Given: an empty data directory"
    Before "_setup_data_tmpdir"
    After "teardown_tmpdir"

    Describe "When: kv_save is called with a text that starts with a slash"
      # Column 1 is the test ID branch, column 2 what starts with a slash, then the value,
      # the expected file and the path segment (empty for none)
      Parameters
        '01' 'a value' '/usr/bin' '{"k":"/usr/bin"}' ''
        '02' 'a path segment' 'v' '{"/usr/bin":{"k":"v"}}' '/usr/bin'
      End

      Describe "Then: the text is not converted"
        It "[Edge] T-LIB-KSVG-01-$1: $2 with a leading slash is saved as given"
          When call _save_slash "$3" ${5:+"$5"}
          The status should equal 0
          The stderr should equal ""
          The value "$(_saved_json)" should equal "$4"
        End
      End
    End
  End
End
