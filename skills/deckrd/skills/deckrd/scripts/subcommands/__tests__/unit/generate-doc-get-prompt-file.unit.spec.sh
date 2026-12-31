#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-get-prompt-file.unit.spec.sh
# @(#) : ShellSpec tests for get_prompt_file in generate-doc.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2287

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# shellcheck source=../generate-doc.sh
. "${SUBCOMMANDS_DIR}/generate-doc.sh"

Describe "T-SUB-GPF: generate-doc.sh get_prompt_file"

  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "Given: an argument of the form @<keyword>"
    Describe "When: get_prompt_file is called"
      Parameters
        "@req" "requirements"
        "@requirements" "requirements"
      End

      It "Then: [Normal] T-SUB-GPF-01: $1 -> exit 0, stdout returns only $2"
        When call get_prompt_file "$1"
        The output should equal "$2"
        The stderr should be blank
        The status should equal 0
      End
    End
  End

  Describe "Given: an argument that does not start with @"
    Describe "When: get_prompt_file is called"
      It "Then: [Error] T-SUB-GPF-02: requirements -> exit 1, stderr has an error and stdout is empty"
        When call get_prompt_file 'requirements'
        The output should be blank
        The stderr should include 'Error: argument must start with @'
        The status should equal 1
      End
    End
  End

  Describe "Given: an empty argument or one with whitespace before @"
    Describe "When: get_prompt_file is called"
      Parameters
        "01" ""
        "02" " @req"
      End

      It "Then: [Edge] T-SUB-GPF-04-$1: '$2' -> exit 1, not an @ argument"
        When call get_prompt_file "$2"
        The output should be blank
        The stderr should include 'Error: argument must start with @'
        The status should equal 1
      End
    End
  End

  Describe "Given: an @ argument whose doc-type is empty or has surrounding whitespace"
    Describe "When: get_prompt_file is called"
      Parameters
        "01" "@"      "doc-type is required"
        "02" "@ req"  "doc-type must match"
        "03" "@req "  "doc-type must match"
      End

      It "Then: [Edge] T-SUB-GPF-05-$1: '$2' -> exit 1, $3"
        When call get_prompt_file "$2"
        The output should be blank
        The stderr should include "$3"
        The status should equal 1
      End
    End
  End

  Describe "Given: an argument that starts with @ but has an unsupported doc-type"
    Describe "When: get_prompt_file is called"
      It "Then: [Error] T-SUB-GPF-03: @bogus -> exit 1, stderr has an error and stdout is empty"
        When call get_prompt_file '@bogus'
        The output should be blank
        The stderr should include 'Error: unknown doc-type: bogus'
        The status should equal 1
      End
    End
  End

End
