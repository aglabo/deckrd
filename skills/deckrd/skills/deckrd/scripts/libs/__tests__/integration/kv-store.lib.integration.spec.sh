#!/usr/bin/env bash
# kv-store.lib.integration.spec.sh - ShellSpec integration tests for kv-store.lib.sh
#        Real filesystem access, jq error path (invalid JSON detection),
#        and schema-error paths that invoke the FS layer.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# cspell:words badjson noschema kvtest

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh" --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Describe "kv-store.lib.sh - integration tests"

  Describe "T-LIB-KLOADI: kv_load"
    Describe "Given: the file does not exist"
      Before "kv_init 'loadstore' $'key1|default1\nkey2|default2'"

      Describe "When: kv_load is called"
        It "Then: [Normal] T-LIB-KLOADI-01: returns 0 and initializes with default values"
          When call kv_load "loadstore" "/tmp/nonexistent_kvtest_$$_no_ext"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-KLOADI-02: key1 gets the default value default1"
          kv_load "loadstore" "/tmp/nonexistent_kvtest_$$_no_ext"
          When call kv_get "loadstore" "key1"
          The output should equal "default1"
        End

        It "Then: [Normal] T-LIB-KLOADI-03: key2 gets the default value default2"
          kv_load "loadstore" "/tmp/nonexistent_kvtest_$$_no_ext"
          When call kv_get "loadstore" "key2"
          The output should equal "default2"
        End
      End
    End

    Describe "Given: a store with no registered schema"
      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KLOADI-04: returns 1 and prints Error: to stderr"
          When call kv_load "noschema_store" "/tmp/any"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: an invalid JSON file exists"
      Before "setup_tmpdir; kv_init 'badjson_store' $'key1|def1\nkey2|def2'"
      After "teardown_tmpdir"

      Describe "When: kv_load is called"
        It "Then: [Error] T-LIB-KLOADI-05: returns 1 (invalid JSON is an error)"
          printf 'not-json' > "${NAMING_TMPDIR}/bad.kv"
          When call kv_load "badjson_store" "${NAMING_TMPDIR}/bad"
          The status should equal 1
          The stderr should include "Error"
        End
      End
    End
  End

  Describe "T-LIB-KSAVEI: kv_save"
    Describe "Given: a store with no registered schema"
      Describe "When: kv_save is called"
        It "Then: [Error] T-LIB-KSAVEI-01: returns 1 and prints Error: to stderr"
          When call kv_save "noschema_save_store" "/tmp/any"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End
  End

End
