#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.has.unit.spec.sh
# @(#) : ShellSpec unit tests for kv-store.lib.sh - kv_has
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words KSHS

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

Describe "kv-store.lib.sh (store)"
  Describe "T-LIB-KSHS: kv_has"
    # _has_data - Keep a copy of data/data.json beside data/ and run kv_has on the file
    #
    # @arg $@ string Key and segments
    # @return kv_has exit code
    _has_data() {
      cp "${NAMING_TMPDIR}/data/data.json" "${NAMING_TMPDIR}/orig"
      kv_has "${NAMING_TMPDIR}/data/data.json" "$@"
    }

    # _has_in - Write a JSON text to data/data.json and run _has_data
    #
    # @arg $1 string Text of the file
    # @arg $@ string Key and segments
    # @return kv_has exit code
    _has_in() {
      _write_data data.json "$1"
      shift
      _has_data "$@"
    }

    # _data_untouched - data/ holds only data.json, with the bytes of the copy beside data/
    _data_untouched() {
      [[ "$(ls -A "${NAMING_TMPDIR}/data")" == data.json ]] && cmp -s "${NAMING_TMPDIR}/data/data.json" "${NAMING_TMPDIR}/orig"
    }

    Before "_setup_data_tmpdir"
    After "teardown_tmpdir"

    Describe "Given: a data directory holding data.json"
      # _has_beside_data - Run kv_has with data/ as cwd, data.json holding {"a":1}
      #
      # @arg $@ string Arguments of kv_has
      # @return kv_has exit code
      _has_beside_data() (
        _write_data data.json '{"a":1}'
        cp "${NAMING_TMPDIR}/data/data.json" "${NAMING_TMPDIR}/orig"
        cd "${NAMING_TMPDIR}/data" || return
        kv_has "$@"
      )

      Describe "When: kv_has is called with arguments that cannot name a file and a key"
        Describe "Then: [N-132-03] - the call is an error and nothing changes"
          # Parameters: id, description, arguments of kv_has
          Parameters
            '01' 'no argument at all'
            '02' 'a key left out' absent.json
            '03' "a path ending with '/'" absent/ a
            '04' "a path ending with '\\'" 'data.json\' a
            '05' 'an empty path' '' a
          End

          It "[Error] T-LIB-KSHS-11-$1: returns 2 with an Error line for $2"
            When call _has_beside_data "${@:3}"
            The status should equal 2
            The stdout should equal ""
            The stderr should start with "Error: kv_has:"
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: a bad file"
      # _has_in_bytes - Write bytes to data/data.json and run _has_data
      #
      # @arg $1 string Content of the file, with printf "%b" escapes
      # @arg $@ string Key and segments
      # @return kv_has exit code
      _has_in_bytes() {
        printf '%b' "$1" > "${NAMING_TMPDIR}/data/data.json"
        shift
        _has_data "$@"
      }

      Describe "When: kv_has is called with a key"
        Describe "Then: [N-132-03] - the file is rejected and stays unchanged"
          # Parameters: id, description, file content (printf %b)
          Parameters
            '01' 'several JSON values' '{"a":1} {"a":2}\n'
            '02' 'invalid JSON' '{"a":1,\n'
            '03' 'the literal NaN' '{"a":NaN}\n'
            '04' 'the number 007' '{"a":007}\n'
            '05' 'invalid UTF-8' '{"a":"\xff"}\n'
            '06' 'a NUL byte' '{"a":1\0}\n'
            '07' 'a UTF-8 BOM before the value' '\xef\xbb\xbf{"a":1}\n'
            '08' 'a raw newline inside a string' '{"a":"x\ny"}\n'
            '09' 'no byte at all' ''
          End

          It "[Error] T-LIB-KSHS-15-$1: returns 2 with an Error line for $2"
            When call _has_in_bytes "$3" a
            The status should equal 2
            The stdout should equal ""
            The stderr should start with "Error: kv_has:"
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: an existing directory at the path"

      Describe "When: kv_has is called with the directory and a key"
        Describe "Then: [N-132-03] - the path is rejected and nothing is created in it"
          It "[Error] T-LIB-KSHS-23: returns 2 with an Error line for a directory"
            When call kv_has "${NAMING_TMPDIR}/data" a
            The status should equal 2
            The stdout should equal ""
            The stderr should equal "Error: kv_has: not a regular file '${NAMING_TMPDIR}/data'"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
          End
        End
      End
    End

    Describe "Given: a file with a non-object value on the path"

      Describe "When: kv_has is called with a key"
        Describe "Then: [N-132-03] - the call is an error and the file is unchanged"
          # Parameters: id, description, file content, key, segments
          Parameters
            '01' 'a top-level array' '["a"]' a
            '02' 'a top-level null' 'null' a
            '03' 'a non-object intermediate value' '{"a":1}' k a b
            '04' 'a string named by the last segment' '{"a":"k"}' k a
            '05' 'a null named by the last segment' '{"a":null}' k a
            '06' 'a top-level number' '5' a
            '07' 'a top-level boolean' 'true' a
          End

          It "[Error] T-LIB-KSHS-24-$1: returns 2 with an Error line for $2"
            When call _has_in "${@:3}"
            The status should equal 2
            The stdout should equal ""
            The stderr should start with "Error: kv_has:"
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: a symlink that reaches nothing"
      Skip if "dangling symbolic links are not supported on this host" dangling_symlink_unsupported

      Describe "When: kv_has is called with the link and a key"
        Describe "Then: [N-132-03] - the link is rejected and kept, and its target is not created"
          It "[Edge] T-LIB-KSHS-31: returns 2 with an Error line for a dangling link"
            put_symlink "${NAMING_TMPDIR}/data/missing.json" "${NAMING_TMPDIR}/data/data.json"

            When call kv_has "${NAMING_TMPDIR}/data/data.json" a
            The status should equal 2
            The stdout should equal ""
            The stderr should equal "Error: kv_has: not a regular file '${NAMING_TMPDIR}/data/data.json'"
            The value "$(ls -AF "${NAMING_TMPDIR}/data")" should equal "data.json@"
          End
        End
      End
    End

    Describe "Given: a file holding keys, without kv_init"

      Describe "When: kv_has is called with an existing key and no segment"
        Describe "Then: [N-132-01] - the key exists and the file is unchanged"
          It "[Normal] T-LIB-KSHS-01: returns 0 for a top-level key without output"
            When call _has_in '{"name":"p","num":3}' name
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
            Assert cmp -s "${NAMING_TMPDIR}/data/data.json" "${NAMING_TMPDIR}/orig"
          End
        End
      End

      Describe "When: kv_has is called with an existing key and two segments"
        Describe "Then: [N-132-01] - the key of the object named by the segments exists"
          It "[Normal] T-LIB-KSHS-02: returns 0 for a key of a nested object without output"
            When call _has_in '{"modules":{"auth":{"step":2}}}' step modules auth
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: a file holding a null value or names with jq syntax"

      Describe "When: kv_has is called with a key whose value is null"
        Describe "Then: [N-132-01] - the key exists"
          It "[Edge] T-LIB-KSHS-03: returns 0 for a key whose value is null"
            When call _has_in '{"nil":null}' nil
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
            Assert _data_untouched
          End
        End
      End

      Describe "When: kv_has is called with a key and segments holding jq syntax"
        Describe "Then: [N-132-01] - each one is a literal name"
          It "[Edge] T-LIB-KSHS-04: returns 0 for names that look like jq syntax or options"
            When call _has_in '{"a.b":{"-n":{"x | empty":1}}}' 'x | empty' a.b -n
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: a file without an extension and with a space in its name"

      Describe "When: kv_has is called with that path and an existing key"
        Describe "Then: [N-132-01] - the path is used as given"
          It "[Edge] T-LIB-KSHS-05: returns 0 for a key of the file"
            _write_data 'my store' '{"k":1}'

            When call kv_has "${NAMING_TMPDIR}/data/my store" k
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/data/my store" should equal '{"k":1}'
          End
        End
      End
    End

    Describe "Given: a file without the key"
      Describe "When: kv_has is called for a key that the object at the path does not have"
        Describe "Then: [N-132-02] - the key is absent and the file is unchanged"
          # Parameters: id, description, file content, key, segments
          Parameters
            '01' 'an absent top-level key' '{"a":"1"}' b
            '02' 'any key of an empty object' '{}' a
            '03' 'a key that only the top-level object has' '{"a":"1","s":{"b":"2"}}' a s
            '04' 'a path with a missing segment' '{"a":"1","s":{}}' a s missing
          End

          It "[Edge] T-LIB-KSHS-06-$1: returns 1 for $2"
            When call _has_in "${@:3}"
            The status should equal 1
            The stdout should equal ""
            The stderr should equal ""
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: no file at the path, nor its parent directory"

      Describe "When: kv_has is called with a key"
        Describe "Then: [N-132-02] - the key is absent and nothing is created"
          It "[Edge] T-LIB-KSHS-10: returns 1 for a missing file without output"
            When call kv_has "${NAMING_TMPDIR}/none/store.json" a
            The status should equal 1
            The stdout should equal ""
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/none" should not be exist
          End
        End
      End
    End

    Describe "Given: an initialized store and a file holding other values"

      Describe "When: kv_has is called with a key of the store"
        Describe "Then: [N-132-01] - the store and the file are unchanged"
          It "[Normal] T-LIB-KSHS-32: keeps the store values that differ from the file"
            kv_init CFG "name|default"
            kv_set CFG name held

            When call _has_in '{"name":"from-file"}' name
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
            The value "$(kv_all CFG)" should equal "name=held"
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: a symlink to a regular file"
      Skip if "symlinks are not supported on this host" symlink_unsupported

      Describe "When: kv_has is called with the link and a key of the target"
        Describe "Then: [N-132-01] - the key exists and the link is kept"
          It "[Edge] T-LIB-KSHS-33: returns 0 and leaves the link and its target as they were"
            _write_data target.json '{"a":1}'
            put_symlink "${NAMING_TMPDIR}/data/target.json" "${NAMING_TMPDIR}/data/link.json"

            When call kv_has "${NAMING_TMPDIR}/data/link.json" a
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
            The value "$(ls -AF "${NAMING_TMPDIR}/data" | tr '\n' ' ')" should equal "link.json@ target.json "
            The contents of file "${NAMING_TMPDIR}/data/target.json" should equal '{"a":1}'
          End
        End
      End
    End

    Describe "Given: a relative file name starting with '-'"
      # _has_dash_name - Run kv_has on -state.json with data/ as cwd
      #
      # @arg $1 string Key
      # @return kv_has exit code
      _has_dash_name() (
        _write_data -state.json '{"a":1}'
        cd "${NAMING_TMPDIR}/data" || return
        kv_has -state.json "$1"
      )

      Describe "When: kv_has is called with the name and an existing key"
        Describe "Then: [N-132-01] - the name is not read as an option"
          It "[Edge] T-LIB-KSHS-34: returns 0 for a key of the file"
            When call _has_dash_name a
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: a readable file and a jq step that fails"

      Describe "When: kv_has is called with an existing key"
        Describe "Then: [N-132-03] - the failure is an error, not an absent key"
          It "[Error] T-LIB-KSHS-35: returns 2 when the segments cannot be converted"
            _kv_path_json() { return 1; }

            When call _has_in '{"s":{"a":1}}' a s
            The status should equal 2
            The stdout should equal ""
            Assert _data_untouched
          End

          It "[Error] T-LIB-KSHS-36: returns 2 when the key cannot be looked up"
            _kv_object_has() { return 1; }

            When call _has_in '{"a":1}' a
            The status should equal 2
            The stdout should equal ""
            Assert _data_untouched
          End
        End
      End
    End

    Describe "Given: a valid file and a tool that fails"

      Describe "When: kv_has is called with an existing key"
        Describe "Then: [N-135-02] - the tool is named"
          It "[Error] T-LIB-KSHS-37: grep status 2 returns 2 and is reported as a failure of grep"
            grep() { return 2; }

            When call _has_in '{"a":1}' a
            The status should equal 2
            The stdout should equal ""
            The stderr should equal "Error: kv_has: 'grep' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            Assert _data_untouched
          End

          It "[Error] T-LIB-KSHS-38: a broken tr while the segments are converted is named with status 2"
            tr() { command cat > /dev/null; return 1; }

            When call _has_in '{"s":{"a":1}}' a s
            The status should equal 2
            The stdout should equal ""
            The stderr should equal "Error: kv_has: 'tr' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            Assert _data_untouched
          End

          It "[Error] T-LIB-KSHS-39: a broken tr in the object path check is named with status 2"
            tr() { [[ $1 == -d ]] || { command tr "$@"; return; }; command cat > /dev/null; return 1; }

            When call _has_in '{"a":1}' a
            The status should equal 2
            The stderr should equal "Error: kv_has: 'tr' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            Assert _data_untouched
          End

          It "[Error] T-LIB-KSHS-40: a broken jq while the segments are converted is named with status 2"
            jq() { return 1; }

            When call _has_in '{"s":{"a":1}}' a s
            The status should equal 2
            The stderr should equal "Error: kv_has: 'jq' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            Assert _data_untouched
          End

          It "[Error] T-LIB-KSHS-41: a jq that fails only in the key lookup returns 2 with an Error line"
            _break_jq 'has($k)'

            When call _has_in '{"a":1}' a
            The status should equal 2
            The stdout should equal ""
            The stderr should equal "Error: kv_has: jq failed to read the file '${NAMING_TMPDIR}/data/data.json'"
            Assert _data_untouched
          End

          It "[Error] T-LIB-KSHS-42: a jq that is broken in the key lookup is named with status 2"
            _break_jq 'has($k)' '-n 1'

            When call _has_in '{"a":1}' a
            The status should equal 2
            The stderr should equal "Error: kv_has: 'jq' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            Assert _data_untouched
          End

          It "[Error] T-LIB-KSHS-43: a jq that is broken in the object path check is named with status 2"
            _break_jq 'at_path($path) | type' '-n 1'

            When call _has_in '{"a":1}' a
            The status should equal 2
            The stderr should equal "Error: kv_has: 'jq' failed while checking file '${NAMING_TMPDIR}/data/data.json'"
            Assert _data_untouched
          End
        End
      End
    End
  End
End
