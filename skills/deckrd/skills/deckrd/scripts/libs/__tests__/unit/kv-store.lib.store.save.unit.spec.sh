#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.save.unit.spec.sh
# @(#) : ShellSpec unit tests for kv-store.lib.sh (schema and store operations) - kv_save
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
  Describe "T-LIB-KSSV: kv_save"
    Describe "Given: a store with no registered schema"
      Describe "When: kv_save is called"
        Before "_setup_data_tmpdir; printf '%s' '{\"a\":\"OLD\"}' > \"\${NAMING_TMPDIR}/data/session.json\""
        After "teardown_tmpdir"

        It "Then: [Error] T-LIB-KSSV-01: returns 1, prints 'Error: kv_save:' to stderr and keeps the existing file"
          When call kv_save "noschema_save_store" "${NAMING_TMPDIR}/data/session.json"
          The status should equal 1
          The stderr should include "Error: kv_save:"
          The contents of file "${NAMING_TMPDIR}/data/session.json" should equal '{"a":"OLD"}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End
    End

    Describe "Given: a path that cannot name a file"
      Before "setup_tmpdir; kv_init 'badpath_save_store' 'key1|default1'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        # _record_mkdir - Replace mkdir with a stub that only leaves a marker file
        _record_mkdir() {
          mkdir() { : > "${NAMING_TMPDIR}/mkdir-called"; }
        }

        Parameters
          '01' 'a trailing "/"' '@TMP@/newdir/'
          '03' 'a trailing "\"' '@TMP@/newdir\'
          '04' 'no characters' ''
        End

        It "Then: [Error] T-LIB-KSSV-13-$1: a path with $2 returns 1, prints only the Error line and creates nothing"
          _record_mkdir
          path="${3//@TMP@/${NAMING_TMPDIR}}"
          When call kv_save "badpath_save_store" "$path"
          The status should equal 1
          The stderr should equal "Error: kv_save: path is empty or ends with a separator: '${path}'"
          The value "$(ls -A "${NAMING_TMPDIR}")" should equal ""
        End
      End
    End

    Describe "Given: a store reinitialized with another schema"
      Before "setup_tmpdir; kv_init 'reinit_save_store' $'key1|v1\nkey2|v2'; kv_init 'reinit_save_store' 'key3|d3'"
      After "teardown_tmpdir"

      Describe "When: kv_save and kv_load are called"
        It "Then: [Normal] T-LIB-KSSV-42: saves and loads only the keys of the new schema"
          kv_save "reinit_save_store" "${NAMING_TMPDIR}/reinit.kv"
          When call kv_load "reinit_save_store" "${NAMING_TMPDIR}/reinit.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_all 'reinit_save_store')" should equal "key3=d3"
          The contents of file "${NAMING_TMPDIR}/reinit.kv" should equal '{"key3":"d3"}'
        End
      End
    End

    Describe "Given: a changed value and a path whose parent directory does not exist"
      Before "setup_tmpdir; _init_saved_store 'newdir_save_store'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-12: creates the directory and writes an extensionless path under that name"
          When call kv_save "newdir_save_store" "${NAMING_TMPDIR}/newdir/state"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/newdir/state" should equal '{"key1":"saved_val"}'
          The path "${NAMING_TMPDIR}/newdir/state.kv" should not be exist
        End
      End
    End

    Describe "Given: a changed value and an empty temp directory"
      Before "setup_tmpdir; _init_saved_store 'as_is_save_store'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-46: a .json path is written under that name"
          When call kv_save "as_is_save_store" "${NAMING_TMPDIR}/session.json"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/session.json" should equal '{"key1":"saved_val"}'
          The value "$(ls -A "${NAMING_TMPDIR}")" should equal "session.json"
        End

        Parameters
          '01' 'a digits-only name' '123'
          '02' 'a name with consecutive dots' 'a..b.json'
          '03' 'a name containing a backslash' 'a\b.json'
        End

        It "Then: [Edge] T-LIB-KSSV-47-$1: $2 is written as it is"
          When call kv_save "as_is_save_store" "${NAMING_TMPDIR}/$3"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/$3" should equal '{"key1":"saved_val"}'
          The value "$(ls -A "${NAMING_TMPDIR}")" should equal "$3"
        End
      End
    End

    Describe "Given: a relative file name starting with '-'"
      Before "setup_tmpdir; _init_saved_store 'dash_save_store'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called in the directory of the file"
        # _save_in_tmpdir - Run kv_save with the temp directory as cwd
        _save_in_tmpdir() (
          cd "$NAMING_TMPDIR" || return
          kv_save "$@"
        )

        It "Then: [Edge] T-LIB-KSSV-50: -state.json is written as a file, not read as an option"
          When call _save_in_tmpdir "dash_save_store" "-state.json"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/-state.json" should equal '{"key1":"saved_val"}'
          The value "$(ls -A "${NAMING_TMPDIR}")" should equal "-state.json"
        End
      End
    End

    Describe "Given: an existing file holding more than the schema keys"
      _setup_merge_store() {
        setup_tmpdir
        kv_init 'merge_save_store' 'step|init'
        kv_set 'merge_save_store' 'step' 'req'
      }
      Before "_setup_merge_store"
      After "teardown_tmpdir"

      # _save_over - Write a JSON text to s.json and run kv_save over it
      #
      # @arg $1 string JSON text of the existing file
      # @arg $@ string Segments
      _save_over() {
        printf '%s' "$1" > "${NAMING_TMPDIR}/s.json"
        shift
        kv_save "merge_save_store" "${NAMING_TMPDIR}/s.json" "$@"
      }

      Describe "When: kv_save is called with no segment"
        It "Then: [Normal] T-LIB-KSSV-51: keeps scalar keys outside the schema with their types"
          When call _save_over '{"step":"init","num":7,"yes":true,"no":false,"nil":null,"str":"keep"}'
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.json")" should equal '{"nil":null,"no":false,"num":7,"step":"req","str":"keep","yes":true}'
        End

        It "Then: [Normal] T-LIB-KSSV-52: keeps nested objects and arrays outside the schema"
          When call _save_over '{"step":"init","modules":{"a/b":{"done":["x",1,null,{"k":false}]}},"list":[],"obj":{}}'
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.json")" should equal '{"list":[],"modules":{"a/b":{"done":["x",1,null,{"k":false}]}},"obj":{},"step":"req"}'
        End

        It "Then: [Normal] T-LIB-KSSV-53: adds a schema key that the file does not have"
          kv_init 'merge_save_store' $'step|init\nlang|sh'
          kv_set 'merge_save_store' 'step' 'req'
          When call _save_over '{"other":1}'
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.json")" should equal '{"lang":"sh","other":1,"step":"req"}'
        End
      End

      Describe "When: kv_save is called with segments"
        It "Then: [Normal] T-LIB-KSSV-54: merges into the object at one segment only"
          When call _save_over '{"step":"top","mod":{"step":"init","extra":[1]},"z":true}' 'mod'
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.json")" should equal '{"mod":{"extra":[1],"step":"req"},"step":"top","z":true}'
        End

        It "Then: [Normal] T-LIB-KSSV-55: merges into the active module at two segments"
          active='ns/m1'
          When call _save_over '{"active":"ns/m1","modules":{"ns/m1":{"step":"init","done":[1]},"ns/m2":{"step":"spec"}}}' modules "$active"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.json")" should equal '{"active":"ns/m1","modules":{"ns/m1":{"done":[1],"step":"req"},"ns/m2":{"step":"spec"}}}'
        End
      End

      Describe "When: kv_save is called with a segment that holds special characters"
        Parameters
          '01' 'dots' 'a.b' '{"a.b":{"step":"init"},"a":{"b":{"step":"init"}}}' '{"a":{"b":{"step":"init"}},"a.b":{"step":"req"}}'
          '02' 'spaces' ' my mod ' '{" my mod ":{"step":"init"}}' '{" my mod ":{"step":"req"}}'
          '03' 'quotes' 'say "it'\''s"' '{"say \"it'\''s\"":{"step":"init"}}' '{"say \"it'\''s\"":{"step":"req"}}'
          '04' 'a dollar sign' '$active' '{"$active":{"step":"init"}}' '{"$active":{"step":"req"}}'
          '05' 'a leading slash' '/usr/bin' '{"/usr/bin":{"step":"init"}}' '{"/usr/bin":{"step":"req"}}'
        End

        It "Then: [Edge] T-LIB-KSSV-56-$1: a segment with $2 is one literal key name"
          When call _save_over "$4" "$3"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.json")" should equal "$5"
        End
      End

      Describe "When: kv_save is called with a segment while jq is missing"
        After "unset jqexe"

        It "Then: [Error] T-LIB-KSSV-57: returns non-0, keeps the file and the store, and leaves no temp file"
          jqexe='deckrd-no-such-jq'
          When call _save_over '{"mod":{"step":"init"},"z":1}' 'mod'
          The status should not equal 0
          The stderr should be present
          The contents of file "${NAMING_TMPDIR}/s.json" should equal '{"mod":{"step":"init"},"z":1}'
          The value "$(kv_get 'merge_save_store' 'step')" should equal "req"
          The value "$(ls -A "${NAMING_TMPDIR}")" should equal "s.json"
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
          kv_save "special_save_store" "${NAMING_TMPDIR}/$2.kv"
          kv_init "special_save_store" $'key1|default'
          kv_load "special_save_store" "${NAMING_TMPDIR}/$2.kv"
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
          '04' 'path backslashes' 'C:\temp\new'
          '05' 'Japanese characters' $'\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e'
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
            The contents of file "${NAMING_TMPDIR}/slash.json" should equal '{"key1":"/usr/bin/env"}'
            The value "$(kv_get 'slash_save_store' 'key1')" should equal "/usr/bin/env"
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
      End
    End

    Describe "Given: an empty-string value is set"
      Before "setup_tmpdir; kv_init 'empty_save_store' 'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save / kv_load is called"
        It "Then: [Edge] T-LIB-KSSV-11: the schema default is loaded instead of the empty string"
          When call _round_trip_key1 "empty_save_store" '' "${NAMING_TMPDIR}/empty"
          The status should equal 0
          The contents of file "${NAMING_TMPDIR}/empty.json" should equal '{"key1":""}'
          The value "$(kv_get "empty_save_store" "key1")" should equal "default"
        End
      End
    End

    Describe "Given: a store with a and b set and an existing keep.kv"
      _setup_fail_store() {
        setup_tmpdir
        _init_ab_store 'fail_store'
        printf '%s' '{"a":"OLD"}' > "${NAMING_TMPDIR}/keep.kv"
      }
      Before "_setup_fail_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called on a new path"
        It "Then: [Normal] T-LIB-KSSV-14: returns 0 and writes the compact JSON"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/new.kv"
          The status should equal 0
          The value "$(_sorted_json "${NAMING_TMPDIR}/new.kv")" should equal '{"a":"1","b":"2"}'
        End
      End

      Describe "When: kv_save is called over the existing file"
        It "Then: [Normal] T-LIB-KSSV-15: returns 0 and overwrites the schema key values"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 0
          The value "$(_sorted_json "${NAMING_TMPDIR}/keep.kv")" should equal '{"a":"1","b":"2"}'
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
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 0
          The contents of file "${NAMING_TMPDIR}/beside.arg" should equal "${NAMING_TMPDIR}/keep.kv"
          The value "$(_sorted_json "${NAMING_TMPDIR}/keep.kv")" should equal '{"a":"1","b":"2"}'
          The path "${NAMING_TMPDIR}/keep.kv.spy" should not be exist
        End
      End

      Describe "When: kv_save is called while make_temp_beside fails"
        It "Then: [Error] T-LIB-KSSV-40: returns 1, keeps the existing file, and leaves no temp file"
          # shellcheck disable=SC2329  # shadows make_temp_beside for this example
          make_temp_beside() { return 1; }
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: failed to write file '${NAMING_TMPDIR}/keep.kv'"
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End

        It "Then: [Error] T-LIB-KSSV-43: returns 1, keeps the existing file and leaves no temp file when mv fails"
          # shellcheck disable=SC2329  # shadows mv for this example
          mv() { return 1; }
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: failed to write file '${NAMING_TMPDIR}/keep.kv'"
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End

        It "Then: [Error] T-LIB-KSSV-27: returns 1 and keeps the existing file when cat of it fails after valid JSON"
          set +o pipefail # the library must not rely on the caller's options
          # shellcheck disable=SC2329  # shadows cat for this example
          cat() {
            command cat "$@"
            echo 'deckrd: read error' >&2
            return 1
          }
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 1
          The stderr should equal "deckrd: read error"$'\n'"Error: kv_save: failed to write file '${NAMING_TMPDIR}/keep.kv'"
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End

        It "Then: [Error] T-LIB-KSSV-84: names jq when it is broken in the final merge"
          _break_jq 'input as $old' '-n 1'
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: 'jq' failed while checking file '${NAMING_TMPDIR}/keep.kv'"
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End

        It "Then: [Error] T-LIB-KSSV-85: names jq when it is broken in the last step of the serialization"
          _break_jq '-c .' '-n 1'
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: 'jq' failed while checking file '${NAMING_TMPDIR}/keep.kv'"
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End

        It "Then: [Error] T-LIB-KSSV-44: returns 1 and keeps the parent when the parent of the target is a file"
          printf '%s' 'plain' > "${NAMING_TMPDIR}/parent"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/parent/state"
          The status should equal 1
          The stderr should be present
          The contents of file "${NAMING_TMPDIR}/parent" should equal "plain"
        End

        It "Then: [Error] T-LIB-KSSV-45: returns 1 and keeps the link when the .kv path is a dangling symlink"
          Skip if "dangling symbolic links are not supported on this host" dangling_symlink_unsupported
          put_symlink "${NAMING_TMPDIR}/missing" "${NAMING_TMPDIR}/dangling.kv"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/dangling.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: not a regular file '${NAMING_TMPDIR}/dangling.kv'"
          The path "${NAMING_TMPDIR}/dangling.kv" should be symlink
          The path "${NAMING_TMPDIR}/missing" should not be exist
        End
      End

      Describe "When: kv_save is called while jq fails"
        After "unset jqexe"

        It "Then: [Error] T-LIB-KSSV-16: returns non-0 and keeps the existing file when jq is missing"
          jqexe='deckrd-no-such-jq'
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should not equal 0
          The stderr should be defined
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
        End
      End

      Describe "When: kv_save is called while jq fails on one call"
        After "unset jqexe"

        Parameters
          '01' 'the first call' 1
          '02' 'a call mid-loop' 4
          '03' 'the compacting call' 5
          '04' 'the merge call' 6
          '05' 'the path check call' 2
          '06' 'the first key call' 3
        End

        It "Then: [Error] T-LIB-KSSV-17-$1: returns non-0 and keeps the existing file when jq fails on $2"
          _jq_fail_call=$3
          jqexe=_jq_fail_on_call
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should not equal 0
          The stderr should be defined
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End
      End

      Describe "When: kv_save is called while jq fails in other ways"
        After "unset jqexe"

        It "Then: [Edge] T-LIB-KSSV-21: returns non-0 and does not create the file when there is no existing file"
          _jq_fail_call=2
          jqexe=_jq_fail_on_call
          When call kv_save "fail_store" "${NAMING_TMPDIR}/none.kv"
          The status should not equal 0
          The stderr should start with "Error: kv_save: jq failed to add key "
          The path "${NAMING_TMPDIR}/none.kv" should not be exist
        End
      End

      Describe "When: kv_save is called with a value of 3,000,000 bytes"
        It "Then: [Edge] T-LIB-KSSV-20: the value is saved in full and the outside values are kept"
          printf '%s' '{"a":"OLD","keep":"OUT"}' > "${NAMING_TMPDIR}/keep.kv"
          kv_set 'fail_store' 'a' "$(head -c 3000000 /dev/zero | tr '\0' x)"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(jq '. == {a: ("x" * 3000000), b: "2", keep: "OUT"}' "${NAMING_TMPDIR}/keep.kv" | tr -d '\r')" should equal true
          The value "$(_dir_listing)" should equal "keep.kv"
        End
      End

      Describe "When: kv_save is called while the command that feeds a value to jq fails"
        It "Then: [Error] T-LIB-KSSV-98: returns 1 and keeps the existing file when printing a plain value fails"
          set +o pipefail # the library must not rely on the caller's options
          kv_set 'fail_store' 'a' 'deckrd-secret'
          _break_printf 'deckrd-secret'

          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: 'printf' failed while checking file '${NAMING_TMPDIR}/keep.kv'"
          The contents of file "${NAMING_TMPDIR}/keep.kv" should equal '{"a":"OLD"}'
          The value "$(_dir_listing)" should equal "keep.kv"
        End
      End

      # _save_failing_each_jq_call - Count the jq calls of a successful kv_save, then fail each of them in turn
      #
      # The store is a plain key a and a ':json' key b. The file is put back before every run.
      #
      # @arg $1 string Target file, existing or missing
      # @stdout "call N" for each failing call N after which kv_save returned 0 or the directory or the file
      #         differs from before, then "<count> calls"
      _save_failing_each_jq_call() {
        local file="$1" content='' total n status
        kv_init 'each_call_store' $'a\nb:json'
        kv_set 'each_call_store' 'a' '1'
        kv_set 'each_call_store' 'b' '[2]'
        [[ ! -f $file ]] || content="$(< "$file")"
        local before
        before="$(_dir_listing)"
        jqexe=_jq_fail_on_call
        _jq_fail_call=0
        kv_save 'each_call_store' "$file" || return
        total="$(< "${NAMING_TMPDIR}/jq.count")"
        for ((n = 1; n <= total; n++)); do
          rm -f "${NAMING_TMPDIR}/jq.count" "$file"
          [[ -z $content ]] || printf '%s' "$content" > "$file"
          _jq_fail_call=$n
          status=0
          kv_save 'each_call_store' "$file" 2> /dev/null || status=$?
          if ((status == 0)) || [[ $(_dir_listing) != "$before" ]] ||
            { [[ -n $content ]] && [[ $(< "$file") != "$content" ]]; }; then
            echo "call $n"
          fi
        done
        echo "$total calls"
      }

      Describe "When: kv_save is called with each jq call failing in turn over the existing file"
        After "unset jqexe"

        It "Then: [Error] T-LIB-KSSV-29: every failing call returns non-0, keeps the file and leaves no temp file"
          When call _save_failing_each_jq_call "${NAMING_TMPDIR}/keep.kv"
          The status should equal 0
          The output should equal "6 calls"
        End
      End

      Describe "When: kv_save is called with each jq call failing in turn on a missing file"
        After "unset jqexe"

        It "Then: [Edge] T-LIB-KSSV-30: every failing call returns non-0 and creates neither the file nor a temp file"
          When call _save_failing_each_jq_call "${NAMING_TMPDIR}/none.json"
          The status should equal 0
          The output should equal "4 calls"
        End
      End

      Describe "When: kv_save succeeds over the existing file"
        It "Then: [Edge] T-LIB-KSSV-23: leaves no temp file in the directory"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep.kv"
          The status should equal 0
          The value "$(_dir_listing)" should equal "keep.kv"
        End
      End

      Describe "When: kv_save is called and the .kv path is a directory"
        It "Then: [Error] T-LIB-KSSV-24: returns 1, prints 'Error: kv_save:' and creates nothing inside or beside it"
          mkdir "${NAMING_TMPDIR}/dir.kv"
          When call kv_save "fail_store" "${NAMING_TMPDIR}/dir.kv"
          The status should equal 1
          The stderr should include "Error: kv_save:"
          The value "$(ls -A "${NAMING_TMPDIR}/dir.kv")" should equal ""
          The value "$(_dir_listing)" should equal $'dir.kv\nkeep.kv'
        End
      End
    End

    Describe "Given: a path that is a symlink to a regular file"
      # _link - Create the symlink links/<name>.json in the temp directory
      #
      # @arg $1 string Link name without the .json extension
      # @arg $2 string Link target, stored as given
      _link() {
        MSYS=winsymlinks:nativestrict ln -s "$2" "${NAMING_TMPDIR}/links/$1.json"
      }

      _setup_link_store() {
        _setup_data_tmpdir
        mkdir "${NAMING_TMPDIR}/links"
        printf '%s' '{"key1":"old","extra":{"n":1,"list":[1,2]}}' > "${NAMING_TMPDIR}/data/real.kv"
        _init_saved_store 'link_save_store'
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
          Skip if "symbolic links are not supported on this host" symlink_unsupported

          It "[Normal] T-LIB-KSSV-32: an absolute link to a file in another directory is kept and its target updated"
            _link state "${NAMING_TMPDIR}/data/real.kv"
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state.json"
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.json" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal '{"key1":"saved_val","extra":{"n":1,"list":[1,2]}}'
          End

          It "[Normal] T-LIB-KSSV-33: the temp file is created next to the link target and moved onto the target"
            mv() {
              printf '%s\n' "$2" > "${NAMING_TMPDIR}/mv.src"
              printf '%s\n' "$3" > "${NAMING_TMPDIR}/mv.dest"
              command mv "$@"
            }
            _link state "${NAMING_TMPDIR}/data/real.kv"
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state.json"
            The status should equal 0
            The contents of file "${NAMING_TMPDIR}/mv.src" should match pattern "${NAMING_TMPDIR}/data/real.kv.tmp.??????"
            The contents of file "${NAMING_TMPDIR}/mv.dest" should equal "${NAMING_TMPDIR}/data/real.kv"
          End

          It "[Edge] T-LIB-KSSV-34: a relative link target is resolved against the directory of the link"
            _link state '../data/real.kv'
            When call _save_from_other_dir "link_save_store" "${NAMING_TMPDIR}/links/state.json"
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.json" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal '{"key1":"saved_val","extra":{"n":1,"list":[1,2]}}'
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "real.kv"
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal "state.json"
          End

          It "[Edge] T-LIB-KSSV-35: a two-level link chain is resolved to the final regular file"
            _link mid '../data/real.kv'
            _link state 'mid.json'
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state.json"
            The status should equal 0
            The stderr should equal ""
            The path "${NAMING_TMPDIR}/links/state.json" should be symlink
            The path "${NAMING_TMPDIR}/links/mid.json" should be symlink
            The contents of file "${NAMING_TMPDIR}/data/real.kv" should equal '{"key1":"saved_val","extra":{"n":1,"list":[1,2]}}'
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "real.kv"
          End
        End
      End

      Describe "When: kv_save is called while readlink fails"
        # _data_state - Print the content of data/real.kv and the listing of data/ as "content;listing"
        _data_state() {
          printf '%s;%s' "$(< "${NAMING_TMPDIR}/data/real.kv")" "$(ls -A "${NAMING_TMPDIR}/data")"
        }

        Describe "Then: [N-065-02] - the save is rejected and nothing is changed"
          Skip if "symbolic links are not supported on this host" symlink_unsupported

          It "[Error] T-LIB-KSSV-36: a failure on a single-level link returns 1, prints 'Error: kv_save:' and leaves no temp file"
            readlink() { return 1; }
            _link state "${NAMING_TMPDIR}/data/real.kv"
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state.json"
            The status should equal 1
            The stderr should include "Error: kv_save:"
            The path "${NAMING_TMPDIR}/links/state.json" should be symlink
            The value "$(_data_state)" should equal '{"key1":"old","extra":{"n":1,"list":[1,2]}};real.kv'
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal "state.json"
          End

          It "[Edge] T-LIB-KSSV-37: a failure on the second link of a chain returns 1, prints 'Error: kv_save:' and leaves no temp file"
            readlink() {
              [[ $1 == */links/mid.json ]] && return 1
              command readlink "$@"
            }
            _link mid '../data/real.kv'
            _link state 'mid.json'
            When call kv_save "link_save_store" "${NAMING_TMPDIR}/links/state.json"
            The status should equal 1
            The stderr should include "Error: kv_save:"
            The path "${NAMING_TMPDIR}/links/state.json" should be symlink
            The path "${NAMING_TMPDIR}/links/mid.json" should be symlink
            The value "$(_data_state)" should equal '{"key1":"old","extra":{"n":1,"list":[1,2]}};real.kv'
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal $'mid.json\nstate.json'
          End
        End
      End
    End

    # _setup_path_store - Set up a temp directory with data/ and a store whose name is "new"
    _setup_path_store() {
      _setup_data_tmpdir
      kv_init 'path_save_store' 'name|default'
      kv_set 'path_save_store' 'name' 'new'
    }

    # _save_path - Write a text to data/session.json (and keep a copy beside data/) and run kv_save over it
    #
    # @arg $1 string Text of the existing file
    # @arg $@ string Segments
    _save_path() {
      printf '%s\n' "$1" > "${NAMING_TMPDIR}/data/session.json"
      shift
      _snapshot_and_save "path_save_store" "${NAMING_TMPDIR}/data/session.json" "$@"
    }

    Describe "Given: a store with name set and a file in its own directory"
      Before "_setup_path_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called on an empty object at the path"
        It "Then: [Normal] T-LIB-KSSV-58: saves into the empty object and keeps the other values"
          When call _save_path '{"keep":1,"modules":{"m1":{}}}' modules m1
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/data/session.json")" should equal '{"keep":1,"modules":{"m1":{"name":"new"}}}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End

      Describe "When: kv_save is called with segments that do not exist in the file"
        Parameters
          '01' 'one missing segment' '{"keep":[1],"modules":{"other":{"name":"a"}}}' 'modules new' '{"keep":[1],"modules":{"new":{"name":"new"},"other":{"name":"a"}}}'
          '02' 'several missing levels' '{"keep":1}' 'a b c' '{"a":{"b":{"c":{"name":"new"}}},"keep":1}'
        End

        It "Then: [Normal] T-LIB-KSSV-69-$1: $2 is created and the other values are kept"
          When call _save_path "$3" $4
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/data/session.json")" should equal "$5"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End

      Describe "When: kv_save is called with segments on a missing file"
        Parameters
          '01' 'a missing file' 'data/new.json'
          '02' 'a file under missing parent directories' 'newdir/sub/session.json'
        End

        It "Then: [Edge] T-LIB-KSSV-70-$1: $2 is created with the objects along the path"
          When call kv_save "path_save_store" "${NAMING_TMPDIR}/$3" modules m1
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/$3")" should equal '{"modules":{"m1":{"name":"new"}}}'
        End
      End
    End

    Describe "Given: a store with name set and a non-object value in the file"
      Before "_setup_path_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called with segments that reach the value"
        Parameters
          '01' 'a string at the path' '{"modules":{"m1":"abc"}}' 'modules m1'
          '02' 'a number at the path' '{"modules":{"m1":42}}' 'modules m1'
          '03' 'an array at the path' '{"modules":{"m1":[{"name":"old"}]}}' 'modules m1'
          '04' 'false at the path' '{"modules":{"m1":false}}' 'modules m1'
          '05' 'null at the path' '{"modules":{"m1":null}}' 'modules m1'
          '06' 'a string at the second of three segments' '{"a":{"b":"abc"}}' 'a b c'
          '07' 'an array with the next segment "0"' '{"modules":[{"name":"old"}]}' 'modules 0'
          '08' 'null at an intermediate segment' '{"modules":null}' 'modules m1'
          '09' 'false at an intermediate segment' '{"modules":false}' 'modules m1'
        End

        It "Then: [Error] T-LIB-KSSV-59-$1: $2 returns 1 and changes nothing"
          When call _save_path "$3" $4
          The status should equal 1
          The stderr should include "Error: kv_save:"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/session.json"
          The value "$(kv_get 'path_save_store' 'name')" should equal "new"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End
    End

    Describe "Given: a store with a and b set and an existing file with bad content"
      _setup_bad_file_store() {
        _setup_data_tmpdir
        _init_ab_store 'bad_file_store'
      }
      Before "_setup_bad_file_store"
      After "teardown_tmpdir"

      # _save_bytes - Write bytes to data/session.json (and keep a copy beside data/) and run kv_save over it
      #
      # @arg $1 string Content of the existing file, with printf "%b" escapes
      _save_bytes() {
        printf '%b' "$1" > "${NAMING_TMPDIR}/data/session.json"
        _snapshot_and_save "bad_file_store" "${NAMING_TMPDIR}/data/session.json"
      }

      Describe "When: kv_save is called"
        Parameters
          '01' 'invalid JSON' '{"a":' 'invalid JSON file'
          '02' 'a top-level array' '[1,2]' 'JSON array on the path is not an object'
          '03' 'two JSON values' '{"a":"x"} {"a":"y"}' 'more than one JSON value in file'
          '04' 'no bytes' '' 'no JSON content in file'
          '05' 'only whitespace' '  \t\n\n' 'no JSON content in file'
          '06' 'a top-level null' 'null' 'JSON null on the path is not an object'
          '07' 'NaN, -Infinity and a leading zero outside the schema' '{"o":NaN,"n":-Infinity,"z":007}' 'invalid JSON file'
          '08' 'a plus sign nested outside the path' '{"x":{"y":[+1]},"a":"1"}' 'invalid JSON file'
          '09' 'a number split by a NUL byte' '{"o":1\x002}' 'invalid JSON file'
          '11' 'Shift_JIS bytes in a string' '{"o":"\x82\xa0"}' 'invalid UTF-8 in file'
          '12' 'a UTF-8 encoded surrogate in a key' '{"\xed\xa0\x80":1}' 'invalid UTF-8 in file'
          '13' 'a code point above U+10FFFF (F4 90 80 80)' '{"o":"\xf4\x90\x80\x80"}' 'invalid UTF-8 in file'
        End

        It "Then: [Error] T-LIB-KSSV-60-$1: a file with $2 returns 1 and changes nothing"
          When call _save_bytes "$3"
          The status should equal 1
          The stderr should start with "Error: kv_save: $4"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/session.json"
          The value "$(_sorted_kv_all 'bad_file_store')" should equal $'a=1\nb=2'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End
    End

    Describe "Given: an existing valid file"
      _setup_valid_file_store() {
        _setup_data_tmpdir
        kv_init 'valid_file_store' 'k'
        kv_set 'valid_file_store' 'k' 'v'
      }
      Before "_setup_valid_file_store"
      After "teardown_tmpdir"

      # _save_over - Write bytes to data/session.json and run kv_save over it
      #
      # @arg $1 string Content of the existing file, with printf "%b" escapes
      _save_over() {
        printf '%b' "$1" > "${NAMING_TMPDIR}/data/session.json"
        kv_save 'valid_file_store' "${NAMING_TMPDIR}/data/session.json"
      }

      Describe "When: kv_save is called"
        Parameters
          '02' 'non-ASCII UTF-8' '{"名前":"日本語 é 🙂"}' '{"名前":"日本語 é 🙂","k":"v"}'
          '04' 'every form of JSON number' '{"a":[0,-0,10,1.5,1e+5,-2.5E-3]}' '{"a":[0,-0,10,1.5,1E+5,-0.0025],"k":"v"}'
          '05' 'loose literal text inside strings' '{"a":"NaN, -Infinity, +1 .5 1. 01","b":"\\"nan\\""}' '{"a":"NaN, -Infinity, +1 .5 1. 01","b":"\"nan\"","k":"v"}'
          '06' 'escaped CR and BOM text inside strings' '{"a":"x\\r\\ny","b":"\\ufeff"}' $'{"a":"x\\r\\ny","b":"\xef\xbb\xbf","k":"v"}'
        End

        It "Then: [Normal] T-LIB-KSSV-73-$1: a file with $2 is saved and its content kept"
          When call _save_over "$3"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/data/session.json" should equal "$4"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End
    End

    Describe "Given: an existing file with CR bytes outside strings or newline escapes inside them"
      _setup_newline_file_store() {
        _setup_data_tmpdir
        _init_ab_store 'newline_file_store'
      }
      Before "_setup_newline_file_store"
      After "teardown_tmpdir"

      # _save_newline_bytes - Write bytes to data/session.json and run kv_save over it
      #
      # @arg $1 string Content of the existing file, with printf "%b" escapes
      _save_newline_bytes() {
        printf '%b' "$1" > "${NAMING_TMPDIR}/data/session.json"
        kv_save 'newline_file_store' "${NAMING_TMPDIR}/data/session.json"
      }

      Describe "When: kv_save is called"
        Describe "Then: [N-130-01] - the store is merged and the file is written without CR"
          # Parameters: id, description, file content (printf %b)
          Parameters
            '01' 'CRLF line endings' '{\r\n"a":0,\r\n"b":0,\r\n"c":3\r\n}\r\n'
            '02' 'a lone CR as whitespace' '{"a":0,\r"b":0,\r"c":3}'
          End

          It "[Normal] T-LIB-KSSV-76-$1: a file with $2 is merged into"
            When call _save_newline_bytes "$3"
            The status should equal 0
            The stderr should equal ""
            # cmp, not a string comparison: Git Bash can drop CR bytes in a command substitution
            Assert cmp -s "${NAMING_TMPDIR}/data/session.json" <(printf '{"a":"1","b":"2","c":3}\n')
          End
        End

        Describe "Then: [N-130-01] - escapes of a string outside the store are kept"
          It "[Normal] T-LIB-KSSV-77: the escapes \\n and \\r are written back as escapes"
            # _save_newline_bytes reads "%b" escapes, so the backslashes are doubled
            When call _save_newline_bytes '{"a":0,"b":0,"c":"x\\ny\\r"}'
            The status should equal 0
            The stderr should equal ""
            Assert cmp -s "${NAMING_TMPDIR}/data/session.json" <(printf '%s\n' '{"a":"1","b":"2","c":"x\ny\r"}')
          End
        End
      End
    End

    Describe "Given: an existing file with a BOM or a raw newline inside a string"
      _setup_rejected_file_store() {
        _setup_data_tmpdir
        _init_ab_store 'rejected_file_store'
      }
      Before "_setup_rejected_file_store"
      After "teardown_tmpdir"

      # _save_rejected_bytes - Write bytes to data/session.json (and keep a copy beside data/) and run kv_save over it
      #
      # @arg $1 string Content of the existing file, with printf "%b" escapes
      _save_rejected_bytes() {
        printf '%b' "$1" > "${NAMING_TMPDIR}/data/session.json"
        _snapshot_and_save "rejected_file_store" "${NAMING_TMPDIR}/data/session.json"
      }

      Describe "When: kv_save is called"
        Parameters
          '01' 'a UTF-8 BOM' '\xef\xbb\xbf{"a":1}' "invalid JSON file '@F@'"
          '03' 'a raw CR inside a string' '{"a":"x\ry"}' "invalid JSON file '@F@'"
          '05' 'a raw LF inside a string' '{"a":"x\ny"}' "invalid JSON file '@F@'"
          '04' 'a UTF-8 BOM and NaN' '\xef\xbb\xbf{"o":NaN}' "invalid JSON file '@F@'"
        End

        It "Then: [Error] T-LIB-KSSV-74-$1: a file with $2 returns 1 and changes nothing"
          When call _save_rejected_bytes "$3"
          The status should equal 1
          The stderr should equal "Error: kv_save: ${4//@F@/${NAMING_TMPDIR}/data/session.json}"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/session.json"
          The value "$(_sorted_kv_all 'rejected_file_store')" should equal $'a=1\nb=2'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End
    End

    Describe "Given: a jq that ends its lines with CRLF"
      _setup_crlf_jq_store() {
        _setup_data_tmpdir
        _init_ab_store 'crlf_jq_store'
      }
      Before "_setup_crlf_jq_store"
      After "unset jqexe; teardown_tmpdir"

      # _jq_crlf - Run jq and end each output line with CRLF, as a native Windows jq does
      _jq_crlf() (
        set -o pipefail
        jq "$@" | sed 's/$/\r/'
      )

      Describe "When: kv_save is called"
        It "Then: [Edge] T-LIB-KSSV-75: the file has no CR byte and kv_load reads it"
          jqexe=_jq_crlf
          kv_save 'crlf_jq_store' "${NAMING_TMPDIR}/data/session.json"
          When call kv_load 'crlf_jq_store' "${NAMING_TMPDIR}/data/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(tr -dc '\r' < "${NAMING_TMPDIR}/data/session.json" | wc -c)" should equal 0
        End

        It "Then: [Edge] T-LIB-KSSV-95: a ':json' value is written with LF line endings only"
          jqexe=_jq_crlf
          kv_init 'crlf_json_store' 'k:json'
          kv_set 'crlf_json_store' 'k' '{"a":[1,2]}'
          When call kv_save "crlf_json_store" "${NAMING_TMPDIR}/data/j.json"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/data/j.json" should equal '{"k":{"a":[1,2]}}'
          The value "$(_count_cr "${NAMING_TMPDIR}/data/j.json")" should equal 0
        End
      End
    End

    Describe "Given: a plain key holding an array or object in the file"
      _setup_plain_over_store() {
        _setup_data_tmpdir
        kv_init 'plain_over_store' $'name|\nrole|guest'
        kv_set 'plain_over_store' 'name' 'alice'
      }
      Before "_setup_plain_over_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        Parameters
          '01' 'a non-empty array' '["a","b"]'
          '02' 'a non-empty object' '{"first":"a"}'
          '03' 'an empty array' '[]'
          '04' 'an empty object' '{}'
        End

        It "Then: [Normal] T-LIB-KSSV-72-$1: $2 is overwritten and the other content is kept"
          printf '{"name":%s,"role":"admin","extra":{"n":1,"l":[true,null]}}' "$3" > "${NAMING_TMPDIR}/data/session.json"
          When call kv_save "plain_over_store" "${NAMING_TMPDIR}/data/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/data/session.json")" should equal '{"extra":{"l":[true,null],"n":1},"name":"alice","role":"guest"}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "session.json"
        End
      End
    End

    Describe "Given: plain values and a jq that records its arguments"
      Before "setup_tmpdir; kv_init 'record_save_store' 'k'; kv_set 'record_save_store' 'k' 'hello world'"
      After "unset jqexe; teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-86: no jq argument holds the value"
          jqexe=_jq_record_args
          When call kv_save "record_save_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal '{"k":"hello world"}'
          Assert _jq_args_lack 'hello world'
        End
      End
    End

    Describe "Given: two plain values and an existing file"
      _setup_stdin_merge_store() {
        setup_tmpdir
        printf '%s\n' '{"keep":1}' > "${NAMING_TMPDIR}/s.kv"
        kv_init 'stdin_merge_store' $'a|\nb|'
        kv_set 'stdin_merge_store' 'a' 'alpha'
        kv_set 'stdin_merge_store' 'b' 'beta'
      }
      Before "_setup_stdin_merge_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-87: both values are merged into the file"
          When call kv_save "stdin_merge_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.kv")" should equal '{"a":"alpha","b":"beta","keep":1}'
        End
      End
    End

    Describe "Given: a plain key and a value that must be written as it is"
      Before "setup_tmpdir; kv_init 'literal_save_store' 'k'"
      After "teardown_tmpdir"

      # _save_literal - Set k and run kv_save on s.kv
      #
      # @arg $1 string Value of k
      _save_literal() {
        kv_set 'literal_save_store' 'k' "$1"
        kv_save 'literal_save_store' "${NAMING_TMPDIR}/s.kv"
      }

      Describe "When: kv_save is called"
        Parameters
          '01' 'a leading newline' $'\nabc' '{"k":"\nabc"}'
          '02' 'a trailing newline' $'abc\n' '{"k":"abc\n"}'
          '03' 'a run of newlines' $'a\n\nb' '{"k":"a\n\nb"}'
          '04' 'a tab' $'a\tb' '{"k":"a\tb"}'
          '05' 'text with backslashes' 'C:\temp\n' '{"k":"C:\\temp\\n"}'
          '06' 'a leading hyphen' '-n' '{"k":"-n"}'
          '07' 'a leading slash' '/usr/bin/env' '{"k":"/usr/bin/env"}'
          '08' 'JSON-looking text' '{"a":1}' '{"k":"{\"a\":1}"}'
          '09' 'an empty string' '' '{"k":""}'
          '10' 'a leading BOM' $'\xef\xbb\xbfabc' $'{"k":"\xef\xbb\xbfabc"}'
        End

        It "Then: [Edge] T-LIB-KSSV-88-$1: $2 is written exactly, in a file with LF line endings"
          When call _save_literal "$3"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal "$4"
          The value "$(_count_cr "${NAMING_TMPDIR}/s.kv")" should equal 0
          The value "$(tail -c 1 "${NAMING_TMPDIR}/s.kv" | wc -l)" should equal 1
        End
      End
    End

    Describe "Given: a value holding the byte 0x1A, where a native Windows jq ends its standard input"
      Before "setup_tmpdir; kv_init 'ctrlz_save_store' 'k'; kv_set 'ctrlz_save_store' 'k' \$'ab\\x1acd\\x1a'"
      After "unset jqexe; teardown_tmpdir"

      # _jq_stdin_lacks_ctrlz - Succeed if jq input was recorded and holds no byte 0x1A
      _jq_stdin_lacks_ctrlz() {
        [[ -s ${NAMING_TMPDIR}/jq.stdin ]] && ! LC_ALL=C grep -q $'\x1a' "${NAMING_TMPDIR}/jq.stdin"
      }

      Describe "When: kv_save is called"
        It "Then: [Edge] T-LIB-KSSV-89: the whole value is written and no raw 0x1A reaches jq"
          jqexe=_jq_record_stdin
          When call kv_save "ctrlz_save_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal '{"k":"ab\u001acd\u001a"}'
          Assert _jq_stdin_lacks_ctrlz
        End
      End
    End

    Describe "Given: a store with a ':json' key"
      _setup_json_store() {
        setup_tmpdir
        kv_init 'json_save_store' 'k:json'
      }
      Before "_setup_json_store"
      After "teardown_tmpdir"

      # _save_json - Set k and run kv_save on s.kv
      #
      # @arg $1 string Value of k
      _save_json() {
        kv_set 'json_save_store' 'k' "$1"
        kv_save 'json_save_store' "${NAMING_TMPDIR}/s.kv"
      }

      Describe "When: kv_save is called with one JSON value in k"
        After "unset jqexe"

        Parameters
          '01' 'an array' '[1,2]' '{"k":[1,2]}'
          '02' 'an object' '{"a":1}' '{"k":{"a":1}}'
          '03' 'a number' '42' '{"k":42}'
          '04' 'a boolean' 'false' '{"k":false}'
          '05' 'the text null' 'null' '{"k":null}'
          '06' 'a string in JSON form' '"abc"' '{"k":"abc"}'
          '07' 'the JSON string "null"' '"null"' '{"k":"null"}'
          '08' 'the JSON empty string' '""' '{"k":""}'
          '09' 'a string naming NaN and Infinity' '"NaN, -Infinity"' '{"k":"NaN, -Infinity"}'
          '10' 'such words in a key and after an escaped quote' '{"inf":"say \"nan\""}' '{"k":{"inf":"say \"nan\""}}'
          '11' 'a string holding loose number text' '["+1 .5 1. 01","\"[01]"]' '{"k":["+1 .5 1. 01","\"[01]"]}'
          '12' 'every form of JSON number' '[0,-0,10,1.5,1e+5,-2.5E-3]' '{"k":[0,-0,10,1.5,1E+5,-0.0025]}'
          '13' 'nested true, false and null' '{ "a" : [ true , false,null ] }' '{"k":{"a":[true,false,null]}}'
          '14' 'an array of slash-leading strings' '["/usr/bin/env","//x","p=/tmp"]' '{"k":["/usr/bin/env","//x","p=/tmp"]}'
        End

        It "Then: [Normal] T-LIB-KSSV-61-$1: $2 is written with its JSON type and is no jq argument"
          jqexe=_jq_record_args
          When call _save_json "$3"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal "$4"
          Assert _jq_args_lack "$3" -x
        End
      End

      Describe "When: kv_save is called with one JSON value surrounded by whitespace and a jq that records its arguments"
        After "unset jqexe"

        It "Then: [Edge] T-LIB-KSSV-92: the value is written without the whitespace and is no jq argument"
          jqexe=_jq_record_args
          When call _save_json $' \t\r\n{"a":[1,2]}\r\n\t '
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal '{"k":{"a":[1,2]}}'
          The value "$(_count_cr "${NAMING_TMPDIR}/s.kv")" should equal 0
          Assert _jq_args_lack '{"a":[1,2]}'
        End
      End
    End

    Describe "Given: two ':json' keys beside a plain key and a jq that records its arguments"
      _setup_mixed_json_store() {
        setup_tmpdir
        kv_init 'mixed_json_store' $'a:json\nb:json\np'
        kv_set 'mixed_json_store' 'a' '[1]'
        kv_set 'mixed_json_store' 'b' '{"x":2}'
        kv_set 'mixed_json_store' 'p' '[3]'
      }
      Before "_setup_mixed_json_store"
      After "unset jqexe; teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-91: each value is written under its own key and no ':json' value is a jq argument"
          jqexe=_jq_record_args
          When call kv_save "mixed_json_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.kv")" should equal '{"a":[1],"b":{"x":2},"p":"[3]"}'
          Assert _jq_args_lack '[1]'
          Assert _jq_args_lack '{"x":2}'
        End
      End
    End

    Describe "Given: an empty ':json' key beside a set one and an existing file"
      _setup_two_json_store() {
        setup_tmpdir
        printf '%s\n' '{"k":[9]}' > "${NAMING_TMPDIR}/s.kv"
        kv_init 'two_json_store' $'j:json\nk:json'
        kv_set 'two_json_store' 'j' '[1]'
        kv_set 'two_json_store' 'k' ''
      }
      Before "_setup_two_json_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Edge] T-LIB-KSSV-94: the set key is written and the empty one keeps the file value"
          When call kv_save "two_json_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/s.kv")" should equal '{"j":[1],"k":[9]}'
        End
      End
    End

    Describe "Given: a store with a plain key holding JSON-looking text"
      Before "setup_tmpdir; kv_init 'plain_save_store' 'k'; kv_set 'plain_save_store' 'k' '[1,2]'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-62: the value is written as a string"
          When call kv_save "plain_save_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal '{"k":"[1,2]"}'
        End
      End
    End

    Describe "Given: a store with a ':json' key and an existing file"
      _setup_bad_value_store() {
        _setup_data_tmpdir
        printf '%s\n' '{"k":"OLD"}' > "${NAMING_TMPDIR}/data/s.kv"
        cp "${NAMING_TMPDIR}/data/s.kv" "${NAMING_TMPDIR}/orig"
        kv_init 'bad_value_store' 'k:json'
      }
      Before "_setup_bad_value_store"
      After "teardown_tmpdir"

      # _save_bad_value - Set k and run kv_save over data/s.kv
      #
      # @arg $1 string Value of k
      _save_bad_value() {
        kv_set 'bad_value_store' 'k' "$1"
        kv_save 'bad_value_store' "${NAMING_TMPDIR}/data/s.kv"
      }

      Describe "When: kv_save is called with a value that is not exactly one JSON value"
        Parameters
          '01' 'invalid JSON text' 'abc'
          '02' 'two JSON values' '1 2'
          '03' 'only whitespace' '  '
          '04' 'a truncated JSON value' '[1,'
          '05' 'NaN' 'NaN'
          '06' 'Infinity' 'Infinity'
          '07' '-Infinity' '-Infinity'
          '08' 'NaN nested in an array' '[NaN]'
          '09' 'Infinity after a string in an object' '{"a":"x\"","b":inf}'
          '10' 'a number with a plus sign' '+1'
          '11' 'a number without an integer part' '.5'
          '12' 'a number ending with a point' '1.'
          '13' 'a number with a leading zero' '01'
          '14' 'a leading zero nested in an array' '[01]'
          '15' 'a number without an integer part in an object' '{"a":.5}'
          '16' 'a stray bracket after a value' '[1] ]'
          '17' 'two values on two lines' $'1\n2'
          '18' 'a raw control byte inside a string' $'"a\x01b"'
        End

        It "Then: [Error] T-LIB-KSSV-63-$1: $2 returns 1 and changes nothing"
          When call _save_bad_value "$3"
          The status should equal 1
          The stderr should equal "Error: kv_save: value of key 'k' is not one JSON value"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/s.kv"
          The value "$(kv_get 'bad_value_store' 'k')" should equal "$3"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End
      End

      Describe "When: kv_save is called with an invalid value on a missing file"
        Parameters
          '01' 'text that the literal check rejects' 'abc'
          '02' 'two values that only jq rejects' '1 2'
        End

        It "Then: [Edge] T-LIB-KSSV-68-$1: $2 returns 1 and creates neither the file nor a temp file"
          rm "${NAMING_TMPDIR}/data/s.kv"
          When call _save_bad_value "$3"
          The status should equal 1
          The stderr should include "Error: kv_save: value of key 'k' is not one JSON value"
          The value "$(kv_get 'bad_value_store' 'k')" should equal "$3"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
        End
      End

      Describe "When: kv_save is called while a tool fails"
        It "Then: [Error] T-LIB-KSSV-78: a failure of sed is reported as such, not as a bad value"
          rm "${NAMING_TMPDIR}/data/s.kv"
          sed() { return 1; }

          When call _save_bad_value '[2]'
          The status should equal 1
          The stderr should equal "Error: kv_save: 'sed' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
        End

        It "Then: [Error] T-LIB-KSSV-79: a broken tr while the segments are converted is named"
          tr() { command cat > /dev/null; return 1; }

          When call kv_save 'bad_value_store' "${NAMING_TMPDIR}/data/s.kv" seg
          The status should equal 1
          The stderr should equal "Error: kv_save: 'tr' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          The contents of file "${NAMING_TMPDIR}/data/s.kv" should equal '{"k":"OLD"}'
        End

        It "Then: [Error] T-LIB-KSSV-80: a broken tr while the unset keys are converted is named"
          tr() { command cat > /dev/null; return 1; }
          rm "${NAMING_TMPDIR}/data/s.kv"
          kv_unset 'bad_value_store' 'k'

          When call kv_save 'bad_value_store' "${NAMING_TMPDIR}/data/s.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: 'tr' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
        End

        It "Then: [Error] T-LIB-KSSV-81: a broken tr while plain keys are serialized is named and no file is made"
          tr() { command cat > /dev/null; return 1; }
          kv_init 'plain_tool_store' 'key1|a'

          When call kv_save 'plain_tool_store' "${NAMING_TMPDIR}/data/none.json"
          The status should equal 1
          The stderr should equal "Error: kv_save: 'tr' failed while checking file '${NAMING_TMPDIR}/data/none.json'"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End

        It "Then: [Error] T-LIB-KSSV-96: a broken jq while plain keys are serialized is named, not the value"
          jq() { return 1; }
          kv_init 'plain_tool_store' 'a'
          kv_set 'plain_tool_store' 'a' 'deckrd-secret'

          When call kv_save 'plain_tool_store' "${NAMING_TMPDIR}/data/none.json"
          The status should equal 1
          The stderr should equal "Error: kv_save: 'jq' failed while checking file '${NAMING_TMPDIR}/data/none.json'"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End

        It "Then: [Error] T-LIB-KSSV-82: a broken jq while a ':json' value is serialized is named, not the value"
          jq() { return 1; }
          rm "${NAMING_TMPDIR}/data/s.kv"

          When call _save_bad_value '{"a":1}'
          The status should equal 1
          The stderr should equal "Error: kv_save: 'jq' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
        End

        It "Then: [Error] T-LIB-KSSV-97: a broken grep while a ':json' value is serialized is named, not the value"
          grep() { command cat > /dev/null; return 2; }
          rm "${NAMING_TMPDIR}/data/s.kv"

          When call _save_bad_value '{"s":"deckrd-secret"}'
          The status should equal 1
          The stderr should equal "Error: kv_save: 'grep' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal ""
        End
      End

      Describe "When: kv_save is called while the command that feeds a value to jq fails"
        It "Then: [Error] T-LIB-KSSV-99: returns 1 and keeps the existing file when printing a ':json' value fails"
          set +o pipefail # the library must not rely on the caller's options
          # The value is set before When: ShellSpec prints the arguments of When with the same printf
          _break_printf 'deckrd-secret'

          kv_set 'bad_value_store' 'k' '{"s":"deckrd-secret"}'

          When call kv_save 'bad_value_store' "${NAMING_TMPDIR}/data/s.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: 'printf' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/s.kv"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End
      End

      Describe "When: kv_save is called with a value holding a control byte, which grep judges before jq"
        It "Then: [Edge] T-LIB-KSSV-83: it is reported as a bad value, not as a failure of grep"
          When call _save_bad_value $'[1,\x01]'
          The status should equal 1
          The stderr should equal "Error: kv_save: value of key 'k' is not one JSON value"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/s.kv"
        End
      End

      Describe "When: kv_save is called with the JSON empty string and a jq that records its arguments"
        After "unset jqexe"

        It "Then: [Edge] T-LIB-KSSV-93: replaces the file value with an empty string, not as an argument"
          jqexe=_jq_record_args
          When call _save_bad_value '""'
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/data/s.kv" should equal '{"k":""}'
          Assert _jq_args_lack '""' -x
        End
      End

      Describe "When: kv_save is called with one JSON value surrounded by whitespace"
        It "Then: [Normal] T-LIB-KSSV-67: replaces the file value with the JSON value"
          When call _save_bad_value '  [2]  '
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/data/s.kv" should equal '{"k":[2]}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End
      End
    End

    Describe "Given: a ':json' modules key holding 30,000 entries and an existing file"
      _setup_large_modules_store() {
        _setup_data_tmpdir
        _write_data s.kv '{"active":"ns/mod-0","modules":{}}'
        jq -nc '[range(30000) | {key: "ns/mod-\(.)", value: {path: ("x" * 100)}}] | from_entries' \
          > "${NAMING_TMPDIR}/modules.json"
        kv_init 'large_modules_store' 'modules:json'
        kv_set 'large_modules_store' 'modules' "$(< "${NAMING_TMPDIR}/modules.json")"
      }
      Before "_setup_large_modules_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Edge] T-LIB-KSSV-31: every entry is saved and the outside values are kept"
          When call kv_save "large_modules_store" "${NAMING_TMPDIR}/data/s.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(jq --slurpfile m "${NAMING_TMPDIR}/modules.json" '($m[0] | length) == 30000 and . == {active: "ns/mod-0", modules: $m[0]}' "${NAMING_TMPDIR}/data/s.kv" | tr -d '\r')" should equal true
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End
      End
    End

    Describe "Given: a ':json' key with a default that was never set"
      Before "setup_tmpdir; kv_init 'default_save_store' 'k:json|[]'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Edge] T-LIB-KSSV-64: the default is written with its JSON type"
          When call kv_save "default_save_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal '{"k":[]}'
        End
      End
    End

    Describe "Given: a store whose only key is an empty ':json' key"
      Before "setup_tmpdir; kv_init 'only_json_store' 'k:json'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called on a missing file"
        It "Then: [Edge] T-LIB-KSSV-71: writes an empty object"
          When call kv_save "only_json_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal '{}'
        End
      End
    End

    Describe "Given: a ':json' key set to an empty value beside a plain key"
      _setup_empty_json_store() {
        setup_tmpdir
        kv_init 'empty_json_store' $'k:json|[]\np|x'
        kv_set 'empty_json_store' 'k' ''
      }
      Before "_setup_empty_json_store"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Edge] T-LIB-KSSV-65: the key with the empty value is not written"
          When call kv_save "empty_json_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal '{"p":"x"}'
        End
      End

      Describe "When: kv_save is called over an existing file"
        Parameters
          '01' 'holds an array for the key' '{"k":[9],"p":"old"}' '{"k":[9],"p":"x"}'
          '02' 'lacks the key' '{"p":"old"}' '{"p":"x"}'
          '03' 'holds null for the key' '{"k":null,"p":"old"}' '{"k":null,"p":"x"}'
        End

        It "Then: [Edge] T-LIB-KSSV-66-$1: a file that $2 keeps the key as it was"
          printf '%s' "$3" > "${NAMING_TMPDIR}/s.kv"
          When call kv_save "empty_json_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The contents of file "${NAMING_TMPDIR}/s.kv" should equal "$4"
        End
      End
    End

    Describe "Given: multibyte values larger than a read buffer of jq"
      Before "setup_tmpdir"
      After "teardown_tmpdir"

      # _multibyte_value - Print 139,264 bytes of UTF-8: 8192 times a 17-byte unit of 2-, 3- and 4-byte characters and "ab"
      _multibyte_value() {
        local value=$'\xc3\xa9\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e\xf0\x9f\x99\x82ab' i
        for ((i = 0; i < 13; i++)); do
          value+="$value"
        done
        printf '%s' "$value"
      }

      # _saved_multibyte_equals - Print whether s.kv equals a jq object in which $v is the value of _multibyte_value
      #
      # The value is built by jq from escapes and compared by jq, so a mismatch prints only "false".
      #
      # @arg $1 string jq expression of the expected object
      # @stdout "true" or "false"
      _saved_multibyte_equals() {
        jq '("\u00e9\u65e5\u672c\u8a9e\ud83d\ude42ab" * 8192) as $v | . == '"$1" "${NAMING_TMPDIR}/s.kv" | tr -d '\r'
      }

      Describe "When: kv_save is called with several plain keys"
        It "Then: [Edge] T-LIB-KSSV-02: every value is written exactly"
          kv_init 'multibyte_store' $'a\nb\nc'
          value="$(_multibyte_value)"
          kv_set 'multibyte_store' 'a' "$value"
          kv_set 'multibyte_store' 'b' "x$value"
          kv_set 'multibyte_store' 'c' "xy$value"
          When call kv_save "multibyte_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_saved_multibyte_equals '{a: $v, b: ("x" + $v), c: ("xy" + $v)}')" should equal true
        End
      End

      Describe "When: kv_save is called with several ':json' keys"
        It "Then: [Edge] T-LIB-KSSV-03: every value is written exactly"
          kv_init 'multibyte_json_store' $'a:json\nb:json\nc'
          value="$(_multibyte_value)"
          kv_set 'multibyte_json_store' 'a' "\"$value\""
          kv_set 'multibyte_json_store' 'b' "[\"x$value\",{\"k\":\"xy$value\"}]"
          kv_set 'multibyte_json_store' 'c' "$value"
          When call kv_save "multibyte_json_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(_saved_multibyte_equals '{a: $v, b: [("x" + $v), {k: ("xy" + $v)}], c: $v}')" should equal true
        End
      End
    End

    Describe "Given: a caller running under set -eu"
      Before "_setup_data_tmpdir"
      After "teardown_tmpdir"

      # _save_under_eu - Run a setup script and then kv_save of the store "s" in a new bash under set -eu
      #
      # kv_save is a plain command there, not part of a list or a condition, so -e holds inside it.
      # A stub of mkdir, which kv_save calls, records "$-" in ${NAMING_TMPDIR}/opts.
      #
      # @arg $1 string Setup script: initializes the store "s" and may define stubs
      # @return exit code of the new bash
      _save_under_eu() {
        bash -c '
          . "$1/bootstrap.lib.sh"
          bootstrap --no-finalize
          . "$1/kv-store.lib.sh"
          opts=$2/opts
          mkdir() { printf "%s" "$-" > "$opts"; command mkdir "$@"; }
          set -eu
          eval "$3"
          kv_save s "$2/data/s.kv"
        ' _ "$_RUNTIME_LIBS_DIR" "$NAMING_TMPDIR" "$1"
      }

      # _eu_was_in_effect - Succeed if -e and -u were both set inside kv_save
      _eu_was_in_effect() {
        local opts
        opts="$(< "${NAMING_TMPDIR}/opts")"
        [[ $opts == *e* && $opts == *u* ]]
      }

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSSV-18-01: plain values with control bytes and multibyte text are written exactly"
          When call _save_under_eu 'kv_init s $'\''a\nb'\''; kv_set s a $'\''x\001\r\t\ny'\''; kv_set s b "é日本🙂"'
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/data/s.kv")" should equal '{"a":"x\u0001\r\t\ny","b":"é日本🙂"}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
          Assert _eu_was_in_effect
        End

        It "Then: [Normal] T-LIB-KSSV-18-02: a ':json' value with control bytes and multibyte text is written exactly"
          When call _save_under_eu 'kv_init s k:json; kv_set s k $'\''{\t"a":"x\\u0001\\ny",\r\n"b":["é日本🙂"]}'\'''
          The status should equal 0
          The stderr should equal ""
          The value "$(_sorted_json "${NAMING_TMPDIR}/data/s.kv")" should equal '{"k":{"a":"x\u0001\ny","b":["é日本🙂"]}}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
          Assert _eu_was_in_effect
        End
      End

      Describe "When: kv_save fails over an existing file"
        Before "_write_data s.kv '{\"k\":\"OLD\"}'"

        It "Then: [Error] T-LIB-KSSV-18-03: a bad ':json' value gives the bad-value line and keeps the file"
          When call _save_under_eu 'kv_init s k:json; kv_set s k "[1,"'
          The status should equal 1
          The stderr should equal "Error: kv_save: value of key 'k' is not one JSON value"
          The contents of file "${NAMING_TMPDIR}/data/s.kv" should equal '{"k":"OLD"}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
          Assert _eu_was_in_effect
        End

        It "Then: [Error] T-LIB-KSSV-18-04: jq failing to add a key gives the key line and keeps the file"
          When call _save_under_eu 'kv_init s k; jq() { [[ $* == *"input as \$obj"* ]] || { command jq "$@"; return; }; command cat > /dev/null; return 1; }'
          The status should equal 1
          The stderr should equal "Error: kv_save: jq failed to add key 'k' for file '${NAMING_TMPDIR}/data/s.kv'"
          The contents of file "${NAMING_TMPDIR}/data/s.kv" should equal '{"k":"OLD"}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
          Assert _eu_was_in_effect
        End

        It "Then: [Error] T-LIB-KSSV-18-05: a failing feeder gives the printf line and keeps the file"
          When call _save_under_eu 'kv_init s k; kv_set s k deckrd-secret; printf() { builtin printf "$@"; [[ $* != *deckrd-secret* ]]; }'
          The status should equal 1
          The stderr should equal "Error: kv_save: 'printf' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          The contents of file "${NAMING_TMPDIR}/data/s.kv" should equal '{"k":"OLD"}'
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
          Assert _eu_was_in_effect
        End
      End
    End

    Describe "Given: a caller that ignores SIGPIPE and an existing file"
      _setup_pipe_file() {
        _setup_data_tmpdir
        _write_data s.kv '{"k":"OLD"}'
        cp "${NAMING_TMPDIR}/data/s.kv" "${NAMING_TMPDIR}/orig"
      }
      Before "_setup_pipe_file"
      After "teardown_tmpdir"

      # _save_ignoring_pipe - Run kv_save of a store on data/s.kv with SIGPIPE ignored
      #
      # @arg $1 string Store name
      # @return kv_save exit code
      _save_ignoring_pipe() (
        trap '' PIPE
        kv_save "$1" "${NAMING_TMPDIR}/data/s.kv"
      )

      # _save_ignoring_pipe_to_file - Run _save_ignoring_pipe with its stderr written to ${NAMING_TMPDIR}/err
      #
      # @arg $1 string Store name
      # @return kv_save exit code
      _save_ignoring_pipe_to_file() {
        _save_ignoring_pipe "$1" 2> "${NAMING_TMPDIR}/err"
      }

      # _head_of_stderr - Print at most 500 bytes of the captured stderr, so that a mismatch stays short
      _head_of_stderr() {
        head -c 500 "${NAMING_TMPDIR}/err"
      }

      # _large_text - Print 200,000 bytes, more than a pipe buffer holds
      _large_text() {
        head -c 200000 /dev/zero | tr '\0' x
      }

      # _jq_fail_unread - Shadow jq so that a call fails without reading stdin when its arguments hold one of the texts
      #
      # @arg $@ string Texts looked up literally in "$*"
      _jq_fail_unread() {
        _UNREAD_JQ_CALLS=("$@")
        jq() {
          local call
          for call in "${_UNREAD_JQ_CALLS[@]}"; do
            [[ $* != *"$call"* ]] || return 1
          done
          command jq "$@"
        }
      }

      Describe "When: kv_save is called and jq exits without reading its input"
        It "Then: [Error] T-LIB-KSSV-19-02: a large ':json' value jq does not read is reported as a bad value"
          kv_init 'unread_json_store' 'k:json'
          kv_set 'unread_json_store' 'k' "\"$(_large_text)\""
          _jq_fail_unread 'input as $obj'

          When call _save_ignoring_pipe 'unread_json_store'
          The status should equal 1
          The stderr should equal "Error: kv_save: value of key 'k' is not one JSON value"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/s.kv"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End

        It "Then: [Error] T-LIB-KSSV-19-06: a large existing file the merge jq does not read gives one line"
          _write_data s.kv "{\"k\":\"OLD\",\"keep\":\"$(_large_text)\"}"
          cp "${NAMING_TMPDIR}/data/s.kv" "${NAMING_TMPDIR}/orig"
          kv_init 'large_file_store' 'k'
          _jq_fail_unread 'input as $old' '-n 1'

          When call _save_ignoring_pipe 'large_file_store'
          The status should equal 1
          The stderr should equal "Error: kv_save: 'jq' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/s.kv"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End

        It "Then: [Error] T-LIB-KSSV-19-01: an over-long key name is cut in the one error line"
          key="$(_large_text)" # longer than one argument of a command may be
          kv_init 'long_key_store' "$key"
          kv_set 'long_key_store' "$key" "$key"

          When call _save_ignoring_pipe_to_file 'long_key_store'
          The status should equal 1
          The value "$(_head_of_stderr)" should equal "Error: kv_save: jq failed to add key 'xxxxxxxxxxxxxxxxxxxx...' for file '${NAMING_TMPDIR}/data/s.kv'"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/s.kv"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End

        Parameters
          '03' 'where a key is added' 'input as $obj'
          '04' 'at the last step' '-c .'
          '05' 'at the merge step' 'input as $old'
        End

        It "Then: [Error] T-LIB-KSSV-19-$1: a broken jq that does not read a large input $2 is named"
          kv_init 'unread_tool_store' 'k'
          kv_set 'unread_tool_store' 'k' "$(_large_text)"
          _jq_fail_unread "$3" '-n 1'

          When call _save_ignoring_pipe 'unread_tool_store'
          The status should equal 1
          The stderr should equal "Error: kv_save: 'jq' failed while checking file '${NAMING_TMPDIR}/data/s.kv'"
          Assert cmp -s "${NAMING_TMPDIR}/orig" "${NAMING_TMPDIR}/data/s.kv"
          The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "s.kv"
        End
      End
    End

    Describe "Given: a key name about as long as an error message shows"
      Before "_setup_data_tmpdir"
      After "teardown_tmpdir"

      Describe "When: kv_save is called with a bad ':json' value in a key of 21 characters"
        It "Then: [Edge] T-LIB-KSSV-26-01: the name is cut after 20 characters"
          kv_init 'short_key_store' 'abcdefghijklmnopqrstu:json'
          kv_set 'short_key_store' 'abcdefghijklmnopqrstu' '[1,'

          When call kv_save 'short_key_store' "${NAMING_TMPDIR}/data/s.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: value of key 'abcdefghijklmnopqrst...' is not one JSON value"
        End
      End

      Describe "When: kv_save fails on a key of 20 characters"
        Parameters
          '01' 'a bad value' 'abcdefghijklmnopqrst:json' "value of key 'abcdefghijklmnopqrst' is not one JSON value"
          '02' 'jq failing to add the key' 'abcdefghijklmnopqrst' "jq failed to add key 'abcdefghijklmnopqrst' for file"
        End

        It "Then: [Edge] T-LIB-KSSV-26-02-$1: the name is shown whole after $2"
          kv_init 'short_key_store' "$3"
          kv_set 'short_key_store' 'abcdefghijklmnopqrst' '[1,'
          _break_jq 'input as $obj'

          When call kv_save 'short_key_store' "${NAMING_TMPDIR}/data/s.kv"
          The status should equal 1
          The stderr should start with "Error: kv_save: $4"
        End
      End

      Describe "When: kv_save is called while jq fails to add a key of 21 characters"
        It "Then: [Edge] T-LIB-KSSV-26-03: the name is cut after 20 characters"
          kv_init 'short_key_store' 'abcdefghijklmnopqrstu'
          _break_jq 'input as $obj'

          When call kv_save 'short_key_store' "${NAMING_TMPDIR}/data/s.kv"
          The status should equal 1
          The stderr should equal "Error: kv_save: jq failed to add key 'abcdefghijklmnopqrst...' for file '${NAMING_TMPDIR}/data/s.kv'"
        End
      End

      # A key of multibyte characters cannot be registered by kv_init in every locale, so the reporter is called directly
      Describe "When: a multibyte key name of 21 characters is reported under a UTF-8 locale"
        It "Then: [Edge] T-LIB-KSSV-26-04: the name is cut after 20 characters, not inside one"
          LC_ALL=C.UTF-8

          When call _kv_report_bad_value 'あいうえおかきくけこさしすせそたちつてとな'
          The status should equal 0
          The stderr should equal "Error: kv_save: value of key 'あいうえおかきくけこさしすせそたちつてと...' is not one JSON value"
        End
      End
    End

    Describe "Given: a value holding every byte 0x01-0x1F, a backslash and a double quote"
      Before "setup_tmpdir; kv_init 'control_save_store' 'k'"
      After "unset jqexe; teardown_tmpdir"

      # _set_control_value - Set k to "a", the bytes 0x01 to 0x1F, a backslash, a double quote and "z"
      _set_control_value() {
        local value
        printf -v value '%b' 'a\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017\020\021\022\023\024\025\026\027\030\031\032\033\034\035\036\037'
        kv_set 'control_save_store' 'k' "$value"'\"z'
      }

      # _jq_stdin_lacks_control - Succeed if jq input was recorded and holds no byte 0x01-0x1F but LF
      _jq_stdin_lacks_control() {
        [[ -s ${NAMING_TMPDIR}/jq.stdin ]] && ! LC_ALL=C grep -q $'[\001-\011\013-\037]' "${NAMING_TMPDIR}/jq.stdin"
      }

      Describe "When: kv_save is called"
        It "Then: [Edge] T-LIB-KSSV-04: the value is written exactly and no raw control byte reaches jq"
          _set_control_value
          jqexe=_jq_record_stdin
          When call kv_save "control_save_store" "${NAMING_TMPDIR}/s.kv"
          The status should equal 0
          The stderr should equal ""
          The value "$(jq '. == {k: ("a" + ([range(1; 32)] | implode) + "\\\"z")}' "${NAMING_TMPDIR}/s.kv" | tr -d '\r')" should equal true
          Assert _jq_stdin_lacks_control
        End
      End
    End
  End
End
