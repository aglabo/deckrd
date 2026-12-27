#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/reserved-id.lib.naming.unit.spec.sh
# @(#) : ShellSpec tests for reserved-id.lib.sh - private function naming
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# --- test foundation ---

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/__tests__/spec_helper.sh"

# --- test target ---

# The caller's DECKRD_LOCK_WAIT must not reach the library: an invalid value makes the load fail
unset DECKRD_LOCK_WAIT

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
# The cases assign DECKRD_DOCS_DIR, so keep the runtime variables writable
bootstrap_finalize() { :; }
Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/reserved-id.helper.sh"

Describe "T-NL-PFN: private function naming"
  # _PFN_PATTERN - naming rule of the interface-level private functions: _<prefix>_<process words>
  _PFN_PATTERN='^_(filename|taskid|index|lock|module|number)_[a-z]+(_[a-z]+)*$'

  # _PFN_UTILS - the util functions at the bottom layer: they have no naming rule
  _PFN_UTILS="_get_max_number"

  # _PFN_LIBS - the library that the bdd-coder copy must equal
  _PFN_LIBS="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/reserved-id.lib.sh"

  # _pfn_library_private - print the private functions that the library adds
  #
  # A fresh bash process lists the functions once with bootstrap.lib.sh alone and once with the library;
  # the difference holds only what the library defines, so functions of bootstrap, spec helpers, and the
  # shell environment never appear. The public API is dropped from the difference.
  _pfn_library_private() {
    env -u DECKRD_DOCS bash -c '
      lib=$1; boot=$2
      base=$(. "$boot" && bootstrap >/dev/null 2>&1; declare -F | sed "s/^declare -f //" | sort)
      with=$(. "$lib" >/dev/null 2>&1; declare -F | sed "s/^declare -f //" | sort)
      comm -13 <(printf "%s\n" "$base") <(printf "%s\n" "$with") |
        grep -E "^_" |
        grep -vxE "get_reserved_id|create_index_files|normalize_module_path|validate_module_name"
    ' _ "$_RID_LIB" "$_RID_BOOTSTRAP_LIB"
  }

  # _pfn_nonconforming - print the library private functions that break the naming rule
  _pfn_nonconforming() {
    local name count=0
    while IFS= read -r name; do
      count=$((count + 1))
      _pfn_is_util "$name" || [[ $name =~ $_PFN_PATTERN ]] || printf '%s\n' "$name"
    done < <(_pfn_library_private)
    # an empty list would pass vacuously
    ((count > 0)) || echo "no private function found"
    return 0
  }

  # _pfn_is_util - succeed when the name is a util function, which the naming rule does not cover
  _pfn_is_util() { [[ " $_PFN_UTILS " == *" $1 "* ]]; }

  Describe "Given: the library is sourced"
    Describe "When: the private functions of the library are listed"
      Describe "Then: [T-01-02] - each follows the naming rule"
        It "[Normal] T-NL-PFN-02: lists no private function that breaks the rule"
          When call _pfn_nonconforming
          The status should equal 0
          The output should equal ""
        End
      End
    End
  End

  Describe "Given: the deckrd library and its bdd-coder copy"
    Describe "When: the two files are compared"
      Describe "Then: [T-01-07] - they are identical"
        It "[Normal] T-NL-PFN-09: shows no difference between the copies"
          When call diff "$_PFN_LIBS" "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/reserved-id.lib.sh"
          The status should equal 0
          The output should equal ""
        End
      End
    End
  End
End
