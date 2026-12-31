#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/utils-language.unit.spec.sh
# @(#) : ShellSpec tests for utils.lib.sh (language helpers)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${DECKRD_LIB_DIR}/utils.lib.sh"

Describe "T-LIB-ULNG: utils.lib.sh (language helpers)"

  Describe "validate_language"
    It "[Normal] T-LIB-ULNG-02: a supported language -> 0, no output"
      When call validate_language rust
      The status should equal 0
      The output should equal ""
      The stderr should equal ""
    End

    It "[Error] T-LIB-ULNG-03: an unsupported language -> 1, no output"
      When call validate_language cobol
      The status should equal 1
      The output should equal ""
      The stderr should equal ""
    End

    It "[Edge] T-LIB-ULNG-04: an empty value -> 1"
      When call validate_language ""
      The status should equal 1
    End

    It "[Edge] T-LIB-ULNG-05: bash is not supported until normalized -> 1"
      When call validate_language bash
      The status should equal 1
    End

    Describe "surrounding whitespace and letter case"
      Parameters
        '01' ' rust'
        '02' 'rust '
        '03' '   '
        '04' 'Rust'
      End

      It "[Edge] T-LIB-ULNG-10-$1: '$2' -> 1"
        When call validate_language "$2"
        The status should equal 1
      End
    End
  End

  Describe "normalize_language"
    It "[Normal] T-LIB-ULNG-06: bash -> shell"
      When call normalize_language bash
      The output should equal "shell"
    End

    It "[Normal] T-LIB-ULNG-07: any other value is returned as is"
      When call normalize_language go
      The output should equal "go"
    End

    It "[Edge] T-LIB-ULNG-11: an empty value stays empty"
      When call normalize_language ""
      The output should equal ""
    End

    It "[Edge] T-LIB-ULNG-12: bash with surrounding whitespace is not an alias"
      When call normalize_language " bash "
      The output should equal " bash "
    End
  End

  Describe "require_language"
    It "[Normal] T-LIB-ULNG-08: a supported language -> 0, no output"
      When call require_language python
      The status should equal 0
      The stderr should equal ""
    End

    It "[Error] T-LIB-ULNG-09: an unsupported language -> 1 with the Error line and the supported list"
      When call require_language cobol
      The status should equal 1
      The stderr should equal "Error: Unsupported language: cobol. Supported: typescript go python rust shell"
    End

    It "[Edge] T-LIB-ULNG-13: an empty value -> 1 with the Error line"
      When call require_language ""
      The status should equal 1
      The stderr should equal "Error: Unsupported language: . Supported: typescript go python rust shell"
    End

    It "[Edge] T-LIB-ULNG-14: bash is rejected until normalized"
      When call require_language bash
      The status should equal 1
      The stderr should include "Error: Unsupported language: bash."
    End
  End
End
