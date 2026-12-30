#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/functional/kv-store.lib.functional.spec.sh
# @(#) : ShellSpec functional tests for kv-store.lib.sh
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
  Describe "T-LIB-KSAVEF: kv_save"
    Describe "Given: data is saved to a path starting with a dot"
      Before "setup_tmpdir; kv_init 'dotpathstore' $'key1|default1'"
      After "teardown_tmpdir"

      Describe "When: kv_save is called on a path like .env.json"
        It "Then: [Edge] T-LIB-KSAVEF-05: .env.json file is created"
          kv_set "dotpathstore" "key1" "envval"
          kv_save "dotpathstore" "${NAMING_TMPDIR}/.env.json"
          When call test -f "${NAMING_TMPDIR}/.env.json"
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
      End
    End
  End
End
