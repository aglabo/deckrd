#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.load.unit.spec.sh
# @(#) : ShellSpec unit tests for kv-store.lib.sh (schema and store operations) - kv_load
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words eqval uninit nofile emptyjson roundtrip noschema ufeff

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

Describe "kv-store.lib.sh (store)"
  Describe "T-LIB-KSLD: kv_load"
    Before "setup_tmpdir"
    After "teardown_tmpdir"

    Describe "Given: a store with no registered schema"
      Before "kv_set 'noschema_load_store' 'key1' 'before'"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-01: returns 1, prints 'Error: kv_load:' to stderr and keeps the value"
          printf '%s' '{"key1":"file1"}' > "${NAMING_TMPDIR}/noschema.json"
          When call kv_load "noschema_load_store" "${NAMING_TMPDIR}/noschema.json"
          The status should equal 1
          The stderr should include "Error: kv_load:"
          The value "$(kv_get "noschema_load_store" "key1")" should equal "before"
          The contents of file "${NAMING_TMPDIR}/noschema.json" should equal '{"key1":"file1"}'
        End
      End
    End

    Describe "Given: a changed value and a path with no file"
      Before "kv_init 'reset_load_store' 'key1|default1'; kv_set 'reset_load_store' 'key1' 'before'"

      Describe "When: kv_load is called"
        # @TMP@ stands for the temp directory, which holds only missing.kv
        Parameters
          '01' 'a missing file' '@TMP@/nonexistent'
          '04' 'a missing .json file beside a .kv file' '@TMP@/missing.json'
        End

        It "Then: [Normal] T-LIB-KSLD-17-$1: $2 returns 0 and resets the changed value to the default"
          printf '%s' '{"key1":"from-kv"}' > "${NAMING_TMPDIR}/missing.kv"
          When call kv_load "reset_load_store" "${3//@TMP@/${NAMING_TMPDIR}}"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'reset_load_store' 'key1')" should equal "default1"
        End
      End
    End

    Describe "Given: a changed value and an empty path or a path ending with a separator"
      Before "kv_init 'badpath_load_store' 'key1|default1'; kv_set 'badpath_load_store' 'key1' 'before'"

      Describe "When: kv_load is called with an invalid path"
        Parameters
          '01' 'a trailing "/"' '/some/dir/'
        End

        It "Then: [Error] T-LIB-KSLD-18-$1: a path with $2 returns 1 and keeps the value"
          When call kv_load "badpath_load_store" "$3"
          The status should equal 1
          The lines of stderr should equal 1
          The stderr should start with "Error: kv_load:"
          The value "$(kv_get 'badpath_load_store' 'key1')" should equal "before"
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
          The lines of stderr should equal 1
          The stderr should start with "Error: kv_load:"
          The value "$(kv_get 'badpath_load_store' 'key1')" should equal "before"
        End
      End
    End

    Describe "Given: a regular file whose name ends with a backslash"
      # _backslash_name_unsupported - Succeed when this host cannot create a file named with a trailing "\"
      #   (on Git Bash the backslash is a path separator)
      _backslash_name_unsupported() {
        local probe rc=1
        probe="$(make_spec_tmpdir)" || return 0
        { touch "${probe}/name\\" 2> /dev/null && [[ ! -e ${probe}/name ]]; } || rc=0
        rm -rf "$probe"
        return "$rc"
      }
      Before "kv_init 'backslash_name_store' 'key1|default1'; kv_set 'backslash_name_store' 'key1' 'before'"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KSLD-54: returns 1 and keeps the value without reading the file"
          Skip if "a trailing backslash in a file name is not supported on this host" _backslash_name_unsupported
          printf '%s' '{"key1":"from_file"}' > "${NAMING_TMPDIR}/data.json\\"
          When call kv_load "backslash_name_store" "${NAMING_TMPDIR}/data.json\\"
          The status should equal 1
          The lines of stderr should equal 1
          The stderr should start with "Error: kv_load:"
          The value "$(kv_get 'backslash_name_store' 'key1')" should equal "before"
        End
      End
    End

    Describe "Given: a valid JSON file exists"
      Before "kv_init 'valid_json_store' $'key1|default1\nkey2|default2'"

      Describe "When: kv_load is called"
        Parameters
          "key1"  "loaded1"
          "key2"  "loaded2"
        End

        It "Then: [Normal] T-LIB-KSLD-04: $1 is loaded from the JSON"
          printf '%s' '{"key1":"loaded1","key2":"loaded2"}' > "${NAMING_TMPDIR}/valid.kv"
          kv_load "valid_json_store" "${NAMING_TMPDIR}/valid.kv"
          When call kv_get "valid_json_store" "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: changed values and a JSON file without one of the keys exists"
      Before "_setup_changed_store 'replace_load_store'"

      Describe "When: kv_load is called"
        It "Then: [Normal] T-LIB-KSLD-31: a key missing from the JSON returns to its schema default"
          printf '%s' '{"key1":"file1"}' > "${NAMING_TMPDIR}/replace.kv"
          When call kv_load "replace_load_store" "${NAMING_TMPDIR}/replace.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'replace_load_store')" should equal "file1,def2"
        End
      End
    End

    Describe "Given: changed values and an invalid JSON file exists"
      Before "_setup_changed_store 'invalid_json_store'"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-06: returns 1, prints only the Error line and keeps every value and the file"
          printf '%s' 'this is not json' > "${NAMING_TMPDIR}/session.json"
          printf '%s' '{"key1":"from-kv"}' > "${NAMING_TMPDIR}/session.kv"
          When call kv_load "invalid_json_store" "${NAMING_TMPDIR}/session.json"
          The status should equal 1
          The stderr should equal "Error: kv_load: invalid JSON file '${NAMING_TMPDIR}/session.json'"
          The value "$(_get_key1_key2 'invalid_json_store')" should equal "before1,before2"
          The contents of file "${NAMING_TMPDIR}/session.json" should equal "this is not json"
        End

        It "Then: [Error] T-LIB-KSLD-44: with a segment, returns 1 and keeps every value and the file"
          printf '%s' '{broken' > "${NAMING_TMPDIR}/session.json"
          When call kv_load "invalid_json_store" "${NAMING_TMPDIR}/session.json" api
          The status should equal 1
          The stderr should equal "Error: kv_load: invalid JSON file '${NAMING_TMPDIR}/session.json'"
          The value "$(_get_key1_key2 'invalid_json_store')" should equal "before1,before2"
          The contents of file "${NAMING_TMPDIR}/session.json" should equal "{broken"
        End
      End
    End

    Describe "Given: changed values and a JSON file with a top-level empty object exists"
      Before "_setup_changed_store 'emptyjson_load_store'"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KSLD-08: returns 0 and resets every key to its schema default"
          printf '%s' '{}' > "${NAMING_TMPDIR}/empty.kv"
          When call kv_load "emptyjson_load_store" "${NAMING_TMPDIR}/empty.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'emptyjson_load_store')" should equal "def1,def2"
        End
      End
    End

    Describe "Given: a JSON file whose key has a leading space exists"
      Before "kv_init 'spacekey_load_store' 'key1|def1'"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KSLD-40: the key is not trimmed and is ignored as unknown"
          printf '%s' '{" key1":"x"}' > "${NAMING_TMPDIR}/spacekey.kv"
          When call kv_load "spacekey_load_store" "${NAMING_TMPDIR}/spacekey.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_all 'spacekey_load_store')" should equal "key1=def1"
        End
      End
    End

    Describe "Given: a JSON file with a special character value and a key outside the schema exists"
      Before "_setup_changed_store 'extra_escape_store'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a newline' '{"key1":"a\nb","unknown":"x"}' $'a\nb,def2'
          '02' 'a tab' '{"key1":"a\tb","unknown":"x"}' $'a\tb,def2'
          '03' 'a backslash' '{"key1":"a\\b","unknown":"x"}' 'a\b,def2'
        End

        It "Then: [Normal] T-LIB-KSLD-15-$1: a value with $2 is loaded beside an ignored unknown key"
          printf '%s' "$3" > "${NAMING_TMPDIR}/extra_escape.kv"
          When call kv_load "extra_escape_store" "${NAMING_TMPDIR}/extra_escape.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'extra_escape_store')" should equal "$4"
        End
      End
    End

    Describe "Given: a JSON file with a value that looks like an internal marker exists"
      Before "kv_init 'marker_load_store' $'key1|default1\nkey2|default2'"

      Describe "When: kv_load is called"
        _load_and_get_marker_key1() {
          kv_load "marker_load_store" "${NAMING_TMPDIR}/marker.kv" && kv_get "marker_load_store" "key1"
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
      Before "kv_init 'mixed_load_store' $'key1|def1\nkey2|def2\nkey3|def3\nkey4|def4'; for i in 1 2 3 4; do kv_set 'mixed_load_store' \"key\$i\" \"before\$i\"; done"

      Describe "When: kv_load is called"
        _get_mixed_values() {
          local key
          for key in key1 key2 key3 key4; do
            printf '%s;' "$(kv_get "mixed_load_store" "$key")"
          done
        }

        It "Then: [Normal] T-LIB-KSLD-23: every scalar loads as its text and null loads the default"
          printf '%s' '{"key1":"hello","key2":0,"key3":false,"key4":null}' > "${NAMING_TMPDIR}/mixed.kv"
          When call kv_load "mixed_load_store" "${NAMING_TMPDIR}/mixed.kv"
          The status should equal 0
          The stderr should equal ""
          The result of function _get_mixed_values should equal "hello;0;false;def4;"
        End
      End
    End

    Describe "Given: a changed value and an empty file exists"
      Before "kv_init 'emptyfile_load_store' 'key1|def1'; kv_set 'emptyfile_load_store' 'key1' 'before'"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KSLD-21: an empty file returns 1 and keeps the current value"
          : > "${NAMING_TMPDIR}/emptyfile.json"
          When call kv_load "emptyfile_load_store" "${NAMING_TMPDIR}/emptyfile.json"
          The status should equal 1
          The stderr should equal "Error: kv_load: no JSON content in file '${NAMING_TMPDIR}/emptyfile.json'"
          The value "$(kv_get 'emptyfile_load_store' 'key1')" should equal "before"
          The file "${NAMING_TMPDIR}/emptyfile.json" should be empty file
        End
      End
    End

    Describe "Given: changed values and a JSON file with an array or object value exists"
      Before "_setup_changed_store 'container_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '03' 'a bad value after a valid key' '{"key1":"new","key2":[1]}' 'key2'
          '04' 'a bad value after an unknown object key' '{"extra":{"a":1},"key1":"new","key2":[1]}' 'key2'
        End

        It "Then: [Error] T-LIB-KSLD-22-$1: $2 returns 1 and keeps every value"
          printf '%s' "$3" > "${NAMING_TMPDIR}/container.kv"
          When call kv_load "container_load_store" "${NAMING_TMPDIR}/container.kv"
          The status should equal 1
          The stderr should include "array or object value for key '$4'"
          The contents of file "${NAMING_TMPDIR}/container.kv" should equal "$3"
          The value "$(_get_key1_key2 'container_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a JSON file with a top-level array exists"
      Before "_setup_changed_store 'toparray_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '03' 'an object element whose key is in the schema' '[{"key1":"x"}]'
        End

        It "Then: [Error] T-LIB-KSLD-24-$1: an array with $2 returns 1 and keeps every value"
          printf '%s' "$3" > "${NAMING_TMPDIR}/toparray.json"
          When call kv_load "toparray_load_store" "${NAMING_TMPDIR}/toparray.json"
          The status should equal 1
          The stderr should include "Error: _kv_json_to_buff: top-level JSON array is not supported"
          The contents of file "${NAMING_TMPDIR}/toparray.json" should equal "$3"
          The value "$(_get_key1_key2 'toparray_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a JSON file with a single value without keys exists"
      Before "_setup_changed_store 'no_keys_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a number' '5' 'number'
          '02' 'a string' '"x"' 'string'
          '03' 'true' 'true' 'boolean'
          '04' 'null' 'null' 'null'
        End

        It "Then: [Error] T-LIB-KSLD-25-$1: $2 returns 1 and keeps every value"
          printf '%s' "$3" > "${NAMING_TMPDIR}/no_keys.json"
          When call kv_load "no_keys_load_store" "${NAMING_TMPDIR}/no_keys.json"
          The status should equal 1
          The stderr should equal "Error: _kv_json_to_buff: top-level JSON $4 is not supported"
          The contents of file "${NAMING_TMPDIR}/no_keys.json" should equal "$3"
          The value "$(_get_key1_key2 'no_keys_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a file without JSON content exists"
      Before "_setup_changed_store 'blank_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a single newline' '\n'
          '02' 'spaces, tabs and CRLF' '  \t\r\n\r\n'
          '05' 'only the first two bytes of a UTF-8 BOM' '\xEF\xBB'
          '06' 'only the first byte of a UTF-8 BOM' '\xEF'
          '07' 'only a UTF-8 BOM' '\xEF\xBB\xBF'
          '08' 'a UTF-8 BOM, spaces, tabs and CRLF' '\xEF\xBB\xBF  \t\r\n\n'
        End

        It "Then: [Error] T-LIB-KSLD-26-$1: a file holding $2 returns 1 and keeps every value"
          printf '%b' "$3" > "${NAMING_TMPDIR}/blank.json"
          When call kv_load "blank_load_store" "${NAMING_TMPDIR}/blank.json"
          The status should equal 1
          The stderr should equal "Error: kv_load: no JSON content in file '${NAMING_TMPDIR}/blank.json'"
          The value "$(_get_key1_key2 'blank_load_store')" should equal "before1,before2"
          The contents of file "${NAMING_TMPDIR}/blank.json" should equal "$(printf '%b' "$3")"
        End
      End
    End

    Describe "Given: a JSON object laid out with whitespace and newlines exists"
      Before "kv_init 'padded_load_store' $'key1|def1\nkey2|def2'"

      Describe "When: kv_load is called"
        It "Then: [Normal] T-LIB-KSLD-27: an object surrounded by whitespace and newlines is loaded"
          printf '%b' '\n \t{"key1":"hello"}\n\n  ' > "${NAMING_TMPDIR}/padded.kv"
          When call kv_load "padded_load_store" "${NAMING_TMPDIR}/padded.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'padded_load_store' 'key1')" should equal "hello"
        End

        It "Then: [Normal] T-LIB-KSLD-28: a pretty-printed object spanning several lines is loaded"
          printf '%b' '{\n  "key1": "loaded1",\n  "key2": "loaded2"\n}\n' > "${NAMING_TMPDIR}/pretty.kv"
          When call kv_load "padded_load_store" "${NAMING_TMPDIR}/pretty.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'padded_load_store')" should equal "loaded1,loaded2"
        End
      End
    End

    Describe "Given: changed values and a file holding several JSON values exists"
      Before "_setup_changed_store 'multi_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'an object followed by a scalar' '{"key1":"a"} 5'
          '03' 'two objects separated by a space' '{"key1":"a"} {"key2":"b"}'
          '05' 'two objects with no separator' '{"key1":"a"}{"key2":"b"}'
          '07' 'a UTF-8 BOM followed by two objects' '\xEF\xBB\xBF{"key1":"a"} {"key2":"b"}'
        End

        It "Then: [Error] T-LIB-KSLD-29-$1: $2 returns 1 and keeps every value"
          printf '%b' "$3" > "${NAMING_TMPDIR}/multi.json"
          When call kv_load "multi_load_store" "${NAMING_TMPDIR}/multi.json"
          The status should equal 1
          The stderr should equal "Error: kv_load: more than one JSON value in file '${NAMING_TMPDIR}/multi.json'"
          The contents of file "${NAMING_TMPDIR}/multi.json" should equal "$(printf '%b' "$3")"
          The value "$(_get_key1_key2 'multi_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: a JSON object prefixed with a UTF-8 BOM exists"
      Before "_setup_changed_store 'bom_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'with no trailing newline' '\xEF\xBB\xBF{"key1":"hello"}'
          '02' 'with a trailing CRLF' '\xEF\xBB\xBF{"key1":"hello"}\r\n'
        End

        It "Then: [Error] T-LIB-KSLD-30-$1: a UTF-8 BOM and one object $2 returns 1 and keeps the value and the file"
          printf '%b' "$3" > "${NAMING_TMPDIR}/bom.kv"
          cp "${NAMING_TMPDIR}/bom.kv" "${NAMING_TMPDIR}/orig"
          When call kv_load "bom_load_store" "${NAMING_TMPDIR}/bom.kv"
          The status should equal 1
          The stderr should equal "Error: kv_load: invalid JSON file '${NAMING_TMPDIR}/bom.kv'"
          The value "$(_get_key1_key2 'bom_load_store')" should equal "before1,before2"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/bom.kv"
        End
      End
    End

    Describe "Given: a hand-written JSON file with escape sequences exists"
      Before "kv_init 'escape_load_store' 'key1|default'"

      Describe "When: kv_load is called"
        Parameters
          '01' '\n' '{"key1":"a\nb"}' $'a\nb'
          '02' '\t' '{"key1":"a\tb"}' $'a\tb'
          '03' '\\' '{"key1":"a\\b"}' 'a\b'
        End

        It "Then: [Normal] T-LIB-KSLD-13-$1: a $2 escape is loaded as the real character"
          printf '%s' "$3" > "${NAMING_TMPDIR}/escape.kv"
          kv_load "escape_load_store" "${NAMING_TMPDIR}/escape.kv"
          When call kv_get "escape_load_store" "key1"
          The status should equal 0
          The entire output should equal "$4"
        End
      End

      Describe "When: kv_load is called on a value containing a NUL escape"
        It "Then: [Edge] T-LIB-KSLD-14: a \\u0000 escape in a value cannot add a key outside the schema"
          printf '%s' '{"key1":"head\u0000\u0000_evil\u0000_tail"}' > "${NAMING_TMPDIR}/nul.kv"
          kv_load "escape_load_store" "${NAMING_TMPDIR}/nul.kv"
          When call kv_all "escape_load_store"
          The status should equal 0
          The output should equal "key1=head_evil_tail"
        End

        It "Then: [Edge] T-LIB-KSLD-39: a CR escape in a value is removed"
          printf '%s' '{"key1":"a\r\nb"}' > "${NAMING_TMPDIR}/cr.kv"
          kv_load "escape_load_store" "${NAMING_TMPDIR}/cr.kv"
          When call kv_get "escape_load_store" "key1"
          The status should equal 0
          The entire output should equal $'a\nb'
        End
      End
    End

    Describe "Given: changed values and a jq that fails on one of its calls"
      # _setup_failing_jq_store - Initialize the store with changed values and write its file
      _setup_failing_jq_store() {
        _setup_changed_store 'failing_jq_load_store'
        printf '%s' '{"key1":"file1","key2":"file2"}' > "${NAMING_TMPDIR}/failing_jq.kv"
      }
      Before "_setup_failing_jq_store"
      After "unset jqexe"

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
          When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq.kv"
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
            When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq.kv"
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
            When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq.kv"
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
            When call kv_load "failing_jq_load_store" "${NAMING_TMPDIR}/failing_jq.kv"
            The status should equal 1
            The stderr should equal "Error: _kv_json_to_buff: jq failed to build the schema key list"
            The value "$(_get_key1_key2 'failing_jq_load_store')" should equal "before1,before2"
          End
        End
      End
    End

    Describe "Given: a changed value and a path that is a directory"
      Before "kv_init 'dirpath_load_store' 'key1|default1'; kv_set 'dirpath_load_store' 'key1' 'before'; mkdir \"\${NAMING_TMPDIR}/dirpath.json\""

      Describe "When: kv_load is called"
        Describe "Then: [N-054-05] - a path that is not a regular file is rejected"
          It "[Error] T-LIB-KSLD-36: returns 1, prints 'Error: kv_load:' to stderr and keeps the value"
            When call kv_load "dirpath_load_store" "${NAMING_TMPDIR}/dirpath.json"
            The status should equal 1
            The stderr should include "Error: kv_load:"
            The value "$(kv_get 'dirpath_load_store' 'key1')" should equal "before"
            The path "${NAMING_TMPDIR}/dirpath.json" should be directory
          End
        End
      End
    End

    Describe "Given: a changed value and a path that is a dangling symlink"
      Before "kv_init 'dangling_load_store' 'key1|default1'; kv_set 'dangling_load_store' 'key1' 'before'"

      Describe "When: kv_load is called"
        Describe "Then: [N-054-05] - a path that is not a regular file is rejected"
          It "[Error] T-LIB-KSLD-38: returns 1, keeps the value and keeps the link"
            Skip if "dangling symbolic links are not supported on this host" dangling_symlink_unsupported
            put_symlink "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dangling.json"
            When call kv_load "dangling_load_store" "${NAMING_TMPDIR}/dangling.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: not a regular file '${NAMING_TMPDIR}/dangling.json'"
            The value "$(kv_get 'dangling_load_store' 'key1')" should equal "before"
            The path "${NAMING_TMPDIR}/dangling.json" should be symlink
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
      Before "kv_init 'symlink_load_store' 'key1|default1'"

      Describe "When: kv_load is called"
        Describe "Then: [N-054-05] - a symlink to a regular file counts as a regular file"
          It "[Edge] T-LIB-KSLD-37: returns 0 and loads the values of the linked file"
            Skip if "symbolic links are not supported on this host" _symlink_unsupported
            _link_json
            When call kv_load "symlink_load_store" "${NAMING_TMPDIR}/link.kv"
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get 'symlink_load_store' 'key1')" should equal "loaded1"
          End
        End
      End
    End

    Describe "Given: a file at the given path and another file beside it"
      Before "kv_init 'as_is_load_store' 'key1|default1'; kv_set 'as_is_load_store' 'key1' 'before'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a .json path' 'session.json' 'session.kv'
          '02' 'a dot-file path' '.project.json' '.project.kv'
          '03' 'an extensionless path' 'state' 'state.kv'
          '04' 'a digits-only file name' '123' '123.kv'
          '05' 'a backslash in the file name' 'a\b.json' 'a/b.json'
        End

        It "Then: [Normal] T-LIB-KSLD-41-$1: $2 reads that file"
          printf '%s' '{"key1":"from-file"}' > "${NAMING_TMPDIR}/$3"
          mkdir -p "$(dirname "${NAMING_TMPDIR}/$4")"
          printf '%s' '{"key1":"from-other"}' > "${NAMING_TMPDIR}/$4"
          When call kv_load "as_is_load_store" "${NAMING_TMPDIR}/$3"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'as_is_load_store' 'key1')" should equal "from-file"
        End
      End
    End

    Describe "Given: a valid file whose relative name starts with '-'"
      # _load_without_stdin - Run kv_load with an empty stdin, so a "-" taken as stdin fails instead of blocking
      _load_without_stdin() { kv_load "$@" < /dev/null; }
      Before "kv_init 'dash_load_store' 'key1|default1'"

      Describe "When: kv_load is called"
        Parameters
          '01' '-a.json'
          '02' '-n'
          '03' '-'
        End

        It "Then: [Edge] T-LIB-KSLD-59-$1: the file named '$2' is read as a file"
          cd "$NAMING_TMPDIR" || return 1
          printf '%s' '{"key1":"from-file"}' > "./$2"
          When call _load_without_stdin "dash_load_store" "$2"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'dash_load_store' 'key1')" should equal "from-file"
        End
      End
    End

    Describe "Given: a file with nested objects and path segments"
      Before "kv_init 'segment_load_store' 'name|def_name'"

      Describe "When: kv_load is called with segments"
        Parameters
          '01' 'one segment loads the object under that key, not the top level' '{"name":"top","api":{"name":"sub"}}' 'sub' 'api'
          '02' 'two segments walk nested objects' '{"modules":{"m1":{"name":"one"}}}' 'one' 'modules' 'm1'
          '03' 'a segment with a dot is one key' '{"a.b":{"name":"lit"},"a":{"b":{"name":"nested"}}}' 'lit' 'a.b'
          '04' 'a segment with a space is one key' '{"a b":{"name":"lit"}}' 'lit' 'a b'
          '05' 'a segment with quotes is literal' '{"a\"b'\''c":{"name":"lit"}}' 'lit' 'a"b'\''c'
          '06' 'a segment with $ is not expanded' '{"$HOME":{"name":"lit"}}' 'lit' '$HOME'
          '07' 'a segment with a leading slash is not path-converted' '{"/usr/x":{"name":"lit"}}' 'lit' '/usr/x'
        End

        _load_segments() { kv_load "segment_load_store" "${NAMING_TMPDIR}/segment.json" "$@"; }

        It "Then: [Normal] T-LIB-KSLD-42-$1: $2"
          printf '%s' "$3" > "${NAMING_TMPDIR}/segment.json"
          shift 3
          value="$1"
          shift
          When call _load_segments "$@"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'segment_load_store' 'name')" should equal "$value"
        End
      End
    End

    Describe "Given: a changed value and a nested object without one of the schema keys"
      Before "kv_init 'segment_default_store' $'name|def_name\nmode|def_mode'; kv_set 'segment_default_store' 'mode' 'old'"

      Describe "When: kv_load is called with segments"
        It "Then: [Edge] T-LIB-KSLD-43: a key absent at the path gets its default, not the top-level or previous value"
          printf '%s' '{"mode":"top","api":{"name":"sub"}}' > "${NAMING_TMPDIR}/segment.json"
          When call kv_load "segment_default_store" "${NAMING_TMPDIR}/segment.json" api
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'segment_default_store' 'name')" should equal "sub"
          The value "$(kv_get 'segment_default_store' 'mode')" should equal "def_mode"
        End
      End
    End

    Describe "Given: changed values and a JSON file with keys outside the schema"
      Before "_setup_changed_store 'unknown_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'an unknown scalar value' '{"key1":"file1","unknown":"x"}' $'key1=file1\nkey2=def2'
          '02' 'an unknown nested object' '{"key1":"file1","extra":{"a":{"b":"c"}}}' $'key1=file1\nkey2=def2'
          '03' 'an unknown nested array' '{"key1":"file1","extra":[[1],{"a":[2]}]}' $'key1=file1\nkey2=def2'
          '04' 'an object holding only unknown keys' '{"extra":{"a":1},"other":"x"}' $'key1=def1\nkey2=def2'
        End

        It "Then: [Normal] T-LIB-KSLD-45-$1: $2 is ignored and the schema keys are loaded"
          printf '%s' "$3" > "${NAMING_TMPDIR}/unknown.json"
          When call kv_load "unknown_load_store" "${NAMING_TMPDIR}/unknown.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_kv_all 'unknown_load_store')" should equal "$4"
        End
      End
    End

    Describe "Given: a store with a :json key"
      Before "kv_init 'json_type_store' 'data:json|\"fallback\"'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'an array of strings' '{"data":["a","b"]}' '["a","b"]'
          '02' 'a pretty-printed nested object' $'{\n  "data": {\n    "a": { "b": [1, 2] }\n  }\n}' '{"a":{"b":[1,2]}}'
          '03' 'a string' '{"data":"abc"}' '"abc"'
          '04' 'a number' '{"data":42}' '42'
          '05' 'boolean false' '{"data":false}' 'false'
        End

        It "Then: [Normal] T-LIB-KSLD-46-$1: $2 is held as compact JSON"
          printf '%s' "$3" > "${NAMING_TMPDIR}/json_type.json"
          When call kv_load "json_type_store" "${NAMING_TMPDIR}/json_type.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'json_type_store' 'data')" should equal "$4"
        End
      End

      Describe "When: kv_load is called on null, empty or escaped values"
        Parameters
          '01' 'null' '{"data":null}' 'null'
          '02' 'an empty string' '{"data":""}' '""'
          '03' 'an empty array' '{"data":[]}' '[]'
          '04' 'an empty object' '{"data":{}}' '{}'
          '05' 'escapes' '{"data":"a\n\t\"\\\r\u0000b"}' '"a\n\t\"\\\r\u0000b"'
        End

        It "Then: [Edge] T-LIB-KSLD-47-$1: $2 is held as its JSON text, not the default"
          printf '%s' "$3" > "${NAMING_TMPDIR}/json_type.json"
          When call kv_load "json_type_store" "${NAMING_TMPDIR}/json_type.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'json_type_store' 'data')" should equal "$4"
        End
      End
    End

    Describe "Given: a changed :json value and a file without that key"
      Before "kv_init 'json_absent_store' $'data:json|[\"d\"]\nname|def'; kv_set 'json_absent_store' 'data' '[1]'"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KSLD-48: the absent :json key gets its default"
          printf '%s' '{"name":"n"}' > "${NAMING_TMPDIR}/json_absent.json"
          When call kv_load "json_absent_store" "${NAMING_TMPDIR}/json_absent.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'json_absent_store' 'data')" should equal '["d"]'
          The value "$(kv_get 'json_absent_store' 'name')" should equal "n"
        End
      End
    End

    Describe "Given: a schema with a :json key and a plain key"
      Before "kv_init 'json_mixed_store' $'data:json\nname|def'"

      Describe "When: kv_load is called with the same string under both keys"
        It "Then: [Edge] T-LIB-KSLD-49: only the :json key keeps the JSON form"
          printf '%s' '{"data":"a","name":"a"}' > "${NAMING_TMPDIR}/json_mixed.json"
          When call kv_load "json_mixed_store" "${NAMING_TMPDIR}/json_mixed.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'json_mixed_store' 'data')" should equal '"a"'
          The value "$(kv_get 'json_mixed_store' 'name')" should equal "a"
        End
      End
    End

    Describe "Given: :json keys declared in other forms"

      Describe "When: kv_load is called on a changed :json value"
        # Parameters: id, description, schema, file content, expected value of cfg
        Parameters
          '01' 'null without a declared default is held as null' 'cfg:json' '{"cfg":null}' 'null'
          '02' 'an absent key without a declared default is empty' $'cfg:json\nname|bob' '{"name":"x"}' ''
          '03' 'a space after the colon declares a :json key too' 'cfg: json|{}' '{"cfg":null}' 'null'
        End

        It "Then: [Edge] T-LIB-KSLD-57-$1: $2"
          kv_init 'json_form_store' "$3"
          kv_set 'json_form_store' 'cfg' '[1]'
          printf '%s' "$4" > "${NAMING_TMPDIR}/json_form.json"
          When call kv_load "json_form_store" "${NAMING_TMPDIR}/json_form.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'json_form_store' 'cfg')" should equal "$5"
        End
      End
    End

    Describe "Given: a :json key re-initialized as a plain key"
      Before "kv_init 'retype_load_store' 'data:json'; kv_init 'retype_load_store' 'data|def'"

      Describe "When: kv_load is called with an array under the key"
        It "Then: [Error] T-LIB-KSLD-50: returns 1 and keeps the value and the file"
          printf '%s' '{"data":[1]}' > "${NAMING_TMPDIR}/retype.json"
          When call kv_load "retype_load_store" "${NAMING_TMPDIR}/retype.json"
          The status should equal 1
          The stderr should include "array or object value for key 'data'"
          The value "$(kv_get 'retype_load_store' 'data')" should equal "def"
          The contents of file "${NAMING_TMPDIR}/retype.json" should equal '{"data":[1]}'
        End
      End

      Describe "When: kv_load is called with null under the key"
        It "Then: [Edge] T-LIB-KSLD-58: the null loads the default, not the text null"
          printf '%s' '{"data":null}' > "${NAMING_TMPDIR}/retype.json"
          When call kv_load "retype_load_store" "${NAMING_TMPDIR}/retype.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'retype_load_store' 'data')" should equal "def"
        End
      End
    End

    Describe "Given: a changed value and a path segment that does not exist"
      Before "kv_init 'missing_segment_store' 'name|anon'; kv_set 'missing_segment_store' 'name' 'changed'"

      Describe "When: kv_load is called"
        It "Then: [Normal] T-LIB-KSLD-51: returns 0, resets to the default and keeps the file"
          printf '%s' '{"modules":{"a":{"name":"x"}}}' > "${NAMING_TMPDIR}/state.json"
          When call kv_load "missing_segment_store" "${NAMING_TMPDIR}/state.json" modules ghost
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'missing_segment_store' 'name')" should equal "anon"
          The contents of file "${NAMING_TMPDIR}/state.json" should equal '{"modules":{"a":{"name":"x"}}}'
        End
      End
    End

    Describe "Given: changed values and a file without the object at the segment path"
      Before "kv_init 'absent_path_store' $'name|default1\ncount'; kv_set 'absent_path_store' 'name' 'before1'; kv_set 'absent_path_store' 'count' 'before2'"

      Describe "When: kv_load is called with segments"
        Parameters
          '01' 'an absent first segment followed by another' absent a
          '02' 'an absent single segment' absent
        End

        It "Then: [Normal] T-LIB-KSLD-55-$1: $2 returns 0 and resets every key to its default"
          printf '%s' '{"name":"top","count":"9","modules":{"a":{"name":"x","count":"1"}}}' > "${NAMING_TMPDIR}/store.json"
          shift 2
          When call kv_load "absent_path_store" "${NAMING_TMPDIR}/store.json" "$@"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_kv_all 'absent_path_store')" should equal $'count=\nname=default1'
        End
      End

      Describe "When: kv_load is called on a missing file with segments"
        It "Then: [Edge] T-LIB-KSLD-56: a missing file with segments loads every default and is not created"
          When call kv_load "absent_path_store" "${NAMING_TMPDIR}/missing.json" modules a
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_kv_all 'absent_path_store')" should equal $'count=\nname=default1'
          The path "${NAMING_TMPDIR}/missing.json" should not be exist
        End
      End
    End

    Describe "Given: a changed value and a value that is not an object on the segment path"
      Before "kv_init 'nonobject_load_store' 'name|anon'; kv_set 'nonobject_load_store' 'name' 'changed'"

      Describe "When: kv_load is called"
        # Parameters: id, description, file content, JSON type named by the error, segments
        Parameters
          '01' 'a string at the path' '{"modules":{"a":"text"}}' 'string' modules a
          '02' 'a number at the path' '{"modules":{"a":42}}' 'number' modules a
          '03' 'boolean false at the path' '{"modules":{"a":false}}' 'boolean' modules a
          '04' 'an array at the path' '{"modules":{"a":[{"name":"x"}]}}' 'array' modules a
          '05' 'null at the path' '{"modules":{"a":null}}' 'null' modules a
          '06' 'a string at an intermediate segment' '{"modules":"text"}' 'string' modules a
          '07' 'null at an intermediate segment' '{"modules":null}' 'null' modules a
          '08' 'an array with a numeric segment' '{"modules":[{"name":"x"}]}' 'array' modules 0
          '09' 'a number at the second of three segments' '{"a":{"b":0}}' 'number' a b c
        End

        It "Then: [Error] T-LIB-KSLD-52-$1: $2 returns 1 and keeps the value and the file"
          printf '%s' "$3" > "${NAMING_TMPDIR}/state.json"
          content="$3" type="$4"
          shift 4
          When call kv_load "nonobject_load_store" "${NAMING_TMPDIR}/state.json" "$@"
          The status should equal 1
          The stderr should equal "Error: _kv_json_to_buff: JSON ${type} on the path is not an object"
          The value "$(kv_get 'nonobject_load_store' 'name')" should equal "changed"
          The contents of file "${NAMING_TMPDIR}/state.json" should equal "$content"
        End
      End
    End

    Describe "Given: changed values and an array or object under a plain key"
      Before "kv_init 'plain_container_store' $'list:json|[]\nname|def'; kv_set 'plain_container_store' 'list' '[]'; kv_set 'plain_container_store' 'name' 'cur'"

      Describe "When: kv_load is called"
        Parameters
          '01' 'a non-empty array beside a :json key' '{"list":[1],"name":["x"]}'
          '02' 'a non-empty object' '{"name":{"a":1}}'
          '03' 'an empty array' '{"name":[]}'
          '04' 'an empty object' '{"name":{}}'
          '05' 'a container after an unknown key holding a container' '{"extra":[1],"name":["x"]}'
        End

        It "Then: [Error] T-LIB-KSLD-53-$1: $2 returns 1, names the key and keeps the values and the file"
          printf '%s' "$3" > "${NAMING_TMPDIR}/plain.json"
          When call kv_load "plain_container_store" "${NAMING_TMPDIR}/plain.json"
          The status should equal 1
          The stderr should equal "Error: _kv_json_to_buff: array or object value for key 'name'"
          The value "$(kv_get 'plain_container_store' 'list')" should equal "[]"
          The value "$(kv_get 'plain_container_store' 'name')" should equal "cur"
          The contents of file "${NAMING_TMPDIR}/plain.json" should equal "$3"
        End
      End
    End

    Describe "Given: changed values and a file holding corrupted data"
      Before "_setup_changed_store 'corrupt_load_store'"

      Describe "When: kv_load is called"
        # Parameters: id, description, file content (printf %b), start of the error message, segment (optional)
        Parameters
          '01' 'NaN outside the schema' '{"key1":"x","o":NaN}' 'invalid JSON file'
          '02' 'Infinity and -Infinity nested in an array' '{"key1":"x","o":[Infinity,-Infinity]}' 'invalid JSON file'
          '03' 'a leading zero outside the path' '{"api":{"key1":"x"},"o":007}' 'invalid JSON file' 'api'
          '04' 'a plus sign' '{"key1":+1}' 'invalid JSON file'
          '05' 'a number starting with a dot' '{"key1":.5}' 'invalid JSON file'
          '06' 'a number ending with a dot' '{"key1":1.}' 'invalid JSON file'
          '07' 'a number split by a NUL byte' '{"key1":1\x002}' 'invalid JSON file'
          '08' 'Shift_JIS bytes in a string' '{"key1":"\x82\xa0"}' 'invalid UTF-8 in file'
          '09' 'a UTF-8 encoded surrogate in a key' '{"\xed\xa0\x80":1}' 'invalid UTF-8 in file'
          '10' 'a code point above U+10FFFF (F4 90 80 80)' '{"key1":"\xf4\x90\x80\x80"}' 'invalid UTF-8 in file'
          '11' 'a 5-byte sequence' '{"key1":"\xf8\x88\x80\x80\x80"}' 'invalid UTF-8 in file'
          '12' 'a raw LF inside a string' '{"key1":"a\nb"}' 'invalid JSON file'
          '13' 'a raw CR inside a string' '{"key1":"a\rb"}' 'invalid JSON file'
        End

        It "Then: [Error] T-LIB-KSLD-60-$1: a file with $2 returns 1 and keeps every value and the file"
          printf '%b' "$3" > "${NAMING_TMPDIR}/corrupt.json"
          cp "${NAMING_TMPDIR}/corrupt.json" "${NAMING_TMPDIR}/orig"
          When call kv_load "corrupt_load_store" "${NAMING_TMPDIR}/corrupt.json" ${5:+"$5"}
          The status should equal 1
          The stderr should equal "Error: kv_load: $4 '${NAMING_TMPDIR}/corrupt.json'"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/corrupt.json"
          The value "$(_get_key1_key2 'corrupt_load_store')" should equal "before1,before2"
        End
      End
    End

    Describe "Given: changed values and a valid file that looks unusual"
      Before "_setup_changed_store 'strict_valid_load_store'"

      Describe "When: kv_load is called"
        Parameters
          '03' 'non-ASCII UTF-8' '{"名前":"é 🙂","key1":"日本語"}' '日本語'
          '04' 'loose literal text inside strings' '{"o":"\\"nan\\" +1 .5","key1":"NaN, 007"}' 'NaN, 007'
          '05' 'every form of JSON number' '{"o":[0,-0,10,1.5,1e+5,-2.5E-3],"key1":-2.5E-3}' '-0.0025'
        End

        It "Then: [Normal] T-LIB-KSLD-61-$1: a file with $2 is loaded"
          printf '%b' "$3" > "${NAMING_TMPDIR}/strict_valid.json"
          When call kv_load "strict_valid_load_store" "${NAMING_TMPDIR}/strict_valid.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(_get_key1_key2 'strict_valid_load_store')" should equal "$4,def2"
        End
      End
    End

    Describe "Given: a JSON file with CR bytes outside strings"
      Before "kv_init 'newline_load_store' $'key1|def1\nkey2|def2'"

      Describe "When: kv_load is called"
        Describe "Then: [N-130-01] - the CR bytes are whitespace and the file stays unchanged"
          # Parameters: id, description, file content (printf %b)
          Parameters
            '01' 'CRLF line endings' '{\r\n\t"key1": "x"\r\n}\r\n'
            '02' 'a lone CR as whitespace' '{"key1":\r"x"}'
          End

          It "[Normal] T-LIB-KSLD-65-$1: a file with $2 is loaded"
            printf '%b' "$3" > "${NAMING_TMPDIR}/newline.json"
            cp "${NAMING_TMPDIR}/newline.json" "${NAMING_TMPDIR}/orig"
            When call kv_load "newline_load_store" "${NAMING_TMPDIR}/newline.json"
            The status should equal 0
            The stderr should equal ""
            The value "$(_get_key1_key2 'newline_load_store')" should equal "x,def2"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/newline.json"
          End
        End
      End
    End

    Describe "Given: a JSON file with escaped CR and BOM text inside strings"
      Before "kv_init 'escaped_load_store' 'key1|def1'"

      Describe "When: kv_load is called"
        It "Then: [Normal] T-LIB-KSLD-63: the escapes \\r and \\ufeff are accepted"
          printf '%s' '{"o":"a\r\nb","key1":"\ufeff-x"}' > "${NAMING_TMPDIR}/escaped.json"
          When call kv_load "escaped_load_store" "${NAMING_TMPDIR}/escaped.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'escaped_load_store' 'key1')" should equal $'\xef\xbb\xbf-x'
        End

        It "Then: [Normal] T-LIB-KSLD-66: escapes in a plain value are decoded and the CR is removed"
          printf '%s' '{"key1":"a\r\nb\ufeff"}' > "${NAMING_TMPDIR}/decoded.json"
          When call kv_load "escaped_load_store" "${NAMING_TMPDIR}/decoded.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_get 'escaped_load_store' 'key1')" should equal $'a\nb\xef\xbb\xbf'
        End
      End
    End

    Describe "Given: changed values, a valid file and a tool that fails"
      # _setup_tool_case - Set up the changed store and a valid file to load
      _setup_tool_case() {
        _setup_changed_store 'tool_load_store'
        printf '%s' '{"key1":"file1"}' > "${NAMING_TMPDIR}/s.json"
      }
      Before "_setup_tool_case"

      Describe "When: kv_load is called"
        Describe "Then: [N-135-02] - the tool is named and nothing is changed"
          It "[Error] T-LIB-KSLD-67: iconv status 2 is reported as a failure of iconv"
            iconv() { return 2; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'iconv' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-68: a failure of the tr that translates NUL is reported as a failure of tr"
            tr() { [[ $1 == '\0' ]] && return 1; command tr "$@"; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'tr' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-69: a failure of sed is reported as a failure of sed"
            sed() { return 1; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'sed' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-70: a failure of the tr that splits tokens is reported as a failure of tr"
            tr() { [[ $1 == -s ]] && return 1; command tr "$@"; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'tr' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-71: a tr that always fails is reported as a failure of tr"
            tr() { return 1; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'tr' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-72: iconv status 1 of a broken iconv is reported as a failure of iconv"
            iconv() { return 1; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'iconv' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-73: a broken tr while the segments are converted is named"
            tr() { [[ $1 == -d ]] || { command tr "$@"; return; }; command cat > /dev/null; return 1; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json" seg
            The status should equal 1
            The stderr should equal "Error: kv_load: 'tr' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-74: a broken tr while the schema key list is built is named"
            tr() { [[ $1 == -d ]] || { command tr "$@"; return; }; command cat > /dev/null; return 1; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'tr' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-75: a broken jq in the JSON file check is named"
            jq() { return 1; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'jq' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-76: a broken jq while the keys and values are read is named"
            jq() {
              [[ " $* " == *" -j "* || "$*" == "-n 1" ]] && return 1
              command jq "$@"
            }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'jq' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
          End

          It "[Error] T-LIB-KSLD-77: a grep that exits 1 is reported as a failure of grep, not read as no bad literal"
            printf '%s' '{"key1":NaN}' > "${NAMING_TMPDIR}/s.json"
            grep() { return 1; }

            When call kv_load "tool_load_store" "${NAMING_TMPDIR}/s.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: 'grep' failed while checking file '${NAMING_TMPDIR}/s.json'"
            The value "$(_get_key1_key2 'tool_load_store')" should equal "before1,before2"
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

      Describe "When: _kv_json_to_buff is called with a key outside the schema"
        It "[Normal] T-LIB-KSJB-07: returns 0, sets 'name', keeps 'mode' and adds no 'unknown' key"
          When call _kv_json_to_buff "json_buff_store" '{"name":"new_n","unknown":"x"}'
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_kv_all 'json_buff_store')" should equal $'mode=cur_m\nname=new_n'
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
