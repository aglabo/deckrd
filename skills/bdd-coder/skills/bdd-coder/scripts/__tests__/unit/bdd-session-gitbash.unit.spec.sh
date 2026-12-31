#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/bdd-session-gitbash.unit.spec.sh
# @(#) : BDD unit tests for bdd-session.sh that need Git Bash
#
# The jq of Windows writes CRLF. WSL has no such jq, so the case is skipped there.
# Run it with `pnpm run test:sh:gitbash`.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016,SC2329

# The script under test, run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/bdd-session.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/helpers/bdd-session.helper.sh"

# not_git_bash - succeed outside Git Bash
not_git_bash() { [[ $OSTYPE != msys* && $OSTYPE != cygwin* ]]; }

Describe 'T-NL-BDSG: bdd-session.sh'
  Skip if 'the shell is not Git Bash' not_git_bash
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'Given: session.json in the data directory'
    Describe 'When: set is called'
      Describe 'Then: [T-05-03] - the written file'
        It '[Edge] T-NL-BDSG-01: session.json written by set has LF line endings'
          _fixture_file session.json '{}'
          When call _session "${_SET_ARGS[@]}" --queue '["L-01","L-02"]'
          The status should be success
          The value "$(tr -cd '\r' <"${_D}/session.json" | wc -c | tr -d ' ')" should equal '0'
        End
      End
    End
  End
End
