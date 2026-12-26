#!/usr/bin/env bash
# kv-store.lib.store.save.unit.spec.sh - ShellSpec unit tests for kv-store.lib.sh (schema and store operations) - kv_save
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

    Describe "Given: a store reinitialized with another schema"
      Before "setup_tmpdir; kv_init 'reinit_save_store' $'key1|v1\nkey2|v2'; kv_init 'reinit_save_store' 'key3|d3'"
      After "teardown_tmpdir"

      Describe "When: kv_save and kv_load are called"
        It "Then: [Normal] T-LIB-KSSV-42: saves and loads only the keys of the new schema"
          kv_save "reinit_save_store" "${NAMING_TMPDIR}/reinit"
          When call kv_load "reinit_save_store" "${NAMING_TMPDIR}/reinit"
          The status should equal 0
          The stderr should equal ""
          The value "$(kv_all 'reinit_save_store')" should equal "key3=d3"
          The contents of file "${NAMING_TMPDIR}/reinit.kv" should equal '{"key3":"d3"}'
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
            The contents of file "${NAMING_TMPDIR}/slash.kv" should equal '{"key1":"/usr/bin/env"}'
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

        It "Then: [Error] T-LIB-KSSV-43: returns 1, keeps the existing file and leaves no temp file when mv fails"
          # shellcheck disable=SC2329  # shadows mv for this example
          mv() { return 1; }
          When call kv_save "fail_store" "${NAMING_TMPDIR}/keep"
          The status should equal 1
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
          When call kv_save "fail_store" "${NAMING_TMPDIR}/dangling"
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
          The value "$(_dir_listing)" should equal "keep.kv"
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
      # symlink_unsupported - Succeed when this host cannot create a real symlink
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
          Skip if "symbolic links are not supported on this host" symlink_unsupported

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
            The value "$(ls -A "${NAMING_TMPDIR}/data")" should equal "real.kv"
            The value "$(ls -A "${NAMING_TMPDIR}/links")" should equal "state.kv"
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
