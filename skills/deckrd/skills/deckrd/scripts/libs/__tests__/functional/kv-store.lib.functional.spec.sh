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

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Describe "kv-store.lib.sh - functional tests"

  Describe "T-LIB-KLOADF: kv_load"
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
  End

  Describe "T-LIB-KSAVEF: kv_save"
    Describe "Given: data is set"
      Before "setup_tmpdir; kv_init 'savestore' $'key1|v1\nkey2|v2'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called"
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
  End

  Describe "T-LIB-KRTF: round trip (kv_save -> kv_load)"
    Before "setup_tmpdir; kv_init 'rtstore' $'key1|d1\nkey2|d2'"
    After "teardown_tmpdir"

    Describe "When: kv_load is called after kv_save"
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
