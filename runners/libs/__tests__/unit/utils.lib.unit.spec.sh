#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/utils.lib.unit.spec.sh
# @(#) : BDD unit tests for the utils.lib.sh common utility library
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- internal helpers ---
# @description Make a current directory holding c.yaml and abs.conf, with ProjectRoot below it.
#              The directory is set as TEMP, so that it is an allowed directory.
# @noargs
# @set FIXTURE_DIR string Current directory
# @set PROJECT_ROOT string <fixture>/root
setup_config_dir() {
  make_fixture_dir || return
  : >"${FIXTURE_DIR}/c.yaml"
  : >"${FIXTURE_DIR}/abs.conf"
  mkdir "${FIXTURE_DIR}/root"
  cd "$FIXTURE_DIR" || return
  PROJECT_ROOT="${FIXTURE_DIR}/root"
  TEMP="$FIXTURE_DIR"
  init_path_environ
}

# --- test body ---
# @description resolve_configs prints the first candidate config file that exists.
#              Scenarios: absolute candidates, and relative ones, which are skipped.
Describe "T-RUN-RCF: resolve_configs"
  # utils.lib.sh requires init-vars.lib.sh
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/utils.lib.sh"

  Describe "Given: the current directory holds c.yaml and ProjectRoot does not"
    BeforeEach 'setup_config_dir'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: resolve_configs is called with an absolute candidate"
      Describe "Then: [T-02-01] - finds the file"
        It "[Normal] T-RUN-RCF-01: prints an existing absolute candidate"
          When call resolve_configs strict "${FIXTURE_DIR}/c.yaml"
          The status should be success
          The output should eq "${FIXTURE_DIR}/c.yaml"
          The stderr should eq ""
        End
      End
    End

    Describe "When: resolve_configs is called with a relative candidate before an absolute one"
      Describe "Then: [T-02-03] - goes on to the next candidate"
        It "[Normal] T-RUN-RCF-03: prints the absolute candidate in skip mode"
          When call resolve_configs skip 'c.yaml' "${FIXTURE_DIR}/abs.conf"
          The status should be success
          The output should eq "${FIXTURE_DIR}/abs.conf"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-RCF-04: prints the absolute candidate in strict mode"
          When call resolve_configs strict 'c.yaml' "${FIXTURE_DIR}/abs.conf"
          The status should be success
          The output should eq "${FIXTURE_DIR}/abs.conf"
          The stderr should eq ""
        End
      End
    End

    Describe "When: resolve_configs is called with a relative candidate"
      Describe "Then: [T-02-02] - skips the candidate"
        It "[Edge] T-RUN-RCF-05: finds no file in skip mode"
          When call resolve_configs skip 'c.yaml'
          The status should eq 78
          The output should eq ""
          The stderr should eq ""
        End

        It "[Edge] T-RUN-RCF-02: does not find a relative candidate that exists under \$PWD"
          When call resolve_configs strict 'c.yaml'
          The status should eq 78
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End
