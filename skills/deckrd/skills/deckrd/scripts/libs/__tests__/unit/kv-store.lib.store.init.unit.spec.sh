#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.init.unit.spec.sh
# @(#) : ShellSpec unit tests for kv-store.lib.sh (schema and store operations) - key normalization and kv_init
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words eqval uninit nofile emptyjson roundtrip noschema jsonx

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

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
      Describe "When: kv_init is called with a schema sharing no key with the previous one"
        It "Then: [Normal] T-LIB-KSIN-22: only the keys of the new schema are left"
          kv_init "disjoint_store" $'key1|v1\nkey2|v2'
          kv_init "disjoint_store" 'key3|v3'
          When call kv_all "disjoint_store"
          The status should equal 0
          The output should equal "key3=v3"
        End
      End
      Describe "When: kv_init is called with a schema partly overlapping the previous one"
        It "Then: [Edge] T-LIB-KSIN-23: the removed key is gone and the kept key has its new default"
          kv_init "overlap_store" $'key1|a\nkey2|b'
          kv_set "overlap_store" "key1" "x"
          kv_init "overlap_store" 'key1|c'
          When call kv_all "overlap_store"
          The status should equal 0
          The output should equal "key1=c"
        End
      End
      Describe "When: kv_init is called with a schema containing an invalid key"
        Parameters
          $'key1|new1\nmy-key|x' 'my-key'
          'completed:yaml|x' 'completed:yaml'
          $'key1|new1\nname:yaml|x' 'name:yaml'
          'name :json|x' 'name :json'
          $'name\t:json|x' $'name\t:json'
        End

        It "Then: [Error] T-LIB-KSIN-24: '$2' returns 1 and leaves the buffer and the schema unchanged"
          kv_init "rejected_store" $'key1|d1\nkey2|d2'
          _set_key1_key2 "rejected_store"
          When call kv_init "rejected_store" "$1"
          The status should equal 1
          The stderr should include "Error: _kv_normalize_key: invalid key: '$2'"
          The value "$(_sorted_kv_all 'rejected_store')" should equal $'key1=a\nkey2=b'
          # kv_reset exposes the defaults of the registered schema
          The value "$(kv_reset 'rejected_store' && _sorted_kv_all 'rejected_store')" should equal $'key1=d1\nkey2=d2'
        End
      End
    End

    Describe "Given: a schema containing an invalid key"
      Describe "When: kv_init is called"
        Parameters
          "my-key|val"
          "|val"
          ":json|[]"
        End

        It "Then: [Error] T-LIB-KSIN-14: '$1' returns 1 and prints Error: to stderr"
          When call kv_init "badkey_store" "$1"
          The status should equal 1
          The stderr should include "Error:"
        End
      End

      Describe "When: kv_init is called (one invalid among multiple keys)"
        Parameters
          $'valid_key|val1\nmy-key|val2'
          $'valid_key|v1\nname:yaml|x'
        End

        It "Then: [Edge] T-LIB-KSIN-16: '$1' returns 1 and registers no schema and no entry"
          When call kv_init "no_init_store" "$1"
          The status should equal 1
          The stderr should include "Error:"
          The value "${_KV_SCHEMA[no_init_store]+set}" should equal ""
          The value "$(kv_all 'no_init_store')" should equal ""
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

      It "Then: [Edge] T-LIB-KSIN-26: only the first | separates the key from the default"
        kv_init "pipes_store" "key1|a|b"
        When call kv_get "pipes_store" "key1"
        The status should equal 0
        The output should equal "a|b"
      End

      It "Then: [Edge] T-LIB-KSIN-27: the last line of a repeated key gives the default"
        kv_init "dup_store" $'key1|1\nkey1|2'
        When call kv_get "dup_store" "key1"
        The status should equal 0
        The output should equal "2"
      End
    End

    Describe "Given: a schema with a JSON-typed key"
      Describe "When: kv_get is called after kv_init"
        Parameters
          'completed:json|[]' completed '[]'
          'meta:json|{"a":1}' meta '{"a":1}'
          'count:json|42' count '42'
          'done:json|true' done 'true'
          'last:json|null' last 'null'
          'name:json|"abc"' name '"abc"'
          'sep:json|"a|b"' sep '"a|b"'
          ' completed:json |[]' completed '[]'
          'key1|x:json' key1 'x:json'
          'name: json|x' name 'x'
          'name:  json |x' name 'x'
          $'name:\tjson|x' name 'x'
        End

        It "Then: [Normal] T-LIB-KSIN-28: '$1' prints '$3' for the bare key '$2'"
          kv_init "json_store" "$1"
          When call kv_get "json_store" "$2"
          The status should equal 0
          The output should equal "$3"
        End
      End
    End

    Describe "Given: a store with a JSON-typed key"
      Describe "When: kv_get is called after kv_set"
        Parameters
          'completed:json|[]' completed '[1,2]'
          'completed:json|[]' completed 'not json'
          'data:json' data '[1,2]'
        End

        It "Then: [Normal] T-LIB-KSIN-29: kv_set stores '$3' under the bare key '$2' of '$1'"
          kv_init "typed_set_store" "$1"
          kv_set "typed_set_store" "$2" "$3"
          When call kv_get "typed_set_store" "$2"
          The status should equal 0
          The output should equal "$3"
        End
      End
    End

    Describe "Given: a schema with JSON-typed and untyped lines"
      Describe "When: kv_init is called"
        It "Then: [Normal] T-LIB-KSIN-30: every line declares its key under the bare name"
          kv_init "mixed_store" $'completed:json|[]\nname|bob'
          When call _sorted_kv_all "mixed_store"
          The status should equal 0
          The output should equal $'completed=[]\nname=bob'
        End
      End
    End

    Describe "Given: a schema line with an unsupported type suffix"
      Describe "When: kv_init is called"
        Parameters
          'name:yaml|x' 'name:yaml'
          'name:|x' 'name:'
          'name:JSON|x' 'name:JSON'
          'name:jsonx|x' 'name:jsonx'
          'name:json:yaml|x' 'name:json:yaml'
          'name:yaml' 'name:yaml'
          'name : json|x' 'name : json'
          'name: yaml|x' 'name: yaml'
        End

        It "Then: [Error] T-LIB-KSIN-31: '$1' returns 1 and reports the invalid key '$2'"
          When call kv_init "typed_store" "$1"
          The status should equal 1
          The stderr should include "Error: _kv_normalize_key: invalid key: '$2'"
        End
      End
    End

    Describe "Given: a JSON-typed key declared without a default"
      Describe "When: kv_init is called"
        It "Then: [Edge] T-LIB-KSIN-32: it is accepted and the key reads as empty"
          When call kv_init "bare_json_store" "data:json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'bare_json_store' 'data' && echo ok)" should equal "ok"
        End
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

    Describe "Given: a store holding a key outside the schema before kv_init"
      Before "kv_set 'stale_store' 'stale' 'x'"

      Describe "When: kv_init is called"
        It "Then: [Edge] T-LIB-KSIN-25: the key outside the schema is gone"
          kv_init "stale_store" 'key1|d1'
          When call kv_all "stale_store"
          The status should equal 0
          The stderr should equal ""
          The output should equal "key1=d1"
        End
      End
    End
  End
End
