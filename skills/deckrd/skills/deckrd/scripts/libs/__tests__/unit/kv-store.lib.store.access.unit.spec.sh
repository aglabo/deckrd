#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.access.unit.spec.sh
# @(#) : ShellSpec unit tests for kv-store.lib.sh (schema and store operations) - kv_get, kv_set, kv_reset and kv_all
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words eqval uninit nofile emptyjson roundtrip noschema

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

Describe "kv-store.lib.sh (store)"
  Describe "T-LIB-KSGT: kv_get"
    Describe "Given: an initialized store"
      Before "kv_init 'get_store' $'name|alice\nage|30'"

      Describe "When: kv_get is called"
        It "Then: [Normal] T-LIB-KSGT-01: the default value is returned"
          When call kv_get "get_store" "name"
          The status should equal 0
          The output should equal "alice"
        End

        It "Then: [Error] T-LIB-KSGT-03: a key outside the schema returns 1 and prints 'Error: kv_get:'"
          When call kv_get "get_store" "no_such_key"
          The status should equal 1
          The stderr should include "Error: kv_get:"
        End

        It "Then: [Edge] T-LIB-KSGT-05: a value with tabs is returned as is"
          kv_set "get_store" "name" $'hello\tworld'
          When call kv_get "get_store" "name"
          The status should equal 0
          The output should equal $'hello\tworld'
        End
      End
    End

    Describe "Given: kv_get is called on a key with surrounding whitespace"
      Before "kv_init 'norm_get_store' $'name|alice\nage|30'"

      Describe "When: kv_get is called"
        Parameters
          "  name  " "alice"
          $'\tname\t' "alice"
        End

        It "Then: [Normal] T-LIB-KSGT-10: '$1' is normalized and the correct value is returned"
          When call kv_get "norm_get_store" "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: kv_get is called on an invalid key name"
      Before "kv_init 'invalid_get_store' 'name|alice'"

      Describe "When: kv_get is called"
        Parameters
          "my-key"
          "1key"
        End

        It "Then: [Error] T-LIB-KSGT-11: '$1' returns 1 and prints 'Error:'"
          When call kv_get "invalid_get_store" "$1"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: values that look like options or format strings"
      Before "kv_init 'literal_get_store' 'name|alice'"

      Parameters
        "01" "-n"
        "02" "%s"
      End

      It "Then: [Edge] T-LIB-KSGT-19-$1: the value '$2' is returned literally"
        kv_set "literal_get_store" "name" "$2"
        When call kv_get "literal_get_store" "name"
        The status should equal 0
        The output should equal "$2"
      End
    End

    Describe "Given: padded values and blank keys"
      Before "kv_init 'pad_store' 'name|alice'"

      It "Then: [Edge] T-LIB-KSGT-12: whitespace around a value is kept"
        kv_set "pad_store" "name" "  bob  "
        When call kv_get "pad_store" "name"
        The output should equal "  bob  "
      End

      It "Then: [Error] T-LIB-KSGT-13: a whitespace-only key returns 1"
        When call kv_get "pad_store" "   "
        The status should equal 1
        The stderr should include "key must not be empty"
      End
    End

    Describe "Given: an uninitialized store under set -u"
      Describe "When: kv_get is called"
        # The subshell body keeps nounset from leaking into other examples
        _get_with_nounset() (
          set -u
          kv_get "$@"
        )

        Describe "Then: [N-054-08] - an unregistered store reads as empty without an unbound variable error"
          It "[Normal] T-LIB-KSGT-14: returns 0, prints nothing on stderr and an empty string"
            When call _get_with_nounset "nounset_get_store" "key1"
            The status should equal 0
            The stderr should equal ""
            The output should equal ""
          End

          It "[Edge] T-LIB-KSGT-17: an unset key of an unregistered store holding another key returns 0 and an empty string"
            kv_set "nounset_edge_store" "key1" "a"
            When call _get_with_nounset "nounset_edge_store" "key2"
            The status should equal 0
            The stderr should equal ""
            The output should equal ""
          End

          _read_then_reset() {
            kv_get "$1" "key1" > /dev/null
            kv_reset "$1"
          }

          It "[State] T-LIB-KSGT-18: reading an unregistered store does not register it, so kv_reset still returns 1"
            When call _read_then_reset "nounset_unregistered_store"
            The status should equal 1
            The stderr should include "Error: kv_reset: schema not registered"
          End
        End
      End
    End
  End

  Describe "T-LIB-KSST: kv_set"
    Describe "Given: an initialized store"
      Before "kv_init 'set_store' $'name|alice\nage|30'"

      Describe "When: kv_set is called"
        It "Then: [Error] T-LIB-KSST-01: setting a new key outside the schema returns 1 and prints 'Error: kv_set:'"
          When call kv_set "set_store" "newkey" "newval"
          The status should equal 1
          The stderr should include "Error: kv_set:"
        End

        It "Then: [Normal] T-LIB-KSST-02: an existing key can be overwritten"
          kv_set "set_store" "name" "bob"
          When call kv_get "set_store" "name"
          The status should equal 0
          The output should equal "bob"
        End

        It "Then: [Edge] T-LIB-KSST-03: an empty string can be set"
          kv_set "set_store" "name" ""
          When call kv_get "set_store" "name"
          The status should equal 0
          The output should equal ""
          # The fallback text appears only if the entry was removed instead of emptied
          The value "${_KV_set_store[name]-<removed>}" should equal ""
        End
      End

      Describe "When: kv_set is called without a value argument"
        Describe "Then: [N-048-01] - the schema default is stored"
          It "[Normal] T-LIB-KSST-04: restores the schema default of a changed key"
            kv_set "set_store" "name" "bob"
            kv_set "set_store" "name"
            When call kv_get "set_store" "name"
            The status should equal 0
            The output should equal "alice"
          End

          It "[Error] T-LIB-KSST-11: a key outside the schema returns 1 and prints 'Error: kv_set:'"
            When call kv_set "set_store" "newkey"
            The status should equal 1
            The stderr should include "Error: kv_set:"
          End
        End
      End

      Describe "When: kv_set is called with a value containing special characters"
        Parameters
          "twenty five"
          "a|b"
          "a=b"
        End

        It "Then: [Edge] T-LIB-KSST-06: a value containing '$1' can be set"
          kv_set "set_store" "age" "$1"
          When call kv_get "set_store" "age"
          The status should equal 0
          The output should equal "$1"
        End
      End
    End

    Describe "Given: an uninitialized store with two keys"
      Describe "When: kv_set is called for each key"
        Describe "Then: [N-052-01] - each key holds its own value"
          It "[Normal] T-LIB-KSST-17: keeps the value of the first key after the second is set"
            kv_set "multi_set_store" "key1" "a"
            When call kv_set "multi_set_store" "key2" "b"
            The status should equal 0
            The stderr should equal ""
            The value "$(_get_key1_key2 'multi_set_store')" should equal "a,b"
          End
        End
      End

      Describe "When: kv_set is called again for the first key"
        Describe "Then: [N-052-01] - only that key is replaced"
          It "[Normal] T-LIB-KSST-18: replaces the first key and keeps the second"
            _set_key1_key2 "multi_set_store"
            When call kv_set "multi_set_store" "key1" "c"
            The status should equal 0
            The stderr should equal ""
            The value "$(_get_key1_key2 'multi_set_store')" should equal "c,b"
          End
        End
      End

      Describe "When: kv_set is called with an invalid key"
        Describe "Then: [N-052-04] - the key is rejected and the stored values are unchanged"
          It "[Error] T-LIB-KSST-20: rejects a key with an invalid character and keeps both values"
            _set_key1_key2 "multi_set_store"
            When call kv_set "multi_set_store" "my-key" "val"
            The status should equal 1
            The stderr should include "Error: _kv_normalize_key: invalid key: 'my-key'"
            The value "$(_get_key1_key2 'multi_set_store')" should equal "a,b"
          End

          It "[Error] T-LIB-KSST-21: rejects an empty key and keeps both values"
            _set_key1_key2 "multi_set_store"
            When call kv_set "multi_set_store" "" "val"
            The status should equal 1
            The stderr should include "Error: _kv_normalize_key: key must not be empty"
            The value "$(_get_key1_key2 'multi_set_store')" should equal "a,b"
          End
        End
      End

      Describe "When: kv_set is called without a value argument"
        Describe "Then: [N-052-05] - the empty string is stored under that key only"
          It "[Edge] T-LIB-KSST-22: returns 0, empties the first key and keeps the second"
            _set_key1_key2 "multi_set_store"
            When call kv_set "multi_set_store" "key1"
            The status should equal 0
            The stderr should equal ""
            # The fallback text appears only if the entry was removed instead of emptied
            The value "${_KV_multi_set_store[key1]-<removed>}" should equal ""
            The value "$(_get_key1_key2 'multi_set_store')" should equal ",b"
            The value "${#_KV_multi_set_store[@]}" should equal 2
          End
        End
      End
    End

    Describe "Given: an uninitialized store under set -u"
      Describe "When: kv_set is called"
        # The subshell body keeps nounset from leaking into other examples
        _set_and_get_with_nounset() (
          set -u
          kv_set "nounset_set_store" "key1" "a" && kv_get "nounset_set_store" "key1"
        )

        Describe "Then: [N-052-02] - the value is stored without an unbound variable error"
          It "[Normal] T-LIB-KSST-19: returns 0, prints nothing on stderr and keeps the value"
            When call _set_and_get_with_nounset
            The status should equal 0
            The stderr should equal ""
            The output should equal "a"
          End
        End
      End
    End

    Describe "Given: kv_set is called on a key with surrounding whitespace"
      Before "kv_init 'norm_set_store' 'name|alice'"

      Describe "When: kv_set is called"
        It "Then: [Normal] T-LIB-KSST-09: ' name ' is normalized and the value is set under the 'name' key"
          kv_set "norm_set_store" " name " "bob"
          When call kv_get "norm_set_store" "name"
          The status should equal 0
          The output should equal "bob"
        End
      End

      Describe "When: kv_set is called without a value argument"
        Describe "Then: [N-048-01] - the schema default is stored"
          It "[Edge] T-LIB-KSST-13: ' name ' is normalized and restores the default of the 'name' key"
            kv_set "norm_set_store" "name" "bob"
            kv_set "norm_set_store" " name "
            When call kv_get "norm_set_store" "name"
            The status should equal 0
            The output should equal "alice"
          End
        End
      End
    End

    Describe "Given: a key with an empty default changed"
      Before "kv_init 'empty_default_set_store' 'note|'; kv_set 'empty_default_set_store' 'note' 'hello'"

      Describe "When: kv_set is called without a value argument"
        Describe "Then: [N-048-01] - the schema default is stored"
          It "[Edge] T-LIB-KSST-12: restores the empty default as an empty string"
            When call kv_set "empty_default_set_store" "note"
            The status should equal 0
            The stderr should equal ""
            # kv_all lists the key only while it still exists
            The value "$(kv_all "empty_default_set_store")" should equal "note="
          End
        End
      End
    End

    Describe "Given: a store that receives a brace-enclosed value"
      Before "kv_init 'brace_set_store' $'name|alice\nage|30'"

      Describe "When: kv_set is called with a brace-enclosed string"
        Describe "Then: [N-048-03] - the string is stored as a plain value"
          It "[Edge] T-LIB-KSST-16: stores a non-empty brace string literally under the given key only"
            When call kv_set "brace_set_store" "name" '{"age":"99"}'
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get "brace_set_store" "name")" should equal '{"age":"99"}'
            The value "$(kv_get "brace_set_store" "age")" should equal "30"
          End
        End
      End
    End

    Describe "Given: kv_set is called on an invalid key name"
      Before "kv_init 'invalid_set_store' 'name|alice'"

      Describe "When: kv_set is called"
        Parameters
          "my-key"
        End

        It "Then: [Error] T-LIB-KSST-10: '$1' returns 1 and prints 'Error:'"
          When call kv_set "invalid_set_store" "$1" "val"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End
  End

  Describe "T-LIB-KSRS: kv_reset"
    Describe "Given: a registered store with every value changed"
      Before "kv_init 'reset_store' $'name|guest\ncount|0\nnote|'; kv_set 'reset_store' 'name' 'alice'; kv_set 'reset_store' 'count' '5'; kv_set 'reset_store' 'note' 'hello'"

      Describe "When: kv_reset is called"
        _get_reset_values() {
          local key
          for key in name count note; do
            printf '%s;' "$(kv_get "reset_store" "$key")"
          done
        }

        Describe "Then: [N-044-01] - every schema key has its default value"
          It "[Normal] T-LIB-KSRS-01: returns 0 and restores every value to the schema default"
            When call kv_reset "reset_store"
            The status should equal 0
            The stderr should equal ""
            The result of function _get_reset_values should equal "guest;0;;"
          End
        End
      End
    End

    Describe "Given: a store with no registered schema"
      Describe "When: kv_reset is called"
        Describe "Then: [N-044-02] - the store is rejected"
          It "[Error] T-LIB-KSRS-02: returns 1 and prints the schema error"
            When call kv_reset "unregistered_store"
            The status should equal 1
            The stderr should equal "Error: kv_reset: schema not registered for store 'unregistered_store'"
          End
        End
      End
    End

    Describe "Given: a registered store with an empty default changed"
      Before "kv_init 'empty_default_store' 'note|'; kv_set 'empty_default_store' 'note' 'hello'"

      Describe "When: kv_reset is called"
        # Brackets tell an empty value apart from no output
        _get_bracketed_note() {
          printf '[%s]' "$(kv_get "empty_default_store" "note")"
        }

        Describe "Then: [N-044-03] - the boundary default is restored exactly"
          It "[Edge] T-LIB-KSRS-03: returns 0 and restores the empty default as an empty string"
            When call kv_reset "empty_default_store"
            The status should equal 0
            The stderr should equal ""
            The result of function _get_bracketed_note should equal "[]"
          End
        End
      End
    End

    Describe "Given: a registered store with a space-padded default changed"
      Before "kv_init 'padded_default_store' 'pad|  v  '; kv_set 'padded_default_store' 'pad' 'changed'"

      Describe "When: kv_reset is called"
        _get_bracketed_pad() {
          printf '[%s]' "$(kv_get "padded_default_store" "pad")"
        }

        Describe "Then: [N-044-03] - the boundary default is restored exactly"
          It "[Edge] T-LIB-KSRS-04: returns 0 and restores the surrounding spaces unaltered"
            When call kv_reset "padded_default_store"
            The status should equal 0
            The stderr should equal ""
            The result of function _get_bracketed_pad should equal "[  v  ]"
          End
        End
      End
    End
  End

  Describe "T-LIB-KSAL: kv_all"
    Describe "Given: an initialized store with multiple keys"
      Before "kv_init 'allstore' $'name|alice\ncity|tokyo'"

      Describe "When: kv_all is called"
        It "Then: [Normal] T-LIB-KSAL-01: name=alice is included in the output"
          When call kv_all "allstore"
          The status should equal 0
          The output should include "name=alice"
        End
      End

      Describe "When: kv_all is called after kv_set"
        It "Then: [Normal] T-LIB-KSAL-03: the updated name=bob is included in the output"
          kv_set "allstore" "name" "bob"
          When call kv_all "allstore"
          The status should equal 0
          The output should include "name=bob"
        End

        It "Then: [Normal] T-LIB-KSAL-04: the unchanged city=tokyo is included in the output"
          kv_set "allstore" "name" "bob"
          When call kv_all "allstore"
          The status should equal 0
          The output should include "city=tokyo"
        End
      End
    End

    Describe "Given: a value containing = is set"
      Before "kv_init 'eqval_store' 'key1|a=b'"

      Describe "When: kv_all is called"
        It "Then: [Edge] T-LIB-KSAL-05: key1=a=b is included in the output"
          When call kv_all "eqval_store"
          The status should equal 0
          The output should include "key1=a=b"
        End
      End
    End

    Describe "Given: the store is not initialized"
      Describe "When: kv_all is called"
        It "Then: [Edge] T-LIB-KSAL-06: returns 0 and the output is empty"
          When call kv_all "uninit_all_store"
          The status should equal 0
          The lines of output should equal 0
        End
      End
    End
  End
End
