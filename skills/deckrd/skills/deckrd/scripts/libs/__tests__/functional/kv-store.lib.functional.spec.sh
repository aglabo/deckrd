#!/usr/bin/env bash
# kv-store.lib.functional.spec.sh - ShellSpec functional tests for kv-store.lib.sh
#        Multi-function interaction: kv_load/kv_save file I/O, round-trip,
#        and multi-store independence.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# cspell:words mydefault myvalue rtstore envval projval

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh" --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Describe "kv-store.lib.sh - functional tests"

  Describe "T-LIB-KLOADF: kv_load"
    Describe "Given: a valid JSON file exists"
      Before "setup_tmpdir; kv_init 'jsonstore' $'key1|default1\nkey2|default2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Normal] T-LIB-KLOADF-01: key1 is loaded from the JSON"
          printf '{"key1":"loaded1","key2":"loaded2"}' \
            > "${NAMING_TMPDIR}/kv.kv"
          kv_load "jsonstore" "${NAMING_TMPDIR}/kv"
          When call kv_get "jsonstore" "key1"
          The status should equal 0
          The output should equal "loaded1"
        End

        It "Then: [Normal] T-LIB-KLOADF-02: key2 is loaded from the JSON"
          printf '{"key1":"loaded1","key2":"loaded2"}' \
            > "${NAMING_TMPDIR}/kv.kv"
          kv_load "jsonstore" "${NAMING_TMPDIR}/kv"
          When call kv_get "jsonstore" "key2"
          The status should equal 0
          The output should equal "loaded2"
        End

        It "Then: [Normal] T-LIB-KLOADF-03: a key missing from the JSON gets the default value"
          printf '{"key1":"only-key1"}' \
            > "${NAMING_TMPDIR}/kv.kv"
          kv_load "jsonstore" "${NAMING_TMPDIR}/kv"
          When call kv_get "jsonstore" "key2"
          The status should equal 0
          The output should equal "default2"
        End
      End
    End

    Describe "Given: a file with empty JSON {} exists"
      Before "setup_tmpdir; kv_init 'emptyjson_store' $'key1|def1\nkey2|def2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KLOADF-04: returns 0"
          printf '{}' > "${NAMING_TMPDIR}/empty.kv"
          When call kv_load "emptyjson_store" "${NAMING_TMPDIR}/empty"
          The status should equal 0
        End

        It "Then: [Edge] T-LIB-KLOADF-05: key1 gets the default value"
          printf '{}' > "${NAMING_TMPDIR}/empty.kv"
          kv_load "emptyjson_store" "${NAMING_TMPDIR}/empty"
          When call kv_get "emptyjson_store" "key1"
          The output should equal "def1"
        End

        It "Then: [Edge] T-LIB-KLOADF-06: key2 gets the default value"
          printf '{}' > "${NAMING_TMPDIR}/empty.kv"
          kv_load "emptyjson_store" "${NAMING_TMPDIR}/empty"
          When call kv_get "emptyjson_store" "key2"
          The output should equal "def2"
        End
      End
    End

    Describe "Given: a file whose JSON value is an empty string exists"
      Before "setup_tmpdir; kv_init 'emptyval_store' $'key1|mydefault'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Edge] T-LIB-KLOADF-07: an empty string value falls back to the default value"
          printf '{"key1":""}' > "${NAMING_TMPDIR}/emptyval.kv"
          kv_load "emptyval_store" "${NAMING_TMPDIR}/emptyval"
          When call kv_get "emptyval_store" "key1"
          The output should equal "mydefault"
        End
      End
    End

    Describe "Given: a file whose JSON has a key outside the schema exists"
      Before "setup_tmpdir; kv_init 'extrakey_store' $'key1|def1'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KLOADF-08: returns 1 and prints 'Error:' to stderr"
          printf '{"key1":"loaded1","unknown":"ignored"}' > "${NAMING_TMPDIR}/extra.kv"
          When call kv_load "extrakey_store" "${NAMING_TMPDIR}/extra"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End
  End

  Describe "T-LIB-KSAVEF: kv_save"
    Describe "Given: data is set"
      Before "setup_tmpdir; kv_init 'savestore' $'key1|v1\nkey2|v2'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
        It "Then: [Normal] T-LIB-KSAVEF-01: the file is created"
          kv_set "savestore" "key1" "testval"
          kv_save "savestore" "${NAMING_TMPDIR}/kv"
          When call test -f "${NAMING_TMPDIR}/kv.kv"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-KSAVEF-02: the directory is created automatically"
          kv_set "savestore" "key1" "testval"
          kv_save "savestore" "${NAMING_TMPDIR}/nested/dir/kv"
          When call test -f "${NAMING_TMPDIR}/nested/dir/kv.kv"
          The status should equal 0
        End
      End
    End

    Describe "Given: data is set (JSON format check)"
      Before "setup_tmpdir; kv_init 'jsoncheck_store' $'key1|v1'"
      After "teardown_tmpdir"

      Describe "When: the JSON content is checked after kv_save"
        It "Then: [Normal] T-LIB-KSAVEF-03: the saved file is valid JSON"
          kv_set "jsoncheck_store" "key1" "myvalue"
          kv_save "jsoncheck_store" "${NAMING_TMPDIR}/jsoncheck"
          When call cat "${NAMING_TMPDIR}/jsoncheck.kv"
          The status should equal 0
          The output should equal '{"key1":"myvalue"}'
        End

        It "Then: [Normal] T-LIB-KSAVEF-04: key values are restored correctly by kv_load"
          kv_set "jsoncheck_store" "key1" "myvalue"
          kv_save "jsoncheck_store" "${NAMING_TMPDIR}/jsoncheck"
          kv_load "jsoncheck_store" "${NAMING_TMPDIR}/jsoncheck"
          When call kv_get "jsoncheck_store" "key1"
          The output should equal "myvalue"
        End
      End
    End

    Describe "Given: data is saved to a path starting with a dot"
      Before "setup_tmpdir; kv_init 'dotpathstore' $'key1|default1'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called on a path like .env.json"
        It "Then: [Edge] T-LIB-KSAVEF-05: .env.kv file is created"
          kv_set "dotpathstore" "key1" "envval"
          kv_save "dotpathstore" "${NAMING_TMPDIR}/.env.json"
          When call test -f "${NAMING_TMPDIR}/.env.kv"
          The status should equal 0
        End

        It "Then: [Edge] T-LIB-KSAVEF-06: restored correctly by kv_load"
          kv_set "dotpathstore" "key1" "envval"
          kv_save "dotpathstore" "${NAMING_TMPDIR}/.env.json"
          kv_init "dotpathstore" $'key1|default1'
          kv_load "dotpathstore" "${NAMING_TMPDIR}/.env.json"
          When call kv_get "dotpathstore" "key1"
          The output should equal "envval"
        End
      End

      Describe "When: kv_save is called on a path with a hidden directory (.config/.project.json)"
        It "Then: [Edge] T-LIB-KSAVEF-07: .config/.project.kv file is created"
          kv_set "dotpathstore" "key1" "projval"
          kv_save "dotpathstore" "${NAMING_TMPDIR}/.config/.project.json"
          When call test -f "${NAMING_TMPDIR}/.config/.project.kv"
          The status should equal 0
        End

        It "Then: [Edge] T-LIB-KSAVEF-08: restored correctly by kv_load"
          kv_set "dotpathstore" "key1" "projval"
          kv_save "dotpathstore" "${NAMING_TMPDIR}/.config/.project.json"
          kv_init "dotpathstore" $'key1|default1'
          kv_load "dotpathstore" "${NAMING_TMPDIR}/.config/.project.json"
          When call kv_get "dotpathstore" "key1"
          The output should equal "projval"
        End
      End

      Describe "When: kv_save is called on a path with an empty extension (.project)"
        It "Then: [Edge] T-LIB-KSAVEF-09: .project.kv file is created"
          kv_set "dotpathstore" "key1" "dotonly"
          kv_save "dotpathstore" "${NAMING_TMPDIR}/.project"
          When call test -f "${NAMING_TMPDIR}/.project.kv"
          The status should equal 0
        End

        It "Then: [Edge] T-LIB-KSAVEF-10: restored correctly by kv_load"
          kv_set "dotpathstore" "key1" "dotonly"
          kv_save "dotpathstore" "${NAMING_TMPDIR}/.project"
          kv_init "dotpathstore" $'key1|default1'
          kv_load "dotpathstore" "${NAMING_TMPDIR}/.project"
          When call kv_get "dotpathstore" "key1"
          The output should equal "dotonly"
        End
      End
    End

    Describe "Given: values with special characters are set"
      Before "setup_tmpdir; kv_init 'specialsave_store' $'key1|default'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called with a value containing spaces"
        It "Then: [Edge] T-LIB-KSAVEF-11: the file is created"
          kv_set "specialsave_store" "key1" "hello world"
          When call kv_save "specialsave_store" "${NAMING_TMPDIR}/special"
          The status should equal 0
        End

        It "Then: [Edge] T-LIB-KSAVEF-12: restored correctly by kv_load"
          kv_set "specialsave_store" "key1" "hello world"
          kv_save "specialsave_store" "${NAMING_TMPDIR}/special"
          kv_init "specialsave_store" $'key1|default'
          kv_load "specialsave_store" "${NAMING_TMPDIR}/special"
          When call kv_get "specialsave_store" "key1"
          The output should equal "hello world"
        End
      End

      Describe "When: kv_save is called with a value containing double quotes"
        It "Then: [Edge] T-LIB-KSAVEF-13: the file is created"
          kv_set "specialsave_store" "key1" 'say "hello"'
          When call kv_save "specialsave_store" "${NAMING_TMPDIR}/dq"
          The status should equal 0
        End

        It "Then: [Edge] T-LIB-KSAVEF-14: restored correctly by kv_load"
          kv_set "specialsave_store" "key1" 'say "hello"'
          kv_save "specialsave_store" "${NAMING_TMPDIR}/dq"
          kv_init "specialsave_store" $'key1|default'
          kv_load "specialsave_store" "${NAMING_TMPDIR}/dq"
          When call kv_get "specialsave_store" "key1"
          The output should equal 'say "hello"'
        End
      End
    End
  End

  Describe "T-LIB-KRTF: round trip (kv_save -> kv_load)"
    Before "setup_tmpdir; kv_init 'rtstore' $'key1|d1\nkey2|d2'"
    After "teardown_tmpdir"

    Describe "When: kv_load is called after kv_save"
      It "Then: [Normal] T-LIB-KRTF-01: the key1 value is restored"
        kv_set "rtstore" "key1" "roundtrip1"
        kv_set "rtstore" "key2" "roundtrip2"
        kv_save "rtstore" "${NAMING_TMPDIR}/rt"
        kv_init "rtstore" $'key1|d1\nkey2|d2'
        kv_load "rtstore" "${NAMING_TMPDIR}/rt"
        When call kv_get "rtstore" "key1"
        The status should equal 0
        The output should equal "roundtrip1"
      End

      It "Then: [Normal] T-LIB-KRTF-02: the key2 value is restored"
        kv_set "rtstore" "key1" "roundtrip1"
        kv_set "rtstore" "key2" "roundtrip2"
        kv_save "rtstore" "${NAMING_TMPDIR}/rt"
        kv_init "rtstore" $'key1|d1\nkey2|d2'
        kv_load "rtstore" "${NAMING_TMPDIR}/rt"
        When call kv_get "rtstore" "key2"
        The status should equal 0
        The output should equal "roundtrip2"
      End

      It "Then: [Normal] T-LIB-KRTF-03: a value with spaces is restored correctly"
        kv_set "rtstore" "key1" "hello world"
        kv_save "rtstore" "${NAMING_TMPDIR}/rt_space"
        kv_init "rtstore" $'key1|d1\nkey2|d2'
        kv_load "rtstore" "${NAMING_TMPDIR}/rt_space"
        When call kv_get "rtstore" "key1"
        The status should equal 0
        The output should equal "hello world"
      End

      It "Then: [Normal] T-LIB-KRTF-04: a value with double quotes is restored correctly"
        kv_set "rtstore" "key1" 'say "hi"'
        kv_save "rtstore" "${NAMING_TMPDIR}/rt_dq"
        kv_init "rtstore" $'key1|d1\nkey2|d2'
        kv_load "rtstore" "${NAMING_TMPDIR}/rt_dq"
        When call kv_get "rtstore" "key1"
        The status should equal 0
        The output should equal 'say "hi"'
      End
    End
  End

  Describe "T-LIB-KMSF: independence of multiple stores"
    Before "kv_init 'store_a' $'key|valueA'; kv_init 'store_b' $'key|valueB'"

    Describe "When: the store_a value is changed"
      It "Then: [Normal] T-LIB-KMSF-01: the store_b value does not change"
        kv_set "store_a" "key" "modified"
        When call kv_get "store_b" "key"
        The status should equal 0
        The output should equal "valueB"
      End

      It "Then: [Normal] T-LIB-KMSF-02: the store_a value is changed"
        kv_set "store_a" "key" "modified"
        When call kv_get "store_a" "key"
        The status should equal 0
        The output should equal "modified"
      End
    End

    Describe "Given: 3 stores are initialized independently"
      Before "kv_init 'sc_a' 'key|A'; kv_init 'sc_b' 'key|B'; kv_init 'sc_c' 'key|C'"

      Describe "When: the sc_b value is changed"
        It "Then: [Normal] T-LIB-KMSF-03: the sc_a value does not change"
          kv_set "sc_b" "key" "modified_b"
          When call kv_get "sc_a" "key"
          The status should equal 0
          The output should equal "A"
        End

        It "Then: [Normal] T-LIB-KMSF-04: the sc_c value does not change"
          kv_set "sc_b" "key" "modified_b"
          When call kv_get "sc_c" "key"
          The status should equal 0
          The output should equal "C"
        End

        It "Then: [Normal] T-LIB-KMSF-05: the sc_b value is changed"
          kv_set "sc_b" "key" "modified_b"
          When call kv_get "sc_b" "key"
          The status should equal 0
          The output should equal "modified_b"
        End
      End
    End
  End

End
