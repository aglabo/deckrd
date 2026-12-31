#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/naming.lib.unit.spec.sh
# @(#) : ShellSpec tests for naming.lib.sh
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1091

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/naming.lib.sh"

# --- Internal helpers ---

# _nls_defined_names - source naming.lib.sh in a new bash process and list which names are defined
#
# @arg $@ string variable or function names to look up
# @stdout the defined names, one per line, in argument order
_nls_defined_names() {
  bash -c '. "$1" || exit 1; shift
    for name; do
      if declare -p "$name" >/dev/null 2>&1 || declare -F "$name" >/dev/null; then echo "$name"; fi
    done' bash "${_RUNTIME_LIBS_DIR}/naming.lib.sh" "$@"
}

Describe "naming.lib.sh"

  Describe "T-LIB-NLS: names defined by naming.lib.sh"
    Describe "Given: naming.lib.sh is not sourced yet"
      Describe "When: it is sourced"
        It "Then: [Normal] T-LIB-NLS-01: defines adjective_random and _ADJECTIVES, not the removed names"
          When call _nls_defined_names adjective_random _ADJECTIVES \
            hacker_random generate_hash _NAMING_DIC_DEFAULT _NAMING_SYMLINK_HINT
          The status should equal 0
          The output should equal "adjective_random
_ADJECTIVES"
        End
      End
    End
  End

  Describe "T-LIB-NAR: adjective_random"
    Describe "Given: the _ADJECTIVES array is defined"
      Describe "When: adjective_random is called with no arguments"
        It "Then: [Normal] T-LIB-NAR-03: the return value is a word in the _ADJECTIVES array"
          _check_in_adjectives() {
            local word
            for word in "${_ADJECTIVES[@]}"; do
              [[ "$word" == "$1" ]] && return 0
            done
            return 1
          }
          result=$(adjective_random)
          When call _check_in_adjectives "$result"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-NAR-04: calling 30 times returns 2 or more distinct values (randomness)"
          result=$(for _ in $(seq 1 30); do adjective_random; done | sort -u | wc -l | tr -d ' ')
          When call test "$result" -gt 1
          The status should equal 0
        End
      End
    End

    Describe "Given: the _ADJECTIVES array is empty"
      Describe "When: adjective_random is called"
        It "Then: [Error] T-LIB-NAR-05: returns status=1 with an error and no output"
          _ADJECTIVES=()
          When call adjective_random
          The status should equal 1
          The output should equal ""
          The error should equal "Error: adjective_random: _ADJECTIVES array is empty"
        End
      End
    End
  End

End
