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

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh" --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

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

        It "Then: [Error] T-LIB-KSGT-06: kv_set on a key outside the schema returns 1 and prints 'Error: kv_set:'"
          When call kv_set "get_store" "extra_key" "extra_val"
          The status should equal 1
          The stderr should include "Error: kv_set:"
        End

        It "Then: [Error] T-LIB-KSGT-07: kv_get on a key outside the schema returns 1 and prints 'Error: kv_get:'"
          When call kv_get "get_store" "undefined_extra"
          The status should equal 1
          The stderr should include "Error: kv_get:"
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
        End

        It "Then: [Edge] T-LIB-KSST-04: calling without a value argument sets an empty string"
          kv_set "set_store" "name"
          When call kv_get "set_store" "name"
          The status should equal 0
          The output should equal ""
        End

        It "Then: [Error] T-LIB-KSST-05: kv_set on a key outside the schema returns 1 and prints 'Error: kv_set:'"
          When call kv_set "set_store" "extra_for_all" "extra_val"
          The status should equal 1
          The stderr should include "Error: kv_set:"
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
      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-01: returns 1 and prints 'Error: kv_load:' to stderr"
          When call kv_load "noschema_load_store" "/tmp/dummy"
          The status should equal 1
          The stderr should include "Error: kv_load:"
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

    Describe "Given: an invalid JSON file exists"
      Before "setup_tmpdir; kv_init 'invalid_json_store' $'key1|default1'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-06: returns 1"
          printf '%s' 'this is not json' > "${NAMING_TMPDIR}/broken.kv"
          When call kv_load "invalid_json_store" "${NAMING_TMPDIR}/broken"
          The status should equal 1
          The stderr should include "Error: kv_load:"
        End

        It "Then: [Error] T-LIB-KSLD-07: prints 'Error: kv_load:' to stdout"
          printf '%s' 'this is not json' > "${NAMING_TMPDIR}/broken.kv"
          When call kv_load "invalid_json_store" "${NAMING_TMPDIR}/broken"
          The status should equal 1
          The stderr should include "Error: kv_load:"
        End
      End
    End

    Describe "Given: a file with empty JSON {} exists"
      Before "setup_tmpdir; kv_init 'emptyjson_load_store' $'key1|def1\nkey2|def2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KSLD-08: returns 0"
          printf '%s' '{}' > "${NAMING_TMPDIR}/empty.kv"
          When call kv_load "emptyjson_load_store" "${NAMING_TMPDIR}/empty"
          The status should equal 0
        End

        Parameters
          "key1"  "def1"
          "key2"  "def2"
        End

        It "Then: [Edge] T-LIB-KSLD-09: $1 gets the default value"
          printf '%s' '{}' > "${NAMING_TMPDIR}/empty.kv"
          kv_load "emptyjson_load_store" "${NAMING_TMPDIR}/empty"
          When call kv_get "emptyjson_load_store" "$1"
          The status should equal 0
          The output should equal "$2"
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

    Describe "Given: values with special characters are set"
      Before "setup_tmpdir; kv_init 'special_save_store' $'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called with a value containing special characters"
        Parameters
          "hello world"  "sp_space"
          "a=b"          "sp_eq"
          "a|b"          "sp_pipe"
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
  End

End
