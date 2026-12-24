#!/usr/bin/env bash
# kv-store.lib.store.spec.sh - ShellSpec unit tests for kv-store.lib.sh (schema and store operations)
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

# _round_trip_key1 - Set key1, save the store, reinitialize it and load it back
#
# @arg $1 string Store name
# @arg $2 string Value of key1
# @arg $3 string Path passed to kv_save and kv_load
# @return kv_save exit code if it fails, otherwise kv_load exit code
_round_trip_key1() {
  kv_set "$1" "key1" "$2"
  kv_save "$1" "$3" || return
  kv_init "$1" 'key1|default'
  kv_load "$1" "$3"
}

# _set_key1_key2 - Set key1 to "a" and key2 to "b" in a store
#
# @arg $1 string Store name
_set_key1_key2() {
  kv_set "$1" "key1" "a"
  kv_set "$1" "key2" "b"
}

# _get_key1_key2 - Print the key1 and key2 values of a store as "key1,key2"
#
# @arg $1 string Store name
_get_key1_key2() {
  printf '%s,%s' "$(kv_get "$1" "key1")" "$(kv_get "$1" "key2")"
}

Describe "kv-store.lib.sh (store)"

  Describe "T-LIB-KSNK: _kv_normalize_key"
    Describe "Given: a valid key name"
      Describe "When: _kv_normalize_key is called"
        Parameters
          "name"
          "_key"
          "key1"
          "Key_Name"
          "_123"
        End

        It "Then: [Normal] T-LIB-KSNK-01: '$1' returns 0 and the normalized key"
          When call _kv_normalize_key "$1"
          The status should equal 0
          The output should equal "$1"
        End
      End
    End

    Describe "Given: a key name with surrounding whitespace"
      Describe "When: _kv_normalize_key is called"
        It "Then: [Normal] T-LIB-KSNK-02: ' name ' returns 0 and 'name'"
          When call _kv_normalize_key " name "
          The status should equal 0
          The output should equal "name"
        End

        It "Then: [Normal] T-LIB-KSNK-03: '  _key  ' returns 0 and '_key'"
          When call _kv_normalize_key "  _key  "
          The status should equal 0
          The output should equal "_key"
        End

        It "Then: [Normal] T-LIB-KSNK-04: $'\\tkey1\\t' returns 0 and 'key1'"
          When call _kv_normalize_key $'\tkey1\t'
          The status should equal 0
          The output should equal "key1"
        End
      End
    End

    Describe "Given: an invalid key name (empty string)"
      Describe "When: _kv_normalize_key is called"
        It "Then: [Error] T-LIB-KSNK-05: an empty string returns 1 and prints 'must not be empty'"
          When call _kv_normalize_key ""
          The status should equal 1
          The stderr should include "Error: _kv_normalize_key: key must not be empty"
        End
      End
    End

    Describe "Given: an invalid key name (invalid character)"
      Describe "When: _kv_normalize_key is called"
        Parameters
          "my key"
          "my.key"
          "a,b"
          "a/b"
          "1key"
          "my-key"
        End

        It "Then: [Error] T-LIB-KSNK-06: '$1' returns 1 and prints 'invalid key'"
          When call _kv_normalize_key "$1"
          The status should equal 1
          The stderr should include "Error: _kv_normalize_key: invalid key: '$1'"
        End
      End
    End

    Describe "Given: a whitespace-only key name"
      It "Then: [Error] T-LIB-KSNK-07: whitespace only returns 1 and prints 'must not be empty'"
        When call _kv_normalize_key $' \t\n '
        The status should equal 1
        The stderr should include "key must not be empty"
      End
    End
  End

  Describe "T-LIB-KSIN: kv_init"
    Describe "Given: a schema with multiple keys"
      Describe "When: kv_init is called"
        It "Then: [Normal] T-LIB-KSIN-01: the schema is registered"
          kv_init "mystore" $'key1|val1\nkey2|val2'
          When call test -n "${_KV_SCHEMA[mystore]}"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-KSIN-02: the key1 default value val1 is set"
          kv_init "mystore" $'key1|val1\nkey2|val2'
          When call kv_get "mystore" "key1"
          The status should equal 0
          The output should equal "val1"
        End

        It "Then: [Normal] T-LIB-KSIN-03: the key2 default value val2 is set"
          kv_init "mystore" $'key1|val1\nkey2|val2'
          When call kv_get "mystore" "key2"
          The status should equal 0
          The output should equal "val2"
        End

        It "Then: [Edge] T-LIB-KSIN-04: a key with an empty default value becomes an empty string"
          kv_init "emptystore" $'key1|\nkey2|default2'
          When call kv_get "emptystore" "key1"
          The status should equal 0
          The output should equal ""
        End

        It "Then: [Edge] T-LIB-KSIN-05: a default value with spaces is set as is"
          kv_init "space_store" "key1|hello world"
          When call kv_get "space_store" "key1"
          The status should equal 0
          The output should equal "hello world"
        End

        It "Then: [Edge] T-LIB-KSIN-06: a default value containing = is set as is"
          kv_init "eq_store" "key1|a=b"
          When call kv_get "eq_store" "key1"
          The status should equal 0
          The output should equal "a=b"
        End

        It "Then: [Edge] T-LIB-KSIN-07: a key name with surrounding whitespace is normalized and the default value is set"
          kv_init "trim_store" " key1 |val1"
          When call kv_get "trim_store" "key1"
          The status should equal 0
          The output should equal "val1"
        End
      End
    End

    Describe "Given: a schema with only one key"
      Describe "When: kv_init is called"
        It "Then: [Normal] T-LIB-KSIN-08: the default value is set on key1"
          kv_init "onekey_store" "key1|val1"
          When call kv_get "onekey_store" "key1"
          The status should equal 0
          The output should equal "val1"
        End

        It "Then: [Error] T-LIB-KSIN-09: a key outside the schema returns 1 and prints 'Error: kv_get:'"
          kv_init "onekey_store2" "key1|val1"
          When call kv_get "onekey_store2" "other_key"
          The status should equal 1
          The stderr should include "Error: kv_get:"
        End
      End
    End

    Describe "Given: an empty schema"
      Describe "When: kv_init is called"
        It "Then: [Error] T-LIB-KSIN-10: an empty schema returns 1 and prints Error: to stderr"
          When call kv_init "emptyschema_store" ""
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KSIN-11: an empty schema does not register a store"
          kv_init "emptyschema_store2" "" 2>/dev/null || true
          When call test -z "${_KV_SCHEMA[emptyschema_store2]+set}"
          The status should equal 0
        End
      End
    End

    Describe "Given: an existing store is reinitialized"
      Describe "When: kv_init is called after kv_set"
        It "Then: [Normal] T-LIB-KSIN-12: it is reset to the default value"
          kv_init "second_init_store" "key1|original"
          kv_set "second_init_store" "key1" "modified"
          kv_init "second_init_store" "key1|original"
          When call kv_get "second_init_store" "key1"
          The status should equal 0
          The output should equal "original"
        End

        It "Then: [Normal] T-LIB-KSIN-13: the schema is updated to the new content"
          kv_init "second_init_store2" "key1|val1"
          kv_init "second_init_store2" $'key1|new1\nkey2|new2'
          When call kv_get "second_init_store2" "key2"
          The status should equal 0
          The output should equal "new2"
        End
      End
    End

    Describe "Given: a schema containing an invalid key"
      Describe "When: kv_init is called"
        Parameters
          "my key|val"
          "my.key|val"
          "a,b|val"
          "a/b|val"
          "1key|val"
          "my-key|val"
          "|val"
        End

        It "Then: [Error] T-LIB-KSIN-14: '$1' returns 1 and prints Error: to stderr"
          When call kv_init "badkey_store" "$1"
          The status should equal 1
          The stderr should include "Error:"
        End
      End

      Describe "When: kv_init is called (one invalid among multiple keys)"
        It "Then: [Error] T-LIB-KSIN-15: one invalid key among multiple keys returns 1 and prints Error: to stderr"
          When call kv_init "badkey_store_multi" $'valid_key|val1\nmy-key|val2'
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Edge] T-LIB-KSIN-16: the store schema is not registered even with an invalid key"
          kv_init "no_init_store" "bad.key|val" 2>/dev/null || true
          When call test -z "${_KV_SCHEMA[no_init_store]+set}"
          The status should equal 0
        End
      End
    End

    Describe "Given: boundary schema lines"
      It "Then: [Edge] T-LIB-KSIN-17: a line without | has an empty default"
        kv_init "no_pipe_store" "key1"
        When call kv_get "no_pipe_store" "key1"
        The status should equal 0
        The output should equal ""
      End

      It "Then: [Edge] T-LIB-KSIN-18: whitespace around a default value is kept"
        kv_init "padded_store" "key1|  v  "
        When call kv_get "padded_store" "key1"
        The output should equal "  v  "
      End

      It "Then: [Edge] T-LIB-KSIN-19: empty lines are skipped"
        kv_init "blankline_store" $'\nkey1|v1\n\n'
        When call kv_all "blankline_store"
        The output should equal "key1=v1"
      End

      It "Then: [Error] T-LIB-KSIN-20: a whitespace-only line returns 1"
        When call kv_init "blank_line_store" $'key1|v1\n   '
        The status should equal 1
        The stderr should include "key must not be empty"
      End
    End

    Describe "Given: a store written with kv_set before kv_init"
      Before "kv_set 'preset_store' 'key1' 'a'"

      Describe "When: kv_init is called"
        Describe "Then: [N-052-06] - the store is initialized with the schema defaults"
          It "[Normal] T-LIB-KSIN-21: returns 0 without errors and sets every default"
            When call kv_init "preset_store" $'key1|d1\nkey2|d2'
            The status should equal 0
            The stderr should equal ""
            The value "$(_get_key1_key2 'preset_store')" should equal "d1,d2"
          End
        End
      End
    End
  End

  Describe "T-LIB-KSGT: kv_get"
    Describe "Given: an initialized store"
      Before "kv_init 'get_store' $'name|alice\nage|30'"

      Describe "When: kv_get is called"
        It "Then: [Normal] T-LIB-KSGT-01: the default value is returned"
          When call kv_get "get_store" "name"
          The status should equal 0
          The output should equal "alice"
        End

        It "Then: [Normal] T-LIB-KSGT-02: the value after kv_set is returned"
          kv_set "get_store" "name" "bob"
          When call kv_get "get_store" "name"
          The status should equal 0
          The output should equal "bob"
        End

        It "Then: [Error] T-LIB-KSGT-03: a key outside the schema returns 1 and prints 'Error: kv_get:'"
          When call kv_get "get_store" "no_such_key"
          The status should equal 1
          The stderr should include "Error: kv_get:"
        End

        It "Then: [Edge] T-LIB-KSGT-04: a value with spaces is returned as is"
          kv_set "get_store" "name" "hello world"
          When call kv_get "get_store" "name"
          The status should equal 0
          The output should equal "hello world"
        End

        It "Then: [Edge] T-LIB-KSGT-05: a value with tabs is returned as is"
          kv_set "get_store" "name" $'hello\tworld'
          When call kv_get "get_store" "name"
          The status should equal 0
          The output should equal $'hello\tworld'
        End
      End
    End

    Describe "Given: the store is not initialized"
      Describe "When: kv_get is called"
        It "Then: [Edge] T-LIB-KSGT-08: kv_get on an uninitialized store returns 0 and an empty string"
          When call kv_get "uninit_get_store" "key1"
          The status should equal 0
          The output should equal ""
        End

        It "Then: [Edge] T-LIB-KSGT-09: kv_get without a key argument returns 1 and prints 'Error:'"
          When call kv_get "uninit_get_store" ""
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: kv_get is called on a key with surrounding whitespace"
      Before "kv_init 'norm_get_store' $'name|alice\nage|30'"

      Describe "When: kv_get is called"
        Parameters
          " name "    "alice"
          "  name  " "alice"
          $'\tname\t' "alice"
          " age "     "30"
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
          "my.key"
          "a/b"
        End

        It "Then: [Error] T-LIB-KSGT-11: '$1' returns 1 and prints 'Error:'"
          When call kv_get "invalid_get_store" "$1"
          The status should equal 1
          The stderr should include "Error:"
        End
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

          It "[Error] T-LIB-KSGT-15: an invalid key name on an unregistered store returns 1 and prints 'Error:'"
            When call _get_with_nounset "nounset_bad_store" "my-key"
            The status should equal 1
            The stderr should include "Error:"
          End

          It "[Error] T-LIB-KSGT-16: a key outside the schema of a registered store returns 1 and prints 'Error: kv_get:'"
            kv_init "nounset_schema_store" "name|alice"
            When call _get_with_nounset "nounset_schema_store" "no_such_key"
            The status should equal 1
            The stderr should include "Error: kv_get:"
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

    Describe "Given: the store is not initialized"
      Describe "When: kv_set is called"
        It "Then: [Edge] T-LIB-KSST-07: kv_set on an uninitialized store returns 0"
          When call kv_set "uninit_set_store" "key1" "val"
          The status should equal 0
        End

        It "Then: [Edge] T-LIB-KSST-08: kv_set without a key argument returns 1 and prints 'Error:'"
          When call kv_set "uninit_set_store2" "" "val"
          The status should equal 1
          The stderr should include "Error:"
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

    Describe "Given: an uninitialized store with a value set"
      Before "kv_set 'noschema_set_store' 'key1' 'hello'"

      Describe "When: kv_set is called without a value argument"
        Describe "Then: [N-048-02] - the empty string is stored"
          It "[Edge] T-LIB-KSST-14: returns 0 and replaces the value with an empty string"
            When call kv_set "noschema_set_store" "key1"
            The status should equal 0
            The stderr should equal ""
            # The fallback text appears only if the entry was removed instead of emptied
            The value "${_KV_noschema_set_store[key1]-<removed>}" should equal ""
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
          It "[Edge] T-LIB-KSST-15: stores an empty brace pair literally"
            When call kv_set "brace_set_store" "name" '{}'
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get "brace_set_store" "name")" should equal '{}'
          End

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
          "1key"
          "my.key"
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

        It "Then: [Normal] T-LIB-KSAL-02: city=tokyo is included in the output"
          When call kv_all "allstore"
          The status should equal 0
          The output should include "city=tokyo"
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

  Describe "T-LIB-KSLD: kv_load"
    Describe "Given: a store with no registered schema"
      Before "kv_set 'noschema_load_store' 'key1' 'before'"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-01: returns 1, prints 'Error: kv_load:' to stderr and keeps the value"
          When call kv_load "noschema_load_store" "/tmp/dummy"
          The status should equal 1
          The stderr should include "Error: kv_load:"
          The value "$(kv_get "noschema_load_store" "key1")" should equal "before"
        End
      End
    End

    Describe "Given: the file does not exist"
      Before "setup_tmpdir; kv_init 'nofile_load_store' $'key1|default1\nkey2|default2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called (no file)"
        It "Then: [Normal] T-LIB-KSLD-02: returns 0"
          When call kv_load "nofile_load_store" "${NAMING_TMPDIR}/nonexistent"
          The status should equal 0
        End

        Parameters
          "key1"  "default1"
          "key2"  "default2"
        End

        It "Then: [Normal] T-LIB-KSLD-03: $1 is initialized with the default value"
          kv_load "nofile_load_store" "${NAMING_TMPDIR}/nonexistent"
          When call kv_get "nofile_load_store" "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a changed value and a resolvable path with no file"
      Before "setup_tmpdir; kv_init 'reset_load_store' 'key1|default1'; kv_set 'reset_load_store' 'key1' 'before'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _get_reset_key1() { kv_get "reset_load_store" "key1"; }

        It "Then: [Normal] T-LIB-KSLD-17: returns 0 and resets the changed value to the default"
          When call kv_load "reset_load_store" "${NAMING_TMPDIR}/nonexistent"
          The status should equal 0
          The stderr should equal ""
          The result of function _get_reset_key1 should equal "default1"
        End
      End
    End

    Describe "Given: a changed value and an unresolvable path"
      Before "kv_init 'badpath_load_store' 'key1|default1'; kv_set 'badpath_load_store' 'key1' 'before'"

      _get_badpath_key1() { kv_get "badpath_load_store" "key1"; }

      Describe "When: kv_load is called with an invalid path"
        Parameters
          '01' 'a trailing "/"' '/some/dir/'
          '02' 'an invalid basename' '/some/dir/123'
        End

        It "Then: [Error] T-LIB-KSLD-18-$1: a path with $2 returns 1 and keeps the value"
          When call kv_load "badpath_load_store" "$3"
          The status should equal 1
          The stderr should include "Error:"
          The result of function _get_badpath_key1 should equal "before"
        End
      End

      Describe "When: kv_load is called with a boundary path"
        Parameters
          '01' 'a trailing "\"' 'C:\some\dir\'
          '02' 'no characters' ''
        End

        It "Then: [Edge] T-LIB-KSLD-19-$1: a path with $2 returns 1 and keeps the value"
          When call kv_load "badpath_load_store" "$3"
          The status should equal 1
          The stderr should include "Error:"
          The result of function _get_badpath_key1 should equal "before"
        End
      End
    End

    Describe "Given: a valid JSON file exists"
      Before "setup_tmpdir; kv_init 'valid_json_store' $'key1|default1\nkey2|default2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          "key1"  "loaded1"
          "key2"  "loaded2"
        End

        It "Then: [Normal] T-LIB-KSLD-04: $1 is loaded from the JSON"
          printf '%s' '{"key1":"loaded1","key2":"loaded2"}' > "${NAMING_TMPDIR}/valid.kv"
          kv_load "valid_json_store" "${NAMING_TMPDIR}/valid"
          When call kv_get "valid_json_store" "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End

      Describe "When: kv_load is called (partial JSON)"
        It "Then: [Normal] T-LIB-KSLD-05: a key missing from the JSON gets the default value"
          printf '%s' '{"key1":"only_key1"}' > "${NAMING_TMPDIR}/partial.kv"
          kv_load "valid_json_store" "${NAMING_TMPDIR}/partial"
          When call kv_get "valid_json_store" "key2"
          The status should equal 0
          The output should equal "default2"
        End
      End
    End

    Describe "Given: changed values and a JSON file without one of the keys exists"
      Before "setup_tmpdir; kv_init 'replace_load_store' $'key1|default1\nkey2|default2'; kv_set 'replace_load_store' 'key1' 'before1'; kv_set 'replace_load_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Normal] T-LIB-KSLD-31: a key missing from the JSON returns to its schema default"
          printf '%s' '{"key1":"file1"}' > "${NAMING_TMPDIR}/replace.kv"
          When call kv_load "replace_load_store" "${NAMING_TMPDIR}/replace"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'replace_load_store')" should equal "file1,default2"
        End
      End
    End

    Describe "Given: changed values and an invalid JSON file exists"
      Before "setup_tmpdir; kv_init 'invalid_json_store' $'key1|default1\nkey2|default2'; kv_set 'invalid_json_store' 'key1' 'before1'; kv_set 'invalid_json_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-06: returns 1, prints only the Error line and keeps every value"
          printf '%s' 'this is not json' > "${NAMING_TMPDIR}/broken.kv"
          When call kv_load "invalid_json_store" "${NAMING_TMPDIR}/broken"
          The status should equal 1
          The stderr should equal "Error: kv_load: invalid JSON file '${NAMING_TMPDIR}/broken.kv'"
          The value "$(_get_key1_key2 'invalid_json_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a JSON file with a top-level empty object exists"
      Before "setup_tmpdir; kv_init 'emptyjson_load_store' $'key1|def1\nkey2|def2'; kv_set 'emptyjson_load_store' 'key1' 'before1'; kv_set 'emptyjson_load_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KSLD-08: returns 0 and resets every key to its schema default"
          printf '%s' '{}' > "${NAMING_TMPDIR}/empty.kv"
          When call kv_load "emptyjson_load_store" "${NAMING_TMPDIR}/empty"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'emptyjson_load_store')" should equal "def1,def2"
        End
      End
    End

    Describe "Given: a JSON file with values containing special characters exists"
      Before "setup_tmpdir; kv_init 'special_load_store' $'key1|default\nkey2|default'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called on a file with values containing special characters"
        Parameters
          "key1"  "hello world"  "space"
          "key2"  "a=b=c"        "eq"
        End

        It "Then: [Edge] T-LIB-KSLD-10: a value containing '$2' is loaded correctly"
          printf '%s' "{\"$1\":\"$2\"}" > "${NAMING_TMPDIR}/$3.kv"
          kv_load "special_load_store" "${NAMING_TMPDIR}/$3"
          When call kv_get "special_load_store" "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a JSON file with a key outside the schema exists"
      Before "setup_tmpdir; kv_init 'extra_key_store' $'key1|default1\nkey2|default2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-11: returns 1 and prints 'Error:' to stderr"
          printf '%s' '{"key1":"v1","key2":"v2","unknown":"x"}' > "${NAMING_TMPDIR}/extra.kv"
          When call kv_load "extra_key_store" "${NAMING_TMPDIR}/extra"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: a JSON file with a special character value and a key outside the schema exists"
      Before "setup_tmpdir; kv_init 'extra_escape_store' $'key1|default1\nkey2|default2'; kv_set 'extra_escape_store' 'key1' 'before1'; kv_set 'extra_escape_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a newline' '{"key1":"a\nb","unknown":"x"}'
          '02' 'a tab' '{"key1":"a\tb","unknown":"x"}'
          '03' 'a backslash' '{"key1":"a\\b","unknown":"x"}'
        End

        It "Then: [Error] T-LIB-KSLD-15-$1: a value with $2 does not hide the unknown key"
          printf '%s' "$3" > "${NAMING_TMPDIR}/extra_escape.kv"
          When call kv_load "extra_escape_store" "${NAMING_TMPDIR}/extra_escape"
          The status should equal 1
          The stderr should include "Error: _kv_json_to_buff: unknown key 'unknown'"
          The value "$(_get_key1_key2 'extra_escape_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: a JSON file with a value that looks like an internal marker exists"
      Before "setup_tmpdir; kv_init 'marker_load_store' $'key1|default1\nkey2|default2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _load_and_get_marker_key1() {
          kv_load "marker_load_store" "${NAMING_TMPDIR}/marker" && kv_get "marker_load_store" "key1"
        }

        It "Then: [Edge] T-LIB-KSLD-16: a newline, ERROR, tab sequence is loaded as plain data"
          printf '%s' '{"key1":"a\nERROR\tfoo"}' > "${NAMING_TMPDIR}/marker.kv"
          When call _load_and_get_marker_key1
          The status should equal 0
          The stderr should equal ""
          The entire output should equal $'a\nERROR\tfoo'
        End
      End
    End

    Describe "Given: a JSON file with a scalar value in a top-level object exists"
      Before "setup_tmpdir; kv_init 'scalar_load_store' 'key1|def1'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _get_scalar_key1() { kv_get "scalar_load_store" "key1"; }

        Parameters
          '01' 'a non-empty string' '{"key1":"hello"}' 'hello'
          '02' 'a number' '{"key1":0}' '0'
          '03' 'a boolean' '{"key1":false}' 'false'
        End

        It "Then: [Normal] T-LIB-KSLD-20-$1: $2 loads as its text"
          printf '%s' "$3" > "${NAMING_TMPDIR}/scalar.kv"
          When call kv_load "scalar_load_store" "${NAMING_TMPDIR}/scalar"
          The status should equal 0
          The stderr should equal ""
          The result of function _get_scalar_key1 should equal "$4"
        End
      End
    End

    Describe "Given: changed values and a JSON file with string, number, boolean and null values exists"
      Before "setup_tmpdir; kv_init 'mixed_load_store' $'key1|def1\nkey2|def2\nkey3|def3\nkey4|def4'; for i in 1 2 3 4; do kv_set 'mixed_load_store' \"key\$i\" \"before\$i\"; done"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _get_mixed_values() {
          local key
          for key in key1 key2 key3 key4; do
            printf '%s;' "$(kv_get "mixed_load_store" "$key")"
          done
        }

        It "Then: [Normal] T-LIB-KSLD-23: every scalar loads as its text and null loads the default"
          printf '%s' '{"key1":"hello","key2":0,"key3":false,"key4":null}' > "${NAMING_TMPDIR}/mixed.kv"
          When call kv_load "mixed_load_store" "${NAMING_TMPDIR}/mixed"
          The status should equal 0
          The stderr should equal ""
          The result of function _get_mixed_values should equal "hello;0;false;def4;"
        End
      End
    End

    Describe "Given: a changed value and a JSON file with no content for that value exists"
      Before "setup_tmpdir; kv_init 'bound_load_store' 'key1|def1'; kv_set 'bound_load_store' 'key1' 'before'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _get_bound_key1() { kv_get "bound_load_store" "key1"; }

        Parameters
          '01' 'a null value' '{"key1":null}' 'key1'
          '02' 'an empty string value' '{"key1":""}' 'key1'
        End

        It "Then: [Edge] T-LIB-KSLD-12-$1: $2 loads the default"
          printf '%s' "$3" > "${NAMING_TMPDIR}/bound.kv"
          When call kv_load "bound_load_store" "${NAMING_TMPDIR}/bound"
          The status should equal 0
          The stderr should equal ""
          The result of function _get_bound_key1 should equal "def1"
        End
      End
    End

    Describe "Given: a changed value and an empty file exists"
      Before "setup_tmpdir; kv_init 'emptyfile_load_store' 'key1|def1'; kv_set 'emptyfile_load_store' 'key1' 'before'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _get_emptyfile_key1() { kv_get "emptyfile_load_store" "key1"; }

        It "Then: [Error] T-LIB-KSLD-21: an empty file returns 1 and keeps the current value"
          : > "${NAMING_TMPDIR}/emptyfile.kv"
          When call kv_load "emptyfile_load_store" "${NAMING_TMPDIR}/emptyfile"
          The status should equal 1
          The stderr should equal "Error: kv_load: no JSON content in file '${NAMING_TMPDIR}/emptyfile.kv'"
          The result of function _get_emptyfile_key1 should equal "before"
        End
      End
    End

    Describe "Given: changed values and a JSON file with an array or object value exists"
      Before "setup_tmpdir; kv_init 'container_load_store' $'key1|def1\nkey2|def2'; kv_set 'container_load_store' 'key1' 'before1'; kv_set 'container_load_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          '01' 'an array value' '{"key1":[1]}' 'key1'
          '02' 'an object value' '{"key1":{"a":1}}' 'key1'
          '03' 'a bad value after a valid key' '{"key1":"new","key2":[1]}' 'key2'
          '04' 'an empty array value' '{"key1":[]}' 'key1'
          '05' 'an empty object value' '{"key1":{}}' 'key1'
        End

        It "Then: [Error] T-LIB-KSLD-22-$1: $2 returns 1 and keeps every value"
          printf '%s' "$3" > "${NAMING_TMPDIR}/container.kv"
          When call kv_load "container_load_store" "${NAMING_TMPDIR}/container"
          The status should equal 1
          The stderr should include "array or object value for key '$4'"
          The value "$(_get_key1_key2 'container_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a JSON file with a top-level array exists"
      Before "setup_tmpdir; kv_init 'toparray_load_store' $'key1|def1\nkey2|def2'; kv_set 'toparray_load_store' 'key1' 'before1'; kv_set 'toparray_load_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a number element' '[1]'
          '02' 'multiple string elements' '["a","b"]'
          '03' 'an object element whose key is in the schema' '[{"key1":"x"}]'
          '04' 'no elements' '[]'
        End

        It "Then: [Error] T-LIB-KSLD-24-$1: an array with $2 returns 1 and keeps every value"
          printf '%s' "$3" > "${NAMING_TMPDIR}/toparray.kv"
          When call kv_load "toparray_load_store" "${NAMING_TMPDIR}/toparray"
          The status should equal 1
          The stderr should include "Error: _kv_json_to_buff: top-level JSON array is not supported"
          The value "$(_get_key1_key2 'toparray_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a JSON file with a single value without keys exists"
      Before "setup_tmpdir; kv_init 'no_keys_load_store' $'key1|def1\nkey2|def2'; kv_set 'no_keys_load_store' 'key1' 'before1'; kv_set 'no_keys_load_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a number' '5' 'number'
          '02' 'a string' '"x"' 'string'
          '03' 'true' 'true' 'boolean'
          '04' 'null' 'null' 'null'
          '05' 'false' 'false' 'boolean'
        End

        It "Then: [Error] T-LIB-KSLD-25-$1: $2 returns 1 and keeps every value"
          printf '%s' "$3" > "${NAMING_TMPDIR}/no_keys.kv"
          When call kv_load "no_keys_load_store" "${NAMING_TMPDIR}/no_keys"
          The status should equal 1
          The stderr should equal "Error: _kv_json_to_buff: top-level JSON $4 is not supported"
          The value "$(_get_key1_key2 'no_keys_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a file without JSON content exists"
      Before "setup_tmpdir; kv_init 'blank_load_store' $'key1|def1\nkey2|def2'; kv_set 'blank_load_store' 'key1' 'before1'; kv_set 'blank_load_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a single newline' '\n'
          '02' 'spaces, tabs and CRLF' '  \t\r\n \t\r\n'
          '03' 'only a UTF-8 BOM' '\xEF\xBB\xBF'
          '04' 'a UTF-8 BOM, spaces, tabs and CRLF' '\xEF\xBB\xBF  \t\r\n\n'
          '05' 'only the first two bytes of a UTF-8 BOM' '\xEF\xBB'
          '06' 'only the first byte of a UTF-8 BOM' '\xEF'
        End

        It "Then: [Error] T-LIB-KSLD-26-$1: a file holding $2 returns 1 and keeps every value"
          printf '%b' "$3" > "${NAMING_TMPDIR}/blank.kv"
          When call kv_load "blank_load_store" "${NAMING_TMPDIR}/blank"
          The status should equal 1
          The stderr should equal "Error: kv_load: no JSON content in file '${NAMING_TMPDIR}/blank.kv'"
          The value "$(_get_key1_key2 'blank_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: a JSON object laid out with whitespace and newlines exists"
      Before "setup_tmpdir; kv_init 'padded_load_store' $'key1|def1\nkey2|def2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _get_padded_key1() { kv_get "padded_load_store" "key1"; }

        It "Then: [Normal] T-LIB-KSLD-27: an object surrounded by whitespace and newlines is loaded"
          printf '%b' '\r\n \t{"key1":"hello"}\n\n  ' > "${NAMING_TMPDIR}/padded.kv"
          When call kv_load "padded_load_store" "${NAMING_TMPDIR}/padded"
          The status should equal 0
          The stderr should equal ""
          The result of function _get_padded_key1 should equal "hello"
        End

        It "Then: [Normal] T-LIB-KSLD-28: a pretty-printed object spanning several lines is loaded"
          printf '%b' '{\n  "key1": "loaded1",\n  "key2": "loaded2"\n}\n' > "${NAMING_TMPDIR}/pretty.kv"
          When call kv_load "padded_load_store" "${NAMING_TMPDIR}/pretty"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'padded_load_store')" should equal "loaded1,loaded2"
        End
      End
    End

    Describe "Given: changed values and a file holding several JSON values exists"
      Before "setup_tmpdir; kv_init 'multi_load_store' $'key1|def1\nkey2|def2'; kv_set 'multi_load_store' 'key1' 'before1'; kv_set 'multi_load_store' 'key2' 'before2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          '01' 'an object followed by a scalar' '{"key1":"a"} 5'
          '02' 'an object followed by an empty object' '{"key1":"a"} {}'
          '03' 'two objects separated by a space' '{"key1":"a"} {"key2":"b"}'
          '04' 'two objects separated by a newline' '{"key1":"a"}\n{"key2":"b"}'
          '05' 'two objects with no separator' '{"key1":"a"}{"key2":"b"}'
          '06' 'a UTF-8 BOM followed by two objects' '\xEF\xBB\xBF{"key1":"a"} {"key2":"b"}'
        End

        It "Then: [Error] T-LIB-KSLD-29-$1: $2 returns 1 and keeps every value"
          printf '%b' "$3" > "${NAMING_TMPDIR}/multi.kv"
          When call kv_load "multi_load_store" "${NAMING_TMPDIR}/multi"
          The status should equal 1
          The stderr should equal "Error: kv_load: more than one JSON value in file '${NAMING_TMPDIR}/multi.kv'"
          The value "$(_get_key1_key2 'multi_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: a JSON object prefixed with a UTF-8 BOM exists"
      Before "setup_tmpdir; kv_init 'bom_load_store' 'key1|def1'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        _get_bom_key1() { kv_get "bom_load_store" "key1"; }

        Parameters
          '01' 'with no trailing newline' '\xEF\xBB\xBF{"key1":"hello"}'
          '02' 'with a trailing CRLF' '\xEF\xBB\xBF{"key1":"hello"}\r\n'
        End

        It "Then: [Normal] T-LIB-KSLD-30-$1: a UTF-8 BOM and one object $2 is loaded"
          printf '%b' "$3" > "${NAMING_TMPDIR}/bom.kv"
          When call kv_load "bom_load_store" "${NAMING_TMPDIR}/bom"
          The status should equal 0
          The stderr should equal ""
          The result of function _get_bom_key1 should equal "hello"
        End
      End
    End

    Describe "Given: a hand-written JSON file with escape sequences exists"
      Before "setup_tmpdir; kv_init 'escape_load_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Parameters
          '01' '\n' '{"key1":"a\nb"}' $'a\nb'
          '02' '\t' '{"key1":"a\tb"}' $'a\tb'
          '03' '\\' '{"key1":"a\\b"}' 'a\b'
        End

        It "Then: [Normal] T-LIB-KSLD-13-$1: a $2 escape is loaded as the real character"
          printf '%s' "$3" > "${NAMING_TMPDIR}/escape.kv"
          kv_load "escape_load_store" "${NAMING_TMPDIR}/escape"
          When call kv_get "escape_load_store" "key1"
          The status should equal 0
          The entire output should equal "$4"
        End
      End

      Describe "When: kv_load is called on a value containing a NUL escape"
        It "Then: [Edge] T-LIB-KSLD-14: a \\u0000 escape in a value cannot add a key outside the schema"
          printf '%s' '{"key1":"head\u0000\u0000_evil\u0000_tail"}' > "${NAMING_TMPDIR}/nul.kv"
          kv_load "escape_load_store" "${NAMING_TMPDIR}/nul"
          When call kv_all "escape_load_store"
          The status should equal 0
          The output should equal "key1=head_evil_tail"
        End
      End
    End

    Describe "Given: changed values and a jq that fails on one of its calls"
      # _setup_failing_jq_store - Initialize the store with changed values and write its file
      _setup_failing_jq_store() {
        setup_tmpdir
        kv_init 'failing_jq_load_store' $'key1|def1\nkey2|def2'
        kv_set 'failing_jq_load_store' 'key1' 'before1'
        kv_set 'failing_jq_load_store' 'key2' 'before2'
        printf '%s' '{"key1":"file1","key2":"file2"}' > "${NAMING_TMPDIR}/failing_jq.kv"
      }
      Before "_setup_failing_jq_store"
      After "unset jqexe; teardown_tmpdir"

      Describe "When: kv_load is called"
        # _jq_failing_on - On the call with the $_jq_failing_arg argument, run $_jq_failing_writer and return $_jq_failing_status (default 1); run jq otherwise
        _jq_failing_on() {
          if [[ " $* " == *" ${_jq_failing_arg} "* ]]; then
            "${_jq_failing_writer}" "$@"
            return "${_jq_failing_status:-1}"
          fi
          jq "$@"
        }

        # _write_partial_output - Print $_jq_partial_output (printf %b)
        _write_partial_output() {
          printf '%b' "${_jq_partial_output:-}"
        }

        It "Then: [Error] T-LIB-KSLD-32: returns 1, prints 'Error:' to stderr and keeps every value"
          _jq_failing_arg=--argjson
          _jq_failing_writer=_write_partial_output
          jqexe=_jq_failing_on
          When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq"
          The status should equal 1
          The stderr should include "Error:"
          The value "$(_get_key1_key2 'failing_jq_load_store')" should equal "before1,before2"
        End

        Describe "Then: [N-053-03] - the partial output is discarded"
          Parameters
            '01' 'a complete entry' '\0key1\0file1\0'
            '02' 'an entry cut off inside its value' '\0key1\0fi'
            '03' 'the end record' '\0key1\0file1\0end\0'
          End

          It "[Error] T-LIB-KSLD-33-$1: output ending with $2 returns 1 and keeps every value"
            _jq_failing_arg=--argjson
            _jq_failing_writer=_write_partial_output
            _jq_partial_output="$3"
            jqexe=_jq_failing_on
            When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq"
            The status should equal 1
            The stderr should include "Error:"
            The value "$(_get_key1_key2 'failing_jq_load_store')" should equal "before1,before2"
          End
        End

        Describe "Then: [N-053-05] - an empty output with exit 0 is a read failure"
          It "[Error] T-LIB-KSLD-35: no output and exit 0 returns 1 and keeps every value"
            _jq_failing_arg=--argjson
            _jq_failing_writer=_write_partial_output
            _jq_failing_status=0
            jqexe=_jq_failing_on
            When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq"
            The status should equal 1
            The stderr should equal "Error: _kv_json_to_buff: jq failed to read the JSON"
            The value "$(_get_key1_key2 'failing_jq_load_store')" should equal "before1,before2"
          End
        End

        Describe "Then: [N-053-04] - the schema key list failure is reported"
          Parameters
            '01' 'the whole array' jq ''
            '02' 'no output' _write_partial_output ''
            '03' 'a truncated array' _write_partial_output '["key1",'
          End

          It "[Error] T-LIB-KSLD-34-$1: $2 from the failing call returns 1 and keeps every value"
            _jq_failing_arg=-Rcs
            _jq_failing_writer="$3"
            _jq_partial_output="$4"
            jqexe=_jq_failing_on
            When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq"
            The status should equal 1
            The stderr should equal "Error: _kv_json_to_buff: jq failed to build the schema key list"
            The value "$(_get_key1_key2 'failing_jq_load_store')" should equal "before1,before2"
          End
        End
      End
    End

    Describe "Given: a changed value and a path that is a directory"
      Before "setup_tmpdir; kv_init 'dirpath_load_store' 'key1|default1'; kv_set 'dirpath_load_store' 'key1' 'before'; mkdir \"\${NAMING_TMPDIR}/dirpath.kv\""
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Describe "Then: [N-054-05] - a path that is not a regular file is rejected"
          It "[Error] T-LIB-KSLD-36: returns 1, prints 'Error: kv_load:' to stderr and keeps the value"
            When call kv_load "dirpath_load_store" "${NAMING_TMPDIR}/dirpath"
            The status should equal 1
            The stderr should include "Error: kv_load:"
            The value "$(kv_get 'dirpath_load_store' 'key1')" should equal "before"
          End
        End
      End
    End

    Describe "Given: a path that is a symlink to a valid JSON file"
      # _symlink_unsupported - Succeed when this host cannot create a symlink that jq reads through
      #   (on Git Bash the link is real, but native jq.exe reads the link file itself, not its target)
      _symlink_unsupported() {
        local probe rc=1
        probe="$(make_spec_tmpdir)" || return 0
        { printf '%s' '{}' > "${probe}/target" \
          && MSYS=winsymlinks:nativestrict ln -s "${probe}/target" "${probe}/link" 2> /dev/null \
          && [[ -L "${probe}/link" ]] \
          && jq -e . "${probe}/link" > /dev/null 2>&1; } || rc=0
        rm -rf "$probe"
        return "$rc"
      }
      _link_json() {
        printf '%s' '{"key1":"loaded1"}' > "${NAMING_TMPDIR}/real.json"
        MSYS=winsymlinks:nativestrict ln -s "${NAMING_TMPDIR}/real.json" "${NAMING_TMPDIR}/link.kv"
      }
      Before "setup_tmpdir; kv_init 'symlink_load_store' 'key1|default1'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Describe "Then: [N-054-05] - a symlink to a regular file counts as a regular file"
          It "[Edge] T-LIB-KSLD-37: returns 0 and loads the values of the linked file"
            Skip if "symbolic links are not supported on this host" _symlink_unsupported
            _link_json
            When call kv_load "symlink_load_store" "${NAMING_TMPDIR}/link"
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get 'symlink_load_store' 'key1')" should equal "loaded1"
          End
        End
      End
    End
  End

  Describe "T-LIB-KSJB: _kv_json_to_buff"
    Describe "Given: a store whose values differ from the defaults"
      Before "kv_init 'json_buff_store' $'name|def_n\nmode|def_m'; kv_set 'json_buff_store' 'name' 'cur_n'; kv_set 'json_buff_store' 'mode' 'cur_m'"

      Describe "When: _kv_json_to_buff is called with a JSON object holding only some schema keys"
        Describe "Then: [N-045-01] - only the keys of the JSON are overwritten"
          It "[Normal] T-LIB-KSJB-01: returns 0, sets 'mode' and keeps 'name' as it is"
            When call _kv_json_to_buff "json_buff_store" '{"mode":"new_m"}'
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get 'json_buff_store' 'mode')" should equal "new_m"
            The value "$(kv_get 'json_buff_store' 'name')" should equal "cur_n"
          End
        End
      End

      Describe "When: _kv_json_to_buff is called with an empty JSON object"
        Describe "Then: [N-045-02] - every key is set to its schema default"
          It "[Normal] T-LIB-KSJB-02: returns 0 with no stderr and sets 'name' and 'mode' to their defaults"
            When call _kv_json_to_buff "json_buff_store" '{}'
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get 'json_buff_store' 'name')" should equal "def_n"
            The value "$(kv_get 'json_buff_store' 'mode')" should equal "def_m"
          End
        End
      End

      Describe "When: _kv_json_to_buff is called with an empty-string or null value"
        Parameters
          '01' 'an empty-string value' '{"name":""}'
          '02' 'a null value' '{"name":null}'
        End

        Describe "Then: [N-045-04] - that key gets its default and absent keys keep their values"
          It "[Edge] T-LIB-KSJB-05-$1: $2 sets the key to its default and keeps 'mode'"
            When call _kv_json_to_buff "json_buff_store" "$3"
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get 'json_buff_store' 'name')" should equal "def_n"
            The value "$(kv_get 'json_buff_store' 'mode')" should equal "cur_m"
          End
        End
      End

      Describe "When: _kv_json_to_buff is called with JSON it rejects"
        Parameters
          '01' 'an unknown key after a valid key' '{"name":"new_n","unknown":"x"}' "unknown key 'unknown'"
          '02' 'a top-level array' '[1]' 'top-level JSON array is not supported'
          '03' 'an array value after a valid key' '{"name":"new_n","mode":["a"]}' "array or object value for key 'mode'"
          '04' 'an object value after a valid key' '{"name":"new_n","mode":{"a":1}}' "array or object value for key 'mode'"
          '05' 'an empty array value after a valid key' '{"name":"new_n","mode":[]}' "array or object value for key 'mode'"
          '06' 'an empty object value after a valid key' '{"name":"new_n","mode":{}}' "array or object value for key 'mode'"
        End

        Describe "Then: [N-045-03] - nothing is assigned"
          It "[Error] T-LIB-KSJB-03-$1: $2 returns 1 and keeps every value"
            When call _kv_json_to_buff "json_buff_store" "$3"
            The status should equal 1
            The stderr should include "Error: _kv_json_to_buff: $4"
            The value "$(kv_get 'json_buff_store' 'name')" should equal "cur_n"
            The value "$(kv_get 'json_buff_store' 'mode')" should equal "cur_m"
          End
        End
      End

      Describe "When: _kv_json_to_buff rejects JSON and the caller ignores SIGPIPE"
        # _json_to_buff_ignoring_pipe - Run _kv_json_to_buff with SIGPIPE ignored, merging stderr into stdout
        #   (cat also waits for the output of the process substitution)
        _json_to_buff_ignoring_pipe() {
          (
            trap '' PIPE
            _kv_json_to_buff "$@"
          ) 2>&1 | cat
          return "${PIPESTATUS[0]}"
        }

        Describe "Then: [N-045-03] - only the error line is printed"
          It "[Error] T-LIB-KSJB-06: a top-level number returns 1 with one error line and no 'Broken pipe'"
            When call _json_to_buff_ignoring_pipe "json_buff_store" '5'
            The status should equal 1
            The output should equal "Error: _kv_json_to_buff: top-level JSON number is not supported"
          End
        End
      End
    End

    Describe "Given: a store with no registered schema"
      Describe "When: _kv_json_to_buff is called"
        It "[Error] T-LIB-KSJB-04: returns 1 and prints 'Error: _kv_json_to_buff:' to stderr"
          When call _kv_json_to_buff "json_buff_noschema_store" '{"name":"x"}'
          The status should equal 1
          The stderr should include "Error: _kv_json_to_buff: schema not registered for store 'json_buff_noschema_store'"
        End
      End
    End
  End

  Describe "T-LIB-KSSV: kv_save"
    Describe "Given: a store with no registered schema"
      Describe "When: kv_save is called"
        It "Then: [Error] T-LIB-KSSV-01: returns 1 and prints 'Error: kv_save:' to stderr"
          When call kv_save "noschema_save_store" "/tmp/dummy"
          The status should equal 1
          The stderr should include "Error: kv_save:"
        End
      End
    End

    Describe "Given: an unresolvable path"
      Before "setup_tmpdir; kv_init 'badpath_save_store' 'key1|default1'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called with an invalid path"
        # _record_mkdir - Replace mkdir with a stub that only leaves a marker file
        _record_mkdir() {
          mkdir() { : > "${NAMING_TMPDIR}/mkdir-called"; }
        }

        Parameters
          '01' 'a trailing "/"' '@TMP@/newdir/' "Error: _kv_file_path: path must not end with '/': '@TMP@/newdir/'"
          '02' 'an invalid basename' '@TMP@/newdir/123' "Error: _kv_normalize_filename: invalid basename: '123'"
          '03' 'a trailing "\"' 'C:\some\dir\' "Error: _kv_file_path: path must not end with '/': 'C:/some/dir/'"
          '04' 'no characters' '' "Error: _kv_normalize_filename: basename must not be empty"
        End

        It "Then: [Error] T-LIB-KSSV-13-$1: a path with $2 returns 1, prints only the Error line and creates nothing"
          _record_mkdir
          When call kv_save "badpath_save_store" "${3//@TMP@/${NAMING_TMPDIR}}"
          The status should equal 1
          The stderr should equal "${4//@TMP@/${NAMING_TMPDIR}}"
          The path "${NAMING_TMPDIR}/mkdir-called" should not be exist
        End
      End
    End

    Describe "Given: data is set"
      Before "setup_tmpdir; kv_init 'unit_save_store' $'key1|v1\nkey2|v2'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-02: returns 0"
          kv_set "unit_save_store" "key1" "saved_val"
          When call kv_save "unit_save_store" "${NAMING_TMPDIR}/save_test"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-KSSV-03: the file is created"
          kv_set "unit_save_store" "key1" "saved_val"
          kv_save "unit_save_store" "${NAMING_TMPDIR}/save_file"
          When call test -f "${NAMING_TMPDIR}/save_file.kv"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-KSSV-04: the key1 value can be restored by kv_load (round-trip  )"
          kv_set "unit_save_store" "key1" "roundtrip_val"
          kv_save "unit_save_store" "${NAMING_TMPDIR}/rt"
          kv_init "unit_save_store" $'key1|v1\nkey2|v2'
          kv_load "unit_save_store" "${NAMING_TMPDIR}/rt"
          When call kv_get "unit_save_store" "key1"
          The status should equal 0
          The output should equal "roundtrip_val"
        End
      End
    End

    Describe "Given: a changed value and a path whose parent directory does not exist"
      Before "setup_tmpdir; kv_init 'newdir_save_store' 'key1|default'; kv_set 'newdir_save_store' 'key1' 'saved_val'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-12: creates the directory and writes the JSON to the .kv path"
          When call kv_save "newdir_save_store" "${NAMING_TMPDIR}/newdir/state.json"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/newdir/state.kv" should equal '{"key1":"saved_val"}'
        End
      End
    End

    Describe "Given: values with special characters are set"
      Before "setup_tmpdir; kv_init 'special_save_store' $'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called with a value containing special characters"
        Parameters
          "hello world"  "sp_space"
          "a=b"          "sp_eq"
          "a|b"          "sp_pipe"
          "  padded  "   "sp_pad"
        End

        It "Then: [Edge] T-LIB-KSSV-05: after the round trip, a value containing '$1' is restored correctly"
          kv_set "special_save_store" "key1" "$1"
          kv_save "special_save_store" "${NAMING_TMPDIR}/$2"
          kv_init "special_save_store" $'key1|default'
          kv_load "special_save_store" "${NAMING_TMPDIR}/$2"
          When call kv_get "special_save_store" "key1"
          The status should equal 0
          The output should equal "$1"
        End
      End
    End

    Describe "Given: a value mixing special characters with ordinary text is set"
      Before "setup_tmpdir; kv_init 'mixed_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        Parameters
          '01' 'a newline' $'line one\nline two'
          '02' 'a tab' $'left\tright'
          '03' 'a backslash' 'a\b'
          '04' 'path backslashes' 'C:\temp\new'
        End

        It "Then: [Normal] T-LIB-KSSV-06-$1: a value with $2 between text is restored by the round trip"
          _round_trip_key1 "mixed_save_store" "$3" "${NAMING_TMPDIR}/mixed"
          When call kv_get "mixed_save_store" "key1"
          The status should equal 0
          The entire output should equal "$3"
        End
      End
    End

    Describe "Given: a value that is only one special character is set"
      Before "setup_tmpdir; kv_init 'single_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        Parameters
          '01' 'a newline' $'\n'
          '02' 'a tab' $'\t'
          '03' 'a backslash' '\'
        End

        It "Then: [Edge] T-LIB-KSSV-07-$1: $2 alone is restored by the round trip"
          _round_trip_key1 "single_save_store" "$3" "${NAMING_TMPDIR}/single"
          When call kv_get "single_save_store" "key1"
          The status should equal 0
          The entire output should equal "$3"
        End
      End
    End

    Describe "Given: a value that starts or ends with a newline or a tab is set"
      Before "setup_tmpdir; kv_init 'edge_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        Parameters
          '01' 'a leading newline' $'\nabc'
          '02' 'a trailing newline' $'abc\n'
          '03' 'a leading tab' $'\tabc'
          '04' 'a trailing tab' $'abc\t'
        End

        It "Then: [Edge] T-LIB-KSSV-08-$1: a value with $2 is restored by the round trip"
          _round_trip_key1 "edge_save_store" "$3" "${NAMING_TMPDIR}/edge"
          When call kv_get "edge_save_store" "key1"
          The status should equal 0
          The entire output should equal "$3"
        End
      End
    End

    Describe "Given: a value with consecutive newlines or tabs is set"
      Before "setup_tmpdir; kv_init 'consecutive_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        Parameters
          '01' 'consecutive newlines' $'a\n\nb'
          '02' 'consecutive tabs' $'a\t\tb'
        End

        It "Then: [Edge] T-LIB-KSSV-09-$1: a value with $2 is restored by the round trip"
          _round_trip_key1 "consecutive_save_store" "$3" "${NAMING_TMPDIR}/consecutive"
          When call kv_get "consecutive_save_store" "key1"
          The status should equal 0
          The entire output should equal "$3"
        End
      End
    End

    Describe "Given: a value containing backslashes that must stay literal is set"
      Before "setup_tmpdir; kv_init 'backslash_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        Parameters
          '01' 'a trailing backslash' 'abc\'
          '02' 'a literal backslash + n' '\n'
        End

        It "Then: [Edge] T-LIB-KSSV-10-$1: a value with $2 is restored literally by the round trip"
          _round_trip_key1 "backslash_save_store" "$3" "${NAMING_TMPDIR}/backslash"
          When call kv_get "backslash_save_store" "key1"
          The status should equal 0
          The entire output should equal "$3"
        End
      End
    End

    Describe "Given: a value starting with a slash is set"
      Before "setup_tmpdir; kv_init 'slash_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        Describe "Then: [N-054-07] - the value is saved as given and read back unchanged"
          It "[Normal] T-LIB-KSSV-25: /usr/bin/env is written literally and restored by the round trip"
            When call _round_trip_key1 "slash_save_store" "/usr/bin/env" "${NAMING_TMPDIR}/slash"
            The status should equal 0
            The contents of file "${NAMING_TMPDIR}/slash.kv" should equal '{"key1":"/usr/bin/env"}'
            The value "$(kv_get 'slash_save_store' 'key1')" should equal "/usr/bin/env"
          End

          It "[Normal] T-LIB-KSSV-26: a/b without a leading slash is restored by the round trip"
            When call _round_trip_key1 "slash_save_store" "a/b" "${NAMING_TMPDIR}/slash"
            The status should equal 0
            The value "$(kv_get 'slash_save_store' 'key1')" should equal "a/b"
          End
        End

        Describe "Then: [N-054-07] - the failure behavior of kv_save is unchanged"
          It "[Error] T-LIB-KSSV-27: /tmp/x saved to a path that is a directory returns 1 and leaves no temp file"
            mkdir "${NAMING_TMPDIR}/slashdir.kv"
            kv_set 'slash_save_store' 'key1' '/tmp/x'
            When call kv_save 'slash_save_store' "${NAMING_TMPDIR}/slashdir"
            The status should equal 1
            The stderr should include "Error: kv_save: not a regular file"
            The value "$(ls -A "${NAMING_TMPDIR}")" should equal "slashdir.kv"
          End
        End

        Describe "Then: [N-054-07] - a special slash-leading value is restored by the round trip"
          Parameters
            '01' 'a lone slash' '/'
            '02' 'a UNC-style path' '//server/share'
            '03' 'a colon-separated path list' '/a:/b'
          End

          It "[Edge] T-LIB-KSSV-28-$1: $2 is restored"
            When call _round_trip_key1 "slash_save_store" "$3" "${NAMING_TMPDIR}/slash"
            The status should equal 0
            The value "$(kv_get 'slash_save_store' 'key1')" should equal "$3"
          End
        End

        Describe "Then: [N-054-07] - the file path given to jq is still resolved"
          It "[Normal] T-LIB-KSSV-31: kv_load reads the saved file by its path and restores /usr/bin/env"
            kv_set 'slash_save_store' 'key1' '/usr/bin/env'
            kv_save 'slash_save_store' "${NAMING_TMPDIR}/fn"
            kv_init 'slash_save_store' 'key1|default'
            When call kv_load 'slash_save_store' "${NAMING_TMPDIR}/fn"
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get 'slash_save_store' 'key1')" should equal "/usr/bin/env"
          End
        End
      End
    End

    Describe "Given: an empty-string value is set"
      Before "setup_tmpdir; kv_init 'empty_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        It "Then: [Edge] T-LIB-KSSV-11: the schema default is loaded instead of the empty string"
          When call _round_trip_key1 "empty_save_store" '' "${NAMING_TMPDIR}/empty"
          The status should equal 0
          The contents of file "${NAMING_TMPDIR}/empty.kv" should equal '{"key1":""}'
          The value "$(kv_get "empty_save_store" "key1")" should equal "default"
        End
      End
    End

    Describe "Given: a store with a and b set and an existing keep.kv"
      _setup_fail_store() {
        setup_tmpdir
        kv_init 'fail_store' $'a|\nb|'
        kv_set 'fail_store' 'a' '1'
        kv_set 'fail_store' 'b' '2'
        printf '%s' '{"a":"OLD"}' > "${NAMING_TMPDIR}/keep.kv"
      }
      Before "_setup_fail_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called on a new path"
        It "Then: [Normal] T-LIB-KSSV-14: returns 0 and writes the compact JSON"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/new"
          The status should equal 0
          The value "$(jq -S -c . "${NAMING_TMPDIR}/new.kv")" should equal '{"a":"1","b":"2"}'
        End
      End

      Describe "When: kv_save is called over the existing file"
        It "Then: [Normal] T-LIB-KSSV-15: returns 0 and replaces the content"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should equal 0
          The value "$(jq -S -c . "${NAMING_TMPDIR}/keep.kv")" should equal '{"a":"1","b":"2"}'
        End
      End

      # _jq_fail_on_call - Run jq, except that call number $_jq_fail_call (counted in a file, as jq_read runs in a subshell) fails
      _jq_fail_on_call() {
        local n
        n=$(($(cat "${NAMING_TMPDIR}/jq.count" 2> /dev/null || echo 0) + 1))
        printf '%s' "$n" > "${NAMING_TMPDIR}/jq.count"
        ((n == _jq_fail_call)) && return 1
        jq "$@"
      }

      # _dir_listing - List the directory without the stub's call counter
      _dir_listing() {
        ls -A "${NAMING_TMPDIR}" | grep -v '^jq.count$'
      }

      Describe "When: kv_save is called and make_temp_beside is shadowed"
        It "Then: [Normal] T-LIB-KSSV-39: replaces the store file with the temp make_temp_beside printed"
          # shellcheck disable=SC2329  # shadows make_temp_beside for this example
          make_temp_beside() {
            printf '%s\n' "$1" >"${NAMING_TMPDIR}/beside.arg"
            : >"$1.spy"
            printf '%s\n' "$1.spy"
          }
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should equal 0
          The contents of file "${NAMING_TMPDIR}/beside.arg" should equal "${NAMING_TMPDIR}/keep.kv"
          The value "$(jq -S -c . "${NAMING_TMPDIR}/keep.kv")" should equal '{"a":"1","b":"2"}'
          The path "${NAMING_TMPDIR}/keep.kv.spy" should not be exist
        End
      End

      Describe "When: kv_save is called while make_temp_beside fails"
        It "Then: [Error] T-LIB-KSSV-40: returns 1, keeps the existing file, and leaves no temp file"
          # shellcheck disable=SC2329  # shadows make_temp_beside for this example
          make_temp_beside() { return 1; }
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should equal 1
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End
      End

      Describe "When: kv_save is called while jq fails"
        After "unset jqexe"

        It "Then: [Error] T-LIB-KSSV-16: returns non-0 and keeps the existing file when jq is missing"
          jqexe='deckrd-no-such-jq'
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should not equal 0
          The stderr should be defined
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
        End

      End

      Describe "When: kv_save is called while jq fails on one call"
        After "unset jqexe"

        Parameters
          '01' 'the first call' 1
          '02' 'a call mid-loop' 2
          '03' 'the final call' 3
        End

        It "Then: [Error] T-LIB-KSSV-17-$1: returns non-0 and keeps the existing file when jq fails on $2"
          _jq_fail_call=$3
          jqexe=_jq_fail_on_call
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should not equal 0
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
        End
      End

      Describe "When: kv_save is called while jq fails in other ways"
        After "unset jqexe"

        It "Then: [Error] T-LIB-KSSV-20: returns non-0 and keeps the existing file when the argument list is too long"
          kv_set 'fail_store' 'a' "$(head -c 3000000 /dev/zero | tr '\0' x)"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should not equal 0
          The stderr should be defined
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
        End

        It "Then: [Edge] T-LIB-KSSV-21: returns non-0 and does not create the file when there is no existing file"
          _jq_fail_call=2
          jqexe=_jq_fail_on_call
          When call kv_save "fail_store" "${NAMING_TMPDIR}/none"
          The status should not equal 0
          The path "${NAMING_TMPDIR}/none.kv" should not be exist
        End

        It "Then: [Edge] T-LIB-KSSV-22: leaves no temp file in the directory after a failure"
          _jq_fail_call=2
          jqexe=_jq_fail_on_call
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should not equal 0
          The value "$(_dir_listing)" should equal "keep.kv"
        End
      End

      Describe "When: kv_save succeeds over the existing file"
        It "Then: [Edge] T-LIB-KSSV-23: leaves no temp file in the directory"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should equal 0
          The value "$(_dir_listing)" should equal "keep.kv"
        End
      End

      Describe "When: kv_save is called and the .kv path is a directory"
        It "Then: [Error] T-LIB-KSSV-24: returns 1, prints 'Error: kv_save:' and creates nothing inside or beside it"
          mkdir "${NAMING_TMPDIR}/dir.kv"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/dir"
          The status should equal 1
          The stderr should include "Error: kv_save:"
          The value "$(ls -A "${NAMING_TMPDIR}/dir.kv")" should equal ""
          The value "$(_dir_listing)" should equal $'dir.kv\nkeep.kv'
        End
      End
    End

    Describe "Given: a path that is a symlink to a regular file"
      # _symlink_unsupported - Succeed when this host cannot create a real symlink
      _symlink_unsupported() {
        local probe rc=1
        probe="$(make_spec_tmpdir)" || return 0
        { : > "${probe}/target" \
          && MSYS=winsymlinks:nativestrict ln -s "${probe}/target" "${probe}/link" 2> /dev/null \
          && [[ -L "${probe}/link" ]]; } || rc=0
        rm -rf "$probe"
        return "$rc"
      }

      # _link - Create the symlink links/<name>.kv in the temp directory
      #
      # @arg $1 string Link name without the .kv extension
      # @arg $2 string Link target, stored as given
      _link() {
        MSYS=winsymlinks:nativestrict ln -s "$2" "${NAMING_TMPDIR}/links/$1.kv"
      }

      _setup_link_store() {
        setup_tmpdir
        mkdir "${NAMING_TMPDIR}/data" "${NAMING_TMPDIR}/links"
        printf '%s' '{"key1":"old"}' > "${NAMING_TMPDIR}/data/real.kv"
        kv_init 'link_save_store' 'key1|default'
        kv_set 'link_save_store' 'key1' 'saved_val'
      }
      Before "_setup_link_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        # _save_from_other_dir - Run kv_save from a cwd other than the directory of the link
        #   A cwd two levels deep keeps a wrongly resolved "../data" inside the temp directory
        _save_from_other_dir() (
          mkdir -p "${NAMING_TMPDIR}/cwd/sub" && cd "${NAMING_TMPDIR}/cwd/sub" || return
          kv_save "$@"
        )

        Describe "Then: [N-065-01] - the save is written through to the link target"
          Skip if "symbolic links are not supported on this host" _symlink_unsupported

          It "[Normal] T-LIB-KSSV-32: an absolute link to a file in another directory is kept and its target updated"
            _link state "${NAMING_TMPDIR}/data/real.kv"
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal '{"key1":"saved_val"}'
          End

          It "[Normal] T-LIB-KSSV-33: the temp file is created next to the link target and moved onto the target"
            mv() {
              printf '%s\n' "$2" > "${NAMING_TMPDIR}/mv.src"
              printf '%s\n' "$3" > "${NAMING_TMPDIR}/mv.dest"
              command mv "$@"
            }
            _link state "${NAMING_TMPDIR}/data/real.kv"
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 0
            The contents of file "${NAMING_TMPDIR}/mv.src" should match pattern "${NAMING_TMPDIR}/data/real.kv.tmp.??????"
            The contents of file "${NAMING_TMPDIR}/mv.dest" should equal "${NAMING_TMPDIR}/data/real.kv"
          End

          It "[Edge] T-LIB-KSSV-34: a relative link target is resolved against the directory of the link"
            _link state '../data/real.kv'
            When call _save_from_other_dir "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal '{"key1":"saved_val"}'
          End

          It "[Edge] T-LIB-KSSV-35: a two-level link chain is resolved to the final regular file"
            _link mid '../data/real.kv'
            _link state 'mid.kv'
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The path "${NAMING_TMPDIR}/links/mid.kv" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal '{"key1":"saved_val"}'
          End

          It "[Edge] T-LIB-KSSV-41: make_temp_beside receives the link destination, not the link"
            # shellcheck disable=SC2329  # shadows make_temp_beside for this example
            make_temp_beside() {
              printf '%s\n' "$1" >"${NAMING_TMPDIR}/beside.arg"
              mktemp "$1.tmp.XXXXXX"
            }
            _link state "${NAMING_TMPDIR}/data/real.kv"
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 0
            The contents of file "${NAMING_TMPDIR}/beside.arg" should equal "${NAMING_TMPDIR}/data/real.kv"
          End
        End

        Describe "Then: [N-065-03] - the temp file is placed against the relative link target and removed"
          Skip if "symbolic links are not supported on this host" _symlink_unsupported

          It "[Edge] T-LIB-KSSV-38: a relative link to another directory gets its temp file next to the target and leaves none behind"
            mv() {
              printf '%s\n' "$2" > "${NAMING_TMPDIR}/mv.src"
              command mv "$@"
            }
            _link state '../data/real.kv'
            When call _save_from_other_dir "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/mv.src" should match pattern "${NAMING_TMPDIR}/links/../data/real.kv.tmp.??????"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "real.kv"
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal "state.kv"
          End
        End
      End

      Describe "When: kv_save is called while readlink fails"
        # _data_state - Print the content of data/real.kv and the listing of data/ as "content;listing"
        _data_state() {
          printf '%s;%s' "$(< "${NAMING_TMPDIR}/data/real.kv")" "$(ls -A "${NAMING_TMPDIR}/data")"
        }

        Describe "Then: [N-065-02] - the save is rejected and nothing is changed"
          Skip if "symbolic links are not supported on this host" _symlink_unsupported

          It "[Error] T-LIB-KSSV-36: a failure on a single-level link returns 1, prints 'Error: kv_save:' and leaves no temp file"
            readlink() { return 1; }
            _link state "${NAMING_TMPDIR}/data/real.kv"
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 1
            The stderr should include "Error: kv_save:"
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The value "$(_data_state)" should equal '{"key1":"old"};real.kv'
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal "state.kv"
          End

          It "[Edge] T-LIB-KSSV-37: a failure on the second link of a chain returns 1, prints 'Error: kv_save:' and leaves no temp file"
            readlink() {
              [[ $1 == */links/mid.kv ]] && return 1
              command readlink "$@"
            }
            _link mid '../data/real.kv'
            _link state 'mid.kv'
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state"
            The status should equal 1
            The stderr should include "Error: kv_save:"
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The path "${NAMING_TMPDIR}/links/mid.kv" should be symlink
            The value "$(_data_state)" should equal '{"key1":"old"};real.kv'
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal $'mid.kv\nstate.kv'
          End
        End
      End
    End
  End

End
