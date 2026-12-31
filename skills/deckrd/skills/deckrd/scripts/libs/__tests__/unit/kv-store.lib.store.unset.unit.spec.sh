#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.unset.unit.spec.sh
# @(#) : ShellSpec unit tests for kv-store.lib.sh - kv_unset
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2288,SC2289
# cspell:words KSUS

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../helpers/kv-store.helper.sh"

Describe "kv-store.lib.sh (store)"
  Describe "T-LIB-KSUS: kv_unset"
    # _init_ab - Initialize a store of a (default "da") and b (default "db")
    _init_ab() {
      kv_init "$1" $'a|da\nb|db'
    }

    # _setup_unset_store - Initialize store "t" with _init_ab and an empty data/
    _setup_unset_store() {
      _setup_data_tmpdir
      _init_ab 't'
    }

    # _save_f - Save store $1 into data/f.json; the other arguments are segments
    _save_f() {
      kv_save "$1" "${NAMING_TMPDIR}/data/f.json" "${@:2}"
    }

    # _write_abx - Write data/f.json with "a", "b" and the key "x" outside the schema
    _write_abx() {
      _write_data f.json '{"a":"1","b":"2","x":"9"}'
    }

    # _data_json - Print data/f.json compact with sorted keys
    _data_json() {
      _sorted_json "${NAMING_TMPDIR}/data/f.json"
    }

    Describe "Given: a store with a marked key and an existing file"
      Before "_setup_unset_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        Describe "Then: [N-133-01] - kv_save removes a marked key and merges the rest"
          It "[Normal] T-LIB-KSUS-01: removes a top-level key, keeps the other keys and writes the caller value"
            _write_abx
            kv_set 't' 'a' 'A'
            kv_unset 't' 'b'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"A","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-02: removes the key from the object the segments name only"
            _write_data f.json '{"b":"T","s":{"a":"1","b":"2","x":"9"}}'
            kv_set 't' 'a' 'A'
            kv_unset 't' 'b'
            When call _save_f 't' 's'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"b":"T","s":{"a":"A","x":"9"}}'
          End

          It "[Normal] T-LIB-KSUS-03: removes two marked keys of three and writes the third"
            kv_init 't' $'a|da\nb|db\nc|dc'
            _write_data f.json '{"a":"1","b":"2","c":"3","x":"9"}'
            kv_unset 't' 'a'
            kv_unset 't' 'b'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"c":"dc","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-04: removes a marked ':json' key although the store holds a value"
            kv_init 't' 'j:json|'
            _write_data f.json '{"j":[1],"x":"9"}'
            kv_set 't' 'j' '[2]'
            kv_unset 't' 'j'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-05: removes and merges in one write"
            _write_abx
            kv_set 't' 'a' 'A'
            kv_unset 't' 'b'
            # shellcheck disable=SC2329  # shadows mv for this example
            mv() {
              printf 'mv\n' >> "${NAMING_TMPDIR}/mv.calls"
              command mv "$@"
            }
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The contents of file "${NAMING_TMPDIR}/mv.calls" should equal "mv"
            The value "$(_data_json)" should equal '{"a":"A","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-06: writes through a symlink and keeps the link"
            Skip if "symbolic links are not supported on this host" symlink_unsupported
            _write_abx
            put_symlink "${NAMING_TMPDIR}/data/f.json" "${NAMING_TMPDIR}/links/f.json"
            kv_unset 't' 'b'
            When call kv_save 't' "${NAMING_TMPDIR}/links/f.json"
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/f.json" should be symlink
            The value "$(_data_json)" should equal '{"a":"da","x":"9"}'
          End
        End
      End
    End

    Describe "Given: a rejected key or a save that fails"
      Before "_setup_unset_store"
      After "teardown_tmpdir"

      Describe "When: kv_unset or kv_save is called"
        Describe "Then: [N-133-01] - rejected calls and failed saves change nothing"
          It "[Error] T-LIB-KSUS-07: rejects a key outside the schema"
            When call kv_unset 't' 'zz'
            The status should equal 1
            The stderr should equal "Error: kv_unset: key 'zz' is not in schema for store 't'"
          End

          It "[Error] T-LIB-KSUS-29: a rejected key is not marked, so the next save keeps it in the file"
            _write_abx
            kv_unset 't' 'x' 2> /dev/null || :
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"db","x":"9"}'
          End

          It "[Error] T-LIB-KSUS-08: rejects an invalid key name"
            When call kv_unset 't' 'bad-key'
            The status should equal 1
            The stderr should equal "Error: _kv_normalize_key: invalid key: 'bad-key'"
          End

          It "[Error] T-LIB-KSUS-09: a save whose mv fails keeps the file bytes and leaves no temp file"
            _write_abx
            cp "${NAMING_TMPDIR}/data/f.json" "${NAMING_TMPDIR}/orig"
            kv_unset 't' 'b'
            # shellcheck disable=SC2329  # shadows mv for this example
            mv() { return 1; }
            When call _save_f 't'
            The status should equal 1
            The stderr should equal "Error: kv_save: failed to write file '${NAMING_TMPDIR}/data/f.json'"
            The contents of file "${NAMING_TMPDIR}/data/f.json" should equal "$(cat "${NAMING_TMPDIR}/orig")"
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "f.json"
          End

          It "[Error] T-LIB-KSUS-22: a failed save keeps the mark for the next save"
            _write_abx
            kv_unset 't' 'b'
            mv() { return 1; }
            save_status=0
            _save_f 't' 2> /dev/null || save_status=$?
            unset -f mv
            When call _save_f 't'
            The variable save_status should equal 1
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","x":"9"}'
          End
        End
      End
    End

    Describe "Given: a boundary key or target"
      Before "_setup_unset_store"
      After "teardown_tmpdir"

      Describe "When: kv_unset and kv_save are called"
        Describe "Then: [N-133-01] - the boundaries of the key and the target are handled"
          It "[Edge] T-LIB-KSUS-10: rejects an empty key"
            When call kv_unset 't' ''
            The status should equal 1
            The stderr should equal "Error: _kv_normalize_key: key must not be empty"
          End

          It "[Edge] T-LIB-KSUS-11: trims whitespace around the key before marking it"
            _write_abx
            kv_unset 't' '  b  '
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","x":"9"}'
          End

          It "[Edge] T-LIB-KSUS-12: a marked key that the file does not have is not an error"
            _write_data f.json '{"x":"9"}'
            kv_unset 't' 'b'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","x":"9"}'
          End

          It "[Edge] T-LIB-KSUS-13: creates a missing file without the marked key"
            kv_unset 't' 'b'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da"}'
          End

          It "[Edge] T-LIB-KSUS-14: creates a missing segment object without the marked key"
            _write_data f.json '{"b":"T"}'
            kv_unset 't' 'b'
            When call _save_f 't' 's'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"b":"T","s":{"a":"da"}}'
          End

          It "[Edge] T-LIB-KSUS-15: removes every schema key when all are marked"
            _write_abx
            kv_unset 't' 'a'
            kv_unset 't' 'b'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"x":"9"}'
          End
        End
      End
    End

    Describe "Given: a store with no schema"
      Before "_setup_unset_store"
      After "teardown_tmpdir"

      Describe "When: kv_unset is called"
        Describe "Then: [N-133-01] - the key is accepted but the mark has no effect"
          It "[Edge] T-LIB-KSUS-31: returns 0, and kv_save rejects the store and leaves the file unchanged"
            _write_abx
            cp "${NAMING_TMPDIR}/data/f.json" "${NAMING_TMPDIR}/orig"
            unset_status=0
            kv_unset 'n' 'a' || unset_status=$?
            When call _save_f 'n'
            The variable unset_status should equal 0
            The status should equal 1
            The stderr should equal "Error: kv_save: schema not registered for store 'n'"
            The contents of file "${NAMING_TMPDIR}/data/f.json" should equal "$(cat "${NAMING_TMPDIR}/orig")"
          End

          It "[Edge] T-LIB-KSUS-32: a later kv_init clears the mark, so the next save keeps the key"
            _write_abx
            kv_unset 'n' 'a'
            _init_ab 'n'
            When call _save_f 'n'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"db","x":"9"}'
          End
        End
      End
    End

    Describe "Given: a marked key and a later operation on the store"
      _setup_marked_store() {
        _setup_unset_store
        _write_abx
        kv_unset 't' 'b'
      }
      Before "_setup_marked_store"
      After "teardown_tmpdir"

      Describe "When: kv_get is called"
        Describe "Then: [N-133-02] - kv_unset leaves the buffer value unchanged"
          It "[Normal] T-LIB-KSUS-25: kv_get returns the value set before kv_unset and the next save removes the key"
            kv_set 't' 'a' 'A'
            kv_unset 't' 'a'
            buffer="$(kv_get 't' 'a')"
            When call _save_f 't'
            The variable buffer should equal "A"
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"x":"9"}'
          End
        End
      End

      Describe "When: kv_save is called after the operation"
        Describe "Then: [N-133-01] - the mark lives until it is cancelled or the store is replaced"
          It "[Normal] T-LIB-KSUS-16: kv_set after kv_unset cancels the mark"
            kv_set 't' 'b' 'B'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"B","x":"9"}'
          End

          It "[Edge] T-LIB-KSUS-27: kv_set of another key keeps the mark"
            kv_set 't' 'a' 'A'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"A","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-17: kv_reset clears the mark"
            kv_reset 't'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"db","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-18: kv_init clears the mark"
            _init_ab 't'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"db","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-19: a successful kv_load clears the mark"
            kv_load 't' "${NAMING_TMPDIR}/data/f.json"
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"1","b":"2","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-26: kv_load of a file without the marked key clears the mark"
            _write_data src.json '{"a":"1"}'
            kv_load 't' "${NAMING_TMPDIR}/data/src.json"
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"1","b":"db","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-24: a successful kv_load of a missing file clears the mark"
            kv_load 't' "${NAMING_TMPDIR}/data/none.json"
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"db","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-23: a successful kv_save clears the mark"
            _save_f 't'
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"db","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-20: a failed kv_load keeps the mark"
            _write_data bad.json '{'
            kv_load 't' "${NAMING_TMPDIR}/data/bad.json" 2> /dev/null || :
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","x":"9"}'
          End

          It "[Edge] T-LIB-KSUS-30: a kv_load that fails partway keeps the buffer and the mark"
            _write_data bad.json '{"a":"new","b":[1]}'
            kv_set 't' 'a' 'A'
            kv_unset 't' 'b'
            load_status=0
            kv_load 't' "${NAMING_TMPDIR}/data/bad.json" 2> "${NAMING_TMPDIR}/load.err" || load_status=$?
            buffer="$(kv_get 't' 'a'),$(kv_get 't' 'b')"
            When call _save_f 't'
            The variable load_status should equal 1
            The contents of file "${NAMING_TMPDIR}/load.err" should equal "Error: _kv_json_to_buff: array or object value for key 'b'"
            The variable buffer should equal "A,db"
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"A","x":"9"}'
          End

          It "[Edge] T-LIB-KSUS-28: kv_load of another store keeps the mark"
            _init_ab 'u'
            kv_load 'u' "${NAMING_TMPDIR}/data/none.json"
            When call _save_f 't'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","x":"9"}'
          End

          It "[Normal] T-LIB-KSUS-21: the mark belongs to one store"
            _init_ab 'u'
            When call _save_f 'u'
            The status should equal 0
            The stderr should equal ""
            The value "$(_data_json)" should equal '{"a":"da","b":"db","x":"9"}'
          End
        End
      End
    End
  End
End
