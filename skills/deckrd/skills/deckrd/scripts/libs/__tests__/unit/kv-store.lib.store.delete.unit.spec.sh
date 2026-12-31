#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.delete.unit.spec.sh
# @(#) : ShellSpec unit tests for kv-store.lib.sh - kv_delete
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words KSDL

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

Describe "kv-store.lib.sh (store)"
  Describe "T-LIB-KSDL: kv_delete"
    # _delete_with_copy - Write bytes to data/data.json (and keep a copy beside data/) and run kv_delete on it
    #
    # @arg $1 string Content of the file, with printf "%b" escapes
    # @arg $@ string Key and segments
    _delete_with_copy() {
      printf '%b' "$1" > "${NAMING_TMPDIR}/data/data.json"
      cp "${NAMING_TMPDIR}/data/data.json" "${NAMING_TMPDIR}/orig"
      shift
      kv_delete "${NAMING_TMPDIR}/data/data.json" "$@"
    }

    # _with_nounset - Run a command in a subshell under "set -u" or "set +u", so the option does not leak
    #
    # @arg $1 string "-u" or "+u"
    # @arg $@ string Command and its arguments
    _with_nounset() (
      set "$1"
      shift
      "$@"
    )

    # _delete_in_data_dir - Run kv_delete with data/ as cwd
    #
    # @arg $@ string Arguments of kv_delete
    _delete_in_data_dir() (
      cd "${NAMING_TMPDIR}/data" || return
      kv_delete "$@"
    )

    Before "_setup_data_tmpdir"
    After "teardown_tmpdir"

    Describe "Given: a file holding values of every JSON type"

      Describe "When: kv_delete is called with no segment"
        Describe "Then: [N-127-01] - only the key is deleted"
          It "[Normal] T-LIB-KSDL-01: deletes a top-level key and keeps the other values with their types"
            When call _delete_from '{"name":"p","bdd_coder":{"n":1},"num":3,"str":"3","flag":false,"nil":null,"list":[1,"a"],"obj":{}}' bdd_coder
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"flag":false,"list":[1,"a"],"name":"p","nil":null,"num":3,"obj":{},"str":"3"}'
          End
        End
      End

      Describe "When: kv_delete is called with two segments"
        Describe "Then: [N-127-01] - only the key of the object named by the segments is deleted"
          It "[Normal] T-LIB-KSDL-02: deletes a key of a nested object and keeps the same key elsewhere"
            When call _delete_from '{"lang":"en","modules":{"auth":{"lang":"ja","step":2},"api":{"lang":"fr"}}}' lang modules auth
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"lang":"en","modules":{"api":{"lang":"fr"},"auth":{"step":2}}}'
          End
        End
      End
    End

    Describe "Given: a file with CR bytes outside strings or newline escapes inside them"

      Describe "When: kv_delete is called for a key of the file"
        Describe "Then: [N-130-01] - the key is deleted and the file is written without CR"
          # Parameters: id, description, file content (printf %b)
          Parameters
            '01' 'CRLF line endings' '{\r\n"a":1,\r\n"c":3\r\n}\r\n'
            '02' 'a lone CR as whitespace' '{"a":1,\r"c":3}'
          End

          It "[Normal] T-LIB-KSDL-32-$1: a file with $2 loses the key"
            When call _delete_with_copy "$3" a
            The status should equal 0
            The stderr should equal ""
            Assert cmp -s "${NAMING_TMPDIR}/data/data.json" <(printf '{"c":3}\n')
          End
        End

        Describe "Then: [N-130-01] - escapes of a remaining string are kept"
          It "[Normal] T-LIB-KSDL-33: the escapes \\n and \\r are written back as escapes"
            When call _delete_from '{"a":1,"c":"x\ny\r"}' a
            The status should equal 0
            The stderr should equal ""
            Assert cmp -s "${NAMING_TMPDIR}/data/data.json" <(printf '%s\n' '{"c":"x\ny\r"}')
          End
        End
      End
    End

    Describe "Given: a store loaded from the file"
      _setup_loaded_store() {
        _write_data data.json '{"lang":"ja","x":1}'
        kv_init 'loaded_delete_store' 'lang|en'
        kv_load 'loaded_delete_store' "${NAMING_TMPDIR}/data/data.json"
      }
      Before "_setup_loaded_store"

      Describe "When: kv_delete is called for a key that the store holds"
        Describe "Then: [N-127-01] - the file loses the key and the store keeps its value"
          It "[Normal] T-LIB-KSDL-03: the store buffer is unchanged"
            When call kv_delete "${NAMING_TMPDIR}/data/data.json" lang
            The status should equal 0
            The stderr should equal ""
            The value "$(kv_get 'loaded_delete_store' 'lang')" should equal "ja"
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"x":1}'
          End
        End
      End
    End

    Describe "Given: a file whose write fails"

      Describe "When: kv_delete is called while mv fails"
        Describe "Then: [N-127-01] - the file stays as it was"
          It "[Error] T-LIB-KSDL-04: returns 1, keeps the file byte-identical and leaves no temp file"
            # shellcheck disable=SC2329  # shadows mv for this example
            mv() { return 1; }
            When call _delete_with_copy '{"lang":"ja","x":1}\n' lang
            The status should equal 1
            The stderr should equal "Error: kv_delete: failed to write file '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End

          It "[Error] T-LIB-KSDL-44: names jq when it is broken in the rewrite"
            _break_jq 'delpaths([$path + [$k]])' '-n 1'
            When call _delete_with_copy '{"a":1}\n' a
            The status should equal 1
            The stderr should equal "Error: kv_delete: 'jq' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End
      End
    End

    Describe "Given: a file whose name starts with '-' and whose write fails"
      Before "_write_data -d.json '{\"a\":1}'"

      Describe "When: kv_delete is called in the directory of the file while mv fails"
        Describe "Then: [N-135-02] - the message holds the path as passed"
          It "[Edge] T-LIB-KSDL-45: names -d.json, not ./-d.json"
            # shellcheck disable=SC2329  # shadows mv for this example
            mv() { return 1; }
            When call _delete_in_data_dir -d.json a
            The status should equal 1
            The stderr should equal "Error: kv_delete: failed to write file '-d.json'"
            The contents of file "${NAMING_TMPDIR}/data/-d.json" should equal '{"a":1}'
          End
        End
      End
    End

    Describe "Given: a file holding only one key"

      Describe "When: kv_delete is called for that key"
        Describe "Then: [N-127-01] - an empty object is left"
          It "[Edge] T-LIB-KSDL-05: deleting the only key writes {}"
            When call _delete_from '{"lang":"ja"}' lang
            The status should equal 0
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/data/data.json" should equal '{}'
          End
        End
      End
    End

    Describe "Given: a file whose name does not end with .json"
      Before "_write_data data.cfg '{\"lang\":\"ja\",\"x\":1}'"

      Describe "When: kv_delete is called"
        Describe "Then: [N-127-01] - the file path is used as is"
          It "[Edge] T-LIB-KSDL-06: edits data.cfg itself and creates no data.kv"
            When call kv_delete "${NAMING_TMPDIR}/data/data.cfg" lang
            The status should equal 0
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/data/data.cfg" should equal '{"x":1}'
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.cfg"
          End
        End
      End
    End

    Describe "Given: a relative file name starting with '-'"
      Before "_write_data -state.json '{\"name\":\"a\",\"keep\":\"b\"}'"

      Describe "When: kv_delete is called in the directory of the file"
        Describe "Then: [N-127-04] - the name is not read as an option"
          It "[Edge] T-LIB-KSDL-07: edits -state.json"
            When call _delete_in_data_dir "-state.json" name
            The status should equal 0
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/data/-state.json" should equal '{"keep":"b"}'
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "-state.json"
          End
        End
      End
    End

    Describe "Given: a target that is not one JSON object file"

      Describe "When: kv_delete is called"
        Describe "Then: [N-127-02] - a file that is not one JSON object is rejected and stays unchanged"
          Parameters
            '01' 'invalid JSON' '{"a":1,' 'invalid JSON file'
            '02' 'a top-level null' 'null' 'JSON null on the path is not an object in file'
            '03' 'more than one JSON value' '{"a":1} {"a":2}' 'more than one JSON value in file'
            '04' 'a raw LF inside a string' '{"a":"x\ny"}' 'invalid JSON file'
            '05' 'a raw CR inside a string' '{"a":"x\ry"}' 'invalid JSON file'
            '06' 'a UTF-8 BOM and one object' '\xef\xbb\xbf{"a":1}' 'invalid JSON file'
            '07' 'bytes that are not UTF-8' '{"a":1,"c":"\xff"}' 'invalid UTF-8 in file'
            '08' 'a NUL byte' '{"a":1,"c":1\x00}' 'invalid JSON file'
            '09' 'the number 01' '{"a":1,"c":01}' 'invalid JSON file'
          End

          It "[Error] T-LIB-KSDL-08-$1: $2 returns 1 with an Error line"
            When call _delete_with_copy "$3" a
            The status should equal 1
            The stderr should equal "Error: kv_delete: $4 '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End

        Describe "Then: [N-130-01] - a literal that is not JSON is rejected even without the key"
          It "[Error] T-LIB-KSDL-34: NaN returns 1 with an Error line when the key is absent"
            When call _delete_with_copy '{"a":NaN}' zz
            The status should equal 1
            The stderr should equal "Error: kv_delete: invalid JSON file '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End

        Describe "Then: [N-127-02] - a path that is not a regular file is rejected"
          It "[Error] T-LIB-KSDL-09: a directory returns 1 with an Error line and stays empty"
            mkdir "${NAMING_TMPDIR}/data/data.json"
            When call kv_delete "${NAMING_TMPDIR}/data/data.json" a
            The status should equal 1
            The stderr should equal "Error: kv_delete: not a regular file '${NAMING_TMPDIR}/data/data.json'"
            The value "$(ls -A "${NAMING_TMPDIR}/data/data.json")" should equal ""
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End

        Describe "Then: [N-127-02] - a file without JSON content is rejected and stays unchanged"
          Parameters
            '01' 'a 0-byte file' ''
            '02' 'a whitespace-only file' '  \n\t\n'
            '03' 'a UTF-8 BOM alone' '\xef\xbb\xbf'
          End

          It "[Edge] T-LIB-KSDL-10-$1: $2 returns 1 with an Error line"
            When call _delete_with_copy "$3" a
            The status should equal 1
            The stderr should equal "Error: kv_delete: no JSON content in file '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End
      End
    End

    Describe "Given: a file holding a non-object value on the segment path"

      Describe "When: kv_delete is called with segments that reach the value"
        Describe "Then: [N-127-03] - the value at the segment path is rejected and the file stays unchanged"
          Parameters
            '01' 'a string' '{"a":"s","x":1}' 'string'
            '02' 'a number' '{"a":3,"x":1}' 'number'
            '03' 'a boolean' '{"a":false,"x":1}' 'boolean'
            '04' 'an array' '{"a":[1,2],"x":1}' 'array'
            '05' 'null' '{"a":null,"x":1}' 'null'
          End

          It "[Error] T-LIB-KSDL-11-$1: $2 at the segment path returns 1 with an Error line"
            When call _delete_with_copy "$3" x a
            The status should equal 1
            The stderr should equal "Error: kv_delete: JSON $4 on the path is not an object in file '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End

        Describe "Then: [N-127-03] - a value at an intermediate segment is rejected and the file stays unchanged"
          It "[Error] T-LIB-KSDL-12: a string at the first of two segments returns 1 with an Error line"
            When call _delete_with_copy '{"a":"s","x":1}' x a b
            The status should equal 1
            The stderr should equal "Error: kv_delete: JSON string on the path is not an object in file '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End

        Describe "Then: [N-127-03] - an intermediate value is not taken for a missing path"
          Parameters
            '01' 'null at an intermediate segment' '{"a":null,"x":1}' 'x a b' 'null'
            '02' 'a number at a deeper intermediate segment' '{"a":{"b":7},"x":1}' 'x a b c' 'number'
          End

          It "[Edge] T-LIB-KSDL-13-$1: $2 returns 1 with an Error line"
            When call _delete_with_copy "$3" $4
            The status should equal 1
            The stderr should equal "Error: kv_delete: JSON $5 on the path is not an object in file '${NAMING_TMPDIR}/data/data.json'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End
      End
    End

    Describe "Given: a file whose name has spaces and no .json extension"
      Before "_write_data 'my state' '{\"name\":\"a\",\"keep\":\"b\"}'"

      Describe "When: kv_delete is called"
        Describe "Then: [N-127-04] - the file path is used as is"
          It "[Normal] T-LIB-KSDL-14: edits 'my state' itself and creates no other file"
            When call kv_delete "${NAMING_TMPDIR}/data/my state" name
            The status should equal 0
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/data/my state" should equal '{"keep":"b"}'
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "my state"
          End
        End
      End
    End

    Describe "Given: a file whose name holds a backslash, beside the slash-separated file"
      _setup_backslash_name() {
        _write_data 'sub\state.json' '{"name":"a","keep":"b"}'
        mkdir "${NAMING_TMPDIR}/data/sub"
        _write_data sub/state.json '{"name":"a","keep":"b"}'
      }
      Before "_setup_backslash_name"

      Describe "When: kv_delete is called with the backslash name"
        Describe "Then: [N-127-04] - the backslash is not converted"
          It "[Normal] T-LIB-KSDL-15: edits 'sub\\state.json' and leaves sub/state.json unchanged"
            When call kv_delete "${NAMING_TMPDIR}/data/sub\\state.json" name
            The status should equal 0
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/data/sub\\state.json" should equal '{"keep":"b"}'
            The contents of file "${NAMING_TMPDIR}/data/sub/state.json" should equal '{"name":"a","keep":"b"}'
          End
        End
      End
    End

    Describe "Given: an empty directory"

      Describe "When: kv_delete is called with an empty path"
        Describe "Then: [N-127-04] - the path is rejected and nothing is created"
          It "[Error] T-LIB-KSDL-16: an empty path returns 1 with an Error line"
            When call _delete_in_data_dir "" name
            The status should equal 1
            The stderr should equal "Error: kv_delete: path is empty or ends with a separator: ''"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
          End
        End
      End
    End

    Describe "Given: a path ending with a separator"

      Describe "When: kv_delete is called with the path"
        Describe "Then: [N-127-04] - the path is rejected and the file stays unchanged"
          Parameters
            '01' "a path ending with '/'" 'state.json' '/'
            '02' "a path ending with '\'" 'state.json\' ''
          End

          It "[Error] T-LIB-KSDL-17-$1: $2 returns 1 with an Error line"
            _write_data "$3" '{"name":"a"}'
            cp "${NAMING_TMPDIR}/data/$3" "${NAMING_TMPDIR}/orig"
            When call kv_delete "${NAMING_TMPDIR}/data/$3$4" name
            The status should equal 1
            The stderr should equal "Error: kv_delete: path is empty or ends with a separator: '${NAMING_TMPDIR}/data/$3$4'"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/$3"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "$3"
          End
        End
      End
    End

    Describe "Given: no file at the path"

      Describe "When: kv_delete is called"
        Describe "Then: [N-127-05] - nothing is created"
          It "[Normal] T-LIB-KSDL-18: a missing file returns 0 and is not created"
            When call kv_delete "${NAMING_TMPDIR}/data/none.json" x
            The status should equal 0
            The stderr should equal ""
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
          End

          It "[Edge] T-LIB-KSDL-20: a path in a missing directory returns 0 and creates no directory"
            When call kv_delete "${NAMING_TMPDIR}/data/missing/none.json" x
            The status should equal 0
            The stderr should equal ""
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
          End
        End
      End

      Describe "When: kv_delete is called with the file only"
        Describe "Then: [N-131-01] - the call is rejected before the missing file counts as done"
          It "[Error] T-LIB-KSDL-41: a missing file without a key returns 1 and is not created"
            When call kv_delete "${NAMING_TMPDIR}/data/none.json"
            The status should equal 1
            The stderr should start with "Error: kv_delete:"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
          End
        End
      End
    End

    Describe "Given: a multi-line file holding a nested object"
      _NESTED=$'{\n  "x": 1,\n  "a": {\n    "y": 2\n  }\n}\n'

      Describe "When: kv_delete is called for something the file does not hold"
        Describe "Then: [N-127-05] - the file is not rewritten"
          Parameters
            '01' 'a missing segment' 'y a absent'
            '02' 'a missing key' 'absent a'
          End

          It "[Normal] T-LIB-KSDL-19-$1: $2 returns 0 and leaves the file byte-identical"
            When call _delete_with_copy "$_NESTED" $3
            The status should equal 0
            The stderr should equal ""
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End

        Describe "Then: [N-130-01] - a file with CRLF line endings is not rewritten either"
          It "[Edge] T-LIB-KSDL-35: a missing key keeps the CRLF file byte-identical"
            When call _delete_with_copy '{\r\n"a":1\r\n}\r\n' zz
            The status should equal 0
            The stderr should equal ""
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End

        Describe "Then: [N-127-05] - a key outside the object at the path does not count"
          It "[Edge] T-LIB-KSDL-21: a key that only the top level holds leaves the file byte-identical"
            When call _delete_with_copy "$_NESTED" x a
            The status should equal 0
            The stderr should equal ""
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End
      End
    End

    Describe "Given: a file holding an empty key"

      Describe "When: kv_delete is called with an explicit empty key"
        Describe "Then: [N-131-01] - the empty key is deleted"
          It "[Normal] T-LIB-KSDL-36: \"\" given as the key deletes that key only"
            When call _delete_from '{"":1,"a":2}' ""
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"a":2}'
          End
        End
      End
    End

    Describe "Given: a file holding an empty key and a required argument left out"

      Describe "When: kv_delete is called with the file only"
        Describe "Then: [N-131-01] - the call is rejected and the file stays unchanged"
          Parameters
            '01' '+u'
            '02' '-u'
          End

          It "[Error] T-LIB-KSDL-38-$1: with set $2, returns 1 and does not delete the empty key"
            When call _with_nounset "$2" _delete_with_copy '{"":1,"a":2}'
            The status should equal 1
            The stderr should start with "Error: kv_delete:"
            Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/data.json"
          End
        End
      End

      Describe "When: kv_delete is called with no argument under set -u"
        Describe "Then: [N-131-01] - the call is rejected with an Error line"
          It "[Edge] T-LIB-KSDL-40: returns 1 with an Error line, not an unbound variable"
            When call _with_nounset -u kv_delete
            The status should equal 1
            The stderr should start with "Error: kv_delete:"
          End
        End
      End
    End

    Describe "Given: a file holding names with special characters"

      Describe "When: kv_delete is called with such a name as the key"
        Describe "Then: [N-127-06] - exactly that key is deleted"
          Parameters
            '01' 'a key with a dot' 'a.b' '{"a.b":1,"a":{"b":2}}' '{"a":{"b":2}}'
            '02' 'a key with a space' 'my key' '{"my key":1,"my":2,"key":3}' '{"key":3,"my":2}'
            '03' 'a key with quotes' "a\"b'c" '{"a\"b'\''c":1,"abc":2}' '{"abc":2}'
            '04' 'a key starting with $' '$k' '{"$k":1,"k":2}' '{"k":2}'
          End

          It "[Edge] T-LIB-KSDL-22-$1: $2 deletes that key only"
            When call _delete_from "$4" "$3"
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal "$5"
          End
        End
      End

      Describe "When: kv_delete is called with such a name as a segment"
        Describe "Then: [N-127-06] - exactly that object is edited"
          It "[Edge] T-LIB-KSDL-24: a segment with a dot is one level"
            When call _delete_from '{"a.b":{"k":1},"a":{"b":{"k":2}}}' k a.b
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"a":{"b":{"k":2}},"a.b":{}}'
          End

          It "[Edge] T-LIB-KSDL-26: segments with a space, a quote and \$ are walked literally"
            When call _delete_from '{"my seg":{"say \"x\"":{"$s":{"k":1,"y":2}}},"k":3}' k 'my seg' 'say "x"' '$s'
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"k":3,"my seg":{"say \"x\"":{"$s":{"y":2}}}}'
          End
        End
      End
    End

    Describe "Given: a file holding the same names at two levels"

      Describe "When: kv_delete is called with two names"
        Describe "Then: [N-127-06] - the second name is a segment, not a second key"
          It "[Normal] T-LIB-KSDL-27: only the first name is deleted, from the object the second names"
            When call _delete_from '{"k1":1,"k2":{"k1":2,"x":3}}' k1 k2
            The status should equal 0
            The stderr should equal ""
            The value "$(_sorted_json "${NAMING_TMPDIR}/data/data.json")" should equal '{"k1":1,"k2":{"x":3}}'
          End
        End
      End
    End

    Describe "Given: a valid file and a tool that fails"

      Describe "When: kv_delete is called with segments"
        Describe "Then: [N-135-02] - the tool is named and the file is unchanged"
          It "[Error] T-LIB-KSDL-42: a broken tr while the segments are converted is named"
            tr() { command cat > /dev/null; return 1; }

            When call _delete_from '{"s":{"a":1}}' a s
            The status should equal 1
            The stderr should equal "Error: kv_delete: 'tr' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            The contents of file "${NAMING_TMPDIR}/data/data.json" should equal '{"s":{"a":1}}'
          End

          It "[Error] T-LIB-KSDL-43: a jq that fails only in the key lookup returns 1 with an Error line"
            _break_jq 'has($k)'

            When call _delete_from '{"a":1}' a
            The status should equal 1
            The stderr should equal "Error: kv_delete: jq failed to read the file '${NAMING_TMPDIR}/data/data.json'"
            The contents of file "${NAMING_TMPDIR}/data/data.json" should equal '{"a":1}'
          End

          It "[Error] T-LIB-KSDL-46: a jq that always fails is named and the file is unchanged"
            jq() { return 1; }

            When call _delete_from '{"a":1}' a
            The status should equal 1
            The stderr should equal "Error: kv_delete: 'jq' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            The contents of file "${NAMING_TMPDIR}/data/data.json" should equal '{"a":1}'
          End

          It "[Error] T-LIB-KSDL-48: a make_temp_beside that fails is reported and leaves no temp file"
            # shellcheck disable=SC2329  # shadows make_temp_beside for this example
            make_temp_beside() {
              echo 'mktemp: stub failure' >&2
              return 1
            }

            When call _delete_from '{"a":1}' a
            The status should equal 1
            The line 1 of stderr should equal "mktemp: stub failure"
            The line 2 of stderr should equal "Error: kv_delete: failed to write file '${NAMING_TMPDIR}/data/data.json'"
            The lines of stderr should equal 2
            The contents of file "${NAMING_TMPDIR}/data/data.json" should equal '{"a":1}'
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "data.json"
          End
        End
      End
    End

    Describe "Given: a symlink that does not reach a file"
      Skip if "dangling symbolic links are not supported on this host" dangling_symlink_unsupported

      # _put_link_without_file - Make data/data.json a link that reaches no file
      #
      # @arg $1 string Target name in data/. "data.json.b" is made a link back, which closes a loop
      _put_link_without_file() {
        put_symlink "${NAMING_TMPDIR}/data/$1" "${NAMING_TMPDIR}/data/data.json"
        [[ $1 != data.json.b ]] || put_symlink "${NAMING_TMPDIR}/data/data.json" "${NAMING_TMPDIR}/data/$1"
      }

      Describe "When: kv_delete is called with the link"
        Describe "Then: [N-131-01] - the link is rejected as not a regular file and kept"
          # Parameters: id, description, target of data.json, entries of data/ (all links)
          Parameters
            '01' 'a dangling link' 'missing.json' 'data.json@ '
            '02' 'a link loop' 'data.json.b' 'data.json@ data.json.b@ '
          End

          It "[Error] T-LIB-KSDL-37-$1: $2 returns 1, is kept and creates no file"
            _put_link_without_file "$3"
            When call kv_delete "${NAMING_TMPDIR}/data/data.json" a
            The status should equal 1
            The stderr should equal "Error: kv_delete: not a regular file '${NAMING_TMPDIR}/data/data.json'"
            The value "$(ls -AF "${NAMING_TMPDIR}/data" | tr '\n' ' ')" should equal "$4"
          End
        End
      End
    End

    Describe "Given: a symlink to a regular file in another directory"
      Skip if "symlinks are not supported on this host" symlink_unsupported

      Before "_write_data real.kv '{\"key1\":\"old\",\"extra\":{\"n\":1,\"list\":[1,2]}}'"
      _WITHOUT_KEY1='{"extra":{"n":1,"list":[1,2]}}'

      # _delete_from_other_dir - Run kv_delete with a directory other than that of the link as cwd
      #
      # @arg $@ string Arguments of kv_delete
      _delete_from_other_dir() (
        mkdir -p "${NAMING_TMPDIR}/cwd/sub"
        cd "${NAMING_TMPDIR}/cwd/sub" || return
        kv_delete "$@"
      )

      Describe "When: kv_delete is called with the link"
        Describe "Then: [N-127-07] - the file at the end of the link loses the key and the link is kept"
          It "[Normal] T-LIB-KSDL-28: an absolute link stays a link and its target is updated"
            put_symlink "${NAMING_TMPDIR}/data/real.kv" "${NAMING_TMPDIR}/links/state.kv"
            When call kv_delete "${NAMING_TMPDIR}/links/state.kv" key1
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal "$_WITHOUT_KEY1"
          End

          It "[Edge] T-LIB-KSDL-29: a relative link target is resolved against the directory of the link"
            put_symlink '../data/real.kv' "${NAMING_TMPDIR}/links/state.kv"
            When call _delete_from_other_dir "${NAMING_TMPDIR}/links/state.kv" key1
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal "$_WITHOUT_KEY1"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "real.kv"
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal "state.kv"
          End

          It "[Edge] T-LIB-KSDL-30: a two-level link chain is followed to the regular file"
            put_symlink '../data/real.kv' "${NAMING_TMPDIR}/links/mid.kv"
            put_symlink 'mid.kv' "${NAMING_TMPDIR}/links/state.kv"
            When call kv_delete "${NAMING_TMPDIR}/links/state.kv" key1
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The path "${NAMING_TMPDIR}/links/mid.kv" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal "$_WITHOUT_KEY1"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "real.kv"
          End
        End
      End

      Describe "When: kv_delete is called with the link while readlink fails"
        Describe "Then: [N-135-02] - the unresolved symlink is reported and nothing changes"
          It "[Error] T-LIB-KSDL-47: returns 1 with an Error line, keeps the link and the file, and leaves no temp file"
            put_symlink "${NAMING_TMPDIR}/data/real.kv" "${NAMING_TMPDIR}/links/state.kv"
            # shellcheck disable=SC2329  # shadows readlink for this example
            readlink() { return 1; }

            When call kv_delete "${NAMING_TMPDIR}/links/state.kv" key1
            The status should equal 1
            The stderr should equal "Error: kv_delete: cannot resolve symlink '${NAMING_TMPDIR}/links/state.kv'"
            The path "${NAMING_TMPDIR}/links/state.kv" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal '{"key1":"old","extra":{"n":1,"list":[1,2]}}'
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "real.kv"
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal "state.kv"
          End
        End
      End

      Describe "When: kv_delete is called with the link while mv is recorded"
        Describe "Then: [N-127-07] - a temp file beside the target is moved onto the target"
          It "[Edge] T-LIB-KSDL-31: the target is replaced by mv, not rewritten in place"
            # shellcheck disable=SC2329  # shadows mv for this example
            mv() {
              printf '%s\n' "$2" > "${NAMING_TMPDIR}/mv.src"
              printf '%s\n' "$3" > "${NAMING_TMPDIR}/mv.dest"
              command mv "$@"
            }
            put_symlink "${NAMING_TMPDIR}/data/real.kv" "${NAMING_TMPDIR}/links/state.kv"
            When call kv_delete "${NAMING_TMPDIR}/links/state.kv" key1
            The status should equal 0
            The value "$(< "${NAMING_TMPDIR}/mv.src")" should match pattern "${NAMING_TMPDIR}/data/real.kv.tmp.??????"
            The value "$(< "${NAMING_TMPDIR}/mv.dest")" should equal "${NAMING_TMPDIR}/data/real.kv"
          End
        End
      End
    End
  End
End
