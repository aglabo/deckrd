#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/config.unit.spec.sh
# @(#) : ShellSpec tests for config.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# cspell:words jqexe jaq

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${DECKRD_LIB_DIR}/session.lib.sh"
. "${DECKRD_LIB_DIR}/config.lib.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# Functions

# _write_session_json - write standard input to ${DECKRD_LOCAL}/session.json
#
# Write step shared by all fixtures. Only the content varies per case, so
# the location and directory creation live in this one place.
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @stdin JSON text to write as session.json
# @return 0 always
_write_session_json() {
  mkdir -p "$DECKRD_LOCAL"
  cat >"${DECKRD_LOCAL}/session.json"
}

# _write_session_json_minimal - write a session.json with only the 3 keys deckrd reads
#
# Minimal form for checking only that active / ai_model / lang are applied.
# active is <namespace>/<module> (my-ns/my-mod), the only form config_init accepts.
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @return 0 always
_write_session_json_minimal() {
  _write_session_json <<'JSON'
{
  "active": "my-ns/my-mod",
  "ai_model": "opus",
  "lang": "ja"
}
JSON
}

# _write_session_json_broken - write a session.json that is not closed as JSON
#
# Simulates a truncated write or a manual editing mistake. Checks that config_init does not
# pass broken input through silently with defaults.
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @return 0 always
_write_session_json_broken() {
  _write_session_json <<'JSON'
{
  "active": "my-project",
  "ai_model": "opus
JSON
}

# _write_session_json_empty - write a 0-byte session.json
#
# Simulates an interruption before writing began. Some checks treat empty input as valid JSON,
# so this checks that this input does not pass silently with defaults.
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @return 0 always
_write_session_json_empty() {
  _write_session_json </dev/null
}

# _write_session_json_array - write a session.json whose top level is an array
#
# Simulates input that is valid JSON but not an object. Checks that value lookup does not leak the raw jq error
# (Cannot index array with string) to stderr.
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @return 0 always
_write_session_json_array() {
  _write_session_json <<'JSON'
[]
JSON
}

# _write_session_json_null_active - write a session.json whose active is null
#
# Simulates the state init_session in init.sh writes with no active module set.
# Checks that JSON null is treated as an empty string and deckrd_base is not built.
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @return 0 always
_write_session_json_null_active() {
  _write_session_json <<'JSON'
{
  "active": null,
  "ai_model": "opus",
  "lang": "ja"
}
JSON
}

# _write_session_json_real - write a session.json in the real-world format
#
# Reproduces the shape deckrd actually saves. Includes nested modules and created_at /
# updated_at, and active is two levels, <namespace>/<module>.
# This lets us check that deckrd_base is resolved with its levels preserved.
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @return 0 always
_write_session_json_real() {
  _write_session_json <<'JSON'
{
  "active": "my-ns/my-mod",
  "ai_model": "opus",
  "lang": "ja",
  "modules": {
    "my-ns/my-mod": {
      "current_step": "req",
      "completed": ["module", "req"]
    }
  },
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2026-06-01T00:00:00Z"
}
JSON
}

# _cannot_read_message - print the line config_init reports for a session file it cannot load
#
# Precondition: setup_deckrd_tmpdir exports DECKRD_LOCAL
#
# @stdout Expected error line
# @return 0 always
_cannot_read_message() {
  printf "Error: config_init: cannot read '%s' as a JSON object" "${DECKRD_LOCAL}/session.json"
}

Describe "config.sh"
  Describe "T-LIB-CGS: config_get / config_set"
    Describe "Given: config_init has been run"
      Before "config_init"

      Describe "When: config_get is called"
        It "Then: [Error] T-LIB-CGS-02: a key outside the schema is an error"
          When call config_get "no_such_key"
          The status should equal 1
          The stderr should include "not in schema"
        End
      End

      Describe "When: config_set is called"
        It "Then: [Normal] T-LIB-CGS-03: can set a value for a key in the schema"
          config_set "lang" "en"
          When call config_get "lang"
          The status should equal 0
          The output should equal "en"
        End

        It "Then: [Normal] T-LIB-CGS-04: can overwrite an existing key"
          config_set "lang" "first"
          config_set "lang" "second"
          When call config_get "lang"
          The status should equal 0
          The output should equal "second"
        End

        It "Then: [Error] T-LIB-CGS-06: a key outside the schema is an error"
          When call config_set "no_such_key" "val"
          The status should equal 1
          The stderr should include "not in schema"
        End

        It "Then: [Normal] T-LIB-CGS-07: an omitted value stores the schema default"
          config_set "lang" "en"
          config_set "lang"
          When call config_get "lang"
          The status should equal 0
          The output should equal "system"
        End

        It "Then: [Error] T-LIB-CGS-08: an omitted value on a key outside the schema is an error"
          When call config_set "no_such_key"
          The status should equal 1
          The stderr should include "not in schema"
        End

        It "Then: [Edge] T-LIB-CGS-09: an explicit empty string overrides a non-empty default"
          config_set "lang" ""
          When call config_get "lang"
          The status should equal 0
          The output should equal ""
        End
      End
    End

    Describe "Given: config_init has been run, with boundary keys and values"
      Before "config_init"

      It "Then: [Edge] T-LIB-CGS-11: surrounding whitespace of a key is ignored"
        config_set " lang " "ja"
        When call config_get "  lang  "
        The status should equal 0
        The output should equal "ja"
      End
    End
  End

  Describe "T-LIB-CALI: CONFIG alias"
    Before "config_init"

    It "Then: [Normal] T-LIB-CALI-01: a value written to CONFIG is read by config_get"
      CONFIG[lang]="x"
      When call config_get "lang"
      The output should equal "x"
    End

    It "Then: [Normal] T-LIB-CALI-02: a value written by config_set is visible in CONFIG"
      When call config_set "lang" "x"
      The value "${CONFIG[lang]}" should equal "x"
    End
  End

  Describe "T-LIB-CALL: config_all"
    Describe "Given: several keys are set in CONFIG"
      Before "config_init; config_set 'ai_model' 'opus'; config_set 'lang' 'ja'"

      Describe "When: config_all is called"
        It "Then: [Normal] T-LIB-CALL-01: ai_model=opus is in the output"
          When call config_all
          The status should equal 0
          The output should include "ai_model=opus"
        End

        It "Then: [Normal] T-LIB-CALL-02: lang=ja is in the output"
          When call config_all
          The status should equal 0
          The output should include "lang=ja"
        End

        It "Then: [Edge] T-LIB-CALL-03: one line per schema key is printed"
          When call config_all
          The status should equal 0
          The lines of output should equal 12
        End
      End
    End
  End

  Describe "T-LIB-CISM: is_safe_module"
    Describe "Given: MODULE_SYMBOL is unset or empty (no default pattern)"
      Describe "When: a valid-looking name is checked"
        It "Then: [Error] T-LIB-CISM-01: an unset MODULE_SYMBOL rejects my-ns/my_mod"
          unset MODULE_SYMBOL
          SYMBOL='.*'
          When call is_safe_module "my-ns/my_mod"
          The status should equal 1
        End

        It "Then: [Error] T-LIB-CISM-03: an empty MODULE_SYMBOL rejects my-ns/my_mod"
          MODULE_SYMBOL=''
          SYMBOL='.*'
          When call is_safe_module "my-ns/my_mod"
          The status should equal 1
        End
      End
    End

    Describe "Given: a segment holding a digit"
      Describe "When: the name is checked"
        Parameters
          "01" 'deckrd/oauth2'
          "02" 'oauth2\v2-api'
        End

        It "Then: [Normal] T-LIB-CISM-04-$1: '$2' is accepted"
          When call is_safe_module "$2"
          The status should equal 0
        End
      End
    End

    Describe "Given: a segment that does not match MODULE_SYMBOL"
      Describe "When: the name is checked"
        Parameters
          "01" 'deckrd/2oauth'
          "02" 'ns/Mod'
        End

        It "Then: [Error] T-LIB-CISM-06-$1: '$2' is rejected"
          When call is_safe_module "$2"
          The status should equal 1
        End
      End
    End

    Describe "Given: a segment holding a non-ASCII letter in a UTF-8 locale"
      Describe "When: the name is checked"
        Parameters
          "01" 'deckrd/café'
          "02" 'my-nsé/my_mod'
        End

        It "Then: [Error] T-LIB-CISM-05-$1: '$2' is rejected"
          export LC_ALL=en_US.UTF-8
          When call is_safe_module "$2"
          The status should equal 1
        End
      End
    End

    Describe "Given: MODULE_SYMBOL matches anything"
      Before "MODULE_SYMBOL='.*'"

      Describe "When: error cases (path shape)"
        Parameters
          "01" '../mod'
          "02" 'ns/..'
          "03" 'ns\..'
          "04" './mod'
          "05" 'ns/.'
          "06" '/ns/mod'
          "07" '\ns\mod'
          "08" 'C:/mod'
          "09" 'a/b/c'
          "10" 'ns//mod'
          "11" ''
          "12" 'ns'
          "13" 'ns/'
          "14" 'C:mod'
        End

        It "Then: [Error] T-LIB-CISM-02-$1: '$2' is rejected"
          When call is_safe_module "$2"
          The status should equal 1
        End
      End
    End
  End

  Describe "T-LIB-CINI: config_init"
    Describe "Given: no session file (argument omitted)"
      Before "CONFIG=()"

      Describe "When: config_init is called with no arguments"
        It "Then: [Normal] T-LIB-CINI-01: the default of ai_model is sonnet"
          config_init
          When call config_get "ai_model"
          The status should equal 0
          The output should equal "sonnet"
        End

        It "Then: [Normal] T-LIB-CINI-03: the default of doc_type is an empty string"
          config_init
          When call config_get "doc_type"
          The status should equal 0
          The output should equal ""
        End

        It "Then: [Normal] T-LIB-CINI-04: the default of prompt_mode is 0"
          config_init
          When call config_get "prompt_mode"
          The status should equal 0
          The output should equal "0"
        End

        It "Then: [Normal] T-LIB-CINI-43: an omitted path keeps the defaults quietly"
          When call config_init
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "ai_model")" should equal "sonnet"
          The value "$(config_get "lang")" should equal "system"
          The value "$(config_get "deckrd_base")" should equal ""
        End
      End
    End

    Describe "Given: DECKRD_DOCS is a relative path"
      Before "setup_deckrd_tmpdir; export DECKRD_DOCS=rel/docs; CONFIG=(); SESSION=()"
      After "unset DECKRD_DOCS; teardown_deckrd_tmpdir"

      Describe "When: edge cases"
        It "Then: [Edge] T-LIB-CINI-16: deckrd_base is anchored at PROJECT_ROOT"
          _write_session_json_minimal
          config_init "${DECKRD_LOCAL}/session.json"
          When call config_get "deckrd_base"
          The status should equal 0
          The output should equal "${PROJECT_ROOT}/rel/docs/my-ns/my-mod"
        End
      End
    End

    Describe "Given: DECKRD_DOCS starts with an unexpanded ~"
      Before "setup_deckrd_tmpdir; export DECKRD_DOCS='~/notes'; CONFIG=(); SESSION=()"
      After "unset DECKRD_DOCS; teardown_deckrd_tmpdir"

      Describe "When: error cases"
        It "Then: [Error] T-LIB-CINI-21: config_init returns 1 with the error on stderr"
          _write_session_json_minimal
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should equal "Error: the docs directory starts with an unexpanded ~: ~/notes"
          The output should equal ""
        End
      End
    End

    Describe "Given: session.json is valid but neither jq nor jaq is available"
      Before "setup_deckrd_tmpdir; unset DECKRD_DOCS; CONFIG=(); SESSION=(); export jqexe='deckrd-no-such-jq'"
      After "unset jqexe; teardown_deckrd_tmpdir"

      Describe "When: error cases"
        It "Then: [Error] T-LIB-CINI-14: a missing jq interpreter is reported by name, not as an invalid session.json"
          _write_session_json_minimal
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should include "deckrd-no-such-jq"
          The stderr should not include "as a JSON object"
        End
      End
    End

    Describe "Given: CONFIG holds a value set before config_init"
      Before "config_init; config_set 'lang' 'en'"

      It "Then: [Normal] T-LIB-CINI-29: config_init restores the default"
        config_init
        When call config_get "lang"
        The output should equal "system"
      End
    End

    Describe "Given: a temporary deckrd directory without DECKRD_DOCS"
      Before "setup_deckrd_tmpdir; unset DECKRD_DOCS; CONFIG=(); SESSION=()"
      After "teardown_deckrd_tmpdir"

      Describe "Given: a session.json in the real session format exists"
        Describe "When: normal cases"
          It "Then: [Normal] T-LIB-CINI-08: active can be read even from real-format JSON with modules/created_at/updated_at"
            _write_session_json_real
            config_init "${DECKRD_LOCAL}/session.json"
            When call config_get "deckrd_base"
            The status should equal 0
            The output should equal "${DECKRD_DOCS_DIR}/my-ns/my-mod"
          End

          It "Then: [Normal] T-LIB-CINI-26: active with a backslash separator is accepted"
            _write_session_json <<<'{"active": "my-ns\\my-mod"}'
            config_init "${DECKRD_LOCAL}/session.json"
            When call config_get "deckrd_base"
            The status should equal 0
            The output should equal "${DECKRD_DOCS_DIR}/my-ns\my-mod"
          End

          It "Then: [Normal] T-LIB-CINI-05: ai_model of the session is loaded into CONFIG"
            _write_session_json_minimal
            config_init "${DECKRD_LOCAL}/session.json"
            When call config_get "ai_model"
            The status should equal 0
            The output should equal "opus"
          End

          It "Then: [Normal] T-LIB-CINI-06: lang of the session is loaded into CONFIG"
            _write_session_json_minimal
            config_init "${DECKRD_LOCAL}/session.json"
            When call config_get "lang"
            The status should equal 0
            The output should equal "ja"
          End

          It "Then: [Normal] T-LIB-CINI-28: an active module holding a digit sets deckrd_base"
            _write_session_json <<<'{"active": "deckrd/oauth2"}'
            config_init "${DECKRD_LOCAL}/session.json"
            When call config_get "deckrd_base"
            The status should equal 0
            The output should equal "${DECKRD_DOCS_DIR}/deckrd/oauth2"
          End
        End
      End

      Describe "Given: a session.json that cannot be read as a JSON object exists"
        Describe "When: error cases"
          It "Then: [Error] T-LIB-CINI-09: broken JSON is reported with status 1"
            _write_session_json_broken
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "$(_cannot_read_message)"
          End

          It "Then: [Error] T-LIB-CINI-12: a 0-byte session file is reported with status 1"
            _write_session_json_empty
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "$(_cannot_read_message)"
          End

          It "Then: [Error] T-LIB-CINI-13: JSON that is not an object is reported with status 1 without leaking the raw jq error"
            _write_session_json_array
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "Error: config_init:"
            The stderr should not include "Cannot index"
          End

          It "Then: [Error] T-LIB-CINI-49: a broken session file reports the kv_load reason, then the config_init line"
            _write_session_json_broken
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should equal "Error: kv_load: invalid JSON file '${DECKRD_LOCAL}/session.json'
$(_cannot_read_message)"
          End
        End
      End

      Describe "Given: session.json has not been created yet"
        Describe "When: edge cases"
          It "Then: [Edge] T-LIB-CINI-10: a missing session file succeeds quietly with defaults"
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The value "$(config_get "ai_model")" should equal "sonnet"
            The value "$(config_get "lang")" should equal "system"
            The value "$(config_get "deckrd_base")" should equal ""
          End
        End
      End

      Describe "Given: a session.json whose active is null exists"
        Describe "When: edge cases"
          It "Then: [Edge] T-LIB-CINI-11: deckrd_base is not set when active is null"
            _write_session_json_null_active
            config_init "${DECKRD_LOCAL}/session.json"
            When call config_get "deckrd_base"
            The status should equal 0
            The output should equal ""
          End
        End
      End

      Describe "Given: a session file whose bytes must be preserved"
        Describe "When: normal cases"
          It "Then: [Normal] T-LIB-CINI-17: a successful load leaves the session file byte-identical"
            _write_session_json_real
            cp "${DECKRD_LOCAL}/session.json" "${DECKRD_LOCAL}/session.json.orig"
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The value "$(cmp "${DECKRD_LOCAL}/session.json.orig" "${DECKRD_LOCAL}/session.json" 2>&1)" should equal ""
          End
        End

        Describe "When: error cases"
          It "Then: [Error] T-LIB-CINI-18: a rejected non JSON object file is left byte-identical"
            _write_session_json_array
            cp "${DECKRD_LOCAL}/session.json" "${DECKRD_LOCAL}/session.json.orig"
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "as a JSON object"
            The value "$(cmp "${DECKRD_LOCAL}/session.json.orig" "${DECKRD_LOCAL}/session.json" 2>&1)" should equal ""
          End
        End
      End

      Describe "Given: a session.json that fails to load"
        Describe "When: error cases"
          Parameters
            "01" '{"ai_model": ["opus"]}'
            "02" '{"lang": {"a": "ja"}}'
          End

          It "Then: [Error] T-LIB-CINI-19-$1: $2 fails the load"
            _write_session_json <<<"$2"
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "$(_cannot_read_message)"
          End
        End

        # Kept in its own group: Parameters above applies to every example of its group.
        Describe "When: error cases of the second load"
          It "Then: [Error] T-LIB-CINI-20: a failed decode load of active makes config_init return 1"
            _write_session_json_minimal
            eval "_real_$(declare -f kv_load)"
            _KV_LOAD_CALLS=0
            # shellcheck disable=SC2329
            kv_load() {
              ((++_KV_LOAD_CALLS == 1)) || return 1
              _real_kv_load "$@"
            }
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "$(_cannot_read_message)"
            The value "$_KV_LOAD_CALLS" should equal 2
          End

          It "Then: [Error] T-LIB-CINI-51: after a tool failure the config_init line does not mention a JSON object"
            _write_session_json_minimal
            iconv() { return 1; }
            _f="${DECKRD_LOCAL}/session.json"

            When call config_init "$_f"
            The status should equal 1
            The line 1 of stderr should equal "Error: kv_load: 'iconv' failed while checking file '${_f}'"
            The line 2 of stderr should equal "Error: config_init: cannot read '${_f}'"
            The lines of stderr should equal 2
          End

          It "Then: [Edge] T-LIB-CINI-52: a tool failure of an earlier call does not change the line for bad content"
            _write_session_json_minimal
            _f="${DECKRD_LOCAL}/session.json"
            iconv() { return 1; }
            config_init "$_f" 2> /dev/null || :
            unset -f iconv
            _write_session_json_broken

            When call config_init "$_f"
            The status should equal 1
            The line 1 of stderr should equal "Error: kv_load: invalid JSON file '${_f}'"
            The line 2 of stderr should equal "$(_cannot_read_message)"
            The lines of stderr should equal 2
          End
        End
      End

      Describe "Given: a session.json whose bytes or literals kv_load rejects"
        It "Then: [Error] T-LIB-CINI-32: a UTF-8 BOM before the object is rejected"
          printf '\xEF\xBB\xBF{"ai_model": "opus"}' | _write_session_json
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should include "$(_cannot_read_message)"
        End

        It "Then: [Error] T-LIB-CINI-33: invalid UTF-8 is rejected"
          printf '{"ai_model": "\xff"}' | _write_session_json
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should include "$(_cannot_read_message)"
        End

        It "Then: [Error] T-LIB-CINI-34: a NaN literal outside the schema is rejected"
          _write_session_json <<<'{"x": NaN}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should include "$(_cannot_read_message)"
        End

        It "Then: [Error] T-LIB-CINI-35: several JSON values are rejected"
          _write_session_json <<<'{} {}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should include "$(_cannot_read_message)"
        End
      End

      Describe "Given: a session.json whose active is not a safe <namespace>/<module>"
        Describe "When: error cases"
          Parameters
            "01" "/ns/mod"
            "02" "ns/.."
            "03" "my-project"
          End

          It "Then: [Error] T-LIB-CINI-25-$1: active '$2' is rejected and deckrd_base is not set"
            _write_session_json <<<"{\"active\": \"$2\"}"
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "Error: config_init:"
            The stderr should include "$2"
            The value "$(config_get "deckrd_base")" should equal ""
          End
        End

        Describe "When: error cases (non-string or escaped active)"
          It "Then: [Error] T-LIB-CINI-27: a non-string active is rejected and deckrd_base is not set"
            _write_session_json <<<'{"active": ["a/b"]}'
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "Error: config_init:"
            The value "$(config_get "deckrd_base")" should equal ""
          End

          It "Then: [Error] T-LIB-CINI-39: a true active is rejected and named"
            _write_session_json <<<'{"active": true}'
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "is not <namespace>/<module>: true"
            The value "$(config_get "deckrd_base")" should equal ""
          End

          It "Then: [Error] T-LIB-CINI-41: a numeric active is rejected and named"
            _write_session_json <<<'{"active": 42}'
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "is not <namespace>/<module>: 42"
            The value "$(config_get "deckrd_base")" should equal ""
          End

          It "Then: [Edge] T-LIB-CINI-42: a rejected string active is named decoded"
            _write_session_json <<<'{"active": "ns\\.."}'
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should equal "Error: config_init: active module in '${DECKRD_LOCAL}/session.json' is not <namespace>/<module>: ns\.."
            The value "$(config_get "deckrd_base")" should equal ""
          End
        End
      End

      Describe "Given: a session.json with a valid ai_model and a rejected active"
        It "Then: [Error] T-LIB-CINI-30: config_init fails after ai_model was applied"
          _write_session_json <<<'{"ai_model": "opus", "active": "bad"}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should include "Error: config_init:"
          The value "$(config_get "ai_model")" should equal "opus"
        End
      End

      Describe "Given: a session.json holding a JSON scalar"
        Parameters
          "01" '"s"'
          "02" '1'
          "03" 'null'
        End

        It "Then: [Error] T-LIB-CINI-31-$1: $2 is reported with status 1"
          _write_session_json <<<"$2"
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 1
          The stderr should include "as a JSON object"
        End
      End

      Describe "Given: a valid session.json and a tool kv_load needs is missing"
        Describe "When: error cases"
          Parameters
            "01" "iconv"
            "02" "tr"
            "03" "sed"
            "04" "grep"
          End

          It "Then: [Error] T-LIB-CINI-48-$1: a missing $2 is reported by name"
            _write_session_json_minimal
            _MISSING_TOOL="$2"
            # shellcheck disable=SC2329
            command() {
              [[ $1 == -v && $2 == "$_MISSING_TOOL" ]] && return 1
              builtin command "$@"
            }
            When call config_init "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "'$2' is not installed"
            The stderr should not include "as a JSON object"
          End
        End
      End

      Describe "Given: boundary inputs of config_init"
        It "Then: [Edge] T-LIB-CINI-22: an empty path keeps the defaults quietly"
          When call config_init ""
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "ai_model")" should equal "sonnet"
        End

        It "Then: [Edge] T-LIB-CINI-23: an empty JSON object keeps the defaults"
          _write_session_json <<<'{}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The value "$(config_get "ai_model")" should equal "sonnet"
          The value "$(config_get "lang")" should equal "system"
          The value "$(config_get "deckrd_base")" should equal ""
        End

        It "Then: [Edge] T-LIB-CINI-24: empty string values keep the defaults"
          _write_session_json <<<'{"active": "", "ai_model": "", "lang": ""}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The value "$(config_get "ai_model")" should equal "sonnet"
          The value "$(config_get "lang")" should equal "system"
          The value "$(config_get "deckrd_base")" should equal ""
        End

        It "Then: [Edge] T-LIB-CINI-36: a false ai_model is copied as the string false"
          _write_session_json <<<'{"ai_model": false}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The value "$(config_get "ai_model")" should equal "false"
        End

        It "Then: [Edge] T-LIB-CINI-37: a false lang is copied as the string false"
          _write_session_json <<<'{"lang": false}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The value "$(config_get "lang")" should equal "false"
        End

        It "Then: [Edge] T-LIB-CINI-38: a false active means no active module"
          _write_session_json <<<'{"active": false}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "deckrd_base")" should equal ""
        End

        It "Then: [Normal] T-LIB-CINI-40: session keys that are only in the config schema are ignored"
          _write_session_json <<<'{"verbose": "1", "deckrd_base": "x"}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The value "$(config_get "verbose")" should equal "0"
          The value "$(config_get "deckrd_base")" should equal ""
        End

        It "Then: [Edge] T-LIB-CINI-44: a null ai_model keeps sonnet"
          _write_session_json <<<'{"ai_model": null, "lang": "ja"}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "ai_model")" should equal "sonnet"
          The value "$(config_get "lang")" should equal "ja"
        End

        It "Then: [Edge] T-LIB-CINI-45: a null lang keeps system"
          _write_session_json <<<'{"ai_model": "opus", "lang": null}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "ai_model")" should equal "opus"
          The value "$(config_get "lang")" should equal "system"
        End

        It "Then: [Edge] T-LIB-CINI-46: an active of one newline means no active module"
          _write_session_json <<<'{"active": "\n"}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "deckrd_base")" should equal ""
        End

        It "Then: [Edge] T-LIB-CINI-47: an active of one NUL means no active module"
          _write_session_json <<<'{"active": "\u0000"}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "deckrd_base")" should equal ""
        End

        It "Then: [Edge] T-LIB-CINI-50: an active of one CR means no active module"
          _write_session_json <<<'{"active": "\r"}'
          When call config_init "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The stderr should equal ""
          The value "$(config_get "deckrd_base")" should equal ""
        End
      End
    End
  End
End
