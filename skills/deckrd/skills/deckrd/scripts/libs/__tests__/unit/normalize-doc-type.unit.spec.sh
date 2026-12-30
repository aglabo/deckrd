#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/normalize-doc-type.unit.spec.sh
# @(#) : ShellSpec tests for normalize-doc-type.sh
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

SCRIPT="${DECKRD_LIB_DIR}/doc.lib.sh"
. "${SCRIPT}"

Describe "T-LIB-NDT: normalize_doc_type"

  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "short form -> long form"
    It "T-LIB-NDT-01: req -> requirements"
      When run normalize_doc_type req
      The status should equal 0
      The output should equal "requirements"
    End

    It "T-LIB-NDT-02: spec -> specifications"
      When run normalize_doc_type spec
      The status should equal 0
      The output should equal "specifications"
    End

    It "T-LIB-NDT-03: impl -> implementation"
      When run normalize_doc_type impl
      The status should equal 0
      The output should equal "implementation"
    End

    It "T-LIB-NDT-04: task -> tasks"
      When run normalize_doc_type task
      The status should equal 0
      The output should equal "tasks"
    End
  End

  Describe "long form is returned as is"
    It "T-LIB-NDT-05: requirements -> requirements"
      When run normalize_doc_type requirements
      The status should equal 0
      The output should equal "requirements"
    End

  End

  Describe "other long forms are returned as is"
    Parameters
      "01" "specifications"
      "02" "implementation"
      "03" "tasks"
    End

    It "T-LIB-NDT-29-$1: $2 -> $2"
      When run normalize_doc_type "$2"
      The status should equal 0
      The output should equal "$2"
      The stderr should equal ""
    End
  End

  Describe "review without a phase is rejected"
    It "T-LIB-NDT-06: review -> unknown doc-type"
      When run normalize_doc_type review
      The status should equal 1
      The stderr should include "Error: unknown doc-type: review"
    End
  End

  Describe "phase short form -> review-<phase>"
    It "T-LIB-NDT-07: explore -> review-explore"
      When run normalize_doc_type explore
      The status should equal 0
      The output should equal "review-explore"
      The stderr should equal ""
    End

    It "T-LIB-NDT-08: harden -> review-harden"
      When run normalize_doc_type harden
      The status should equal 0
      The output should equal "review-harden"
      The stderr should equal ""
    End

    It "T-LIB-NDT-09: fix -> review-fix"
      When run normalize_doc_type fix
      The status should equal 0
      The output should equal "review-fix"
      The stderr should equal ""
    End
  End
  Describe "review long forms are returned as is"
    Parameters
      "01" "review-explore"
      "02" "review-harden"
      "03" "review-fix"
    End

    It "T-LIB-NDT-26-$1: $2 -> $2"
      When run normalize_doc_type "$2"
      The status should equal 0
      The output should equal "$2"
      The stderr should equal ""
    End
  End

  Describe "unknown keyword"
    It "T-LIB-NDT-11: returns an error message with exit 1"
      When run normalize_doc_type invalid
      The status should equal 1
      The output should equal ""
      The stderr should include "Error: unknown doc-type"
    End
  End

  Describe "empty parameter"
    It "T-LIB-NDT-12: returns an error message with exit 1"
      When run normalize_doc_type ""
      The status should equal 1
      The output should equal ""
      The stderr should include "Error: doc-type is required"
    End
  End

  Describe "invalid format"
    It "T-LIB-NDT-13: with uppercase letters, returns an error message with exit 1"
      When run normalize_doc_type "Req"
      The status should equal 1
      The stderr should include "Error: doc-type must match"
    End

    It "T-LIB-NDT-14: with digits, returns an error message with exit 1"
      When run normalize_doc_type "req1"
      The status should equal 1
      The stderr should include "Error: doc-type must match"
    End
  End

  Describe "rev / decision-record are returned as is"
    It "T-LIB-NDT-15: rev -> rev"
      When run normalize_doc_type rev
      The status should equal 0
      The output should equal "rev"
    End

    It "T-LIB-NDT-16: decision-record -> decision-record"
      When run normalize_doc_type decision-record
      The status should equal 0
      The output should equal "decision-record"
    End
  End

  Describe "universal-dictionary / dict"
    It "T-LIB-NDT-17: dict -> universal-dictionary"
      When run normalize_doc_type dict
      The status should equal 0
      The output should equal "universal-dictionary"
    End

    It "T-LIB-NDT-18: universal-dictionary -> universal-dictionary"
      When run normalize_doc_type universal-dictionary
      The status should equal 0
      The output should equal "universal-dictionary"
    End

    It "T-LIB-NDT-19: dictionary (unregistered near alias) -> unknown doc-type"
      When run normalize_doc_type dictionary
      The status should equal 1
      The stderr should include "Error: unknown doc-type: dictionary"
    End
  End

  Describe "registration in the type list arrays"
    It "T-LIB-NDT-21: LONG_TYPES contains universal-dictionary right after tasks"
      When call echo "${LONG_TYPES[*]}"
      The output should include "tasks universal-dictionary"
    End
  End


  Describe "boundaries of the format check"
    Parameters
      "01" " req"
      "02" "req "
      "03" " "
      "04" "-req"
    End

    It "T-LIB-NDT-23-$1: '$2' -> format error"
      When run normalize_doc_type "$2"
      The status should equal 1
      The output should equal ""
      The stderr should include "Error: doc-type must match"
    End
  End

  Describe "shortest and missing input"
    It "T-LIB-NDT-24: a single letter passes the format check and is unknown"
      When run normalize_doc_type r
      The status should equal 1
      The stderr should include "Error: unknown doc-type: r"
    End

    It "T-LIB-NDT-25: no argument -> doc-type is required"
      When run normalize_doc_type
      The status should equal 1
      The stderr should include "Error: doc-type is required"
    End
  End

  Describe "unknown review-* values are rejected"
    Parameters
      "01" "review-foo"
      "02" "review-explore-x"
    End

    It "T-LIB-NDT-27-$1: $2 -> unknown doc-type"
      When run normalize_doc_type "$2"
      The status should equal 1
      The output should equal ""
      The stderr should include "Error: unknown doc-type: $2"
    End
  End

  Describe "review-like values rejected by the format check"
    Parameters
      "01" "review-"
      "03" "review-*"
    End

    It "T-LIB-NDT-28-$1: '$2' -> format error"
      When run normalize_doc_type "$2"
      The status should equal 1
      The output should equal ""
      The stderr should include "Error: doc-type must match"
    End
  End
End
