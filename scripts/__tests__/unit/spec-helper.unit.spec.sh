#!/usr/bin/env bash
# src: scripts/__tests__/unit/spec-helper.unit.spec.sh
# @(#) : BDD unit tests for spec_helper.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"

_setup_parent() {
  _PARENT="${SHELLSPEC_TMPBASE}/deckrd-tmp.spec-helper.$$.${RANDOM}"
  mkdir "$_PARENT"
}

_teardown_parent() {
  rm -rf "$_PARENT"
}

# result of function: $1 is the stdout of the evaluation, with its trailing newline
_type_of_output() {
  if [ -d "${1%$'\n'}" ]; then echo directory; else echo missing; fi
}

Describe "T-SPH-MT: make_spec_tmpdir"
  BeforeEach '_setup_parent'
  AfterEach '_teardown_parent'

  Describe "Given: TMPDIR is a writable directory"
    Describe "When: make_spec_tmpdir is called"
      Describe "Then: [T-01-01] - creates a temp directory and prints its path"
        _make_in_parent() {
          TMPDIR="$_PARENT" make_spec_tmpdir
        }

        It "[Normal] T-SPH-MT-01: prints one agla-temp directory created under TMPDIR"
          When call _make_in_parent
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${_PARENT}/agla-temp.??????"
          The result of function _type_of_output should eq directory
        End
      End
    End
  End

  Describe "Given: make_temp fails"
    Describe "When: make_spec_tmpdir is called"
      Describe "Then: [T-01-02] - returns the status of make_temp"
        make_temp() {
          return 3
        }

        It "[Error] T-SPH-MT-02: returns status 3 and prints nothing"
          When call make_spec_tmpdir
          The status should eq 3
          The output should eq ""
        End
      End
    End
  End
End
