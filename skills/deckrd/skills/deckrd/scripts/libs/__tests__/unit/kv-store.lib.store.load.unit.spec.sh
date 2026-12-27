#!/usr/bin/env bash
# kv-store.lib.store.load.unit.spec.sh - ShellSpec unit tests for kv-store.lib.sh (schema and store operations) - kv_load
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

    Describe "Given: a JSON file whose key has a leading space exists"
      Before "setup_tmpdir; kv_init 'spacekey_load_store' 'key1|def1'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-40: the key is not trimmed and is reported as unknown"
          printf '%s' '{" key1":"x"}' > "${NAMING_TMPDIR}/spacekey.kv"
          When call kv_load "spacekey_load_store" "${NAMING_TMPDIR}/spacekey"
          The status should equal 1
          The stderr should include "unknown key ' key1'"
          The value "$(kv_get 'spacekey_load_store' 'key1')" should equal "def1"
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
          '03' 'a bad value after a valid key' '{"key1":"new","key2":[1]}' 'key2'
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
          '03' 'an object element whose key is in the schema' '[{"key1":"x"}]'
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
          '03' 'two objects separated by a space' '{"key1":"a"} {"key2":"b"}'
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

        It "Then: [Edge] T-LIB-KSLD-39: a CR escape in a value is removed"
          printf '%s' '{"key1":"a\r\nb"}' > "${NAMING_TMPDIR}/cr.kv"
          kv_load "escape_load_store" "${NAMING_TMPDIR}/cr"
          When call kv_get "escape_load_store" "key1"
          The status should equal 0
          The entire output should equal $'a\nb'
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

    Describe "Given: a changed value and a path that is a dangling symlink"
      Before "setup_tmpdir; kv_init 'dangling_load_store' 'key1|default1'; kv_set 'dangling_load_store' 'key1' 'before'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        Describe "Then: [N-054-05] - a path that is not a regular file is rejected"
          It "[Error] T-LIB-KSLD-38: returns 1, keeps the value and keeps the link"
            Skip if "dangling symbolic links are not supported on this host" dangling_symlink_unsupported
            put_symlink "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dangling.kv"
            When call kv_load "dangling_load_store" "${NAMING_TMPDIR}/dangling"
            The status should equal 1
            The stderr should equal "Error: kv_load: not a regular file '${NAMING_TMPDIR}/dangling.kv'"
            The value "$(kv_get 'dangling_load_store' 'key1')" should equal "before"
            The path "${NAMING_TMPDIR}/dangling.kv" should be symlink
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
          '07' 'text that is not JSON' 'not json' 'jq failed to read the JSON'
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
End
